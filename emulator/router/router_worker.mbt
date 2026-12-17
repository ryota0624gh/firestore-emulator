///|

///|
let firestore_rpc_paths : Array[String] = [
  "/google.firestore.v1.Firestore/GetDocument", "/google.firestore.v1.Firestore/CreateDocument",
  "/google.firestore.v1.Firestore/UpdateDocument", "/google.firestore.v1.Firestore/DeleteDocument",
  "/google.firestore.v1.Firestore/BatchGetDocuments", "/google.firestore.v1.Firestore/BeginTransaction",
  "/google.firestore.v1.Firestore/Commit", "/google.firestore.v1.Firestore/Rollback",
  "/google.firestore.v1.Firestore/RunQuery", "/google.firestore.v1.Firestore/RunAggregationQuery",
  "/google.firestore.v1.Firestore/PartitionQuery", "/google.firestore.v1.Firestore/Write",
  "/google.firestore.v1.Firestore/Listen", "/google.firestore.v1.Firestore/ListDocuments",
  "/google.firestore.v1.Firestore/ListCollectionIds", "/google.firestore.v1.Firestore/BatchWrite",
  advance_virtual_clock_path, get_operation_log_path, replay_operation_log_path,
  get_branch_state_path, export_main_path, debug_echo_path, create_branch_path, delete_branch_path,
  reset_branch_path, list_branches_path, set_strict_mode_path, get_strict_mode_path,
  set_production_profile_path, get_production_profile_path, set_pitr_config_path,
  get_pitr_config_path, create_index_path, delete_index_path, list_indexes_path,
  set_ttl_policy_path, delete_ttl_policy_path, get_ttl_policy_path, list_ttl_policies_path,
  configure_delivery_path, get_delivery_state_path, process_delivery_path,
]

///|
async fn read_h2_frame(conn : &@io.Reader) -> @http2.Frame {
  let head = conn.read_exactly(9)
  let hdr = @http2.FrameHeader::decode(head)
  let payload = if hdr.length > 0 { conn.read_exactly(hdr.length) } else { b"" }
  let buf = @buffer.Buffer()
  buf.write_bytesview(head[:])
  buf.write_bytesview(payload[:])
  let (frame, _) = @http2.decode(buf.to_bytes())
  frame
}

///|
async fn write_h2_frames(
  conn : &@io.Writer,
  frames : Array[@http2.Frame],
) -> Unit {
  for frame in frames {
    conn.write(frame.encode())
  }
}

///|
priv struct Live {
  conn : @tcp.Conn
  engine : @moonrpc.H2Server
  writes : @async.Mutex
  proxies : Map[Int32, ProxyStream]
  control_streams : Map[Int32, Bool]
}

///|
async fn send_frames(live : Live, frames : Array[@http2.Frame]) -> Unit {
  if frames.length() == 0 {
    return
  }
  live.writes.acquire()
  defer live.writes.release()
  write_h2_frames(live.conn, frames)
}

///|
async fn send_end(
  live : Live,
  stream_id : Int32,
  status : Int32,
  message : String,
) -> Unit {
  if status != 0 {
    match live.engine.streams.get(stream_id) {
      Some(stream) => stream.ctx.fail(status, message)
      None => ()
    }
  }
  send_frames(live, live.engine.end(stream_id)) catch {
    _ => ()
  }
}

///|
priv enum InboundEvent {
  InboundMessage(Bytes)
  InboundHalfClose
  InboundCancel
}

///|
priv struct ProxyStream {
  stream_id : Int32
  live : Live
  path : String
  branch : String
  worker_id : Int32
  deadline_millis : Int32?
  metadata : Array[(Bytes, Bytes)]
  inbound : @async.Queue[InboundEvent]
  requires_baseline_sync : Bool
  mut next_req_index : Int32
  mut halfclose_sent : Bool
  mut cancel_sent : Bool
  mut finished : Bool
}

///|
fn status_unavailable() -> Int32 {
  @moonrpc.Status::code(Unavailable)
}

///|
fn status_deadline_exceeded() -> Int32 {
  @moonrpc.Status::code(DeadlineExceeded)
}

///|
fn status_invalid_argument() -> Int32 {
  @moonrpc.Status::code(InvalidArgument)
}

///|
fn status_not_found() -> Int32 {
  @moonrpc.Status::code(NotFound)
}

///|
fn status_failed_precondition() -> Int32 {
  @moonrpc.Status::code(FailedPrecondition)
}

///|
async fn forward_inbound(st : ProxyStream, conns : Array[UnixConn]) -> Unit {
  for ;; {
    let event = st.inbound.get() catch { _ => return }
    match event {
      InboundMessage(payload) =>
        for conn in conns {
          write_frame(conn, Message(payload))
        }
      InboundHalfClose => {
        for conn in conns {
          write_frame(conn, HalfClose)
        }
        return
      }
      InboundCancel => {
        for conn in conns {
          write_frame(conn, Cancel) catch {
            _ => ()
          }
        }
        return
      }
    }
  }
}

///|
fn record_shadow_operation(
  server : RouterServer,
  branch : String,
  payload : Bytes,
) -> Unit raise {
  match server.branch_shadow_logs.get(branch) {
    Some(log) => log.entries.push(decode_operation_log_entry(payload))
    None =>
      raise Failure::Failure(
        "worker emitted an operation journal frame for an untracked branch: " +
        branch,
      )
  }
}

///|
async fn forward_responses(
  server : RouterServer,
  st : ProxyStream,
  conn : UnixConn,
  forward_to_client : Bool,
) -> Unit {
  for ;; {
    let frame = read_frame(conn) catch {
      _ => {
        if forward_to_client && !st.finished {
          send_end(
            st.live,
            st.stream_id,
            status_unavailable(),
            "worker connection closed before the response completed",
          )
          return
        }
        raise Failure::Failure(
          "worker connection closed before the response completed",
        )
      }
    }
    match frame {
      ResponseOperation(payload) =>
        record_shadow_operation(server, st.branch, payload)
      ResponseDeliveryCheckpoint(payload) =>
        server.delivery_checkpoints[st.branch] = payload
      ResponseMessage(payload) =>
        if forward_to_client {
          send_frames(st.live, st.live.engine.push(st.stream_id, [payload])) catch {
            _ => return
          }
        }
      ResponseEnd(status~, message~) => {
        if forward_to_client && status == fault_disconnect_status {
          st.finished = true
          st.live.conn.close()
          return
        }
        if forward_to_client {
          st.finished = true
          send_end(st.live, st.stream_id, status, message)
        } else if status != 0 && status != fault_disconnect_status {
          raise Failure::Failure("replicated worker failed: \{message}")
        }
        return
      }
      _ => ()
    }
  }
}

///|
fn replicate_main_rpc(branch : String, path : String) -> Bool {
  branch == "main" &&
  path != listen_stream_path &&
  (
    path.has_prefix("/google.firestore.v1.Firestore/") ||
    path == advance_virtual_clock_path ||
    path == configure_delivery_path ||
    path == create_index_path ||
    path == delete_index_path ||
    path == set_ttl_policy_path ||
    path == delete_ttl_policy_path
  )
}

///|
fn replication_worker_ids(
  server : RouterServer,
  primary_worker : Int32,
  replicate : Bool,
) -> Array[Int32] {
  let ids = [primary_worker]
  if replicate {
    for i in 0..<server.worker_paths.length() {
      if i != primary_worker {
        ids.push(i)
      }
    }
  }
  ids
}

///|
async fn try_connect_worker(path : String) -> UnixConn? {
  Some(UnixConn::connect(path)) catch {
    _ => None
  }
}

///|
fn close_worker_connections(conns : Array[UnixConn]) -> Unit {
  for conn in conns {
    conn.close()
  }
}

///|
priv struct WorkerRpcOutcome {
  status : Int32
  message : String
  responses : Array[Bytes]
  delivery_checkpoint : Bytes?
}

///|
fn worker_outcomes_equal(
  left : WorkerRpcOutcome,
  right : WorkerRpcOutcome,
) -> Bool {
  if left.status != right.status || left.message != right.message {
    return false
  }
  if left.responses.length() != right.responses.length() {
    return false
  }
  for i in 0..<left.responses.length() {
    if left.responses[i] != right.responses[i] {
      return false
    }
  }
  true
}

///|
async fn read_worker_outcome(conn : UnixConn) -> WorkerRpcOutcome {
  let responses : Array[Bytes] = []
  let mut delivery_checkpoint : Bytes? = None
  for ;; {
    match read_frame(conn) {
      ResponseMessage(payload) => responses.push(payload)
      ResponseDeliveryCheckpoint(payload) => delivery_checkpoint = Some(payload)
      ResponseEnd(status~, message~) =>
        return WorkerRpcOutcome::{
          status,
          message,
          responses,
          delivery_checkpoint,
        }
      _ => ()
    }
  }
  raise Failure::Failure("worker RPC ended without a response")
}

///|
async fn write_worker_unary(
  conn : UnixConn,
  st : ProxyStream,
  production_strict : Bool,
  pitr_enabled : Bool,
  payload : Bytes,
  delivery_active~ : Bool = true,
) -> Unit {
  write_frame(
    conn,
    Open(
      path=st.path,
      branch=st.branch,
      deadline_millis=st.deadline_millis,
      metadata=metadata_with_router_runtime(
        st.metadata,
        production_strict,
        pitr_enabled,
        delivery_active~,
      ),
    ),
  )
  write_frame(conn, Message(payload))
  write_frame(conn, HalfClose)
}

