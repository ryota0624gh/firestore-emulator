///|
fn fault001_rule(
  branch : String,
  rpc : String,
  collection : String,
  document_path : String,
  first : Int32,
  every : Int32,
  probability : Double,
  action : FaultAction,
  delay_millis : Int32,
) -> FaultRule {
  FaultRule::{
    branch,
    rpc,
    collection,
    document_path,
    first,
    every,
    probability,
    action,
    delay_millis,
    message: "fault001 injected",
  }
}

///|
test "fault scenario JSON parses targets, conditions, and actions" {
  let rules = parse_fault_scenario(
    (
      #|{"rules":[{"branch":"branch-a","rpc":"GetDocument","collection":"users","documentPath":"users/alice","first":2,"every":3,"probability":0.5,"action":"deadlineExceeded","delayMs":7,"message":"slow then dead"}]}
    ),
  )
  assert_eq(rules.length(), 1)
  let rule = rules[0]
  assert_eq(rule.branch, "branch-a")
  assert_eq(rule.rpc, "GetDocument")
  assert_eq(rule.collection, "users")
  assert_eq(rule.document_path, "users/alice")
  assert_eq(rule.first, 2)
  assert_eq(rule.every, 3)
  assert_eq(rule.probability, 0.5)
  assert_eq(rule.action, FaultAction::DeadlineExceededRpc)
  assert_eq(rule.delay_millis, 7)
  assert_eq(rule.message, "slow then dead")
}

///|
async test "first-N rule injects UNAVAILABLE only for the targeted branch and collection" {
  let rules = [
    fault001_rule(
      "fault001-first",
      "GetDocument",
      "missing",
      "",
      1,
      0,
      1.0,
      FaultAction::UnavailableRpc,
      0,
    ),
  ]
  let store = DocumentStore::new_with_fault_rules(rules)
  let same_store = DocumentStore::new_with_fault_rules(rules)
  let payload = core003_smoke_encode(fault001_get_request("missing", "doc"))

  let first = execute_simulation_rpc_async(
    store, "fault001-first", get_document_path, payload,
  )
  let second = execute_simulation_rpc_async(
    store, "fault001-first", get_document_path, payload,
  )
  assert_eq(first.status, @moonrpc.Status::Unavailable.code())
  assert_eq(second.status, @moonrpc.Status::NotFound.code())

  let repeated_first = execute_simulation_rpc_async(
    same_store, "fault001-first", get_document_path, payload,
  )
  let repeated_second = execute_simulation_rpc_async(
    same_store, "fault001-first", get_document_path, payload,
  )
  assert_eq(repeated_first.status, first.status)
  assert_eq(repeated_second.status, second.status)

  let other_branch = execute_simulation_rpc_async(
    store, "fault001-other", get_document_path, payload,
  )
  assert_eq(other_branch.status, @moonrpc.Status::NotFound.code())
}

///|
async test "every-k rule and seeded probability reproduce with a fixed branch seed" {
  let every_rules = [
    fault001_rule(
      "fault001-every",
      "GetDocument",
      "",
      "",
      0,
      2,
      1.0,
      FaultAction::AbortRpc,
      0,
    ),
  ]
  let every_store = DocumentStore::new_with_fault_rules(every_rules)
  let payload = core003_smoke_encode(fault001_get_request("missing", "doc"))
  let first = execute_simulation_rpc_async(
    every_store, "fault001-every", get_document_path, payload,
  )
  let second = execute_simulation_rpc_async(
    every_store, "fault001-every", get_document_path, payload,
  )
  let third = execute_simulation_rpc_async(
    every_store, "fault001-every", get_document_path, payload,
  )
  assert_eq(first.status, @moonrpc.Status::NotFound.code())
  assert_eq(second.status, @moonrpc.Status::Aborted.code())
  assert_eq(third.status, @moonrpc.Status::NotFound.code())

  let probability_rules = [
    fault001_rule(
      "fault001-probability",
      "GetDocument",
      "",
      "",
      0,
      0,
      0.5,
      FaultAction::DeadlineExceededRpc,
      0,
    ),
  ]
  let left = DocumentStore::new_with_fault_rules(probability_rules)
  let right = DocumentStore::new_with_fault_rules(probability_rules)
  let left_statuses : Array[Int32] = []
  let right_statuses : Array[Int32] = []
  for _ in 0..<50 {
    left_statuses.push(
      execute_simulation_rpc_async(
        left, "fault001-probability", get_document_path, payload,
      ).status,
    )
    right_statuses.push(
      execute_simulation_rpc_async(
        right, "fault001-probability", get_document_path, payload,
      ).status,
    )
  }
  assert_eq(left_statuses, right_statuses)
  assert_true(left_statuses.contains(@moonrpc.Status::DeadlineExceeded.code()))
  assert_true(left_statuses.contains(@moonrpc.Status::NotFound.code()))
}

