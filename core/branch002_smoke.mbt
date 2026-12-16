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
fn branch002_create_request(
  branch : String,
  parent : String,
  ttl_seconds : Int64,
) -> BranchInfo {
  BranchInfo::{
    branch_id: branch,
    parent_branch: parent,
    seed: 42L,
    fault_rules: ["abort-before-commit"],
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
      created.fault_rules == ["abort-before-commit"],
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
    @async.sleep(1300)
    branch002_expect(
      branch002_find(branch002_list(channel), "branch002-ttl") is None,
      "TTL branch was not automatically discarded",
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
          info.fault_rules == ["abort-before-commit"],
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
