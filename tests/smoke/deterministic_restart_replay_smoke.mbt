///|
/// Restart replay smoke. The record phase writes the branch
/// operation log, its state fingerprint bytes, and a frozen-main export. The
/// replay phase runs against a new emulator process seeded from that export.

///|
fn deterministic_restart_replay_branch() -> String {
  "deterministic-simulation-restart-replay"
}

///|
fn deterministic_restart_replay_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("deterministic restart replay smoke: \{message}")
  }
}

///|
fn deterministic_restart_replay_get_request(
  name : String,
) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  request
}

///|
async fn deterministic_restart_replay_rpc(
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
fn deterministic_restart_replay_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  deterministic_restart_replay_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  deterministic_restart_replay_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
async fn deterministic_restart_replay_write_file(
  path : String,
  bytes : Bytes,
) -> Unit {
  @fs.write_file(path, bytes[:], create_mode=CreateOrTruncate)
}

///|
async fn deterministic_restart_replay_record(
  channel : @net.MuxChannel,
  work_dir : String,
) -> Unit {
  let branch = deterministic_restart_replay_branch()
  production_strict_profile_set_profile(channel, "strict")
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        set_ttl_policy_path,
        encode_control_message(TtlPolicy::{
          collection_id: "items",
          field_path: "expiresAt",
        }),
      ),
      "SetTtlPolicy on mutable main",
    ),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        create_index_path,
        encode_control_message(production_strict_profile_smoke_index_request()),
      ),
      "CreateIndex on mutable main",
    ),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(2000L),
      ),
      "AdvanceVirtualClock on mutable main",
    ),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        create_document_path,
        document_crud_smoke_encode(
          deterministic_simulation_create_fixed_request(),
        ),
      ),
      "CreateDocument fixed",
    ),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(50L),
      ),
      "AdvanceVirtualClock",
    ),
  )
  production_strict_profile_set_pitr(channel, true)
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        commit_path,
        document_crud_smoke_encode(
          deterministic_simulation_server_time_commit(),
        ),
      ),
      "Commit server timestamp",
    ),
  )
  production_strict_profile_set_pitr(channel, false)
  let auto_create = deterministic_simulation_create_request("")
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        create_document_path,
        document_crud_smoke_encode(auto_create),
      ),
      "CreateDocument auto ID",
    ),
  )
  production_strict_profile_set_pitr(channel, true)

  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        set_ttl_policy_path,
        encode_control_message(TtlPolicy::{
          collection_id: "branchOnly",
          field_path: "expiresAt",
        }),
      ),
      "SetTtlPolicy recorded in branch operation log",
    ),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        create_index_path,
        encode_control_message(CreateIndexRequest::{
          collection_id: "users",
          all_descendants: false,
          fields: [
            production_strict_profile_smoke_index_field("state", false, false),
            production_strict_profile_smoke_index_field("age", false, false),
          ],
        }),
      ),
      "CreateIndex recorded in branch operation log",
    ),
  )

  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        branch,
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(strict_ttl_delete_delay_millis),
      ),
      "AdvanceVirtualClock across TTL cleanup",
    ),
  )
  let (expired_status, _, expired_message) = deterministic_restart_replay_rpc(
    channel,
    branch,
    get_document_path,
    document_crud_smoke_encode(
      deterministic_restart_replay_get_request(
        "projects/e2e/databases/(default)/documents/items/a-first-in-sort",
      ),
    ),
  )
  deterministic_restart_replay_expect(
    expired_status == @moonrpc.Status::NotFound.code(),
    "expired seed document returned status \{expired_status}: \{expired_message}",
  )

  let export_dir = work_dir + "/export"
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        export_main_path,
        @utf8.encode(export_dir),
      ),
      "ExportMain",
    ),
  )
  let log_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel, branch, get_operation_log_path, b"",
    ),
    "GetOperationLog",
  )
  let state_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel, branch, get_branch_state_path, b"",
    ),
    "GetBranchState",
  )
  deterministic_restart_replay_write_file(
    work_dir + "/operation-log.bin",
    log_bytes,
  )
  deterministic_restart_replay_write_file(
    work_dir + "/branch-state.bin",
    state_bytes,
  )
  deterministic_restart_replay_expect(
    @fs.exists(export_dir + "/firestore_export/firestore-emulator-indexes.json"),
    "ExportMain did not write composite index metadata",
  )
  deterministic_restart_replay_expect(
    @fs.exists(
      export_dir + "/firestore_export/firestore-emulator-ttl-policies.json",
    ),
    "ExportMain did not write TTL policy metadata",
  )
  println("DETERMINISTIC_RESTART_REPLAY_SMOKE_OK phase=record")
}