///|
/// Execute one accepted main RPC on every worker and require byte-identical
/// outcomes. Main seed RPCs are unary in the implemented Firestore surface;
/// completing the client stream before dispatch lets the router define the
/// freeze boundary in completed-RPC order.
async fn execute_replicated_main_rpc(
  server : RouterServer,
  st : ProxyStream,
  payload : Bytes,
) -> WorkerRpcOutcome {
  let worker_ids = replication_worker_ids(server, st.worker_id, true)
  let conns : Array[UnixConn] = []
  let opened = try {
    for worker_id in worker_ids {
      let conn = UnixConn::connect(server.worker_paths[worker_id.to_int()])
      write_worker_unary(
        conn,
        st,
        server.production_strict,
        server.pitr_enabled,
        payload,
        delivery_active=worker_id == st.worker_id,
      )
      conns.push(conn)
    }
    true
  } catch {
    _ => false
  }
  if !opened {
    close_worker_connections(conns)
    raise Failure::Failure("replicated worker is unavailable")
  }
  defer close_worker_connections(conns)
  let outcomes : Array[WorkerRpcOutcome] = []
  for conn in conns {
    outcomes.push(read_worker_outcome(conn))
  }
  let primary = outcomes[0]
  for i in 1..<outcomes.length() {
    if !worker_outcomes_equal(primary, outcomes[i]) {
      raise Failure::Failure(
        "replicated worker outcome diverged on worker \{worker_ids[i]}",
      )
    }
  }
  match primary.delivery_checkpoint {
    Some(checkpoint) => server.delivery_checkpoints["main"] = checkpoint
    None => ()
  }
  primary
}

///|
async fn open_replicated_write_stream(
  server : RouterServer,
  st : ProxyStream,
) -> Array[UnixConn] {
  let worker_ids = replication_worker_ids(server, st.worker_id, true)
  let conns : Array[UnixConn] = []
  let opened = try {
    for worker_id in worker_ids {
      let conn = UnixConn::connect(server.worker_paths[worker_id.to_int()])
      write_frame(
        conn,
        Open(
          path=st.path,
          branch=st.branch,
          deadline_millis=st.deadline_millis,
          metadata=metadata_with_router_runtime(
            st.metadata,
            server.production_strict,
            server.pitr_enabled,
            delivery_active=worker_id == st.worker_id,
          ),
        ),
      )
      conns.push(conn)
    }
    true
  } catch {
    _ => false
  }
  if !opened {
    close_worker_connections(conns)
    raise Failure::Failure("replicated worker is unavailable")
  }
  conns
}

///|
/// Read the single response produced for one normalized WriteRequest. Unlike
/// unary RPCs, a successful Write stream stays open, so ResponseEnd is only
/// expected for stream errors or after the client half-closes.
async fn read_write_stream_outcome(conn : UnixConn) -> WorkerRpcOutcome {
  let responses : Array[Bytes] = []
  let mut delivery_checkpoint : Bytes? = None
  for ;; {
    match read_frame(conn) {
      ResponseMessage(payload) => {
        responses.push(payload)
        return WorkerRpcOutcome::{
          status: 0,
          message: "",
          responses,
          delivery_checkpoint,
        }
      }
      ResponseDeliveryCheckpoint(payload) => delivery_checkpoint = Some(payload)
      ResponseEnd(status~, message~) =>
        return WorkerRpcOutcome::{
          status,
          message,
          responses,
          delivery_checkpoint,
        }
      _ => ()
    }
  }
  raise Failure::Failure("worker Write stream ended without a response")
}

///|
async fn execute_replicated_write_message(
  server : RouterServer,
  st : ProxyStream,
  conns : Array[UnixConn],
  write_state : WriteStreamState,
  payload : Bytes,
) -> WorkerRpcOutcome {
  server.baseline_lock.acquire()
  defer server.baseline_lock.release()
  if server.main_frozen {
    raise failed_precondition("main is frozen and accepts no writes")
  }
  let normalized = normalize_write_stream_request(
    write_state,
    st.worker_id,
    st.branch,
    payload,
  )
  server.main_seed_journal.push(OperationLogEntry::{
    path: st.path,
    payload: normalized,
    status: 0,
    message: "",
    responses: [],
  })
  for conn in conns {
    write_frame(conn, Message(normalized))
  }
  let outcomes : Array[WorkerRpcOutcome] = []
  for conn in conns {
    outcomes.push(read_write_stream_outcome(conn))
  }
  let primary = outcomes[0]
  for i in 1..<outcomes.length() {
    if !worker_outcomes_equal(primary, outcomes[i]) {
      raise Failure::Failure("replicated worker Write stream outcome diverged")
    }
  }
  match primary.delivery_checkpoint {
    Some(checkpoint) => server.delivery_checkpoints["main"] = checkpoint
    None => ()
  }
  primary
}

///|
async fn close_replicated_write_stream(
  conns : Array[UnixConn],
) -> WorkerRpcOutcome {
  for conn in conns {
    write_frame(conn, HalfClose)
  }
  let outcomes : Array[WorkerRpcOutcome] = []
  for conn in conns {
    outcomes.push(read_write_stream_outcome(conn))
  }
  let primary = outcomes[0]
  for i in 1..<outcomes.length() {
    if !worker_outcomes_equal(primary, outcomes[i]) {
      raise Failure::Failure("replicated worker Write stream close diverged")
    }
  }
  primary
}

///|
async fn cancel_replicated_write_stream(conns : Array[UnixConn]) -> Unit {
  for conn in conns {
    write_frame(conn, Cancel) catch {
      _ => ()
    }
  }
}

///|
/// Proxy a main-branch Write stream in lockstep across every worker. Each
/// client message is normalized once by the router, journaled before dispatch,
/// and then executed on all replicas so generated stream IDs and virtual-clock
/// advancements remain byte-identical. Listen is intentionally excluded from
/// main replication because target lifecycle messages do not consume the
/// simulation clock or mutate documents.
async fn proxy_replicated_main_write_stream(
  server : RouterServer,
  st : ProxyStream,
) -> Unit {
  let conns = open_replicated_write_stream(server, st) catch {
    _ => {
      st.finished = true
      send_end(
        st.live,
        st.stream_id,
        status_unavailable(),
        "replicated worker is unavailable",
      )
      return
    }
  }
  defer close_worker_connections(conns)
  let write_state = WriteStreamState::new()
  for ;; {
    let event = st.inbound.get() catch {
      _ => {
        cancel_replicated_write_stream(conns)
        return
      }
    }
    match event {
      InboundMessage(payload) => {
        let mut recovered_after_error = false
        let outcome = execute_replicated_write_message(
          server, st, conns, write_state, payload,
        ) catch {
          error => {
            match error {
              @wire.StatusError(status, message) => {
                st.finished = true
                send_end(st.live, st.stream_id, status.code(), message)
                return
              }
              _ => ()
            }
            recovered_after_error = true
            try {
              ensure_main_replicas(server)
              latest_main_journal_outcome(server)
            } catch {
              recovery_error => {
                st.finished = true
                send_end(
                  st.live,
                  st.stream_id,
                  status_unavailable(),
                  "Write stream replication failed and recovery was incomplete: \{recovery_error}",
                )
                return
              }
            }
          }
        }
        if outcome.status == fault_disconnect_status {
          st.finished = true
          st.live.conn.close()
          return
        }
        if outcome.responses.length() > 0 {
          send_frames(
            st.live,
            st.live.engine.push(st.stream_id, outcome.responses),
          ) catch {
            _ => return
          }
        }
        if recovered_after_error {
          st.finished = true
          send_end(
            st.live,
            st.stream_id,
            status_unavailable(),
            "Write stream replication was interrupted after replica recovery",
          )
          return
        }
        if outcome.status != 0 {
          st.finished = true
          send_end(st.live, st.stream_id, outcome.status, outcome.message)
          return
        }
      }
      InboundHalfClose => {
        let outcome = close_replicated_write_stream(conns) catch {
          _ => {
            st.finished = true
            send_end(
              st.live,
              st.stream_id,
              status_unavailable(),
              "replicated worker Write stream close failed",
            )
            return
          }
        }
        st.finished = true
        send_end(st.live, st.stream_id, outcome.status, outcome.message)
        return
      }
      InboundCancel => {
        cancel_replicated_write_stream(conns)
        return
      }
    }
  }
}

///|
async fn try_worker_control_rpc(
  server : RouterServer,
  worker_id : Int32,
  path : String,
  branch : String,
  payload : Bytes,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
) -> (Int32, Bytes, String)? {
  Some(
    worker_control_rpc(
      server,
      worker_id,
      path,
      branch,
      payload,
      delivery_active~,
      recovery_replay~,
    ),
  ) catch {
    _ => None
  }
}

///|
fn encode_main_seed_journal(server : RouterServer) -> Bytes {
  encode_operation_log(OperationLog::{
    branch: "main",
    seed: simulation_seed_for_branch("main"),
    initial_clock_millis: simulation_initial_clock_millis(),
    baseline_kind: OperationLogBaselineKind::Main,
    baseline_fingerprint: "router-seed-journal",
    baseline_snapshot: b"",
    entries: server.main_seed_journal.copy(),
  })
}

///|
async fn replay_main_journal_on_worker(
  server : RouterServer,
  worker_id : Int32,
  payload : Bytes,
) -> Unit {
  let mut last_error = "worker is unavailable"
  for _ in 0..<150 {
    match
      try_worker_control_rpc(
        server,
        worker_id,
        replay_main_baseline_path,
        "main",
        payload,
        delivery_active=match server.affinity.assignment("main") {
          Some(primary_worker) => worker_id == primary_worker
          None => true
        },
        recovery_replay=true,
      ) {
      Some((0, _, _)) => return
      Some((_, _, message)) => last_error = message
      None => ()
    }
    @async.sleep(20)
  }
  raise failed_precondition(
    "worker " +
    worker_id.to_string() +
    " could not replay the main seed journal: " +
    last_error,
  )
}

///|
priv struct MainReplicationState {
  state : Bytes
  journal_entries : Int64
}

