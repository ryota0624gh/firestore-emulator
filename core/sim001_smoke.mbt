///|
fn sim001_smoke_branch() -> String {
  "sim001-e2e-replay"
}

///|
fn sim001_smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("SIM-001 smoke: \{message}")
  }
}

///|
async fn sim001_smoke_rpc(
  channel : @net.MuxChannel,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=core003_smoke_metadata(sim001_smoke_branch()),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn sim001_smoke_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  sim001_smoke_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  sim001_smoke_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
/// End-to-end SIM-001 smoke check. Firestore protobuf RPCs and emulator-internal
/// binary control RPCs both cross the real router/worker IPC path.
pub async fn run_sim001_smoke(listen_addr : String) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let create_payload = core003_smoke_encode(sim001_create_fixed_request())
    ignore(
      sim001_smoke_single_response(
        core003_smoke_rpc(
          channel,
          sim001_smoke_branch(),
          create_document_path,
          create_payload,
        ),
        "CreateDocument fixed",
      ),
    )
    let (duplicate_status, _, _) = core003_smoke_rpc(
      channel,
      sim001_smoke_branch(),
      create_document_path,
      create_payload,
    )
    sim001_smoke_expect(
      duplicate_status == @moonrpc.Status::AlreadyExists.code(),
      "duplicate CreateDocument returned status \{duplicate_status}",
    )

    ignore(
      sim001_smoke_single_response(
        sim001_smoke_rpc(
          channel,
          advance_virtual_clock_path,
          sim001_clock_payload(50L),
        ),
        "AdvanceVirtualClock",
      ),
    )
    ignore(
      sim001_smoke_single_response(
        core003_smoke_rpc(
          channel,
          sim001_smoke_branch(),
          commit_path,
          core003_smoke_encode(sim001_server_time_commit()),
        ),
        "Commit server timestamp",
      ),
    )

    let auto_create = sim001_create_request("")
    let auto_create_response = sim001_smoke_single_response(
      core003_smoke_rpc(
        channel,
        sim001_smoke_branch(),
        create_document_path,
        core003_smoke_encode(auto_create),
      ),
      "CreateDocument auto ID",
    )
    let auto_document = core003_smoke_decode_document(auto_create_response)
    sim001_smoke_expect(
      auto_document.name.length() == sim001_parent().length() + 7 + 20,
      "auto document ID did not have the seeded 20-character shape",
    )

    let get_response = sim001_smoke_single_response(
      core003_smoke_rpc(
        channel,
        sim001_smoke_branch(),
        get_document_path,
        core003_smoke_encode(sim001_get_fixed_request()),
      ),
      "GetDocument fixed",
    )
    let fetched = core003_smoke_decode_document(get_response)
    match fetched.fields["serverTime"].value_type {
      @firestore.Value_ValueType::TimestampValue(timestamp) =>
        sim001_smoke_expect(
          timestamp ==
          timestamp_from_unix_millis(simulation_initial_clock_millis() + 53L),
          "server timestamp did not follow the branch virtual clock",
        )
      _ =>
        raise Failure::Failure("SIM-001 smoke: serverTime was not a timestamp")
    }

    ignore(
      sim001_smoke_single_response(
        core003_smoke_rpc(
          channel,
          sim001_smoke_branch(),
          begin_transaction_path,
          core003_smoke_encode(sim001_begin_transaction_request()),
        ),
        "BeginTransaction",
      ),
    )

    let log_bytes = sim001_smoke_single_response(
      sim001_smoke_rpc(channel, get_operation_log_path, b""),
      "GetOperationLog",
    )
    let state_before = sim001_smoke_single_response(
      sim001_smoke_rpc(channel, get_branch_state_path, b""),
      "GetBranchState before replay",
    )
    let replayed_log_bytes = sim001_smoke_single_response(
      sim001_smoke_rpc(channel, replay_operation_log_path, log_bytes),
      "ReplayOperationLog",
    )
    sim001_smoke_expect(
      replayed_log_bytes == log_bytes,
      "replayed response sequence differed from the recorded operation log",
    )
    let state_after = sim001_smoke_single_response(
      sim001_smoke_rpc(channel, get_branch_state_path, b""),
      "GetBranchState after replay",
    )
    sim001_smoke_expect(
      state_after == state_before,
      "branch state differed after operation log replay",
    )

    channel.close()
    pump.cancel()
    println("sim001-smoke status=ok")
  })
}
