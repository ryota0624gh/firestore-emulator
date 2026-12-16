///|
fn branch_control_lifecycle_wire_fault_rule(action : String) -> BranchFaultRule {
  let rule : BranchFaultRule = Default::default()
  rule.rpc = "GetDocument"
  rule.collection = "missing"
  rule.first = 1
  rule.action = action
  rule.message = "wire fault"
  rule
}

///|
test "branch control protobuf wire round trip" {
  let zero_probability : @wellknown.DoubleValue = Default::default()
  zero_probability.value = 0.0
  let probability_rule = branch_control_lifecycle_wire_fault_rule("unavailable")
  probability_rule.probability = Some(zero_probability)
  let request = BranchInfo::{
    branch_id: "branch-a",
    parent_branch: "main",
    seed: 42L,
    fault_rules: [
      branch_control_lifecycle_wire_fault_rule("aborted"),
      probability_rule,
    ],
    idle_ttl_seconds: 30L,
    created_at_unix_ms: 1000L,
    last_accessed_at_unix_ms: 2000L,
    explicit: true,
  }
  let decoded : BranchInfo = decode_control_message(
    encode_control_message(request),
  )
  assert_eq(decoded, request)

  let list : BranchList = Default::default()
  list.branches.push(request)
  let decoded_list : BranchList = decode_control_message(
    encode_control_message(list),
  )
  assert_eq(decoded_list, list)

  let strict = StrictMode::{ enabled: true, }
  let decoded_strict : StrictMode = decode_control_message(
    encode_control_message(strict),
  )
  assert_eq(decoded_strict, strict)
}

///|
test "explicit branch create reset and delete snapshot parent state" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "main",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  store.create_branch("child", "main", 0L)
  let inherited = store.get_document(
    "child",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(inherited.fields["score"], integer_value(1L))

  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
  update_input.fields["score"] = integer_value(9L)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  ignore(store.update_document("child", update, 2000L))
  assert_eq(
    store.get_document(
      "child",
      document_crud_get_request(document_crud_alice()),
    ).fields["score"],
    integer_value(9L),
  )

  store.reset_branch("child", "main", 0L)
  assert_eq(
    store.get_document(
      "child",
      document_crud_get_request(document_crud_alice()),
    ).fields["score"],
    integer_value(1L),
  )

  store.delete_branch("child")
  // In non-strict mode a later access lazily creates a fresh branch from main.
  assert_eq(
    store.get_document(
      "child",
      document_crud_get_request(document_crud_alice()),
    ).fields["score"],
    integer_value(1L),
  )
}

///|
test "non-main explicit parent is snapshotted independently" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "main",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  store.create_branch("parent", "main", 0L)

  let parent_update_input : @firestore.Document = Default::default()
  parent_update_input.name = document_crud_alice()
  parent_update_input.fields["score"] = integer_value(5L)
  let parent_update : @firestore.UpdateDocumentRequest = Default::default()
  parent_update.document = Some(parent_update_input)
  ignore(store.update_document("parent", parent_update, 2000L))

  store.create_branch("child", "parent", 0L)
  assert_eq(
    store.get_document(
      "child",
      document_crud_get_request(document_crud_alice()),
    ).fields["score"],
    integer_value(5L),
  )

  parent_update_input.fields["score"] = integer_value(6L)
  parent_update.document = Some(parent_update_input)
  ignore(store.update_document("parent", parent_update, 3000L))
  assert_eq(
    store.get_document(
      "child",
      document_crud_get_request(document_crud_alice()),
    ).fields["score"],
    integer_value(5L),
  )
}

///|
test "explicit seed controls the branch random sequence across reset" {
  let store = DocumentStore::new()
  store.create_branch("seeded-a", "main", 77L)
  store.create_branch("seeded-b", "main", 77L)
  let first = store.create_document(
    "seeded-a",
    deterministic_simulation_create_request(""),
    1000L,
  )
  let second = store.create_document(
    "seeded-b",
    deterministic_simulation_create_request(""),
    1000L,
  )
  assert_eq(first.name, second.name)

  store.reset_branch("seeded-a", "main", 77L)
  let replayed = store.create_document(
    "seeded-a",
    deterministic_simulation_create_request(""),
    1000L,
  )
  assert_eq(replayed.name, first.name)
}

