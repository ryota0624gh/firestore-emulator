///|
/// SIM-001-followup restart replay smoke. The record phase writes the branch
/// operation log, its state fingerprint bytes, and a frozen-main export. The
/// replay phase runs against a new emulator process seeded from that export.

///|
fn sim001_restart_branch() -> String {
  "sim001-restart-replay"
}

///|
fn sim001_restart_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("SIM-001 restart smoke: \{message}")
  }
}

///|
async fn sim001_restart_rpc(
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
fn sim001_restart_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  sim001_restart_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  sim001_restart_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
async fn sim001_restart_write_file(path : String, bytes : Bytes) -> Unit {
  @fs.write_file(path, bytes[:], create_mode=CreateOrTruncate)
}

///|
async fn sim001_restart_record(
  channel : @net.MuxChannel,
  work_dir : String,
) -> Unit {
  let branch = sim001_restart_branch()
  strict001_set_profile(channel, "strict")
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        "main",
        create_index_path,
        encode_control_message(strict001_smoke_index_request()),
      ),
      "CreateIndex on mutable main",
    ),
  )
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        sim001_clock_payload(2000L),
      ),
      "AdvanceVirtualClock on mutable main",
    ),
  )
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        branch,
        create_document_path,
        core003_smoke_encode(sim001_create_fixed_request()),
      ),
      "CreateDocument fixed",
    ),
  )
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        branch,
        advance_virtual_clock_path,
        sim001_clock_payload(50L),
      ),
      "AdvanceVirtualClock",
    ),
  )
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        branch,
        commit_path,
        core003_smoke_encode(sim001_server_time_commit()),
      ),
      "Commit server timestamp",
    ),
  )
  let auto_create = sim001_create_request("")
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        branch,
        create_document_path,
        core003_smoke_encode(auto_create),
      ),
      "CreateDocument auto ID",
    ),
  )

  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        branch,
        create_index_path,
        encode_control_message(CreateIndexRequest::{
          collection_id: "users",
          all_descendants: false,
          fields: [
            strict001_smoke_index_field("state", false, false),
            strict001_smoke_index_field("age", false, false),
          ],
        }),
      ),
      "CreateIndex recorded in branch operation log",
    ),
  )

  let export_dir = work_dir + "/export"
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        "main",
        export_main_path,
        @utf8.encode(export_dir),
      ),
      "ExportMain",
    ),
  )
  let log_bytes = sim001_restart_single_response(
    sim001_restart_rpc(channel, branch, get_operation_log_path, b""),
    "GetOperationLog",
  )
  let state_bytes = sim001_restart_single_response(
    sim001_restart_rpc(channel, branch, get_branch_state_path, b""),
    "GetBranchState",
  )
  sim001_restart_write_file(work_dir + "/operation-log.bin", log_bytes)
  sim001_restart_write_file(work_dir + "/branch-state.bin", state_bytes)
  sim001_restart_expect(
    @fs.exists(export_dir + "/firestore_export/firestore-emulator-indexes.json"),
    "ExportMain did not write composite index metadata",
  )
  println("SIM001_RESTART_SMOKE_OK phase=record")
}

///|
async fn sim001_restart_replay(
  channel : @net.MuxChannel,
  work_dir : String,
) -> Unit {
  let branch = sim001_restart_branch()
  strict001_set_profile(channel, "strict")
  let index_list_bytes = sim001_restart_single_response(
    sim001_restart_rpc(channel, "main", list_indexes_path, b""),
    "ListIndexes after restart import",
  )
  let index_list : CompositeIndexList = decode_control_message(index_list_bytes)
  let remaining_build = strict_composite_index_build_millis - 2000L
  let expected_ready = simulation_initial_clock_millis() + remaining_build
  sim001_restart_expect(
    index_list.indexes.length() == 1,
    "restart import did not restore exactly one main index",
  )
  sim001_restart_expect(
    index_list.indexes[0].state == "BUILDING" &&
    index_list.indexes[0].ready_at_virtual_millis == expected_ready,
    "restart import restored unexpected index build state: \{index_list.indexes[0].state} ready=\{index_list.indexes[0].ready_at_virtual_millis}",
  )
  let query_payload = core004_smoke_encode(strict001_smoke_composite_query())
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        sim001_clock_payload(remaining_build - 2L),
      ),
      "AdvanceVirtualClock before imported index readiness",
    ),
  )
  let (building_status, _, building_message) = sim001_restart_rpc(
    channel, "main", run_query_path, query_payload,
  )
  sim001_restart_expect(
    building_status == @moonrpc.Status::FailedPrecondition.code() &&
    building_message.contains("still building"),
    "imported building index query returned status \{building_status}: \{building_message}",
  )
  ignore(
    sim001_restart_single_response(
      sim001_restart_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        sim001_clock_payload(1L),
      ),
      "AdvanceVirtualClock to imported index readiness",
    ),
  )
  let (ready_status, _, ready_message) = sim001_restart_rpc(
    channel, "main", run_query_path, query_payload,
  )
  sim001_restart_expect(
    ready_status == 0,
    "imported ready index query failed with status \{ready_status}: \{ready_message}",
  )

  let log_bytes = @fs.read_file(work_dir + "/operation-log.bin").binary()
  let state_bytes = @fs.read_file(work_dir + "/branch-state.bin").binary()
  let replayed_log_bytes = sim001_restart_single_response(
    sim001_restart_rpc(channel, branch, replay_operation_log_path, log_bytes),
    "ReplayOperationLog after restart",
  )
  sim001_restart_expect(
    replayed_log_bytes == log_bytes,
    "replayed response sequence differed after process restart",
  )
  let replayed_state_bytes = sim001_restart_single_response(
    sim001_restart_rpc(channel, branch, get_branch_state_path, b""),
    "GetBranchState after restart replay",
  )
  sim001_restart_write_file(
    work_dir + "/replayed-branch-state.bin",
    replayed_state_bytes,
  )
  sim001_restart_expect(
    replayed_state_bytes == state_bytes,
    "state fingerprint differed after process restart replay",
  )

  let decoded = decode_operation_log(log_bytes)
  let mismatched = OperationLog::{
    branch: decoded.branch,
    seed: decoded.seed,
    initial_clock_millis: decoded.initial_clock_millis,
    baseline_kind: decoded.baseline_kind,
    baseline_fingerprint: decoded.baseline_fingerprint + "-mismatch",
    baseline_snapshot: decoded.baseline_snapshot,
    entries: decoded.entries,
  }
  let (status, _, message) = sim001_restart_rpc(
    channel,
    branch,
    replay_operation_log_path,
    encode_operation_log(mismatched),
  )
  sim001_restart_expect(
    status == @moonrpc.Status::InvalidArgument.code(),
    "baseline mismatch returned status \{status}, expected INVALID_ARGUMENT",
  )
  sim001_restart_expect(
    message.contains("operation log baseline mismatch"),
    "baseline mismatch error was not explicit: \{message}",
  )
  println("SIM001_RESTART_SMOKE_OK phase=replay")
}

///|
pub async fn run_sim001_restart_smoke(
  listen_addr : String,
  work_dir : String,
  phase : String,
) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @fs.mkdir(work_dir, recursive=true, allow_exist=true)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()
    if phase == "record" {
      sim001_restart_record(channel, work_dir)
    } else if phase == "replay" {
      sim001_restart_replay(channel, work_dir)
    } else {
      raise Failure::Failure("SIM-001 restart smoke: unknown phase \{phase}")
    }
    channel.close()
  })
}