///|
fn decode_main_replication_state(payload : Bytes) -> MainReplicationState raise {
  require_argument(
    payload.length() >= 8,
    "main replication state payload is truncated",
  )
  let mut journal_entries = 0L
  for i in 0..<8 {
    journal_entries = journal_entries * 256L +
      payload[payload.length() - 8 + i].to_int().to_int64()
  }
  MainReplicationState::{
    state: payload[:payload.length() - 8].to_owned(),
    journal_entries,
  }
}

///|
async fn read_worker_main_replication_state(
  server : RouterServer,
  worker_id : Int32,
) -> MainReplicationState? {
  match
    try_worker_control_rpc(
      server, worker_id, get_main_replication_state_path, "main", b"",
    ) {
    Some((0, payload, _)) =>
      Some(decode_main_replication_state(payload)) catch {
        _ => None
      }
    _ => None
  }
}

///|
/// Verify that every worker has the same canonical main state and the same
/// number of journaled seed operations accepted by this router. The operation
/// count detects simultaneous worker restarts whose empty states would
/// otherwise be equal to each other.
async fn verify_main_replicas_locked(server : RouterServer) -> Unit {
  let expected_entries = server.main_seed_journal.length().to_int64()
  let mut reference : Bytes? = None
  for worker_id in 0..<server.worker_paths.length() {
    match read_worker_main_replication_state(server, worker_id) {
      Some(replication_state) => {
        if replication_state.journal_entries != expected_entries {
          raise failed_precondition(
            "worker " +
            worker_id.to_string() +
            " main seed journal length diverged",
          )
        }
        match reference {
          Some(expected) =>
            if replication_state.state != expected {
              raise failed_precondition(
                "worker " +
                worker_id.to_string() +
                " main baseline replication state diverged",
              )
            }
          None => reference = Some(replication_state.state)
        }
      }
      None =>
        raise failed_precondition(
          "worker " +
          worker_id.to_string() +
          " is unavailable for baseline verification",
        )
    }
  }
}

///|
/// Rebuild every worker's main branch from its captured post-import baseline
/// plus the router-owned journal, then verify canonical replication state.
/// Replaying all replicas avoids deciding which replica is authoritative after
/// a partial failure: the accepted journal is authoritative.
async fn recover_main_replicas_locked(server : RouterServer) -> Unit {
  let journal = encode_main_seed_journal(server)
  for worker_id in 0..<server.worker_paths.length() {
    replay_main_journal_on_worker(server, worker_id, journal)
  }
  match server.affinity.assignment("main") {
    Some(primary_worker) =>
      restore_delivery_checkpoint_on_worker(server, primary_worker, "main")
    None => ()
  }
  verify_main_replicas_locked(server)
}

///|
async fn ensure_main_replicas_locked(server : RouterServer) -> Unit {
  let consistent = try {
    verify_main_replicas_locked(server)
    true
  } catch {
    _ => false
  }
  if !consistent {
    recover_main_replicas_locked(server)
  }
}

///|
async fn ensure_main_replicas(server : RouterServer) -> Unit {
  server.baseline_lock.acquire()
  defer server.baseline_lock.release()
  ensure_main_replicas_locked(server)
}

///|
async fn wait_main_replication_quiet(server : RouterServer) -> Unit {
  for ;; {
    if server.main_replication_pending == 0 {
      return
    }
    @async.sleep(1)
  }
}

///|
async fn collect_replicated_main_payload(st : ProxyStream) -> Bytes {
  let payloads : Array[Bytes] = []
  for ;; {
    match st.inbound.get() {
      InboundMessage(payload) => payloads.push(payload)
      InboundHalfClose => break
      InboundCancel =>
        raise Failure::Failure("replicated main RPC was cancelled")
    }
  }
  if payloads.length() != 1 {
    raise invalid_argument("expected exactly one protobuf request message")
  }
  payloads[0]
}

///|
async fn send_proxy_outcome(
  st : ProxyStream,
  outcome : WorkerRpcOutcome,
) -> Unit {
  if outcome.status == fault_disconnect_status {
    st.finished = true
    st.live.conn.close()
    return
  }
  if outcome.responses.length() > 0 {
    send_frames(st.live, st.live.engine.push(st.stream_id, outcome.responses)) catch {
      _ => return
    }
  }
  st.finished = true
  send_end(st.live, st.stream_id, outcome.status, outcome.message)
}

///|
async fn latest_main_journal_outcome(server : RouterServer) -> WorkerRpcOutcome {
  for worker_id in 0..<server.worker_paths.length() {
    match
      try_worker_control_rpc(
        server, worker_id, get_operation_log_path, "main", b"",
      ) {
      Some((0, payload, _)) => {
        let log = decode_operation_log(payload)
        if log.entries.length() > 0 {
          let entry = log.entries[log.entries.length() - 1]
          return WorkerRpcOutcome::{
            status: entry.status,
            message: entry.message,
            responses: entry.responses,
            delivery_checkpoint: None,
          }
        }
      }
      _ => ()
    }
  }
  raise Failure::Failure("no recovered main operation outcome is available")
}

///|
async fn proxy_replicated_main_stream(
  server : RouterServer,
  st : ProxyStream,
) -> Unit {
  let payload = collect_replicated_main_payload(st) catch {
    error => {
      st.finished = true
      send_end(
        st.live,
        st.stream_id,
        status_invalid_argument(),
        "invalid replicated main RPC: \{error}",
      )
      return
    }
  }
  server.baseline_lock.acquire()
  defer server.baseline_lock.release()
  server.main_seed_journal.push(OperationLogEntry::{
    path: st.path,
    payload,
    status: 0,
    message: "",
    responses: [],
  })
  let outcome = execute_replicated_main_rpc(server, st, payload) catch {
    _ =>
      try {
        recover_main_replicas_locked(server)
        latest_main_journal_outcome(server)
      } catch {
        recovery_error => {
          st.finished = true
          send_end(
            st.live,
            st.stream_id,
            status_unavailable(),
            "main baseline replication failed and recovery was incomplete: \{recovery_error}",
          )
          return
        }
      }
  }
  send_proxy_outcome(st, outcome)
}

///|
fn finish_main_replication(server : RouterServer) -> Unit {
  server.main_replication_pending = server.main_replication_pending - 1
}

///|
async fn proxy_stream_transport(
  server : RouterServer,
  st : ProxyStream,
) -> Unit {
  defer st.live.proxies.remove(st.stream_id)
  defer st.inbound.close()
  let replicate = replicate_main_rpc(st.branch, st.path)
  if replicate {
    if st.path == write_stream_path {
      proxy_replicated_main_write_stream(server, st)
    } else {
      defer finish_main_replication(server)
      proxy_replicated_main_stream(server, st)
    }
    return
  }
  if st.requires_baseline_sync {
    wait_main_replication_quiet(server)
    ensure_main_replicas(server) catch {
      error => {
        st.finished = true
        send_end(
          st.live,
          st.stream_id,
          status_unavailable(),
          "main baseline replicas are unavailable: \{error}",
        )
        return
      }
    }
    server.baseline_synced_branches[st.branch] = true
  }
  let worker_ids = replication_worker_ids(server, st.worker_id, false)
  let conns : Array[UnixConn] = []
  let mut connected = true
  for worker_id in worker_ids {
    match try_connect_worker(server.worker_paths[worker_id.to_int()]) {
      Some(conn) => conns.push(conn)
      None => {
        connected = false
        break
      }
    }
  }
  if !connected {
    close_worker_connections(conns)
    st.finished = true
    send_end(
      st.live,
      st.stream_id,
      status_unavailable(),
      "worker is unavailable",
    )
    return
  }
  defer close_worker_connections(conns)
  let failed = try {
    for conn in conns {
      write_frame(
        conn,
        Open(
          path=st.path,
          branch=st.branch,
          deadline_millis=st.deadline_millis,
          metadata=metadata_with_router_runtime(
            st.metadata,
            server.production_strict,
            server.pitr_enabled,
          ),
        ),
      )
    }
    @async.with_task_group(group => {
      let primary_reader = group.spawn(() => {
        forward_responses(server, st, conns[0], true)
      })
      let readers = [primary_reader]
      for i in 1..<conns.length() {
        let conn = conns[i.to_int()]
        readers.push(
          group.spawn(() => forward_responses(server, st, conn, false)),
        )
      }
      let forward = group.spawn(() => forward_inbound(st, conns))
      for reader in readers {
        reader.wait()
      }
      forward.cancel()
    })
    false
  } catch {
    _ => true
  }
  if failed && !st.finished {
    st.finished = true
    send_end(st.live, st.stream_id, status_unavailable(), "worker IPC failed")
  }
}

///|
/// Serialize branch data-plane operations at the router before worker dispatch.
/// This makes the shadow journal order identical to worker execution order and
/// gives lifecycle control operations a stable atomicity boundary. Listen is
/// only recovered before connect; it is not journaled and does not hold the
/// branch lock for the lifetime of the stream.
async fn proxy_stream(server : RouterServer, st : ProxyStream) -> Unit {
  if st.branch == "main" || st.path == debug_echo_path {
    proxy_stream_transport(server, st)
    return
  }
  let lock = router_branch_lock(server, st.branch)
  lock.acquire()
  let recovery_error = try {
    ensure_branch_ready_locked(server, st.branch)
    None
  } catch {
    error => Some(error)
  }
  match recovery_error {
    Some(error) => {
      lock.release()
      st.finished = true
      match error {
        @wire.StatusError(status, message) =>
          send_end(st.live, st.stream_id, status.code(), message)
        _ =>
          send_end(
            st.live,
            st.stream_id,
            status_unavailable(),
            "branch state recovery after worker restart failed: \{error}",
          )
      }
      return
    }
    None => ()
  }
  if st.path == listen_stream_path {
    lock.release()
    proxy_stream_transport(server, st)
    return
  }
  defer lock.release()
  proxy_stream_transport(server, st)
}

