///|
fn branch002_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("BRANCH-002 smoke: \{message}")
  }
}

///|
async fn branch002_control_rpc(
  channel : @net.MuxChannel,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(path, payload, timeout_millis=3000)
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
async fn branch002_control_unary(
  channel : @net.MuxChannel,
  path : String,
  payload : Bytes,
) -> Bytes {
  let (status, messages, message) = branch002_control_rpc(
    channel, path, payload,
  )
  branch002_expect(
    status == 0,
    "\{path} failed with status \{status}: \{message}",
  )
  branch002_expect(messages.length() == 1, "\{path} returned no response")
  messages[0]
}

///|
fn branch002_key(branch : String) -> BranchKey {
  BranchKey::{ branch_id: branch, }
}

///|
fn branch002_metadata_fault_rule() -> BranchFaultRule {
  let rule : BranchFaultRule = Default::default()
  rule.rpc = "RunQuery"
  rule.first = 1
  rule.action = "unavailable"
  rule.message = "branch002 metadata rule"
  rule
}

///|
fn branch002_get_fault_rule(first : Int32) -> BranchFaultRule {
  let rule : BranchFaultRule = Default::default()
  rule.rpc = "GetDocument"
  rule.collection = "missing"
  rule.first = first
  rule.action = "unavailable"
  rule.message = "branch002 injected get"
  rule
}

///|
fn branch002_create_request(
  branch : String,
  parent : String,
  ttl_seconds : Int64,
) -> BranchInfo {
  BranchInfo::{
    branch_id: branch,
    parent_branch: parent,
    seed: 42L,
    fault_rules: [branch002_metadata_fault_rule()],
    idle_ttl_seconds: ttl_seconds,
    created_at_unix_ms: 0L,
    last_accessed_at_unix_ms: 0L,
    explicit: false,
  }
}

///|
fn branch002_find(list : BranchList, branch_id : String) -> BranchInfo? {
  for branch in list.branches {
    if branch.branch_id == branch_id {
      return Some(branch)
    }
  }
  None
}

///|
async fn branch002_list(channel : @net.MuxChannel) -> BranchList {
  decode_control_message(
    branch002_control_unary(channel, list_branches_path, b""),
  )
}

///|
async fn branch002_set_strict(
  channel : @net.MuxChannel,
  enabled : Bool,
) -> Unit {
  let strict = StrictMode::{ enabled, }
  let response : StrictMode = decode_control_message(
    branch002_control_unary(
      channel,
      set_strict_mode_path,
      encode_control_message(strict),
    ),
  )
  branch002_expect(response.enabled == enabled, "strict mode response mismatch")
}

///|
fn branch002_increment_commit(
  document_id : String,
  amount : Int64,
) -> @firestore.CommitRequest {
  let increment : @firestore.DocumentTransform_FieldTransform = Default::default()
  increment.field_path = "score"
  increment.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
    integer_value(amount),
  )
  let transform : @firestore.DocumentTransform = Default::default()
  transform.document = branch001_smoke_document_name(document_id)
  transform.field_transforms.push(increment)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Transform(transform)
  let request : @firestore.CommitRequest = Default::default()
  request.database = core003_smoke_database()
  request.writes.push(write)
  request
}

///|
async fn branch002_branch_single(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
  operation : String,
) -> Bytes {
  let (status, messages, message) = core003_smoke_rpc(
    channel, branch, path, payload,
  )
  branch002_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{message}",
  )
  branch002_expect(messages.length() == 1, "\{operation} returned no response")
  messages[0]
}

