///|
async test "same seed and operation sequence produce identical responses and replayed state" {
  let store = DocumentStore::new()
  let branch = "sim001-test-deterministic-replay"
  let create_payload = core003_smoke_encode(sim001_create_fixed_request())

  let created = execute_simulation_rpc_async(
    store, branch, create_document_path, create_payload,
  )
  assert_eq(created.status, 0)
  let duplicate = execute_simulation_rpc_async(
    store, branch, create_document_path, create_payload,
  )
  assert_eq(duplicate.status, @moonrpc.Status::AlreadyExists.code())

  let clock_before = store.branch_clock_millis(branch)
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    sim001_clock_payload(50L),
  )
  assert_eq(advanced.status, 0)
  assert_eq(store.branch_clock_millis(branch), clock_before + 50L)

  let commit = execute_simulation_rpc_async(
    store,
    branch,
    commit_path,
    core003_smoke_encode(sim001_server_time_commit()),
  )
  assert_eq(commit.status, 0)

  let auto_create_request = sim001_create_request("")
  let auto_created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(auto_create_request),
  )
  assert_eq(auto_created.status, 0)
  let auto_document = core003_smoke_decode_document(auto_created.responses[0])
  assert_eq(auto_document.name.length(), sim001_parent().length() + 7 + 20)

  let get = execute_simulation_rpc_async(
    store,
    branch,
    get_document_path,
    core003_smoke_encode(sim001_get_fixed_request()),
  )
  assert_eq(get.status, 0)
  let fetched = core003_smoke_decode_document(get.responses[0])
  match fetched.fields["serverTime"].value_type {
    @firestore.Value_ValueType::TimestampValue(timestamp) => {
      let expected = timestamp_from_unix_millis(
        simulation_initial_clock_millis() + 53L,
      )
      assert_eq(timestamp, expected)
    }
    _ => fail("serverTime was not a timestamp")
  }
  assert_eq(fetched.fields["score"], integer_value(3))

  let begun = execute_simulation_rpc_async(
    store,
    branch,
    begin_transaction_path,
    core003_smoke_encode(sim001_begin_transaction_request()),
  )
  assert_eq(begun.status, 0)

  let log = store.operation_log(branch)
  assert_eq(log.entries.length(), 7)
  let serialized = encode_operation_log(log)
  let decoded = decode_operation_log(serialized)
  assert_eq(decoded, log)
  let state_before_replay = store.encode_branch_state(branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_store.replay_operation_log(decoded)
  assert_eq(replayed, decoded.entries)
  assert_eq(replay_store.encode_branch_state(branch), state_before_replay)
  assert_eq(replay_store.operation_log(branch).entries, decoded.entries)

  let same_store_replayed = store.replay_operation_log(decoded)
  assert_eq(same_store_replayed, decoded.entries)
  assert_eq(store.encode_branch_state(branch), state_before_replay)
}

///|
async test "operation log replay starts again from the frozen main baseline" {
  let store = DocumentStore::new()
  ignore(store.create_document("main", sim001_create_request("seeded"), 1000L))
  let branch = "sim001-baseline-replay"
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(sim001_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  let log = store.operation_log(branch)
  let state_before = store.encode_branch_state(branch)

  let replayed = store.replay_operation_log(log)
  assert_eq(replayed, log.entries)
  assert_eq(store.encode_branch_state(branch), state_before)
  let seeded = store.get_document(
    branch,
    {
      let request : @firestore.GetDocumentRequest = Default::default()
      request.name = sim001_parent() + "/users/seeded"
      request
    },
  )
  assert_eq(seeded.fields["score"], integer_value(1))
}

///|
async test "operation log replay rejects a mismatched main baseline explicitly" {
  let store = DocumentStore::new()
  ignore(store.create_document("main", sim001_create_request("seeded"), 1000L))
  let branch = "sim001-baseline-mismatch"
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(sim001_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  let log = store.operation_log(branch)
  assert_true(log.baseline_fingerprint.has_prefix("v1-"))

  let replay_store = DocumentStore::new()
  ignore(
    replay_store.create_document(
      "main",
      sim001_create_request("different"),
      1000L,
    ),
  )
  let message = try {
    ignore(replay_store.replay_operation_log(log))
    ""
  } catch {
    @wire.StatusError(_, error_message) => error_message
    error => "unexpected error type: \{error}"
  }
  assert_true(message.contains("operation log baseline mismatch"))
}

///|
test "legacy FSELOG01 is rejected because it has no baseline binding" {
  let rejected = try {
    ignore(decode_operation_log(b"FSELOG01"))
    false
  } catch {
    @wire.StatusError(status, message) =>
      status == @moonrpc.Status::InvalidArgument &&
      message.contains("no baseline binding")
    _ => false
  }
  assert_true(rejected)
}

///|
test "main baseline fingerprint covers replay-relevant document metadata" {
  let first_store = DocumentStore::new()
  let second_store = DocumentStore::new()
  ignore(
    first_store.create_document("main", sim001_create_request("seeded"), 1000L),
  )
  ignore(
    second_store.create_document("main", sim001_create_request("seeded"), 1000L),
  )
  assert_eq(
    first_store.main_baseline_fingerprint(),
    second_store.main_baseline_fingerprint(),
  )

  let different_timestamp_store = DocumentStore::new()
  ignore(
    different_timestamp_store.create_document(
      "main",
      sim001_create_request("seeded"),
      2000L,
    ),
  )
  assert_true(
    first_store.main_baseline_fingerprint() !=
    different_timestamp_store.main_baseline_fingerprint(),
  )
  ignore(
    second_store.create_document("main", sim001_create_request("other"), 1000L),
  )
  assert_true(
    first_store.main_baseline_fingerprint() !=
    second_store.main_baseline_fingerprint(),
  )
}

///|
async test "branch RPC mutex copies share the same branch critical section" {
  let store = DocumentStore::new()
  let state = store.branch("sim001-mutex")
  let acquired = state.rpc_lock
  acquired.acquire()
  assert_false(state.rpc_lock.try_acquire())
  acquired.release()
  assert_true(state.rpc_lock.try_acquire())
  state.rpc_lock.release()
}

///|
test "branch ID derives reproducible seeded random document IDs" {
  let branch = "sim001-seed-reproduction-key"
  let first_store = DocumentStore::new()
  let second_store = DocumentStore::new()
  let other_store = DocumentStore::new()
  let first = first_store.create_document(
    branch,
    sim001_create_request(""),
    1000L,
  )
  let second = second_store.create_document(
    branch,
    sim001_create_request(""),
    2000L,
  )
  let other = other_store.create_document(
    "sim001-other-seed",
    sim001_create_request(""),
    1000L,
  )
  assert_eq(first.name, second.name)
  assert_true(first.name != other.name)
  assert_eq(
    simulation_seed_for_branch(branch),
    simulation_seed_for_branch(branch),
  )
  assert_true(
    simulation_seed_for_branch(branch) !=
    simulation_seed_for_branch("sim001-other-seed"),
  )
}
