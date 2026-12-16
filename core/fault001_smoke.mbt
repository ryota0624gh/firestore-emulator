///|
fn fault001_smoke_branch() -> String {
  "fault001-e2e"
}

///|
fn fault001_smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("FAULT-001 smoke: \{message}")
  }
}

///|
async fn fault001_smoke_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=core003_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn fault001_smoke_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  fault001_smoke_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  fault001_smoke_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
/// End-to-end FAULT-001 smoke check. CI starts the router with a scenario file;
/// this mode verifies first-N errors, commit-after-failure visibility, virtual
/// delay, deterministic replay, and client-visible disconnect behavior across
/// real router/worker IPC.
pub async fn run_fault001_smoke(listen_addr : String) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    let branch = fault001_smoke_branch()
    let missing_payload = core003_smoke_encode(
      fault001_get_request("missing", "doc"),
    )

    let (first_status, _, first_message) = fault001_smoke_rpc(
      channel, branch, get_document_path, missing_payload,
    )
    fault001_smoke_expect(
      first_status == @moonrpc.Status::Unavailable.code(),
      "first GetDocument returned status \{first_status}: \{first_message}",
    )
    let (second_status, _, _) = fault001_smoke_rpc(
      channel, branch, get_document_path, missing_payload,
    )
    fault001_smoke_expect(
      second_status == @moonrpc.Status::NotFound.code(),
      "second GetDocument returned status \{second_status}, expected NOT_FOUND",
    )

    let (commit_status, _, commit_message) = fault001_smoke_rpc(
      channel,
      branch,
      commit_path,
      core003_smoke_encode(fault001_commit_request("writes", "commit-item", 1)),
    )
    fault001_smoke_expect(
      commit_status == @moonrpc.Status::Unavailable.code(),
      "failAfterCommit Commit returned status \{commit_status}: \{commit_message}",
    )
    let committed_bytes = fault001_smoke_single_response(
      fault001_smoke_rpc(
        channel,
        branch,
        get_document_path,
        core003_smoke_encode(fault001_get_request("writes", "commit-item")),
      ),
      "GetDocument after failAfterCommit",
    )
    let committed = core003_smoke_decode_document(committed_bytes)
    fault001_smoke_expect(
      committed.fields["score"] == integer_value(1),
      "failAfterCommit write was not visible",
    )

    let log_bytes = fault001_smoke_single_response(
      fault001_smoke_rpc(channel, branch, get_operation_log_path, b""),
      "GetOperationLog",
    )
    let state_before = fault001_smoke_single_response(
      fault001_smoke_rpc(channel, branch, get_branch_state_path, b""),
      "GetBranchState before replay",
    )
    let replayed_log_bytes = fault001_smoke_single_response(
      fault001_smoke_rpc(channel, branch, replay_operation_log_path, log_bytes),
      "ReplayOperationLog",
    )
    fault001_smoke_expect(
      replayed_log_bytes == log_bytes,
      "faulted operation log replay differed from the recorded outcomes",
    )
    let state_after = fault001_smoke_single_response(
      fault001_smoke_rpc(channel, branch, get_branch_state_path, b""),
      "GetBranchState after replay",
    )
    fault001_smoke_expect(
      state_after == state_before,
      "faulted branch state differed after replay",
    )

    let delayed_bytes = fault001_smoke_single_response(
      fault001_smoke_rpc(
        channel,
        "fault001-delay",
        create_document_path,
        core003_smoke_encode(fault001_create_request("delayed", "item")),
      ),
      "CreateDocument with virtual delay",
    )
    let delayed = core003_smoke_decode_document(delayed_bytes)
    let expected_time = timestamp_from_unix_millis(
      simulation_initial_clock_millis() + 21L,
    )
    fault001_smoke_expect(
      delayed.create_time == Some(expected_time),
      "virtual delay did not advance CreateDocument create_time deterministically",
    )

    channel.close()
    pump.cancel()

    let disconnect_channel = connect_smoke_channel(host, port)
    let disconnect_pump = group.spawn(allow_failure=true, () => {
      disconnect_channel.read_pump()
    })
    let disconnected = try {
      let (status, _, _) = fault001_smoke_rpc(
        disconnect_channel, "fault001-disconnect", get_document_path, missing_payload,
      )
      status != 0
    } catch {
      _ => true
    }
    fault001_smoke_expect(
      disconnected, "disconnect rule unexpectedly completed a successful GetDocument",
    )
    disconnect_channel.close()
    disconnect_pump.cancel()
    println("fault001-smoke status=ok")
  })
}