///|
async fn put_inbound(st : ProxyStream, event : InboundEvent) -> Unit {
  st.inbound.put(event) catch {
    _ => ()
  }
}

///|
async fn cancel_proxy(live : Live, stream_id : Int32) -> Unit {
  match live.proxies.get(stream_id) {
    Some(st) =>
      if !st.cancel_sent && !st.finished {
        st.cancel_sent = true
        put_inbound(st, InboundCancel)
      }
    None => ()
  }
}

///|
let production_profile_metadata_key : String = "x-emulator-production-profile"

///|
fn metadata_bytes_text(value : Bytes) -> String {
  @utf8.decode_lossy(value[:])
}

///|
fn metadata_with_production_profile(
  metadata : Array[(Bytes, Bytes)],
  strict : Bool,
) -> Array[(Bytes, Bytes)] {
  let result : Array[(Bytes, Bytes)] = []
  for pair in metadata {
    if metadata_bytes_text(pair.0) != production_profile_metadata_key {
      result.push(pair)
    }
  }
  result.push(
    (
      @utf8.encode(production_profile_metadata_key),
      @utf8.encode(production_profile_name(strict)),
    ),
  )
  result
}

///|
fn production_strict_from_metadata(metadata : Array[(Bytes, Bytes)]) -> Bool {
  for pair in metadata {
    if metadata_bytes_text(pair.0) == production_profile_metadata_key {
      return metadata_bytes_text(pair.1) == "strict"
    }
  }
  false
}

///|
let pitr_config_metadata_key : String = "x-emulator-pitr-enabled"

///|
fn metadata_with_pitr_config(
  metadata : Array[(Bytes, Bytes)],
  enabled : Bool,
) -> Array[(Bytes, Bytes)] {
  let result : Array[(Bytes, Bytes)] = []
  for pair in metadata {
    if metadata_bytes_text(pair.0) != pitr_config_metadata_key {
      result.push(pair)
    }
  }
  result.push(
    (
      @utf8.encode(pitr_config_metadata_key),
      @utf8.encode(if enabled { "true" } else { "false" }),
    ),
  )
  result
}

///|
fn pitr_enabled_from_metadata(metadata : Array[(Bytes, Bytes)]) -> Bool {
  for pair in metadata {
    if metadata_bytes_text(pair.0) == pitr_config_metadata_key {
      return metadata_bytes_text(pair.1) == "true"
    }
  }
  false
}

///|
let delivery_primary_metadata_key : String = "x-emulator-delivery-primary"

///|
fn metadata_with_delivery_primary(
  metadata : Array[(Bytes, Bytes)],
  active : Bool,
) -> Array[(Bytes, Bytes)] {
  let result : Array[(Bytes, Bytes)] = []
  for pair in metadata {
    if metadata_bytes_text(pair.0) != delivery_primary_metadata_key {
      result.push(pair)
    }
  }
  result.push(
    (
      @utf8.encode(delivery_primary_metadata_key),
      @utf8.encode(if active { "true" } else { "false" }),
    ),
  )
  result
}

///|
fn delivery_primary_from_metadata(metadata : Array[(Bytes, Bytes)]) -> Bool {
  for pair in metadata {
    if metadata_bytes_text(pair.0) == delivery_primary_metadata_key {
      return metadata_bytes_text(pair.1) != "false"
    }
  }
  true
}

///|
let recovery_replay_metadata_key : String = "x-emulator-recovery-replay"

///|
fn metadata_with_recovery_replay(
  metadata : Array[(Bytes, Bytes)],
  enabled : Bool,
) -> Array[(Bytes, Bytes)] {
  let result : Array[(Bytes, Bytes)] = []
  for pair in metadata {
    if metadata_bytes_text(pair.0) != recovery_replay_metadata_key {
      result.push(pair)
    }
  }
  result.push(
    (
      @utf8.encode(recovery_replay_metadata_key),
      @utf8.encode(if enabled { "true" } else { "false" }),
    ),
  )
  result
}

///|
fn recovery_replay_from_metadata(metadata : Array[(Bytes, Bytes)]) -> Bool {
  for pair in metadata {
    if metadata_bytes_text(pair.0) == recovery_replay_metadata_key {
      return metadata_bytes_text(pair.1) == "true"
    }
  }
  false
}

///|
fn metadata_with_router_runtime(
  metadata : Array[(Bytes, Bytes)],
  production_strict : Bool,
  pitr_enabled : Bool,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
) -> Array[(Bytes, Bytes)] {
  metadata_with_recovery_replay(
    metadata_with_delivery_primary(
      metadata_with_pitr_config(
        metadata_with_production_profile(metadata, production_strict),
        pitr_enabled,
      ),
      delivery_active,
    ),
    recovery_replay,
  )
}

///|
fn branch_from_metadata(ctx : @moonrpc.RpcContext) -> String {
  match ctx.metadata_get(b"x-emulator-branch") {
    Some(value) => {
      let branch = @utf8.decode_lossy(value[:])
      if branch == "" {
        "main"
      } else {
        branch
      }
    }
    None => "main"
  }
}

///|
fn register_proxy_paths(engine : @moonrpc.H2Server) -> Unit {
  for path in firestore_rpc_paths {
    engine.register(path, _req => b"")
  }
}

///|
fn main_write_path(path : String) -> Bool {
  path == create_document_path ||
  path == update_document_path ||
  path == delete_document_path ||
  path == commit_path ||
  path == "/google.firestore.v1.Firestore/BatchWrite" ||
  path == "/google.firestore.v1.Firestore/Write" ||
  path == create_index_path ||
  path == delete_index_path ||
  path == set_ttl_policy_path ||
  path == delete_ttl_policy_path
}

///|
async fn worker_control_rpc(
  server : RouterServer,
  worker_id : Int32,
  path : String,
  branch : String,
  payload : Bytes,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
) -> (Int32, Bytes, String) {
  let conn = UnixConn::connect(server.worker_paths[worker_id.to_int()])
  defer conn.close()
  write_frame(
    conn,
    Open(
      path~,
      branch~,
      deadline_millis=None,
      metadata=metadata_with_router_runtime(
        [],
        server.production_strict,
        server.pitr_enabled,
        delivery_active~,
        recovery_replay~,
      ),
    ),
  )
  write_frame(conn, Message(payload))
  write_frame(conn, HalfClose)
  let responses : Array[Bytes] = []
  for ;; {
    match read_frame(conn) {
      ResponseMessage(message) => responses.push(message)
      ResponseEnd(status~, message~) =>
        return (
          status,
          if responses.length() > 0 {
            responses[0]
          } else {
            b""
          },
          message,
        )
      _ => ()
    }
  }
  raise Failure::Failure("worker control RPC ended without a response")
}

///|
fn control_parent_branch(request : BranchInfo) -> String {
  if request.parent_branch == "" {
    "main"
  } else {
    request.parent_branch
  }
}

///|
fn validate_control_branch(branch : String) -> Unit raise {
  require_argument(branch.length() > 0, "branch_id must not be empty")
  require_argument(branch != "main", "main is reserved")
  require_argument(!branch.contains_char('/'), "branch_id must not contain '/'")
  require_argument(branch.length() <= 1500, "branch_id is too long")
}

///|
fn require_registered_branch(
  server : RouterServer,
  branch : String,
) -> BranchInfo raise {
  match server.branches.get(branch) {
    Some(info) => info
    None => raise not_found("branch not found: " + branch)
  }
}

///|
async fn send_create_to_worker(
  server : RouterServer,
  worker_id : Int32,
  info : BranchInfo,
) -> Unit {
  let payload = encode_control_message(info)
  // Install creation through the idempotent reset-as-upsert control shape.
  // If a response is lost after the worker applied an earlier attempt, retrying
  // must produce the same fresh branch rather than fail as a duplicate.
  let (status, _response, message) = worker_control_rpc_with_retry(
    server,
    worker_id,
    reset_branch_path,
    info.branch_id,
    payload,
  )
  if status != 0 {
    raise failed_precondition("worker rejected CreateBranch: " + message)
  }
}

///|
async fn router_create_branch(server : RouterServer, payload : Bytes) -> Bytes {
  let request : BranchInfo = decode_control_message(payload)
  validate_control_branch(request.branch_id)
  server.lifecycle_lock.acquire()
  defer server.lifecycle_lock.release()
  if server.branches.get(request.branch_id) is Some(_) {
    raise already_exists("branch already exists: " + request.branch_id)
  }
  let parent = control_parent_branch(request)
  let parent_lock = if parent == "main" {
    None
  } else {
    Some(router_branch_lock(server, parent))
  }
  match parent_lock {
    Some(lock) => lock.acquire()
    None => ()
  }
  defer (match parent_lock {
    Some(lock) => lock.release()
    None => ()
  })
  if parent != "main" {
    ignore(require_registered_branch(server, parent))
    ensure_branch_ready_locked(server, parent)
  }
  require_argument(request.seed >= 0L, "seed must not be negative")
  require_argument(
    request.seed < 2147483648L,
    "seed must fit the 31-bit generator",
  )
  ignore(parse_branch_fault_rules(request.branch_id, request.fault_rules))
  let effective_seed = if request.seed == 0L {
    simulation_seed_for_branch(request.branch_id)
  } else {
    request.seed
  }
  let now = @async.now()
  let info = BranchInfo::{
    branch_id: request.branch_id,
    parent_branch: parent,
    seed: effective_seed,
    fault_rules: copy_branch_fault_rules(request.fault_rules),
    idle_ttl_seconds: request.idle_ttl_seconds,
    created_at_unix_ms: now,
    last_accessed_at_unix_ms: now,
    explicit: true,
  }
  require_argument(
    info.idle_ttl_seconds >= 0,
    "idle_ttl_seconds must not be negative",
  )
  server.main_frozen = true
  wait_main_replication_quiet(server)
  ensure_main_replicas(server)
  let worker_id = match server.affinity.assignment(parent) {
    Some(parent_worker) =>
      server.affinity.assign_worker(info.branch_id, parent_worker)
    None => server.affinity.assign(info.branch_id)
  }
  server.branches[info.branch_id] = clone_branch_info(info)
  errdefer {
    server.branches.remove(info.branch_id)
    server.affinity.release(info.branch_id)
    server.branch_worker_restarts.remove(info.branch_id)
    server.branch_shadow_logs.remove(info.branch_id)
    server.delivery_checkpoints.remove(info.branch_id)
  }
  send_create_to_worker(server, worker_id, info)
  capture_branch_shadow_log(server, worker_id, info.branch_id)
  server.record_branch_worker_state(info.branch_id, worker_id)
  server.baseline_synced_branches[info.branch_id] = true
  server.main_frozen = true
  encode_control_message(info)
}

