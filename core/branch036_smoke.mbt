///|
/// BRANCH-001-followup smoke checks for cross-worker baseline consistency,
/// restart recovery, and the deterministic freeze boundary.

///|
fn branch036_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("BRANCH-036 smoke: \{message}")
  }
}

///|
fn branch036_commit_document_write(
  document_id : String,
  score : Int64,
  transaction : Bytes,
) -> @firestore.CommitRequest {
  let input : @firestore.Document = Default::default()
  input.name = branch001_smoke_document_name(document_id)
  input.fields["score"] = integer_value(score)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  let request : @firestore.CommitRequest = Default::default()
  request.database = core003_smoke_database()
  request.transaction = transaction
  request.writes.push(write)
  request
}

///|
async fn branch036_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  core003_smoke_rpc(channel, branch, path, payload)
}

///|
async fn branch036_get(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> (Int32, Array[Bytes], String) {
  branch036_rpc(
    channel,
    branch,
    get_document_path,
    core003_smoke_encode(branch001_smoke_get_request(document_id)),
  )
}

///|
async fn branch036_worker_replication_state(
  socket_dir : String,
  worker_id : Int32,
) -> Bytes {
  let conn = UnixConn::connect(
    socket_dir + "/worker-" + worker_id.to_string() + ".sock",
  )
  defer conn.close()
  write_frame(
    conn,
    Open(
      path=get_main_replication_state_path,
      branch="main",
      deadline_millis=None,
      metadata=[],
    ),
  )
  write_frame(conn, Message(b""))
  write_frame(conn, HalfClose)
  let responses : Array[Bytes] = []
  for ;; {
    match read_frame(conn) {
      ResponseMessage(payload) => responses.push(payload)
      ResponseEnd(status~, message~) => {
        branch036_expect(
          status == 0,
          "worker \{worker_id} replication-state RPC failed with status \{status}: \{message}",
        )
        branch036_expect(
          responses.length() == 1,
          "worker \{worker_id} replication-state RPC returned \{responses.length()} messages",
        )
        return responses[0]
      }
      _ => ()
    }
  }
  raise Failure::Failure(
    "BRANCH-036 smoke: replication-state RPC did not finish",
  )
}

///|
async fn branch036_expect_replicas_consistent(socket_dir : String) -> Unit {
  let first = branch036_worker_replication_state(socket_dir, 0)
  let second = branch036_worker_replication_state(socket_dir, 1)
  branch036_expect(first == second, "worker main replication states diverged")
}

///|
async fn branch036_worker_advance_clock(
  socket_dir : String,
  worker_id : Int32,
  delta_millis : Int64,
) -> Unit {
  let conn = UnixConn::connect(
    socket_dir + "/worker-" + worker_id.to_string() + ".sock",
  )
  defer conn.close()
  write_frame(
    conn,
    Open(path=advance_virtual_clock_path, branch="main", deadline_millis=None, metadata=[]),
  )
  write_frame(conn, Message(sim001_clock_payload(delta_millis)))
  write_frame(conn, HalfClose)
  for ;; {
    match read_frame(conn) {
      ResponseEnd(status~, message~) => {
        branch036_expect(
          status == 0,
          "direct worker clock advance failed with status \{status}: \{message}",
        )
        return
      }
      _ => ()
    }
  }
}

///|
async fn branch036_get_with_retry(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> (Int32, Array[Bytes], String) {
  let mut result = branch036_get(channel, branch, document_id)
  for _ in 0..<100 {
    if result.0 == 0 {
      return result
    }
    @async.sleep(30)
    result = branch036_get(channel, branch, document_id)
  }
  result
}

///|
pub async fn run_branch036_smoke(
  listen_addr : String,
  socket_dir : String,
) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()

    let create_shared = branch001_smoke_create_request("shared", 7L)
    let (create_status, _, create_message) = branch036_rpc(
      channel,
      "main",
      create_document_path,
      core003_smoke_encode(create_shared),
    )
    branch036_expect(
      create_status == 0,
      "shared seed create failed with status \{create_status}: \{create_message}",
    )
    let (clock_status, _, clock_message) = branch036_rpc(
      channel,
      "main",
      advance_virtual_clock_path,
      sim001_clock_payload(25L),
    )
    branch036_expect(
      clock_status == 0,
      "main AdvanceVirtualClock failed with status \{clock_status}: \{clock_message}",
    )
    let create_clocked = branch001_smoke_create_request("clocked", 9L)
    let (clocked_status, _, clocked_message) = branch036_rpc(
      channel,
      "main",
      create_document_path,
      core003_smoke_encode(create_clocked),
    )
    branch036_expect(
      clocked_status == 0,
      "clocked seed create failed with status \{clocked_status}: \{clocked_message}",
    )

    // Make one replica diverge before an accepted seed write. The write's
    // byte-level outcomes must mismatch, causing the router to rebuild every
    // replica from the authoritative journal while still returning the
    // journaled outcome to the client.
    branch036_worker_advance_clock(socket_dir, 1, 1000L)
    branch036_expect(
      branch036_worker_replication_state(socket_dir, 0) !=
      branch036_worker_replication_state(socket_dir, 1),
      "pre-write direct replica mutation did not diverge the replicas",
    )
    let create_atomic = branch001_smoke_create_request("atomic-recovery", 15L)
    let (atomic_status, _, atomic_message) = branch036_rpc(
      channel,
      "main",
      create_document_path,
      core003_smoke_encode(create_atomic),
    )
    branch036_expect(
      atomic_status == 0,
      "atomic recovery seed create failed with status \{atomic_status}: \{atomic_message}",
    )
    branch036_expect_replicas_consistent(socket_dir)

    let (begin_before_status, begin_before_messages, begin_before_message) = branch036_rpc(
      channel,
      "main",
      begin_transaction_path,
      core003_smoke_encode(core005_smoke_begin_read_write()),
    )
    branch036_expect(
      begin_before_status == 0,
      "pre-freeze BeginTransaction failed with status \{begin_before_status}: \{begin_before_message}",
    )
    let before_begin = core005_smoke_decode_begin(begin_before_messages[0])
    let (before_commit_status, _, before_commit_message) = branch036_rpc(
      channel,
      "main",
      commit_path,
      core003_smoke_encode(
        branch036_commit_document_write(
          "tx-before",
          11L,
          before_begin.transaction,
        ),
      ),
    )
    branch036_expect(
      before_commit_status == 0,
      "pre-freeze transactional Commit failed with status \{before_commit_status}: \{before_commit_message}",
    )

    let (begin_boundary_status, begin_boundary_messages, begin_boundary_message) = branch036_rpc(
      channel,
      "main",
      begin_transaction_path,
      core003_smoke_encode(core005_smoke_begin_read_write()),
    )
    branch036_expect(
      begin_boundary_status == 0,
      "boundary BeginTransaction failed with status \{begin_boundary_status}: \{begin_boundary_message}",
    )
    let boundary_begin = core005_smoke_decode_begin(begin_boundary_messages[0])

    let (freeze_status, freeze_messages, freeze_message) = branch036_get(
      channel, "branch036-freeze", "shared",
    )
    branch036_expect(
      freeze_status == 0,
      "freezing branch read failed with status \{freeze_status}: \{freeze_message}",
    )
    let frozen_shared = core003_smoke_decode_document(freeze_messages[0])
    branch036_expect(
      frozen_shared.fields.get("score") == Some(integer_value(7L)),
      "frozen branch did not inherit shared score=7",
    )

    let (after_commit_status, _, after_commit_message) = branch036_rpc(
      channel,
      "main",
      commit_path,
      core003_smoke_encode(
        branch036_commit_document_write(
          "tx-after",
          13L,
          boundary_begin.transaction,
        ),
      ),
    )
    branch036_expect(
      after_commit_status == @moonrpc.Status::FailedPrecondition.code(),
      "Commit after freeze returned status \{after_commit_status}: \{after_commit_message}",
    )
    let (missing_status, _, missing_message) = branch036_get(
      channel, "branch036-freeze", "tx-after",
    )
    branch036_expect(
      missing_status == @moonrpc.Status::NotFound.code(),
      "tx-after appeared in the frozen branch (status \{missing_status}: \{missing_message})",
    )
    let (before_status, _, before_message) = branch036_get(
      channel, "branch036-freeze", "tx-before",
    )
    branch036_expect(
      before_status == 0,
      "tx-before is missing from the frozen branch: \{before_message}",
    )

    branch036_expect_replicas_consistent(socket_dir)
    let (clocked_before_status, clocked_before_messages, clocked_before_message) = branch036_get(
      channel, "branch036-freeze", "clocked",
    )
    branch036_expect(
      clocked_before_status == 0,
      "clocked seed document is missing before restart: \{clocked_before_message}",
    )
    let clocked_before = core003_smoke_decode_document(
      clocked_before_messages[0],
    )

    // A replica-local mutation is outside the router journal. The next branch
    // materialization must detect it, rebuild both replicas from the journal,
    // and expose the authoritative baseline rather than the replica divergence.
    branch036_worker_advance_clock(socket_dir, 1, 1000L)
    let diverged0 = branch036_worker_replication_state(socket_dir, 0)
    let diverged1 = branch036_worker_replication_state(socket_dir, 1)
    branch036_expect(
      diverged0 != diverged1,
      "direct replica mutation did not create the test divergence",
    )
    let (recovered_status, recovered_messages, recovered_message) = branch036_get_with_retry(
      channel, "branch036-recovered", "shared",
    )
    branch036_expect(
      recovered_status == 0,
      "branch could not read the authoritative baseline after replica recovery (status \{recovered_status}: \{recovered_message})",
    )
    let recovered_document = core003_smoke_decode_document(
      recovered_messages[0],
    )
    branch036_expect(
      recovered_document.fields.get("score") == Some(integer_value(7L)),
      "replica recovery returned the wrong shared seed value",
    )
    branch036_expect_replicas_consistent(socket_dir)

    let old_pid0 = read_worker_pid(socket_dir, 0)
    let old_pid1 = read_worker_pid(socket_dir, 1)
    kill_pid(old_pid0)
    kill_pid(old_pid1)
    wait_worker_restart(socket_dir, 0, old_pid0)
    wait_worker_restart(socket_dir, 1, old_pid1)

    let (restart_status, restart_messages, restart_message) = branch036_get_with_retry(
      channel, "branch036-after-restart", "clocked",
    )
    branch036_expect(
      restart_status == 0,
      "new branch could not read the seed baseline after worker restart (status \{restart_status}: \{restart_message})",
    )
    let restarted_document = core003_smoke_decode_document(restart_messages[0])
    branch036_expect(
      restarted_document.fields.get("score") == Some(integer_value(9L)),
      "new branch read the wrong clocked seed value after worker restart",
    )
    branch036_expect(
      restarted_document.create_time == clocked_before.create_time &&
      restarted_document.update_time == clocked_before.update_time,
      "worker restart changed virtual-clock-derived seed timestamps",
    )
    branch036_expect_replicas_consistent(socket_dir)

    channel.close()
    println("branch036-smoke status=ok")
  })
}