///|
async test "virtual delay advances the branch clock before a successful RPC" {
  let rules = [
    fault001_rule(
      "fault001-delay",
      "CreateDocument",
      "delayed",
      "",
      1,
      0,
      1.0,
      FaultAction::VirtualDelay,
      20,
    ),
  ]
  let store = DocumentStore::new_with_fault_rules(rules)
  let outcome = execute_simulation_rpc_async(
    store,
    "fault001-delay",
    create_document_path,
    core003_smoke_encode(fault001_create_request("delayed", "item")),
  )
  assert_eq(outcome.status, 0)
  let created = core003_smoke_decode_document(outcome.responses[0])
  let expected = timestamp_from_unix_millis(
    simulation_initial_clock_millis() + 21L,
  )
  assert_eq(created.create_time, Some(expected))
  assert_eq(created.update_time, Some(expected))
  assert_eq(
    store.branch_clock_millis("fault001-delay"),
    simulation_initial_clock_millis() + 21L,
  )
}

///|
async test "failBeforeCommit prevents writes and failAfterCommit preserves them while returning an error" {
  let before_rules = [
    fault001_rule(
      "fault001-before",
      "Commit",
      "",
      "writes/item",
      1,
      0,
      1.0,
      FaultAction::FailBeforeCommit,
      0,
    ),
  ]
  let before_store = DocumentStore::new_with_fault_rules(before_rules)
  let commit_payload = core003_smoke_encode(
    fault001_commit_request("writes", "item", 1),
  )
  let before = execute_simulation_rpc_async(
    before_store, "fault001-before", commit_path, commit_payload,
  )
  assert_eq(before.status, @moonrpc.Status::Aborted.code())
  let missing = execute_simulation_rpc_async(
    before_store,
    "fault001-before",
    get_document_path,
    core003_smoke_encode(fault001_get_request("writes", "item")),
  )
  assert_eq(missing.status, @moonrpc.Status::NotFound.code())

  let after_rules = [
    fault001_rule(
      "fault001-after",
      "Commit",
      "",
      "writes/item",
      1,
      0,
      1.0,
      FaultAction::FailAfterCommit,
      0,
    ),
  ]
  let after_store = DocumentStore::new_with_fault_rules(after_rules)
  let after = execute_simulation_rpc_async(
    after_store, "fault001-after", commit_path, commit_payload,
  )
  assert_eq(after.status, @moonrpc.Status::Unavailable.code())
  let fetched = execute_simulation_rpc_async(
    after_store,
    "fault001-after",
    get_document_path,
    core003_smoke_encode(fault001_get_request("writes", "item")),
  )
  assert_eq(fetched.status, 0)
  let document = core003_smoke_decode_document(fetched.responses[0])
  assert_eq(document.fields["score"], integer_value(1))

  let log = after_store.operation_log("fault001-after")
  let state_before_replay = after_store.encode_branch_state("fault001-after")
  let replayed = after_store.replay_operation_log(log)
  assert_eq(replayed, log.entries)
  assert_eq(
    after_store.encode_branch_state("fault001-after"),
    state_before_replay,
  )
}

///|
async test "documentPath rules can target an auto-generated CreateDocument ID" {
  let branch = "fault001-auto-id-target"
  let probe_store = DocumentStore::new()
  let probe = execute_simulation_rpc_async(
    probe_store,
    branch,
    create_document_path,
    core003_smoke_encode(fault001_create_request("users", "")),
  )
  assert_eq(probe.status, 0)
  let probe_document = core003_smoke_decode_document(probe.responses[0])
  let relative_path = relative_document_path(probe_document.name)
  let rules = [
    fault001_rule(
      branch,
      "CreateDocument",
      "",
      relative_path,
      1,
      0,
      1.0,
      FaultAction::UnavailableRpc,
      0,
    ),
  ]
  let store = DocumentStore::new_with_fault_rules(rules)
  let outcome = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(fault001_create_request("users", "")),
  )
  assert_eq(outcome.status, @moonrpc.Status::Unavailable.code())
}

///|
async test "disconnect and scenario file rules are recorded as deterministic fault outcomes" {
  let rules = parse_fault_scenario(
    (
      #|{"rules":[{"branch":"fault001-disconnect","rpc":"GetDocument","first":1,"action":"disconnect"}]}
    ),
  )
  let store = DocumentStore::new_with_fault_rules(rules)
  let outcome = execute_simulation_rpc_async(
    store,
    "fault001-disconnect",
    get_document_path,
    core003_smoke_encode(fault001_get_request("missing", "doc")),
  )
  assert_eq(outcome.status, fault_disconnect_status)
  assert_eq(outcome.message, "injected connection disconnect")
  let replayed = store.replay_operation_log(
    store.operation_log("fault001-disconnect"),
  )
  assert_eq(replayed.length(), 1)
  assert_eq(replayed[0].status, fault_disconnect_status)
}

///|
test "fault scenario validation rejects malformed rules" {
  assert_eq(
    failure_message(() => {
      parse_fault_scenario("{\"rules\":[{\"action\":\"explode\"}]}") |> ignore
    }),
    "invalid fault scenario: unknown action: explode",
  )
  assert_eq(
    failure_message(() => {
      parse_fault_scenario(
        "{\"rules\":[{\"action\":\"unavailable\",\"probability\":1.5}]}",
      )
      |> ignore
    }),
    "invalid fault scenario: probability must be between 0 and 1",
  )
  assert_eq(
    failure_message(() => {
      parse_fault_scenario("{\"rules\":[{\"action\":\"virtualDelay\"}]}")
      |> ignore
    }),
    "invalid fault scenario: virtualDelay requires delayMs > 0",
  )
}