///|
async fn router_delete_branch(server : RouterServer, payload : Bytes) -> Bytes {
  let request : BranchKey = decode_control_message(payload)
  validate_control_branch(request.branch_id)
  server.lifecycle_lock.acquire()
  defer server.lifecycle_lock.release()
  let lock = router_branch_lock(server, request.branch_id)
  lock.acquire()
  defer lock.release()
  let info = require_registered_branch(server, request.branch_id)
  // A worker control outcome can be lost after the worker applied it. If the
  // retry loop still fails, force the next data operation through recovery so
  // the router-owned pre-delete journal remains authoritative.
  errdefer server.branch_worker_restarts.remove(info.branch_id)
  let worker_id = match server.affinity.assignment(info.branch_id) {
    Some(worker) => worker
    None => raise failed_precondition("branch has no worker assignment")
  }
  if server.branch_worker_state_valid(info.branch_id) {
    let key = BranchKey::{ branch_id: info.branch_id, }
    let (status, _response, message) = worker_control_rpc_with_retry(
      server,
      worker_id,
      delete_branch_path,
      info.branch_id,
      encode_control_message(key),
    )
    if status != 0 && status != status_not_found() {
      raise failed_precondition("worker rejected DeleteBranch: " + message)
    }
  }
  server.branches.remove(info.branch_id)
  server.affinity.release(info.branch_id)
  server.branch_worker_restarts.remove(info.branch_id)
  server.baseline_synced_branches.remove(info.branch_id)
  server.branch_shadow_logs.remove(info.branch_id)
  server.delivery_checkpoints.remove(info.branch_id)
  b""
}

///|
async fn router_reset_branch(server : RouterServer, payload : Bytes) -> Bytes {
  let request : BranchKey = decode_control_message(payload)
  validate_control_branch(request.branch_id)
  server.lifecycle_lock.acquire()
  defer server.lifecycle_lock.release()
  let info = require_registered_branch(server, request.branch_id)
  let parent_lock = if info.parent_branch == "main" {
    None
  } else {
    Some(router_branch_lock(server, info.parent_branch))
  }
  match parent_lock {
    Some(lock) => lock.acquire()
    None => ()
  }
  defer (match parent_lock {
    Some(lock) => lock.release()
    None => ()
  })
  let lock = router_branch_lock(server, request.branch_id)
  lock.acquire()
  defer lock.release()
  // If the reset or post-reset journal capture outcome is lost, force the next
  // data operation through recovery. The pre-reset shadow journal is then the
  // authoritative rollback state.
  errdefer server.branch_worker_restarts.remove(info.branch_id)
  if info.parent_branch != "main" {
    ignore(require_registered_branch(server, info.parent_branch))
    ensure_branch_ready_locked(server, info.parent_branch)
  }
  wait_main_replication_quiet(server)
  ensure_main_replicas(server)
  let worker_id = match server.affinity.assignment(info.branch_id) {
    Some(worker) => worker
    None => raise failed_precondition("branch has no worker assignment")
  }
  let internal = BranchInfo::{
    branch_id: info.branch_id,
    parent_branch: info.parent_branch,
    seed: info.seed,
    fault_rules: copy_branch_fault_rules(info.fault_rules),
    idle_ttl_seconds: info.idle_ttl_seconds,
    created_at_unix_ms: info.created_at_unix_ms,
    last_accessed_at_unix_ms: info.last_accessed_at_unix_ms,
    explicit: info.explicit,
  }
  let (status, _response, message) = worker_control_rpc_with_retry(
    server,
    worker_id,
    reset_branch_path,
    info.branch_id,
    encode_control_message(internal),
  )
  if status != 0 {
    raise failed_precondition("worker rejected ResetBranch: " + message)
  }
  capture_branch_shadow_log(server, worker_id, info.branch_id)
  server.delivery_checkpoints.remove(info.branch_id)
  server.record_branch_worker_state(info.branch_id, worker_id)
  let now = @async.now()
  info.created_at_unix_ms = now
  info.last_accessed_at_unix_ms = now
  encode_control_message(info)
}

///|
fn router_list_branches(server : RouterServer) -> Bytes raise {
  let response : BranchList = Default::default()
  for _branch, info in server.branches {
    response.branches.push(clone_branch_info(info))
  }
  encode_control_message(response)
}

///|
async fn broadcast_production_profile(
  server : RouterServer,
  strict : Bool,
) -> Unit {
  let request = ProductionProfile::{ profile: production_profile_name(strict), }
  let payload = encode_control_message(request)
  for worker_id in 0..<server.worker_paths.length() {
    let (status, _response, message) = worker_control_rpc(
      server, worker_id, set_production_profile_path, "main", payload,
    )
    if status != 0 {
      raise failed_precondition(
        "worker " +
        worker_id.to_string() +
        " rejected SetProductionProfile: " +
        message,
      )
    }
  }
}

///|
fn pitr_config_journal_entry(enabled : Bool) -> OperationLogEntry {
  let payload = if enabled { b"\x08\x01" } else { b"" }
  OperationLogEntry::{
    path: set_pitr_config_path,
    payload,
    status: 0,
    message: "",
    responses: [payload],
  }
}

///|
/// Broadcast a PITR transition as a data-plane barrier. Branch locks order it
/// with non-main branch RPCs, and the baseline lock orders it with replicated
/// main seed RPCs. The same transition is then visible at the matching journal
/// position in worker logs, branch shadow logs, and the main seed journal.
async fn broadcast_pitr_config(server : RouterServer, enabled : Bool) -> Unit {
  server.lifecycle_lock.acquire()
  defer server.lifecycle_lock.release()
  let branch_locks : Array[@async.Mutex] = []
  for branch, _info in server.branches {
    branch_locks.push(router_branch_lock(server, branch))
  }
  for lock in branch_locks {
    lock.acquire()
  }
  defer (for lock in branch_locks {
    lock.release()
  })
  server.baseline_lock.acquire()
  defer server.baseline_lock.release()
  let request = PitrConfig::{ enabled, }
  let payload = encode_control_message(request)
  for worker_id in 0..<server.worker_paths.length() {
    let (status, _response, message) = worker_control_rpc(
      server, worker_id, set_pitr_config_path, "main", payload,
    )
    if status != 0 {
      raise failed_precondition(
        "worker " +
        worker_id.to_string() +
        " rejected SetPitrConfig: " +
        message,
      )
    }
  }
  if server.pitr_enabled != enabled {
    let entry = pitr_config_journal_entry(enabled)
    server.main_seed_journal.push(entry)
    for _branch, log in server.branch_shadow_logs {
      log.entries.push(entry)
    }
  }
}

///|
async fn dispatch_router_control_rpc(
  server : RouterServer,
  path : String,
  payload : Bytes,
) -> Bytes {
  server.control_lock.acquire()
  defer server.control_lock.release()
  if path == create_branch_path {
    router_create_branch(server, payload)
  } else if path == delete_branch_path {
    router_delete_branch(server, payload)
  } else if path == reset_branch_path {
    router_reset_branch(server, payload)
  } else if path == list_branches_path {
    router_list_branches(server)
  } else if path == set_strict_mode_path {
    let request : StrictMode = decode_control_message(payload)
    server.strict_mode = request.enabled
    encode_control_message(request)
  } else if path == get_strict_mode_path {
    let response = StrictMode::{ enabled: server.strict_mode, }
    encode_control_message(response)
  } else if path == set_production_profile_path {
    let request : ProductionProfile = decode_control_message(payload)
    let strict = parse_production_profile(request.profile)
    broadcast_production_profile(server, strict)
    server.production_strict = strict
    let response = ProductionProfile::{
      profile: production_profile_name(server.production_strict),
    }
    encode_control_message(response)
  } else if path == get_production_profile_path {
    let response = ProductionProfile::{
      profile: production_profile_name(server.production_strict),
    }
    encode_control_message(response)
  } else if path == set_pitr_config_path {
    let request : PitrConfig = decode_control_message(payload)
    broadcast_pitr_config(server, request.enabled)
    server.pitr_enabled = request.enabled
    let response = PitrConfig::{ enabled: server.pitr_enabled, }
    encode_control_message(response)
  } else if path == get_pitr_config_path {
    let response = PitrConfig::{ enabled: server.pitr_enabled, }
    encode_control_message(response)
  } else {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "unknown branch control RPC: " + path,
    )
  }
}

