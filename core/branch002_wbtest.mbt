///|
test "branch control protobuf wire round trip" {
  let request = BranchInfo::{
    branch_id: "branch-a",
    parent_branch: "main",
    seed: 42L,
    fault_rules: ["abort-commit", "delay:10ms"],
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
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  store.create_branch("child", "main", 0L)
  let inherited = store.get_document(
    "child",
    core003_get_request(core003_alice()),
  )
  assert_eq(inherited.fields["score"], integer_value(1L))

  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["score"] = integer_value(9L)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  ignore(store.update_document("child", update, 2000L))
  assert_eq(
    store.get_document("child", core003_get_request(core003_alice())).fields["score"],
    integer_value(9L),
  )

  store.reset_branch("child", "main", 0L)
  assert_eq(
    store.get_document("child", core003_get_request(core003_alice())).fields["score"],
    integer_value(1L),
  )

  store.delete_branch("child")
  // In non-strict mode a later access lazily creates a fresh branch from main.
  assert_eq(
    store.get_document("child", core003_get_request(core003_alice())).fields["score"],
    integer_value(1L),
  )
}

///|
test "non-main explicit parent is snapshotted independently" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "main",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  store.create_branch("parent", "main", 0L)

  let parent_update_input : @firestore.Document = Default::default()
  parent_update_input.name = core003_alice()
  parent_update_input.fields["score"] = integer_value(5L)
  let parent_update : @firestore.UpdateDocumentRequest = Default::default()
  parent_update.document = Some(parent_update_input)
  ignore(store.update_document("parent", parent_update, 2000L))

  store.create_branch("child", "parent", 0L)
  assert_eq(
    store.get_document("child", core003_get_request(core003_alice())).fields["score"],
    integer_value(5L),
  )

  parent_update_input.fields["score"] = integer_value(6L)
  parent_update.document = Some(parent_update_input)
  ignore(store.update_document("parent", parent_update, 3000L))
  assert_eq(
    store.get_document("child", core003_get_request(core003_alice())).fields["score"],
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
    sim001_create_request(""),
    1000L,
  )
  let second = store.create_document(
    "seeded-b",
    sim001_create_request(""),
    1000L,
  )
  assert_eq(first.name, second.name)

  store.reset_branch("seeded-a", "main", 77L)
  let replayed = store.create_document(
    "seeded-a",
    sim001_create_request(""),
    1000L,
  )
  assert_eq(replayed.name, first.name)
}

///|
async test "explicit seed is recorded and used by operation log replay" {
  let store = DocumentStore::new()
  let branch = "branch002-explicit-replay-seed"
  store.create_branch(branch, "main", 77L)
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(sim001_create_request("")),
  )
  assert_eq(created.status, 0)
  let log = store.operation_log(branch)
  assert_eq(log.seed, 77L)
  let state_before = store.encode_branch_state(branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_store.replay_operation_log(log)
  assert_eq(replayed, log.entries)
  assert_eq(replay_store.encode_branch_state(branch), state_before)
}