///|
async test "explicit seed is recorded and used by operation log replay" {
  let store = DocumentStore::new()
  let branch = "branch-control-lifecycle-explicit-replay-seed"
  store.create_branch(branch, "main", 77L)
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_request("")),
  )
  assert_eq(created.status, 0)
  let log = operation_log(store, branch)
  assert_eq(log.seed, 77L)
  let state_before = encode_branch_state(store, branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log)
  assert_eq(replayed, log.entries)
  assert_eq(encode_branch_state(replay_store, branch), state_before)
}

///|
fn branch_control_lifecycle_missing_get_payload() -> Bytes raise {
  document_crud_smoke_encode(fault_injection_get_request("missing", "doc"))
}

///|
async test "branch-scoped fault rules are isolated and lifecycle resets hit counters" {
  let rule = fault_injection_rule(
    "",
    "GetDocument",
    "missing",
    "",
    1,
    0,
    1.0,
    FaultAction::UnavailableRpc,
    0,
  )
  let store = DocumentStore::new()
  let branch = "branch-control-lifecycle-fault-owner"
  store.create_branch_with_fault_rules(branch, "main", 42L, [rule])
  let payload = branch_control_lifecycle_missing_get_payload()

  let first = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  let second = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  assert_eq(first.status, @moonrpc.Status::Unavailable.code())
  assert_eq(second.status, @moonrpc.Status::NotFound.code())
  let other = execute_simulation_rpc_async(
    store, "branch-control-lifecycle-fault-other", get_document_path, payload,
  )
  assert_eq(other.status, @moonrpc.Status::NotFound.code())

  store.create_branch_with_fault_rules(
    "branch-control-lifecycle-fault-child",
    branch,
    42L,
    [],
  )
  let child = execute_simulation_rpc_async(
    store, "branch-control-lifecycle-fault-child", get_document_path, payload,
  )
  assert_eq(child.status, @moonrpc.Status::NotFound.code())

  store.reset_branch_with_fault_rules(branch, "main", 42L, [rule])
  let after_reset = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  assert_eq(after_reset.status, @moonrpc.Status::Unavailable.code())

  store.delete_branch(branch)
  let lazy_after_delete = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  assert_eq(lazy_after_delete.status, @moonrpc.Status::NotFound.code())

  // The probe above lazily materialized a rule-less branch. Remove that state
  // before exercising the explicit recreate path, as the router's TTL delete
  // does when no lazy access intervenes.
  store.delete_branch(branch)
  store.create_branch_with_fault_rules(branch, "main", 42L, [rule])
  let recreated = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  assert_eq(recreated.status, @moonrpc.Status::Unavailable.code())
}

///|
async test "scenario fault rules evaluate before branch-scoped rules deterministically" {
  let scenario_rule = fault_injection_rule(
    "",
    "GetDocument",
    "missing",
    "",
    1,
    0,
    1.0,
    FaultAction::AbortRpc,
    0,
  )
  let branch_rule = fault_injection_rule(
    "",
    "GetDocument",
    "missing",
    "",
    1,
    0,
    1.0,
    FaultAction::UnavailableRpc,
    0,
  )
  let store = DocumentStore::new_with_fault_rules([scenario_rule])
  let branch = "branch-control-lifecycle-fault-order"
  store.create_branch_with_fault_rules(branch, "main", 42L, [branch_rule])
  let payload = branch_control_lifecycle_missing_get_payload()

  let first = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  let second = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  let third = execute_simulation_rpc_async(
    store, branch, get_document_path, payload,
  )
  assert_eq(first.status, @moonrpc.Status::Aborted.code())
  assert_eq(second.status, @moonrpc.Status::Unavailable.code())
  assert_eq(third.status, @moonrpc.Status::NotFound.code())

  let log = operation_log(store, branch)
  let replayed = replay_operation_log(store, log)
  assert_eq(replayed, log.entries)
}

///|
async test "branch control rejects a contradictory fault rule branch selector" {
  let store = DocumentStore::new()
  let rule = branch_control_lifecycle_wire_fault_rule("unavailable")
  rule.branch = "another-branch"
  let request = BranchInfo::{
    branch_id: "branch-control-lifecycle-invalid-fault",
    parent_branch: "main",
    seed: 42L,
    fault_rules: [rule],
    idle_ttl_seconds: 0L,
    created_at_unix_ms: 0L,
    last_accessed_at_unix_ms: 0L,
    explicit: false,
  }
  let outcome = execute_simulation_rpc_async(
    store,
    "branch-control-lifecycle-invalid-fault",
    create_branch_path,
    encode_control_message(request),
  )
  assert_eq(outcome.status, @moonrpc.Status::InvalidArgument.code())
  assert_true(outcome.message.contains("conflicts with the owning branch"))
}