///|
/// End-to-end BRANCH-002 smoke check. It exercises the control service through
/// the same plaintext gRPC endpoint as Firestore RPCs, then verifies header
/// access, parent snapshots, reset, strict rejection, delete, list, and TTL.
pub async fn run_branch002_smoke(listen_addr : String) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    // The shared CI router may already have run BRANCH-001 and frozen main.
    // Reuse that baseline when present; seed it only on a fresh standalone run.
    let shared_get = branch001_smoke_get_request("shared")
    let mut existing_status = @moonrpc.Status::Unavailable.code()
    for _ in 0..<100 {
      let (status, _, _) = core003_smoke_rpc(
        channel,
        "main",
        get_document_path,
        core003_smoke_encode(shared_get),
      )
      existing_status = status
      if status != @moonrpc.Status::Unavailable.code() {
        break
      }
      @async.sleep(20)
    }
    if existing_status == @moonrpc.Status::NotFound.code() {
      let seed = branch001_smoke_create_request("shared", 7L)
      let (seed_status, _, seed_message) = core003_smoke_rpc(
        channel,
        "main",
        create_document_path,
        core003_smoke_encode(seed),
      )
      branch002_expect(
        seed_status == 0,
        "main seed CreateDocument failed with status \{seed_status}: \{seed_message}",
      )
    } else {
      branch002_expect(
        existing_status == 0,
        "main baseline read failed with status \{existing_status}",
      )
    }

    let create = branch002_create_request("branch002-explicit", "main", 0L)
    let created : BranchInfo = decode_control_message(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(create),
      ),
    )
    branch002_expect(created.explicit, "created branch is not marked explicit")
    branch002_expect(created.seed == 42L, "fixed seed was not returned")
    branch002_expect(
      created.fault_rules == [branch002_metadata_fault_rule()],
      "fault rules were not returned",
    )

    let frozen_create = branch001_smoke_create_request("after-freeze", 1L)
    let (frozen_status, _, frozen_message) = core003_smoke_rpc(
      channel,
      "main",
      create_document_path,
      core003_smoke_encode(frozen_create),
    )
    branch002_expect(
      frozen_status == @moonrpc.Status::FailedPrecondition.code(),
      "write to frozen main returned status \{frozen_status}: \{frozen_message}",
    )

    let inherited = branch001_smoke_get_score(
      channel, "branch002-explicit", "shared",
    )
    branch002_expect(
      inherited == integer_value(7L),
      "explicit branch did not inherit the main baseline",
    )

    let update = branch001_smoke_score_update("shared", 55L)
    let (update_status, _, update_message) = core003_smoke_rpc(
      channel,
      "branch002-explicit",
      update_document_path,
      core003_smoke_encode(update),
    )
    branch002_expect(
      update_status == 0,
      "explicit branch update failed with status \{update_status}: \{update_message}",
    )
    let reset_response : BranchInfo = decode_control_message(
      branch002_control_unary(
        channel,
        reset_branch_path,
        encode_control_message(branch002_key("branch002-explicit")),
      ),
    )
    branch002_expect(
      reset_response.branch_id == "branch002-explicit",
      "reset response branch_id mismatch",
    )
    let after_reset = branch001_smoke_get_score(
      channel, "branch002-explicit", "shared",
    )
    branch002_expect(
      after_reset == integer_value(7L),
      "reset did not restore the parent snapshot",
    )

    let fault_create = branch002_create_request("branch002-fault", "main", 0L)
    fault_create.fault_rules = [branch002_get_fault_rule(1)]
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(fault_create),
      ),
    )
    let missing_payload = core003_smoke_encode(
      fault001_get_request("missing", "doc"),
    )
    let (fault_first_status, _, fault_first_message) = core003_smoke_rpc(
      channel, "branch002-fault", get_document_path, missing_payload,
    )
    branch002_expect(
      fault_first_status == @moonrpc.Status::Unavailable.code(),
      "branch-scoped fault first GetDocument returned status \{fault_first_status}: \{fault_first_message}",
    )
    let (fault_second_status, _, fault_second_message) = core003_smoke_rpc(
      channel, "branch002-fault", get_document_path, missing_payload,
    )
    branch002_expect(
      fault_second_status == @moonrpc.Status::NotFound.code(),
      "branch-scoped fault second GetDocument returned status \{fault_second_status}: \{fault_second_message}",
    )
    let (fault_other_status, _, fault_other_message) = core003_smoke_rpc(
      channel, "branch002-explicit", get_document_path, missing_payload,
    )
    branch002_expect(
      fault_other_status == @moonrpc.Status::NotFound.code(),
      "branch-scoped fault affected another branch: status \{fault_other_status}: \{fault_other_message}",
    )
    let fault_log = branch002_branch_single(
      channel, "branch002-fault", get_operation_log_path, b"", "fault GetOperationLog",
    )
    let fault_state_before = branch002_branch_single(
      channel, "branch002-fault", get_branch_state_path, b"", "fault GetBranchState before replay",
    )
    let fault_replayed_log = branch002_branch_single(
      channel, "branch002-fault", replay_operation_log_path, fault_log, "fault ReplayOperationLog",
    )
    branch002_expect(
      fault_replayed_log == fault_log,
      "branch-scoped fault replayed response sequence differed",
    )
    let fault_state_after = branch002_branch_single(
      channel, "branch002-fault", get_branch_state_path, b"", "fault GetBranchState after replay",
    )
    branch002_expect(
      fault_state_after == fault_state_before,
      "branch-scoped fault replay state fingerprint differed",
    )

    let parent_create = branch002_create_request("branch002-parent", "main", 0L)
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(parent_create),
      ),
    )
    let parent_update = branch001_smoke_score_update("shared", 33L)
    let (parent_update_status, _, parent_update_message) = core003_smoke_rpc(
      channel,
      "branch002-parent",
      update_document_path,
      core003_smoke_encode(parent_update),
    )
    branch002_expect(
      parent_update_status == 0,
      "parent update failed with status \{parent_update_status}: \{parent_update_message}",
    )
    let child_create = branch002_create_request(
      "branch002-child", "branch002-parent", 0L,
    )
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(child_create),
      ),
    )
    let child_score = branch001_smoke_get_score(
      channel, "branch002-child", "shared",
    )
    branch002_expect(
      child_score == integer_value(33L),
      "child did not snapshot its explicit parent",
    )

    // The child replay baseline must stay at the create-time parent snapshot
    // even after the parent advances. Incrementing the inherited score makes
    // an incorrect live-parent baseline visible in the replayed result.
    let post_create_parent_update = branch001_smoke_score_update("shared", 44L)
    let (post_create_status, _, post_create_message) = core003_smoke_rpc(
      channel,
      "branch002-parent",
      update_document_path,
      core003_smoke_encode(post_create_parent_update),
    )
    branch002_expect(
      post_create_status == 0,
      "post-create parent update failed with status \{post_create_status}: \{post_create_message}",
    )
    let (increment_status, _, increment_message) = core003_smoke_rpc(
      channel,
      "branch002-child",
      commit_path,
      core003_smoke_encode(branch002_increment_commit("shared", 2L)),
    )
    branch002_expect(
      increment_status == 0,
      "child increment commit failed with status \{increment_status}: \{increment_message}",
    )
    branch002_expect(
      branch001_smoke_get_score(channel, "branch002-child", "shared") ==
      integer_value(35L),
      "child increment did not use the create-time parent snapshot",
    )
    let child_log = branch002_branch_single(
      channel, "branch002-child", get_operation_log_path, b"", "child GetOperationLog",
    )
    let child_state_before = branch002_branch_single(
      channel, "branch002-child", get_branch_state_path, b"", "child GetBranchState before replay",
    )
    let child_replayed_log = branch002_branch_single(
      channel, "branch002-child", replay_operation_log_path, child_log, "child ReplayOperationLog",
    )
    branch002_expect(
      child_replayed_log == child_log,
      "mutable-parent replayed response sequence differed",
    )
    let child_state_after = branch002_branch_single(
      channel, "branch002-child", get_branch_state_path, b"", "child GetBranchState after replay",
    )
    branch002_expect(
      child_state_after == child_state_before,
      "mutable-parent replay state fingerprint differed",
    )

    branch002_set_strict(channel, true)
    let strict_response : StrictMode = decode_control_message(
      branch002_control_unary(channel, get_strict_mode_path, b""),
    )
    branch002_expect(strict_response.enabled, "strict mode was not enabled")

    let typo_get = branch001_smoke_get_request("shared")
    let (typo_status, _, typo_message) = core003_smoke_rpc(
      channel,
      "branch002-typo",
      get_document_path,
      core003_smoke_encode(typo_get),
    )
    branch002_expect(
      typo_status == @moonrpc.Status::NotFound.code() &&
      typo_message.contains("not explicitly created"),
      "strict typo access returned status \{typo_status}: \{typo_message}",
    )
    let explicit_after_strict = branch001_smoke_get_score(
      channel, "branch002-explicit", "shared",
    )
    branch002_expect(
      explicit_after_strict == integer_value(7L),
      "explicit branch was not accessible in strict mode",
    )

    let ttl_create = branch002_create_request("branch002-ttl", "main", 1L)
    ttl_create.fault_rules = [branch002_get_fault_rule(1)]
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(ttl_create),
      ),
    )
    branch002_expect(
      branch002_find(branch002_list(channel), "branch002-ttl") is Some(_),
      "TTL branch missing from initial list",
    )
    let (ttl_first_status, _, ttl_first_message) = core003_smoke_rpc(
      channel, "branch002-ttl", get_document_path, missing_payload,
    )
    branch002_expect(
      ttl_first_status == @moonrpc.Status::Unavailable.code(),
      "TTL branch fault first GetDocument returned status \{ttl_first_status}: \{ttl_first_message}",
    )
    @async.sleep(1300)
    branch002_expect(
      branch002_find(branch002_list(channel), "branch002-ttl") is None,
      "TTL branch was not automatically discarded",
    )
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(ttl_create),
      ),
    )
    let (ttl_recreated_status, _, ttl_recreated_message) = core003_smoke_rpc(
      channel, "branch002-ttl", get_document_path, missing_payload,
    )
    branch002_expect(
      ttl_recreated_status == @moonrpc.Status::Unavailable.code(),
      "recreated TTL branch did not restart its fault hit counter: status \{ttl_recreated_status}: \{ttl_recreated_message}",
    )

    let listed = branch002_list(channel)
    let listed_explicit = branch002_find(listed, "branch002-explicit")
    branch002_expect(
      listed_explicit is Some(_),
      "explicit branch missing from list",
    )
    match listed_explicit {
      Some(info) => {
        branch002_expect(info.seed == 42L, "listed seed mismatch")
        branch002_expect(
          info.fault_rules == [branch002_metadata_fault_rule()],
          "listed fault rules mismatch",
        )
      }
      None => ()
    }

    ignore(
      branch002_control_unary(
        channel,
        delete_branch_path,
        encode_control_message(branch002_key("branch002-explicit")),
      ),
    )
    let (deleted_status, _, deleted_message) = core003_smoke_rpc(
      channel,
      "branch002-explicit",
      get_document_path,
      core003_smoke_encode(typo_get),
    )
    branch002_expect(
      deleted_status == @moonrpc.Status::NotFound.code() &&
      deleted_message.contains("not explicitly created"),
      "deleted strict branch access returned status \{deleted_status}: \{deleted_message}",
    )

    branch002_set_strict(channel, false)
    channel.close()
    pump.cancel()
    println("branch002-smoke status=ok strict=verified ttl=verified")
  })
}
