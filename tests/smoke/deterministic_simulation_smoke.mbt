///|
fn deterministic_simulation_smoke_branch() -> String {
  "deterministic-simulation-e2e-replay"
}

///|
fn deterministic_simulation_smoke_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("deterministic simulation smoke: \{message}")
  }
}

///|
async fn deterministic_simulation_smoke_rpc(
  channel : @net.MuxChannel,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=document_crud_smoke_metadata(
      deterministic_simulation_smoke_branch(),
    ),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn deterministic_simulation_smoke_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  deterministic_simulation_smoke_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  deterministic_simulation_smoke_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
/// End-to-end deterministic simulation smoke check. Firestore protobuf RPCs and emulator-internal
/// binary control RPCs both cross the real router/worker IPC path.
pub async fn run_deterministic_simulation_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let create_payload = document_crud_smoke_encode(
      deterministic_simulation_create_fixed_request(),
    )
    ignore(
      deterministic_simulation_smoke_single_response(
        document_crud_smoke_rpc(
          channel,
          deterministic_simulation_smoke_branch(),
          create_document_path,
          create_payload,
        ),
        "CreateDocument fixed",
      ),
    )
    let (duplicate_status, _, _) = document_crud_smoke_rpc(
      channel,
      deterministic_simulation_smoke_branch(),
      create_document_path,
      create_payload,
    )
    deterministic_simulation_smoke_expect(
      duplicate_status == @moonrpc.Status::AlreadyExists.code(),
      "duplicate CreateDocument returned status \{duplicate_status}",
    )

    ignore(
      deterministic_simulation_smoke_single_response(
        deterministic_simulation_smoke_rpc(
          channel,
          advance_virtual_clock_path,
          deterministic_simulation_clock_payload(50L),
        ),
        "AdvanceVirtualClock",
      ),
    )
    ignore(
      deterministic_simulation_smoke_single_response(
        document_crud_smoke_rpc(
          channel,
          deterministic_simulation_smoke_branch(),
          commit_path,
          document_crud_smoke_encode(
            deterministic_simulation_server_time_commit(),
          ),
        ),
        "Commit server timestamp",
      ),
    )

    let auto_create = deterministic_simulation_create_request("")
    let auto_create_response = deterministic_simulation_smoke_single_response(
      document_crud_smoke_rpc(
        channel,
        deterministic_simulation_smoke_branch(),
        create_document_path,
        document_crud_smoke_encode(auto_create),
      ),
      "CreateDocument auto ID",
    )
    let auto_document = document_crud_smoke_decode_document(
      auto_create_response,
    )
    deterministic_simulation_smoke_expect(
      auto_document.name.length() ==
      deterministic_simulation_parent().length() + 7 + 20,
      "auto document ID did not have the seeded 20-character shape",
    )

    let get_response = deterministic_simulation_smoke_single_response(
      document_crud_smoke_rpc(
        channel,
        deterministic_simulation_smoke_branch(),
        get_document_path,
        document_crud_smoke_encode(deterministic_simulation_get_fixed_request()),
      ),
      "GetDocument fixed",
    )
    let fetched = document_crud_smoke_decode_document(get_response)
    match fetched.fields["serverTime"].value_type {
      @firestore.Value_ValueType::TimestampValue(timestamp) =>
        deterministic_simulation_smoke_expect(
          timestamp ==
          timestamp_from_unix_millis(simulation_initial_clock_millis() + 53L),
          "server timestamp did not follow the branch virtual clock",
        )
      _ =>
        raise Failure::Failure(
          "deterministic simulation smoke: serverTime was not a timestamp",
        )
    }

    ignore(
      deterministic_simulation_smoke_single_response(
        document_crud_smoke_rpc(
          channel,
          deterministic_simulation_smoke_branch(),
          begin_transaction_path,
          document_crud_smoke_encode(
            deterministic_simulation_begin_transaction_request(),
          ),
        ),
        "BeginTransaction",
      ),
    )

    let log_bytes = deterministic_simulation_smoke_single_response(
      deterministic_simulation_smoke_rpc(channel, get_operation_log_path, b""),
      "GetOperationLog",
    )
    let state_before = deterministic_simulation_smoke_single_response(
      deterministic_simulation_smoke_rpc(channel, get_branch_state_path, b""),
      "GetBranchState before replay",
    )
    let replayed_log_bytes = deterministic_simulation_smoke_single_response(
      deterministic_simulation_smoke_rpc(
        channel, replay_operation_log_path, log_bytes,
      ),
      "ReplayOperationLog",
    )
    deterministic_simulation_smoke_expect(
      replayed_log_bytes == log_bytes,
      "replayed response sequence differed from the recorded operation log",
    )
    let state_after = deterministic_simulation_smoke_single_response(
      deterministic_simulation_smoke_rpc(channel, get_branch_state_path, b""),
      "GetBranchState after replay",
    )
    deterministic_simulation_smoke_expect(
      state_after == state_before,
      "branch state differed after operation log replay",
    )

    channel.close()
    pump.cancel()
    println("deterministic-simulation-smoke status=ok")
  })
}