///|
async fn handle_control_stream(
  server : RouterServer,
  live : Live,
  stream_id : Int32,
) -> Unit {
  let stream = match live.engine.streams.get(stream_id) {
    Some(stream) => stream
    None => return
  }
  if stream.req_msgs.length() != 1 {
    send_end(
      live,
      stream_id,
      status_invalid_argument(),
      "expected exactly one protobuf request message",
    )
    return
  }
  let response = dispatch_router_control_rpc(
    server,
    stream.path,
    stream.req_msgs[0],
  ) catch {
    @wire.StatusError(status, message) => {
      send_end(live, stream_id, status.code(), message)
      return
    }
    error => {
      send_end(
        live,
        stream_id,
        status_internal(),
        "internal branch control error: \{error}",
      )
      return
    }
  }
  send_frames(live, live.engine.push(stream_id, [response])) catch {
    _ => return
  }
  send_end(live, stream_id, 0, "")
}

///|
async fn expire_idle_branches(server : RouterServer) -> Unit {
  for ;; {
    @async.sleep(100)
    let now = @async.now()
    let expired : Array[String] = []
    for branch, info in server.branches {
      if info.idle_ttl_seconds > 0 &&
        now - info.last_accessed_at_unix_ms >= info.idle_ttl_seconds * 1000 {
        expired.push(branch)
      }
    }
    server.lifecycle_lock.acquire()
    for branch in expired {
      let lock = router_branch_lock(server, branch)
      lock.acquire()
      let still_expired = match server.branches.get(branch) {
        Some(info) =>
          info.idle_ttl_seconds > 0 &&
          now - info.last_accessed_at_unix_ms >= info.idle_ttl_seconds * 1000
        None => false
      }
      if !still_expired {
        lock.release()
        continue
      }
      let worker_id = server.affinity.assignment(branch)
      server.branches.remove(branch)
      server.affinity.release(branch)
      server.branch_worker_restarts.remove(branch)
      server.baseline_synced_branches.remove(branch)
      server.branch_shadow_logs.remove(branch)
      server.delivery_checkpoints.remove(branch)
      match worker_id {
        Some(worker) => {
          let key = BranchKey::{ branch_id: branch, }
          ignore(
            worker_control_rpc(
              server,
              worker,
              delete_branch_path,
              branch,
              encode_control_message(key),
            ) catch {
              _ => (0, b"", "")
            },
          )
        }
        None => ()
      }
      lock.release()
    }
    server.lifecycle_lock.release()
  }
}

///|
async fn scan_proxy_streams(
  server : RouterServer,
  live : Live,
  group : @async.TaskGroup[Unit],
) -> Unit {
  let stream_ids : Array[Int32] = []
  for stream_id, _stream in live.engine.streams {
    stream_ids.push(stream_id)
  }
  for stream_id in stream_ids {
    match live.engine.streams.get(stream_id) {
      Some(stream) => {
        if router_control_path(stream.path) {
          if stream.headers_complete &&
            stream.end_stream_recv &&
            !stream.response_ended &&
            live.control_streams.get(stream_id) is None {
            live.control_streams[stream_id] = true
            group.spawn_bg(allow_failure=true, () => {
              handle_control_stream(server, live, stream_id)
            })
          }
          continue
        }
        let branch = branch_from_metadata(stream.ctx)
        let replicated_main = replicate_main_rpc(branch, stream.path)
        let replicated_write_stream = replicated_main &&
          stream.path == write_stream_path
        let proxy_ready = !replicated_main ||
          replicated_write_stream ||
          stream.end_stream_recv
        if live.proxies.get(stream_id) is None &&
          stream.headers_complete &&
          proxy_ready &&
          !stream.response_ended &&
          !(stream.state is @stream.Closed) {
          let now = @async.now()
          let mut allowed = true
          let mut worker_id = 0
          if branch == "main" {
            worker_id = server.affinity.assign(branch)
          } else {
            server.lifecycle_lock.acquire()
            match server.branches.get(branch) {
              Some(info) =>
                if server.strict_mode && !info.explicit {
                  allowed = false
                } else {
                  info.last_accessed_at_unix_ms = now
                  worker_id = match server.affinity.assignment(branch) {
                    Some(worker) => worker
                    None => server.affinity.assign(branch)
                  }
                }
              None =>
                if server.strict_mode {
                  allowed = false
                } else {
                  worker_id = server.affinity.assign(branch)
                  server.record_branch_worker_state(branch, worker_id)
                  server.branches[branch] = BranchInfo::{
                    branch_id: branch,
                    parent_branch: "main",
                    seed: 0L,
                    fault_rules: [],
                    idle_ttl_seconds: 0L,
                    created_at_unix_ms: now,
                    last_accessed_at_unix_ms: now,
                    explicit: false,
                  }
                }
            }
            server.lifecycle_lock.release()
          }
          if !allowed {
            send_end(
              live,
              stream_id,
              status_not_found(),
              "branch is not explicitly created: " + branch,
            )
          } else {
            if branch != "main" && stream.path != debug_echo_path {
              server.main_frozen = true
            }
            if branch == "main" &&
              stream.path == export_main_path &&
              !server.main_frozen {
              send_end(
                live,
                stream_id,
                status_failed_precondition(),
                "main is not frozen; ExportMain rejected",
              )
            } else if branch == "main" &&
              server.main_frozen &&
              main_write_path(stream.path) {
              send_end(
                live,
                stream_id,
                status_failed_precondition(),
                "main is frozen and accepts no writes",
              )
            } else {
              let metadata : Array[(Bytes, Bytes)] = []
              for header in stream.ctx.metadata {
                metadata.push((header.name, header.value))
              }
              let st = ProxyStream::{
                stream_id,
                live,
                path: stream.path,
                branch,
                worker_id,
                deadline_millis: stream.ctx.deadline_millis,
                metadata,
                inbound: @async.Queue(kind=Unbounded),
                requires_baseline_sync: branch != "main" &&
                stream.path != debug_echo_path &&
                server.baseline_synced_branches.get(branch) is None,
                next_req_index: 0,
                halfclose_sent: false,
                cancel_sent: false,
                finished: false,
              }
              live.proxies[stream_id] = st
              if replicated_main && !replicated_write_stream {
                server.main_replication_pending = server.main_replication_pending +
                  1
              }
              group.spawn_bg(allow_failure=true, () => proxy_stream(server, st))
            }
          }
        }
        match live.proxies.get(stream_id) {
          Some(st) => {
            let start = st.next_req_index
            let end = stream.req_msgs.length()
            if end > start {
              if st.branch != "main" {
                match server.branches.get(st.branch) {
                  Some(info) => info.last_accessed_at_unix_ms = @async.now()
                  None => ()
                }
              }
              for index in start..<end {
                put_inbound(st, InboundMessage(stream.req_msgs[index.to_int()]))
              }
              st.next_req_index = end
            }
            if stream.end_stream_recv && !st.halfclose_sent {
              st.halfclose_sent = true
              put_inbound(st, InboundHalfClose)
            }
          }
          None => ()
        }
      }
      None => ()
    }
  }
}

///|
async fn drive_connection(
  server : RouterServer,
  live : Live,
  group : @async.TaskGroup[Unit],
) -> Unit {
  let engine = live.engine
  let preface = live.conn.read_exactly(@http2.preface.length())
  if !@http2.has_preface(preface) {
    return
  }
  send_frames(live, engine.preface())
  group.spawn_bg(allow_failure=true, () => {
    for ;; {
      @async.sleep(10)
      send_frames(live, engine.tick()) catch {
        _ => return
      }
      for stream_id in engine.ended_streams() {
        cancel_proxy(live, stream_id)
      }
      if engine.closing() || engine.goaway_received() {
        return
      }
    }
  })
  for ;; {
    let frame = read_h2_frame(live.conn) catch { _ => break }
    let outbound = engine.feed(frame)
    scan_proxy_streams(server, live, group)
    send_frames(live, outbound) catch {
      _ => break
    }
    ignore(engine.take_calls())
    for stream_id in engine.ended_streams() {
      cancel_proxy(live, stream_id)
    }
    if engine.closing() || engine.goaway_received() {
      break
    }
  }
  let ids : Array[Int32] = []
  for stream_id, _proxy in live.proxies {
    ids.push(stream_id)
  }
  for stream_id in ids {
    cancel_proxy(live, stream_id)
  }
}

///|
/// Router state: worker endpoints and fixed branch affinity.
pub struct RouterServer {
  worker_paths : Array[String]
  affinity : BranchAffinity
  priv worker_supervisor : WorkerSupervisor?
  priv branch_worker_restarts : Map[String, Int32]
  priv mut listener : @tcp.Listener?
  priv mut next_conn : Int32
  priv mut main_frozen : Bool
  priv branches : Map[String, BranchInfo]
  priv control_lock : @async.Mutex
  priv mut strict_mode : Bool
  priv mut production_strict : Bool
  priv mut pitr_enabled : Bool
  priv baseline_lock : @async.Mutex
  priv main_seed_journal : Array[OperationLogEntry]
  priv mut main_replication_pending : Int32
  priv baseline_synced_branches : Map[String, Bool]
  priv branch_shadow_logs : Map[String, OperationLog]
  priv delivery_checkpoints : Map[String, Bytes]
  priv branch_locks : Map[String, @async.Mutex]
  priv lifecycle_lock : @async.Mutex
}

///|
fn router_server(
  worker_paths : Array[String],
  worker_supervisor : WorkerSupervisor?,
) -> RouterServer raise {
  if worker_paths.length() == 0 {
    raise Failure::Failure("at least one worker is required")
  }
  RouterServer::{
    worker_paths,
    affinity: BranchAffinity::new(worker_paths.length()),
    worker_supervisor,
    branch_worker_restarts: Map([]),
    listener: None,
    next_conn: 0,
    main_frozen: false,
    branches: Map([]),
    control_lock: @async.Mutex::Mutex(),
    strict_mode: false,
    production_strict: false,
    pitr_enabled: false,
    baseline_lock: @async.Mutex::Mutex(),
    main_seed_journal: [],
    main_replication_pending: 0,
    baseline_synced_branches: Map([]),
    branch_shadow_logs: Map([]),
    delivery_checkpoints: Map([]),
    branch_locks: Map([]),
    lifecycle_lock: @async.Mutex::Mutex(),
  }
}

