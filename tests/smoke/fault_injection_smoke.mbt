///|
fn fault_injection_smoke_branch() -> String {
  "fault-injection-e2e"
}

///|
fn fault_injection_smoke_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("fault injection smoke: \{message}")
  }
}

///|
async fn fault_injection_smoke_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=document_crud_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn fault_injection_smoke_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  fault_injection_smoke_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  fault_injection_smoke_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
/// End-to-end fault injection smoke check. CI starts the router with a scenario file;
/// this mode verifies first-N errors, commit-after-failure visibility, virtual
/// delay, deterministic replay, and client-visible disconnect behavior across
/// real router/worker IPC.
pub async fn run_fault_injection_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    let branch = fault_injection_smoke_branch()
    let missing_payload = document_crud_smoke_encode(
      fault_injection_get_request("missing", "doc"),
    )

    let (first_status, _, first_message) = fault_injection_smoke_rpc(
      channel, branch, get_document_path, missing_payload,
    )
    fault_injection_smoke_expect(
      first_status == @moonrpc.Status::Unavailable.code(),
      "first GetDocument returned status \{first_status}: \{first_message}",
    )
    let (second_status, _, _) = fault_injection_smoke_rpc(
      channel, branch, get_document_path, missing_payload,
    )
    fault_injection_smoke_expect(
      second_status == @moonrpc.Status::NotFound.code(),
      "second GetDocument returned status \{second_status}, expected NOT_FOUND",
    )

    let (commit_status, _, commit_message) = fault_injection_smoke_rpc(
      channel,
      branch,
      commit_path,
      document_crud_smoke_encode(
        fault_injection_commit_request("writes", "commit-item", 1),
      ),
    )
    fault_injection_smoke_expect(
      commit_status == @moonrpc.Status::Unavailable.code(),
      "failAfterCommit Commit returned status \{commit_status}: \{commit_message}",
    )
    let committed_bytes = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(
        channel,
        branch,
        get_document_path,
        document_crud_smoke_encode(
          fault_injection_get_request("writes", "commit-item"),
        ),
      ),
      "GetDocument after failAfterCommit",
    )
    let committed = document_crud_smoke_decode_document(committed_bytes)
    fault_injection_smoke_expect(
      committed.fields["score"] == integer_value(1),
      "failAfterCommit write was not visible",
    )

    let log_bytes = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(channel, branch, get_operation_log_path, b""),
      "GetOperationLog",
    )
    let state_before = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(channel, branch, get_branch_state_path, b""),
      "GetBranchState before replay",
    )
    let replayed_log_bytes = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(
        channel, branch, replay_operation_log_path, log_bytes,
      ),
      "ReplayOperationLog",
    )
    fault_injection_smoke_expect(
      replayed_log_bytes == log_bytes,
      "faulted operation log replay differed from the recorded outcomes",
    )
    let state_after = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(channel, branch, get_branch_state_path, b""),
      "GetBranchState after replay",
    )
    fault_injection_smoke_expect(
      state_after == state_before,
      "faulted branch state differed after replay",
    )

    let delayed_bytes = fault_injection_smoke_single_response(
      fault_injection_smoke_rpc(
        channel,
        "fault-injection-delay",
        create_document_path,
        document_crud_smoke_encode(
          fault_injection_create_request("delayed", "item"),
        ),
      ),
      "CreateDocument with virtual delay",
    )
    let delayed = document_crud_smoke_decode_document(delayed_bytes)
    let expected_time = timestamp_from_unix_millis(
      simulation_initial_clock_millis() + 21L,
    )
    fault_injection_smoke_expect(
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
      let (status, _, _) = fault_injection_smoke_rpc(
        disconnect_channel, "fault-injection-disconnect", get_document_path, missing_payload,
      )
      status != 0
    } catch {
      _ => true
    }
    fault_injection_smoke_expect(
      disconnected, "disconnect rule unexpectedly completed a successful GetDocument",
    )
    disconnect_channel.close()
    disconnect_pump.cancel()
    println("fault-injection-smoke status=ok")
  })
}