///|
async fn deterministic_restart_replay_replay(
  channel : @net.MuxChannel,
  work_dir : String,
) -> Unit {
  let branch = deterministic_restart_replay_branch()
  production_strict_profile_set_profile(channel, "strict")
  let ttl_policy_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel,
      "main",
      get_ttl_policy_path,
      encode_control_message(TtlPolicyKey::{ collection_id: "items", }),
    ),
    "GetTtlPolicy after restart import",
  )
  let ttl_policy : TtlPolicy = decode_control_message(ttl_policy_bytes)
  deterministic_restart_replay_expect(
    ttl_policy ==
    TtlPolicy::{ collection_id: "items", field_path: "expiresAt", },
    "restart import did not restore the main TTL policy",
  )
  let index_list_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(channel, "main", list_indexes_path, b""),
    "ListIndexes after restart import",
  )
  let index_list : CompositeIndexList = decode_control_message(index_list_bytes)
  let remaining_build = strict_composite_index_build_millis - 2000L
  let expected_ready = simulation_initial_clock_millis() + remaining_build
  deterministic_restart_replay_expect(
    index_list.indexes.length() == 1,
    "restart import did not restore exactly one main index",
  )
  deterministic_restart_replay_expect(
    index_list.indexes[0].state == "BUILDING" &&
    index_list.indexes[0].ready_at_virtual_millis == expected_ready,
    "restart import restored unexpected index build state: \{index_list.indexes[0].state} ready=\{index_list.indexes[0].ready_at_virtual_millis}",
  )
  let query_payload = structured_query_smoke_encode(
    production_strict_profile_smoke_composite_query(),
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(remaining_build - 2L),
      ),
      "AdvanceVirtualClock before imported index readiness",
    ),
  )
  let (building_status, _, building_message) = deterministic_restart_replay_rpc(
    channel, "main", run_query_path, query_payload,
  )
  deterministic_restart_replay_expect(
    building_status == @moonrpc.Status::FailedPrecondition.code() &&
    building_message.contains("still building"),
    "imported building index query returned status \{building_status}: \{building_message}",
  )
  ignore(
    deterministic_restart_replay_single_response(
      deterministic_restart_replay_rpc(
        channel,
        "main",
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(1L),
      ),
      "AdvanceVirtualClock to imported index readiness",
    ),
  )
  let (ready_status, _, ready_message) = deterministic_restart_replay_rpc(
    channel, "main", run_query_path, query_payload,
  )
  deterministic_restart_replay_expect(
    ready_status == 0,
    "imported ready index query failed with status \{ready_status}: \{ready_message}",
  )

  let log_bytes = @fs.read_file(work_dir + "/operation-log.bin").binary()
  let state_bytes = @fs.read_file(work_dir + "/branch-state.bin").binary()
  let replayed_log_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel, branch, replay_operation_log_path, log_bytes,
    ),
    "ReplayOperationLog after restart",
  )
  deterministic_restart_replay_expect(
    replayed_log_bytes == log_bytes,
    "replayed response sequence differed after process restart",
  )
  let replayed_state_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel, branch, get_branch_state_path, b"",
    ),
    "GetBranchState after restart replay",
  )
  deterministic_restart_replay_write_file(
    work_dir + "/replayed-branch-state.bin",
    replayed_state_bytes,
  )
  deterministic_restart_replay_expect(
    replayed_state_bytes == state_bytes,
    "state fingerprint differed after process restart replay",
  )
  let inherited_ttl_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel,
      branch,
      get_ttl_policy_path,
      encode_control_message(TtlPolicyKey::{ collection_id: "items", }),
    ),
    "GetTtlPolicy for inherited branch policy",
  )
  let inherited_ttl : TtlPolicy = decode_control_message(inherited_ttl_bytes)
  deterministic_restart_replay_expect(
    inherited_ttl == ttl_policy,
    "branch replay did not preserve the inherited main TTL policy",
  )
  let logged_ttl_bytes = deterministic_restart_replay_single_response(
    deterministic_restart_replay_rpc(
      channel,
      branch,
      get_ttl_policy_path,
      encode_control_message(TtlPolicyKey::{ collection_id: "branchOnly", }),
    ),
    "GetTtlPolicy for logged branch policy",
  )
  let logged_ttl : TtlPolicy = decode_control_message(logged_ttl_bytes)
  deterministic_restart_replay_expect(
    logged_ttl ==
    TtlPolicy::{ collection_id: "branchOnly", field_path: "expiresAt", },
    "branch replay did not reproduce the logged TTL policy",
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
  let (status, _, message) = deterministic_restart_replay_rpc(
    channel,
    branch,
    replay_operation_log_path,
    encode_operation_log(mismatched),
  )
  deterministic_restart_replay_expect(
    status == @moonrpc.Status::InvalidArgument.code(),
    "baseline mismatch returned status \{status}, expected INVALID_ARGUMENT",
  )
  deterministic_restart_replay_expect(
    message.contains("operation log baseline mismatch"),
    "baseline mismatch error was not explicit: \{message}",
  )
  println("DETERMINISTIC_RESTART_REPLAY_SMOKE_OK phase=replay")
}

///|
pub async fn run_deterministic_restart_replay_smoke(
  listen_addr : String,
  work_dir : String,
  phase : String,
) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @fs.mkdir(work_dir, recursive=true, allow_exist=true)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()
    if phase == "record" {
      deterministic_restart_replay_record(channel, work_dir)
    } else if phase == "replay" {
      deterministic_restart_replay_replay(channel, work_dir)
    } else {
      raise Failure::Failure(
        "deterministic restart replay smoke: unknown phase \{phase}",
      )
    }
    channel.close()
  })
}
