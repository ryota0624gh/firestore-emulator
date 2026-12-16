///|
/// Branch restart recovery smoke checks for cross-worker baseline consistency,
/// restart recovery, and the deterministic freeze boundary.

///|
fn branch_restart_recovery_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("branch restart recovery smoke: \{message}")
  }
}

///|
fn branch_restart_recovery_commit_document_write(
  document_id : String,
  score : Int64,
  transaction : Bytes,
) -> @firestore.CommitRequest {
  let input : @firestore.Document = Default::default()
  input.name = branch_seed_freeze_smoke_document_name(document_id)
  input.fields["score"] = integer_value(score)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  let request : @firestore.CommitRequest = Default::default()
  request.database = document_crud_smoke_database()
  request.transaction = transaction
  request.writes.push(write)
  request
}

///|
async fn branch_restart_recovery_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  document_crud_smoke_rpc(channel, branch, path, payload)
}

///|
async fn branch_restart_recovery_get(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> (Int32, Array[Bytes], String) {
  branch_restart_recovery_rpc(
    channel,
    branch,
    get_document_path,
    document_crud_smoke_encode(
      branch_seed_freeze_smoke_get_request(document_id),
    ),
  )
}

///|
async fn branch_restart_recovery_worker_replication_state(
  socket_dir : String,
  worker_id : Int32,
) -> Bytes {
  let conn = @ipc.UnixConn::connect(
    socket_dir + "/worker-" + worker_id.to_string() + ".sock",
  )
  defer conn.close()
  @ipc.write_frame(
    conn,
    @ipc.IpcFrame::Open(
      path=get_main_replication_state_path,
      branch="main",
      deadline_millis=None,
      metadata=[],
    ),
  )
  @ipc.write_frame(conn, @ipc.IpcFrame::Message(b""))
  @ipc.write_frame(conn, @ipc.IpcFrame::HalfClose)
  let responses : Array[Bytes] = []
  for ;; {
    match @ipc.read_frame(conn) {
      @ipc.IpcFrame::ResponseMessage(payload) => responses.push(payload)
      @ipc.IpcFrame::ResponseEnd(status~, message~) => {
        branch_restart_recovery_expect(
          status == 0,
          "worker \{worker_id} replication-state RPC failed with status \{status}: \{message}",
        )
        branch_restart_recovery_expect(
          responses.length() == 1,
          "worker \{worker_id} replication-state RPC returned \{responses.length()} messages",
        )
        return responses[0]
      }
      _ => ()
    }
  }
  raise Failure::Failure(
    "branch restart recovery smoke: replication-state RPC did not finish",
  )
}

///|
async fn branch_restart_recovery_expect_replicas_consistent(
  socket_dir : String,
) -> Unit {
  let first = branch_restart_recovery_worker_replication_state(socket_dir, 0)
  let second = branch_restart_recovery_worker_replication_state(socket_dir, 1)
  branch_restart_recovery_expect(
    first == second,
    "worker main replication states diverged",
  )
}

///|
async fn branch_restart_recovery_worker_advance_clock(
  socket_dir : String,
  worker_id : Int32,
  delta_millis : Int64,
) -> Unit {
  let conn = @ipc.UnixConn::connect(
    socket_dir + "/worker-" + worker_id.to_string() + ".sock",
  )
  defer conn.close()
  @ipc.write_frame(
    conn,
    @ipc.IpcFrame::Open(
      path=advance_virtual_clock_path,
      branch="main",
      deadline_millis=None,
      metadata=[],
    ),
  )
  @ipc.write_frame(
    conn,
    @ipc.IpcFrame::Message(deterministic_simulation_clock_payload(delta_millis)),
  )
  @ipc.write_frame(conn, @ipc.IpcFrame::HalfClose)
  for ;; {
    match @ipc.read_frame(conn) {
      @ipc.IpcFrame::ResponseEnd(status~, message~) => {
        branch_restart_recovery_expect(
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
async fn branch_restart_recovery_get_with_retry(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> (Int32, Array[Bytes], String) {
  let mut result = branch_restart_recovery_get(channel, branch, document_id)
  for _ in 0..<100 {
    if result.0 == 0 {
      return result
    }
    @async.sleep(30)
    result = branch_restart_recovery_get(channel, branch, document_id)
  }
  result
}

///|
async fn branch_restart_recovery_reset_with_retry(
  channel : @net.MuxChannel,
  branch : String,
) -> Unit {
  for _ in 0..<100 {
    let (status, _, message) = branch_control_lifecycle_control_rpc(
      channel,
      reset_branch_path,
      encode_control_message(branch_control_lifecycle_key(branch)),
    )
    if status == 0 {
      return
    }
    if status != @moonrpc.Status::Internal.code() {
      raise Failure::Failure(
        "branch restart recovery smoke: ResetBranch failed with status \{status}: \{message}",
      )
    }
    @async.sleep(30)
  }
  raise Failure::Failure(
    "branch restart recovery smoke: ResetBranch did not succeed after worker restart",
  )
}

///|
async fn branch_restart_recovery_state(
  channel : @net.MuxChannel,
  branch : String,
) -> Bytes {
  let (status, messages, message) = branch_restart_recovery_rpc(
    channel, branch, get_branch_state_path, b"",
  )
  branch_restart_recovery_expect(
    status == 0,
    "GetBranchState failed with status \{status}: \{message}",
  )
  branch_restart_recovery_expect(
    messages.length() == 1,
    "GetBranchState returned \{messages.length()} messages",
  )
  messages[0]
}

///|
fn branch_restart_recovery_crash_rule() -> BranchFaultRule {
  let rule : BranchFaultRule = Default::default()
  rule.rpc = "Commit"
  rule.first = 1
  rule.action = "crashAfterCommit"
  rule.message = "worker crashed after commit before the outcome reached the router"
  rule
}

///|
async fn branch_restart_recovery_expect_not_found_with_retry(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> Unit {
  let mut last_status = 0
  let mut last_message = ""
  for _ in 0..<100 {
    let (status, _, message) = branch_restart_recovery_get(
      channel, branch, document_id,
    )
    if status == @moonrpc.Status::NotFound.code() {
      return
    }
    last_status = status
    last_message = message
    @async.sleep(30)
  }
  raise Failure::Failure(
    "branch restart recovery smoke: crash-in-flight document returned status \{last_status}: \{last_message}",
  )
}

///|
pub async fn run_branch_restart_recovery_smoke(
  listen_addr : String,
  socket_dir : String,
) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()

    let create_shared = branch_seed_freeze_smoke_create_request("shared", 7L)
    let (create_status, _, create_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      create_document_path,
      document_crud_smoke_encode(create_shared),
    )
    branch_restart_recovery_expect(
      create_status == 0,
      "shared seed create failed with status \{create_status}: \{create_message}",
    )
    let (clock_status, _, clock_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(25L),
    )
    branch_restart_recovery_expect(
      clock_status == 0,
      "main AdvanceVirtualClock failed with status \{clock_status}: \{clock_message}",
    )
    production_strict_profile_set_pitr(channel, true)
    let create_clocked = branch_seed_freeze_smoke_create_request("clocked", 9L)
    let (clocked_status, _, clocked_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      create_document_path,
      document_crud_smoke_encode(create_clocked),
    )
    branch_restart_recovery_expect(
      clocked_status == 0,
      "clocked seed create failed with status \{clocked_status}: \{clocked_message}",
    )
    production_strict_profile_set_pitr(channel, false)

    // Make one replica diverge before an accepted seed write. The write's
    // byte-level outcomes must mismatch, causing the router to rebuild every
    // replica from the authoritative journal while still returning the
    // journaled outcome to the client.
    branch_restart_recovery_worker_advance_clock(socket_dir, 1, 1000L)
    branch_restart_recovery_expect(
      branch_restart_recovery_worker_replication_state(socket_dir, 0) !=
      branch_restart_recovery_worker_replication_state(socket_dir, 1),
      "pre-write direct replica mutation did not diverge the replicas",
    )
    let create_atomic = branch_seed_freeze_smoke_create_request(
      "atomic-recovery", 15L,
    )
    let (atomic_status, _, atomic_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      create_document_path,
      document_crud_smoke_encode(create_atomic),
    )
    branch_restart_recovery_expect(
      atomic_status == 0,
      "atomic recovery seed create failed with status \{atomic_status}: \{atomic_message}",
    )
    branch_restart_recovery_expect_replicas_consistent(socket_dir)

    let (begin_before_status, begin_before_messages, begin_before_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      begin_transaction_path,
      document_crud_smoke_encode(transaction_isolation_smoke_begin_read_write()),
    )
    branch_restart_recovery_expect(
      begin_before_status == 0,
      "pre-freeze BeginTransaction failed with status \{begin_before_status}: \{begin_before_message}",
    )
    let before_begin = transaction_isolation_smoke_decode_begin(
      begin_before_messages[0],
    )
    let (before_commit_status, _, before_commit_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      commit_path,
      document_crud_smoke_encode(
        branch_restart_recovery_commit_document_write(
          "tx-before",
          11L,
          before_begin.transaction,
        ),
      ),
    )
    branch_restart_recovery_expect(
      before_commit_status == 0,
      "pre-freeze transactional Commit failed with status \{before_commit_status}: \{before_commit_message}",
    )

    let (begin_boundary_status, begin_boundary_messages, begin_boundary_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      begin_transaction_path,
      document_crud_smoke_encode(transaction_isolation_smoke_begin_read_write()),
    )
    branch_restart_recovery_expect(
      begin_boundary_status == 0,
      "boundary BeginTransaction failed with status \{begin_boundary_status}: \{begin_boundary_message}",
    )
    let boundary_begin = transaction_isolation_smoke_decode_begin(
      begin_boundary_messages[0],
    )

    let (freeze_status, freeze_messages, freeze_message) = branch_restart_recovery_get(
      channel, "branch-restart-recovery-freeze", "shared",
    )
    branch_restart_recovery_expect(
      freeze_status == 0,
      "freezing branch read failed with status \{freeze_status}: \{freeze_message}",
    )
    let frozen_shared = document_crud_smoke_decode_document(freeze_messages[0])
    branch_restart_recovery_expect(
      frozen_shared.fields.get("score") == Some(integer_value(7L)),
      "frozen branch did not inherit shared score=7",
    )

    let (after_commit_status, _, after_commit_message) = branch_restart_recovery_rpc(
      channel,
      "main",
      commit_path,
      document_crud_smoke_encode(
        branch_restart_recovery_commit_document_write(
          "tx-after",
          13L,
          boundary_begin.transaction,
        ),
      ),
    )
    branch_restart_recovery_expect(
      after_commit_status == @moonrpc.Status::FailedPrecondition.code(),
      "Commit after freeze returned status \{after_commit_status}: \{after_commit_message}",
    )
    let (missing_status, _, missing_message) = branch_restart_recovery_get(
      channel, "branch-restart-recovery-freeze", "tx-after",
    )
    branch_restart_recovery_expect(
      missing_status == @moonrpc.Status::NotFound.code(),
      "tx-after appeared in the frozen branch (status \{missing_status}: \{missing_message})",
    )
    let (before_status, _, before_message) = branch_restart_recovery_get(
      channel, "branch-restart-recovery-freeze", "tx-before",
    )
    branch_restart_recovery_expect(
      before_status == 0,
      "tx-before is missing from the frozen branch: \{before_message}",
    )

    branch_restart_recovery_expect_replicas_consistent(socket_dir)
    let (clocked_before_status, clocked_before_messages, clocked_before_message) = branch_restart_recovery_get(
      channel, "branch-restart-recovery-freeze", "clocked",
    )
    branch_restart_recovery_expect(
      clocked_before_status == 0,
      "clocked seed document is missing before restart: \{clocked_before_message}",
    )
    let clocked_before = document_crud_smoke_decode_document(
      clocked_before_messages[0],
    )

    // A replica-local mutation is outside the router journal. The next branch
    // materialization must detect it, rebuild both replicas from the journal,
    // and expose the authoritative baseline rather than the replica divergence.
    branch_restart_recovery_worker_advance_clock(socket_dir, 1, 1000L)
    let diverged0 = branch_restart_recovery_worker_replication_state(
      socket_dir, 0,
    )
    let diverged1 = branch_restart_recovery_worker_replication_state(
      socket_dir, 1,
    )
    branch_restart_recovery_expect(
      diverged0 != diverged1,
      "direct replica mutation did not create the test divergence",
    )
    let (recovered_status, recovered_messages, recovered_message) = branch_restart_recovery_get_with_retry(
      channel, "branch-restart-recovery-recovered", "shared",
    )
    branch_restart_recovery_expect(
      recovered_status == 0,
      "branch could not read the authoritative baseline after replica recovery (status \{recovered_status}: \{recovered_message})",
    )
    let recovered_document = document_crud_smoke_decode_document(
      recovered_messages[0],
    )
    branch_restart_recovery_expect(
      recovered_document.fields.get("score") == Some(integer_value(7L)),
      "replica recovery returned the wrong shared seed value",
    )
    branch_restart_recovery_expect_replicas_consistent(socket_dir)

    let explicit_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-explicit-restart", "main", 60L,
    )
    explicit_create.fault_rules = [branch_control_lifecycle_get_fault_rule(1)]
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(explicit_create),
      ),
    )
    let delete_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-explicit-delete", "main", 60L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(delete_create),
      ),
    )
    let restart_parent_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-restart-parent", "main", 0L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(restart_parent_create),
      ),
    )
    let restart_child_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-restart-child", "branch-restart-recovery-restart-parent",
      0L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(restart_child_create),
      ),
    )
    let crash_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-crash-inflight", "main", 0L,
    )
    crash_create.fault_rules = [branch_restart_recovery_crash_rule()]
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(crash_create),
      ),
    )
    production_strict_profile_set_pitr(channel, true)
    let restart_update = branch_seed_freeze_smoke_score_update("shared", 77L)
    let (restart_update_status, _, restart_update_message) = branch_restart_recovery_rpc(
      channel,
      "branch-restart-recovery-explicit-restart",
      update_document_path,
      document_crud_smoke_encode(restart_update),
    )
    branch_restart_recovery_expect(
      restart_update_status == 0,
      "explicit branch pre-restart update failed with status \{restart_update_status}: \{restart_update_message}",
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-restart", "shared",
      ) ==
      integer_value(77L),
      "explicit branch pre-restart write was not visible",
    )
    production_strict_profile_set_pitr(channel, false)
    // Write-stream messages are journaled in normalized form. Replaying them
    // must reproduce the same revisions and document state after restart.
    listen_write_streams_write_stream_check(
      channel,
      "branch-restart-recovery-explicit-restart",
      branch_seed_freeze_smoke_document_name("shared"),
    )
    production_strict_profile_set_pitr(channel, true)
    let parent_update = branch_seed_freeze_smoke_score_update("shared", 55L)
    let (parent_update_status, _, parent_update_message) = branch_restart_recovery_rpc(
      channel,
      "branch-restart-recovery-restart-parent",
      update_document_path,
      document_crud_smoke_encode(parent_update),
    )
    branch_restart_recovery_expect(
      parent_update_status == 0,
      "mutable parent pre-restart update failed with status \{parent_update_status}: \{parent_update_message}",
    )

    // crashAfterCommit commits inside the doomed worker but terminates it before
    // the outcome journal frame reaches the router. The client therefore sees
    // UNAVAILABLE and recovery must discard the ambiguous commit entirely.
    let (crash_echo_status, crash_echo_body) = echo_debug(
      channel, "branch-restart-recovery-crash-inflight", "before-crash",
    )
    branch_restart_recovery_expect(
      crash_echo_status == 0,
      "crash branch echo failed with status \{crash_echo_status}",
    )
    let crash_worker_text = field_value(crash_echo_body, "worker").unwrap_or("")
    let crash_worker_id = @string.parse_int(crash_worker_text) catch {
      _ =>
        raise Failure::Failure(
          "branch restart recovery smoke: crash branch worker was not numeric: \{crash_worker_text}",
        )
    }
    let crash_old_pid = read_worker_pid(socket_dir, crash_worker_id)
    let crash_commit = branch_restart_recovery_commit_document_write(
      "crashed-doc", 123L, b"",
    )
    let (crash_status, _, crash_message) = branch_restart_recovery_rpc(
      channel,
      "branch-restart-recovery-crash-inflight",
      commit_path,
      document_crud_smoke_encode(crash_commit),
    )
    branch_restart_recovery_expect(
      crash_status == @moonrpc.Status::Unavailable.code(),
      "crashAfterCommit Commit returned status \{crash_status}: \{crash_message}",
    )
    wait_worker_restart(socket_dir, crash_worker_id, crash_old_pid)
    branch_restart_recovery_expect_not_found_with_retry(
      channel, "branch-restart-recovery-crash-inflight", "crashed-doc",
    )

    let missing_payload = document_crud_smoke_encode(
      fault_injection_get_request("missing", "doc"),
    )
    let (pre_restart_fault_status, _, pre_restart_fault_message) = branch_restart_recovery_rpc(
      channel, "branch-restart-recovery-explicit-restart", get_document_path, missing_payload,
    )
    branch_restart_recovery_expect(
      pre_restart_fault_status == @moonrpc.Status::Unavailable.code(),
      "pre-restart branch fault rule returned status \{pre_restart_fault_status}: \{pre_restart_fault_message}",
    )
    let pre_restart_state = branch_restart_recovery_state(
      channel, "branch-restart-recovery-explicit-restart",
    )
    let (pre_echo_status, pre_echo_body) = echo_debug(
      channel, "branch-restart-recovery-explicit-restart", "before-restart",
    )
    branch_restart_recovery_expect(
      pre_echo_status == 0,
      "explicit branch pre-restart echo failed with status \{pre_echo_status}",
    )
    let explicit_worker_before = field_value(pre_echo_body, "worker").unwrap_or(
      "",
    )
    branch_restart_recovery_expect(
      explicit_worker_before != "",
      "explicit branch pre-restart echo did not report a worker",
    )

    let old_pid0 = read_worker_pid(socket_dir, 0)
    let old_pid1 = read_worker_pid(socket_dir, 1)
    @ipc.kill_pid(old_pid0)
    @ipc.kill_pid(old_pid1)
    wait_worker_restart(socket_dir, 0, old_pid0)
    wait_worker_restart(socket_dir, 1, old_pid1)

    let (restart_status, restart_messages, restart_message) = branch_restart_recovery_get_with_retry(
      channel, "branch-restart-recovery-after-restart", "clocked",
    )
    branch_restart_recovery_expect(
      restart_status == 0,
      "new branch could not read the seed baseline after worker restart (status \{restart_status}: \{restart_message})",
    )
    let restarted_document = document_crud_smoke_decode_document(
      restart_messages[0],
    )
    branch_restart_recovery_expect(
      restarted_document.fields.get("score") == Some(integer_value(9L)),
      "new branch read the wrong clocked seed value after worker restart",
    )
    branch_restart_recovery_expect(
      restarted_document.create_time == clocked_before.create_time &&
      restarted_document.update_time == clocked_before.update_time,
      "worker restart changed virtual-clock-derived seed timestamps",
    )

    let recovered_restart_state = branch_restart_recovery_state(
      channel, "branch-restart-recovery-explicit-restart",
    )
    branch_restart_recovery_expect(
      recovered_restart_state == pre_restart_state,
      "worker restart did not restore the exact branch state fingerprint",
    )
    let (recovered_fault_status, _, recovered_fault_message) = branch_restart_recovery_rpc(
      channel, "branch-restart-recovery-explicit-restart", get_document_path, missing_payload,
    )
    branch_restart_recovery_expect(
      recovered_fault_status == @moonrpc.Status::NotFound.code(),
      "worker restart did not restore branch fault-rule hit state: status \{recovered_fault_status}: \{recovered_fault_message}",
    )
    let recovered_update = branch_seed_freeze_smoke_score_update("shared", 88L)
    let (recovered_write_status, _, recovered_write_message) = branch_restart_recovery_rpc(
      channel,
      "branch-restart-recovery-explicit-restart",
      update_document_path,
      document_crud_smoke_encode(recovered_update),
    )
    branch_restart_recovery_expect(
      recovered_write_status == 0,
      "automatically recovered branch write returned status \{recovered_write_status}: \{recovered_write_message}",
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-restart", "shared",
      ) ==
      integer_value(88L),
      "post-recovery write was not visible",
    )

    let restart_listed = branch_control_lifecycle_list(channel)
    let restart_info = branch_control_lifecycle_find(
      restart_listed, "branch-restart-recovery-explicit-restart",
    )
    branch_restart_recovery_expect(
      restart_info is Some(_),
      "recovered explicit branch missing from ListBranches",
    )
    match restart_info {
      Some(info) => {
        branch_restart_recovery_expect(
          info.seed == 42L,
          "restart-listed seed mismatch",
        )
        branch_restart_recovery_expect(
          info.idle_ttl_seconds == 60L,
          "restart-listed TTL mismatch",
        )
        branch_restart_recovery_expect(
          info.fault_rules == [branch_control_lifecycle_get_fault_rule(1)],
          "restart-listed fault rules mismatch",
        )
      }
      None => ()
    }
    branch_restart_recovery_expect(
      branch_control_lifecycle_find(
        restart_listed, "branch-restart-recovery-explicit-delete",
      )
      is Some(_),
      "delete candidate missing from ListBranches after restart",
    )
    let (duplicate_status, _, duplicate_message) = branch_control_lifecycle_control_rpc(
      channel,
      create_branch_path,
      encode_control_message(explicit_create),
    )
    branch_restart_recovery_expect(
      duplicate_status == @moonrpc.Status::AlreadyExists.code(),
      "recreating an existing recovered branch without delete returned status \{duplicate_status}: \{duplicate_message}",
    )

    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        reset_branch_path,
        encode_control_message(
          branch_control_lifecycle_key("branch-restart-recovery-restart-child"),
        ),
      ),
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-restart-child", "shared",
      ) ==
      integer_value(55L),
      "child reset did not use the automatically recovered mutable parent state",
    )

    branch_restart_recovery_reset_with_retry(
      channel, "branch-restart-recovery-explicit-restart",
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-restart", "shared",
      ) ==
      integer_value(7L),
      "reset after worker restart did not restore the main baseline",
    )
    let (restart_fault_status, _, restart_fault_message) = branch_restart_recovery_rpc(
      channel, "branch-restart-recovery-explicit-restart", get_document_path, missing_payload,
    )
    branch_restart_recovery_expect(
      restart_fault_status == @moonrpc.Status::Unavailable.code(),
      "reset did not redistribute branch fault rules: status \{restart_fault_status}: \{restart_fault_message}",
    )
    let post_reset_update = branch_seed_freeze_smoke_score_update("shared", 99L)
    let (post_reset_status, _, post_reset_message) = branch_restart_recovery_rpc(
      channel,
      "branch-restart-recovery-explicit-restart",
      update_document_path,
      document_crud_smoke_encode(post_reset_update),
    )
    branch_restart_recovery_expect(
      post_reset_status == 0,
      "post-reset write failed with status \{post_reset_status}: \{post_reset_message}",
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-restart", "shared",
      ) ==
      integer_value(99L),
      "post-reset write was not visible",
    )
    let explicit_worker_id = @string.parse_int(explicit_worker_before) catch {
      _ =>
        raise Failure::Failure(
          "branch restart recovery smoke: explicit branch worker was not numeric: \{explicit_worker_before}",
        )
    }
    let reset_restart_old_pid = read_worker_pid(socket_dir, explicit_worker_id)
    @ipc.kill_pid(reset_restart_old_pid)
    wait_worker_restart(socket_dir, explicit_worker_id, reset_restart_old_pid)
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-restart", "shared",
      ) ==
      integer_value(99L),
      "restart after reset replayed operations from before the explicit reset",
    )
    let (post_echo_status, post_echo_body) = echo_debug(
      channel, "branch-restart-recovery-explicit-restart", "after-reset",
    )
    branch_restart_recovery_expect(
      post_echo_status == 0,
      "explicit branch post-reset echo failed with status \{post_echo_status}",
    )
    branch_restart_recovery_expect(
      field_value(post_echo_body, "worker").unwrap_or("") ==
      explicit_worker_before,
      "explicit branch affinity moved after worker restart",
    )

    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        delete_branch_path,
        encode_control_message(
          branch_control_lifecycle_key(
            "branch-restart-recovery-explicit-delete",
          ),
        ),
      ),
    )
    branch_restart_recovery_expect(
      branch_control_lifecycle_find(
        branch_control_lifecycle_list(channel),
        "branch-restart-recovery-explicit-delete",
      )
      is None,
      "recovered branch was not removed by DeleteBranch",
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(delete_create),
      ),
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-delete", "shared",
      ) ==
      integer_value(7L),
      "recreated branch did not start from the main baseline",
    )
    let fresh_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-explicit-after-restart", "main", 0L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(fresh_create),
      ),
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-explicit-after-restart", "shared",
      ) ==
      integer_value(7L),
      "new explicit branch was not usable after worker restart",
    )

    // Lifecycle conflict semantics are serialized at the router. Reset and
    // Delete may linearize in either order, but Delete wins the final registry
    // state; racing duplicate creates produce exactly one success.
    let race_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-control-race", "main", 0L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(race_create),
      ),
    )
    let reset_statuses : Array[Int32] = []
    let delete_statuses : Array[Int32] = []
    @async.with_task_group(race_group => {
      let reset_lane = race_group.spawn(() => {
        let (status, _, _) = branch_control_lifecycle_control_rpc(
          channel,
          reset_branch_path,
          encode_control_message(
            branch_control_lifecycle_key("branch-restart-recovery-control-race"),
          ),
        )
        reset_statuses.push(status)
      })
      let delete_lane = race_group.spawn(() => {
        let (status, _, _) = branch_control_lifecycle_control_rpc(
          channel,
          delete_branch_path,
          encode_control_message(
            branch_control_lifecycle_key("branch-restart-recovery-control-race"),
          ),
        )
        delete_statuses.push(status)
      })
      reset_lane.wait()
      delete_lane.wait()
    })
    branch_restart_recovery_expect(
      reset_statuses.length() == 1 && delete_statuses.length() == 1,
      "reset/delete race did not complete both control operations",
    )
    branch_restart_recovery_expect(
      delete_statuses[0] == 0,
      "reset/delete race DeleteBranch returned status \{delete_statuses[0]}",
    )
    branch_restart_recovery_expect(
      reset_statuses[0] == 0 ||
      reset_statuses[0] == @moonrpc.Status::NotFound.code(),
      "reset/delete race ResetBranch returned status \{reset_statuses[0]}",
    )
    branch_restart_recovery_expect(
      branch_control_lifecycle_find(
        branch_control_lifecycle_list(channel),
        "branch-restart-recovery-control-race",
      )
      is None,
      "reset/delete race left the deleted branch registered",
    )

    let create_statuses : Array[Int32] = []
    @async.with_task_group(create_race_group => {
      let create_lane_a = create_race_group.spawn(() => {
        let (status, _, _) = branch_control_lifecycle_control_rpc(
          channel,
          create_branch_path,
          encode_control_message(race_create),
        )
        create_statuses.push(status)
      })
      let create_lane_b = create_race_group.spawn(() => {
        let (status, _, _) = branch_control_lifecycle_control_rpc(
          channel,
          create_branch_path,
          encode_control_message(race_create),
        )
        create_statuses.push(status)
      })
      create_lane_a.wait()
      create_lane_b.wait()
    })
    let mut create_successes = 0
    let mut create_already_exists = 0
    for status in create_statuses {
      if status == 0 {
        create_successes += 1
      } else if status == @moonrpc.Status::AlreadyExists.code() {
        create_already_exists += 1
      }
    }
    branch_restart_recovery_expect(
      create_statuses.length() == 2 &&
      create_successes == 1 &&
      create_already_exists == 1,
      "duplicate CreateBranch race did not return exactly one success and one AlreadyExists",
    )
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-control-race", "shared",
      ) ==
      integer_value(7L),
      "branch created by the racing CreateBranch winner was not usable",
    )

    // A write racing ResetBranch linearizes either before the reset (and is
    // discarded with the old journal) or after it (and is retained in the new
    // journal). Restart replay must reproduce whichever linearization won.
    let write_reset_create = branch_control_lifecycle_create_request(
      "branch-restart-recovery-write-reset-race", "main", 0L,
    )
    ignore(
      branch_control_lifecycle_control_unary(
        channel,
        create_branch_path,
        encode_control_message(write_reset_create),
      ),
    )
    let race_update = branch_seed_freeze_smoke_score_update("shared", 66L)
    let write_statuses : Array[Int32] = []
    let write_reset_statuses : Array[Int32] = []
    @async.with_task_group(write_reset_group => {
      let write_lane = write_reset_group.spawn(() => {
        let (status, _, _) = branch_restart_recovery_rpc(
          channel,
          "branch-restart-recovery-write-reset-race",
          update_document_path,
          document_crud_smoke_encode(race_update),
        )
        write_statuses.push(status)
      })
      let reset_lane = write_reset_group.spawn(() => {
        let (status, _, _) = branch_control_lifecycle_control_rpc(
          channel,
          reset_branch_path,
          encode_control_message(
            branch_control_lifecycle_key(
              "branch-restart-recovery-write-reset-race",
            ),
          ),
        )
        write_reset_statuses.push(status)
      })
      write_lane.wait()
      reset_lane.wait()
    })
    branch_restart_recovery_expect(
      write_statuses.length() == 1 && write_statuses[0] == 0,
      "write racing ResetBranch did not complete successfully",
    )
    branch_restart_recovery_expect(
      write_reset_statuses.length() == 1 && write_reset_statuses[0] == 0,
      "ResetBranch racing a write did not complete successfully",
    )
    let write_reset_score = branch_seed_freeze_smoke_get_score(
      channel, "branch-restart-recovery-write-reset-race", "shared",
    )
    branch_restart_recovery_expect(
      write_reset_score == integer_value(7L) ||
      write_reset_score == integer_value(66L),
      "write/reset race produced a state outside the two legal linearizations",
    )
    let (write_reset_echo_status, write_reset_echo_body) = echo_debug(
      channel, "branch-restart-recovery-write-reset-race", "before-write-reset-restart",
    )
    branch_restart_recovery_expect(
      write_reset_echo_status == 0,
      "write/reset race echo failed with status \{write_reset_echo_status}",
    )
    let write_reset_worker = @string.parse_int(
      field_value(write_reset_echo_body, "worker").unwrap_or(""),
    ) catch {
      _ =>
        raise Failure::Failure(
          "branch restart recovery smoke: write/reset race worker was not numeric",
        )
    }
    let write_reset_old_pid = read_worker_pid(socket_dir, write_reset_worker)
    @ipc.kill_pid(write_reset_old_pid)
    wait_worker_restart(socket_dir, write_reset_worker, write_reset_old_pid)
    branch_restart_recovery_expect(
      branch_seed_freeze_smoke_get_score(
        channel, "branch-restart-recovery-write-reset-race", "shared",
      ) ==
      write_reset_score,
      "restart replay did not preserve the write/reset race linearization",
    )
    branch_restart_recovery_expect_replicas_consistent(socket_dir)

    channel.close()
    println("branch-restart-recovery-smoke status=ok")
  })
}