///|
pub fn RouterServer::new(worker_paths : Array[String]) -> RouterServer raise {
  router_server(worker_paths, None)
}

///|
fn RouterServer::new_supervised(
  worker_paths : Array[String],
  worker_supervisor : WorkerSupervisor,
) -> RouterServer raise {
  router_server(worker_paths, Some(worker_supervisor))
}

///|
fn RouterServer::worker_restart_count(
  self : RouterServer,
  worker_id : Int32,
) -> Int32 {
  match self.worker_supervisor {
    Some(supervisor) => supervisor.restart_count(worker_id)
    None => 0
  }
}

///|
fn RouterServer::record_branch_worker_state(
  self : RouterServer,
  branch : String,
  worker_id : Int32,
) -> Unit {
  self.branch_worker_restarts[branch] = self.worker_restart_count(worker_id)
}

///|
fn RouterServer::branch_worker_state_valid(
  self : RouterServer,
  branch : String,
) -> Bool {
  match self.affinity.assignment(branch) {
    Some(worker_id) =>
      match self.branch_worker_restarts.get(branch) {
        Some(restart_count) =>
          restart_count == self.worker_restart_count(worker_id)
        None => false
      }
    None => false
  }
}

///|
fn router_branch_lock(server : RouterServer, branch : String) -> @async.Mutex {
  match server.branch_locks.get(branch) {
    Some(lock) => lock
    None => {
      let lock = @async.Mutex::Mutex()
      server.branch_locks[branch] = lock
      lock
    }
  }
}

///|
async fn worker_control_rpc_with_retry(
  server : RouterServer,
  worker_id : Int32,
  path : String,
  branch : String,
  payload : Bytes,
  recovery_replay~ : Bool = false,
) -> (Int32, Bytes, String) {
  for _ in 0..<150 {
    match
      try_worker_control_rpc(
        server,
        worker_id,
        path,
        branch,
        payload,
        recovery_replay~,
      ) {
      Some(result) => return result
      None => ()
    }
    @async.sleep(20)
  }
  raise failed_precondition(
    "worker " + worker_id.to_string() + " is unavailable for branch recovery",
  )
}

///|
async fn install_branch_on_worker(
  server : RouterServer,
  worker_id : Int32,
  info : BranchInfo,
) -> Unit {
  let (status, _response, message) = worker_control_rpc_with_retry(
    server,
    worker_id,
    reset_branch_path,
    info.branch_id,
    encode_control_message(info),
  )
  if status != 0 {
    raise failed_precondition(
      "worker rejected branch recovery metadata install: " + message,
    )
  }
}

///|
async fn capture_branch_shadow_log(
  server : RouterServer,
  worker_id : Int32,
  branch : String,
) -> Unit {
  let (status, payload, message) = worker_control_rpc_with_retry(
    server, worker_id, get_operation_log_path, branch, b"",
  )
  if status != 0 {
    raise failed_precondition(
      "worker rejected branch operation-log capture: " + message,
    )
  }
  server.branch_shadow_logs[branch] = decode_operation_log(payload)
}

///|
async fn restore_delivery_checkpoint_on_worker(
  server : RouterServer,
  worker_id : Int32,
  branch : String,
) -> Unit {
  match server.delivery_checkpoints.get(branch) {
    Some(checkpoint) => {
      let (status, _payload, message) = worker_control_rpc_with_retry(
        server,
        worker_id,
        restore_delivery_checkpoint_path,
        branch,
        checkpoint,
        recovery_replay=true,
      )
      if status != 0 {
        raise failed_precondition(
          "worker rejected delivery checkpoint restore: " + message,
        )
      }
    }
    None => ()
  }
}

///|
async fn replay_branch_shadow_log(
  server : RouterServer,
  worker_id : Int32,
  branch : String,
  log : OperationLog,
) -> Unit {
  let (status, _payload, message) = worker_control_rpc_with_retry(
    server,
    worker_id,
    replay_operation_log_path,
    branch,
    encode_operation_log(log),
    recovery_replay=true,
  )
  if status != 0 {
    raise failed_precondition(
      "worker rejected branch operation-log replay: " + message,
    )
  }
  restore_delivery_checkpoint_on_worker(server, worker_id, branch)
}

///|
/// Restore a branch on its fixed worker from the router-owned shadow journal.
/// The journal is authoritative only for operations whose outcome frame entered
/// the router. Explicit reset replaces that journal, so reset has priority over
/// automatic crash recovery.
async fn ensure_branch_ready_locked(
  server : RouterServer,
  branch : String,
) -> Unit {
  if branch == "main" {
    return
  }
  let info = require_registered_branch(server, branch)
  let worker_id = match server.affinity.assignment(branch) {
    Some(worker) => worker
    None => raise failed_precondition("branch has no worker assignment")
  }
  wait_main_replication_quiet(server)
  ensure_main_replicas(server)
  if server.branch_worker_state_valid(branch) &&
    server.branch_shadow_logs.get(branch) is Some(_) {
    return
  }
  for _ in 0..<20 {
    let restart_at_start = server.worker_restart_count(worker_id)
    install_branch_on_worker(server, worker_id, info)
    match server.branch_shadow_logs.get(branch) {
      Some(log) => replay_branch_shadow_log(server, worker_id, branch, log)
      None => capture_branch_shadow_log(server, worker_id, branch)
    }
    if restart_at_start == server.worker_restart_count(worker_id) {
      server.record_branch_worker_state(branch, worker_id)
      return
    }
    @async.sleep(50)
  }
  raise failed_precondition(
    "branch recovery could not complete because the worker kept restarting: " +
    branch,
  )
}

///|
pub async fn RouterServer::bind(
  self : RouterServer,
  host~ : String = "127.0.0.1",
  port~ : Int32 = 0,
) -> @socket.Addr {
  let listener = @tcp.listen(host~, port~)
  self.listener = Some(listener)
  listener.addr()
}

///|
pub async fn RouterServer::serve(self : RouterServer) -> Unit {
  let listener = match self.listener {
    Some(listener) => listener
    None => @tcp.listen(host="127.0.0.1", port=0)
  }
  self.listener = Some(listener)
  defer listener.close()
  @async.with_task_group(group => {
    group.spawn_bg(allow_failure=true, () => expire_idle_branches(self))
    for ;; {
      let (conn, _addr) = listener.accept() catch { _ => continue }
      let engine = @moonrpc.H2Server::new()
      engine.set_clock(() => @async.now())
      engine.concurrent()
      register_proxy_paths(engine)
      let id = self.next_conn
      self.next_conn = id + 1
      let live = Live::{
        conn,
        engine,
        writes: @async.Mutex::Mutex(),
        proxies: Map([]),
        control_streams: Map([]),
      }
      group.spawn_bg(allow_failure=true, () => {
        defer conn.close()
        drive_connection(self, live, group) catch {
          _ => ()
        }
      })
    }
  })
}

///|
pub struct WorkerSupervisor {
  restarts : Array[Int32]
}

///|
pub fn WorkerSupervisor::new(worker_count : Int32) -> WorkerSupervisor {
  let restarts : Array[Int32] = []
  for _ in 0..<worker_count {
    restarts.push(0)
  }
  WorkerSupervisor::{ restarts, }
}

///|
pub fn WorkerSupervisor::restart_count(
  self : WorkerSupervisor,
  worker_id : Int32,
) -> Int32 {
  self.restarts[worker_id.to_int()]
}

///|
fn worker_pid_path(socket_dir : String, worker_id : Int32) -> String {
  socket_dir + "/worker-" + worker_id.to_string() + ".pid"
}

///|
async fn supervise_worker(
  group : @async.TaskGroup[Unit],
  supervisor : WorkerSupervisor,
  self_exe : String,
  socket_dir : String,
  worker_id : Int32,
  socket_path : String,
  fault_scenario : String,
  seed_import : String,
) -> Unit {
  for ;; {
    let args = [
      "worker",
      worker_id.to_string(),
      socket_path,
      fault_scenario,
      seed_import,
    ]
    let process = @process.spawn(group, self_exe, args, no_wait=true)
    @fs.write_file(
      worker_pid_path(socket_dir, worker_id),
      process.pid.to_string(),
      create_mode=CreateOrTruncate,
    )
    let code = process.wait()
    if code == 0 {
      return
    }
    supervisor.restarts[worker_id.to_int()] = supervisor.restarts[worker_id.to_int()] +
      1
    eprintln(
      "firestore-emulator: worker \{worker_id} exited with \{code}; restarting",
    )
    @async.sleep(100)
  }
}

///|
pub async fn wait_unix_ready(path : String) -> Unit {
  for _ in 0..<200 {
    let connected = try {
      let conn = UnixConn::connect(path)
      conn.close()
      true
    } catch {
      _ => false
    }
    if connected {
      return
    }
    @async.sleep(10)
  }
  raise Failure::Failure("Unix listener did not become ready: \{path}")
}

///|
pub async fn run_router(
  listen_addr : String,
  worker_count : Int32,
  socket_dir : String,
  fault_scenario : String,
  production_profile : String,
  seed_import : String,
) -> Unit {
  let initial_production_strict = parse_production_profile(production_profile)
  if fault_scenario != "" {
    ignore(load_fault_scenario_file(fault_scenario))
  }
  if seed_import != "" {
    let validation_store = DocumentStore::new()
    ignore(load_seed_import_file(validation_store, seed_import))
  }
  let workers = if worker_count <= 0 { cpu_count() } else { worker_count }
  if workers <= 0 {
    raise Failure::Failure("worker count must be positive")
  }
  @fs.mkdir(socket_dir, recursive=true, allow_exist=true)
  let self_exe = @env.args()[0]
  @async.with_task_group(group => {
    let supervisor = WorkerSupervisor::new(workers)
    let worker_paths : Array[String] = []
    for i in 0..<workers {
      worker_paths.push(socket_dir + "/worker-" + i.to_string() + ".sock")
    }
    for i in 0..<workers {
      group.spawn_bg(allow_failure=true, () => {
        supervise_worker(
          group,
          supervisor,
          self_exe,
          socket_dir,
          i,
          worker_paths[i.to_int()],
          fault_scenario,
          seed_import,
        )
      })
    }
    for path in worker_paths {
      wait_unix_ready(path)
    }
    let server = RouterServer::new_supervised(worker_paths, supervisor)
    broadcast_production_profile(server, initial_production_strict)
    server.production_strict = initial_production_strict
    ensure_main_replicas(server)
    let (host, port) = parse_host_port(listen_addr)
    let bound = server.bind(host~, port~)
    eprintln(
      "mode=router status=serving listen=\{bound} workers=\{workers} socket-dir=\{socket_dir}",
    )
    server.serve()
  })
}

///|
fn deadline_expired(deadline_millis : Int32?, started : Int64) -> Bool {
  match deadline_millis {
    Some(value) => @async.now() - started >= value.to_int64()
    None => false
  }
}

///|
async fn write_end(conn : UnixConn, status : Int32, message : String) -> Unit {
  write_frame(conn, ResponseEnd(status~, message~))
}

///|
async fn write_operation_journal_frame(
  conn : UnixConn,
  branch : String,
  path : String,
  outcome : OperationLogEntry,
) -> Unit {
  if branch != "main" && should_record_operation(path) {
    write_frame(conn, ResponseOperation(encode_operation_log_entry(outcome)))
  }
}

///|
/// Emit the primary worker's post-RPC delivery checkpoint. The router keeps
/// only the newest checkpoint; operation journals remain the authority for
/// document state and for crash-boundary operations missing from it.
async fn write_delivery_checkpoint_frame(
  conn : UnixConn,
  store : DocumentStore,
  branch : String,
  delivery_active : Bool,
) -> Unit {
  if !delivery_active {
    return
  }
  let state = store.delivery_state(branch)
  if state.subscriptions.length() == 0 &&
    state.messages.length() == 0 &&
    state.attempts.length() == 0 &&
    state.dead_letters.length() == 0 {
    return
  }
  write_frame(
    conn,
    ResponseDeliveryCheckpoint(
      @utf8.encode(@delivery.encode_delivery_state_json(state)),
    ),
  )
}

///|
fn debug_echo_response(
  worker_id : Int32,
  branch : String,
  deadline_millis : Int32?,
  payload : Bytes,
) -> Bytes {
  let deadline = deadline_millis.unwrap_or(-1)
  let buf = @buffer.Buffer()
  buf.write_string_utf8(
    "worker=" +
    worker_id.to_string() +
    "\nbranch=" +
    branch +
    "\ndeadline=" +
    deadline.to_string() +
    "\npayload=",
  )
  buf.write_bytesview(payload[:])
  buf.to_bytes()
}

///|
async fn publish_after_firestore_rpc(
  registry : ListenRegistry,
  store : DocumentStore,
  branch : String,
  path : String,
) -> Unit {
  if path.has_prefix("/google.firestore.v1.Firestore/") {
    ignore(publish_listen_branch(registry, store, branch) catch { _ => () })
  }
}

///|
async fn write_stream_error_end(conn : UnixConn, error : Error) -> Unit {
  match error {
    @wire.StatusError(status, message) =>
      write_end(conn, status.code(), message) catch {
        _ => ()
      }
    _ =>
      write_end(
        conn,
        status_internal(),
        "internal Write stream error: \{error}",
      ) catch {
        _ => ()
      }
  }
}

///|
async fn worker_connection(
  conn : UnixConn,
  worker_id : Int32,
  store : DocumentStore,
  listen_registry : ListenRegistry,
) -> Unit {
  defer conn.close()
  let first = read_frame(conn) catch { _ => return }
  match first {
    Open(path~, branch~, deadline_millis~, metadata~) => {
      store.set_production_strict(production_strict_from_metadata(metadata))
      if !store.has_non_main_branch() {
        store.apply_pitr_runtime_config(pitr_enabled_from_metadata(metadata))
      }
      let delivery_active = delivery_primary_from_metadata(metadata)
      let recovery_replay = recovery_replay_from_metadata(metadata)
      let started = @async.now()
      let request_payloads : Array[Bytes] = []
      let listen_client = if path == listen_stream_path {
        Some(listen_registry.open_client(branch, conn))
      } else {
        None
      }
      defer (match listen_client {
        Some(client) => listen_registry.close_client(client.id())
        None => ()
      })
      let write_state = if path == write_stream_path {
        Some(WriteStreamState::new())
      } else {
        None
      }
      for ;; {
        if deadline_expired(deadline_millis, started) {
          write_end(conn, status_deadline_exceeded(), "deadline exceeded") catch {
            _ => ()
          }
          return
        }
        let frame = read_frame(conn) catch { _ => return }
        match frame {
          Message(payload) =>
            if path == debug_echo_path {
              write_frame(
                conn,
                ResponseMessage(
                  debug_echo_response(
                    worker_id, branch, deadline_millis, payload,
                  ),
                ),
              )
            } else if path == listen_stream_path {
              match listen_client {
                Some(client) =>
                  if !handle_listen_stream_message(
                      listen_registry, store, client, payload,
                    ) {
                    return
                  }
                None => ()
              }
            } else if path == write_stream_path {
              match write_state {
                Some(state) => {
                  let normalized = normalize_write_stream_request(
                    state, worker_id, branch, payload,
                  ) catch {
                    error => {
                      write_stream_error_end(conn, error)
                      return
                    }
                  }
                  let outcome = execute_simulation_rpc_async(
                    store,
                    branch,
                    path,
                    normalized,
                    delivery_active~,
                    recovery_replay~,
                  ) catch {
                    FaultCrashAfterCommit => {
                      eprintln(
                        "firestore-emulator: worker crashAfterCommit fault terminating worker \{worker_id}",
                      )
                      @env.exit(1)
                      panic()
                    }
                    error => {
                      write_end(
                        conn,
                        status_internal(),
                        "internal Write stream dispatch error: \{error}",
                      ) catch {
                        _ => ()
                      }
                      return
                    }
                  }
                  write_operation_journal_frame(conn, branch, path, outcome) catch {
                    _ => return
                  }
                  write_delivery_checkpoint_frame(
                    conn, store, branch, delivery_active,
                  ) catch {
                    _ => return
                  }
                  if outcome.status != 0 {
                    write_end(conn, outcome.status, outcome.message) catch {
                      _ => ()
                    }
                    publish_after_firestore_rpc(
                      listen_registry, store, branch, path,
                    )
                    return
                  }
                  for response in outcome.responses {
                    write_frame(conn, ResponseMessage(response))
                  }
                  publish_after_firestore_rpc(
                    listen_registry, store, branch, path,
                  )
                }
                None => ()
              }
            } else {
              request_payloads.push(payload)
            }
          HalfClose => {
            if path == debug_echo_path {
              write_end(conn, 0, "")
              return
            }
            if path == listen_stream_path || path == write_stream_path {
              write_end(conn, 0, "") catch {
                _ => ()
              }
              return
            }
            if request_payloads.length() != 1 {
              write_end(
                conn,
                status_invalid_argument(),
                "expected exactly one protobuf request message",
              )
              return
            }
            let outcome = execute_simulation_rpc_async(
              store,
              branch,
              path,
              request_payloads[0],
              delivery_active~,
              recovery_replay~,
            ) catch {
              FaultCrashAfterCommit => {
                eprintln(
                  "firestore-emulator: worker crashAfterCommit fault terminating worker \{worker_id}",
                )
                @env.exit(1)
                panic()
              }
              error => {
                write_end(
                  conn,
                  status_internal(),
                  "internal Firestore dispatch error: \{error}",
                ) catch {
                  _ => ()
                }
                return
              }
            }
            write_operation_journal_frame(conn, branch, path, outcome) catch {
              _ => return
            }
            write_delivery_checkpoint_frame(
              conn, store, branch, delivery_active,
            ) catch {
              _ => return
            }
            if outcome.status != 0 {
              write_end(conn, outcome.status, outcome.message) catch {
                _ => ()
              }
              publish_after_firestore_rpc(listen_registry, store, branch, path)
              return
            }
            for response in outcome.responses {
              write_frame(conn, ResponseMessage(response))
            }
            write_end(conn, 0, "")
            publish_after_firestore_rpc(listen_registry, store, branch, path)
            return
          }
          Cancel => return
          _ => ()
        }
      }
    }
    _ => ()
  }
}

///|
pub async fn run_worker(
  worker_id : Int32,
  socket_path : String,
  fault_scenario : String,
  seed_import : String,
) -> Unit {
  let fault_rules = if fault_scenario == "" {
    []
  } else {
    load_fault_scenario_file(fault_scenario)
  }
  let store = DocumentStore::new_with_fault_rules(fault_rules)
  let listen_registry = ListenRegistry::new()
  if seed_import != "" {
    let imported = load_seed_import_file(store, seed_import)
    println("worker \{worker_id} imported \{imported} seed documents")
  }
  store.capture_main_seed_baseline()
  let listener = UnixListener::listen(socket_path)
  defer listener.close()
  println(
    "mode=worker worker-id=\{worker_id} status=serving socket=\{socket_path}",
  )
  @async.with_task_group(group => {
    for ;; {
      let conn = listener.accept()
      group.spawn_bg(allow_failure=true, () => {
        worker_connection(conn, worker_id, store, listen_registry)
      })
    }
  })
}
