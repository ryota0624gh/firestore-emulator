///|
async test "same seed and operation sequence produce identical responses and replayed state" {
  let store = DocumentStore::new()
  let branch = "deterministic-simulation-test-deterministic-replay"
  let create_payload = document_crud_smoke_encode(
    deterministic_simulation_create_fixed_request(),
  )

  let created = execute_simulation_rpc_async(
    store, branch, create_document_path, create_payload,
  )
  assert_eq(created.status, 0)
  let duplicate = execute_simulation_rpc_async(
    store, branch, create_document_path, create_payload,
  )
  assert_eq(duplicate.status, @moonrpc.Status::AlreadyExists.code())

  let clock_before = branch_clock_millis(store, branch)
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(50L),
  )
  assert_eq(advanced.status, 0)
  assert_eq(branch_clock_millis(store, branch), clock_before + 50L)

  let commit = execute_simulation_rpc_async(
    store,
    branch,
    commit_path,
    document_crud_smoke_encode(deterministic_simulation_server_time_commit()),
  )
  assert_eq(commit.status, 0)

  let auto_create_request = deterministic_simulation_create_request("")
  let auto_created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(auto_create_request),
  )
  assert_eq(auto_created.status, 0)
  let auto_document = document_crud_smoke_decode_document(
    auto_created.responses[0],
  )
  assert_eq(
    auto_document.name.length(),
    deterministic_simulation_parent().length() + 7 + 20,
  )

  let get = execute_simulation_rpc_async(
    store,
    branch,
    get_document_path,
    document_crud_smoke_encode(deterministic_simulation_get_fixed_request()),
  )
  assert_eq(get.status, 0)
  let fetched = document_crud_smoke_decode_document(get.responses[0])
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
    document_crud_smoke_encode(
      deterministic_simulation_begin_transaction_request(),
    ),
  )
  assert_eq(begun.status, 0)

  let log = operation_log(store, branch)
  assert_eq(log.entries.length(), 7)
  let serialized = encode_operation_log(log)
  let decoded = decode_operation_log(serialized)
  assert_eq(decoded, log)
  let state_before_replay = encode_branch_state(store, branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
  assert_eq(encode_branch_state(replay_store, branch), state_before_replay)
  assert_eq(operation_log(replay_store, branch).entries, decoded.entries)

  let same_store_replayed = replay_operation_log(store, decoded)
  assert_eq(same_store_replayed, decoded.entries)
  assert_eq(encode_branch_state(store, branch), state_before_replay)
}

///|
async test "operation log replay starts again from the frozen main baseline" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "main",
      deterministic_simulation_create_request("seeded"),
      1000L,
    ),
  )
  let branch = "deterministic-simulation-baseline-replay"
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  let log = operation_log(store, branch)
  let state_before = encode_branch_state(store, branch)

  let replayed = replay_operation_log(store, log)
  assert_eq(replayed, log.entries)
  assert_eq(encode_branch_state(store, branch), state_before)
  let seeded = store.get_document(
    branch,
    {
      let request : @firestore.GetDocumentRequest = Default::default()
      request.name = deterministic_simulation_parent() + "/users/seeded"
      request
    },
  )
  assert_eq(seeded.fields["score"], integer_value(1))
}

///|
async test "operation log replay rejects a mismatched main baseline explicitly" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "main",
      deterministic_simulation_create_request("seeded"),
      1000L,
    ),
  )
  let branch = "deterministic-simulation-baseline-mismatch"
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  let log = operation_log(store, branch)
  assert_true(log.baseline_fingerprint.has_prefix("v1-"))

  let replay_store = DocumentStore::new()
  ignore(
    replay_store.create_document(
      "main",
      deterministic_simulation_create_request("different"),
      1000L,
    ),
  )
  let message = try {
    ignore(replay_operation_log(replay_store, log))
    ""
  } catch {
    @wire.StatusError(_, error_message) => error_message
    error => "unexpected error type: \{error}"
  }
  assert_true(message.contains("operation log baseline mismatch"))
}

///|
fn deterministic_simulation_update_score_request(
  score : Int64,
) -> @firestore.UpdateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.name = deterministic_simulation_fixed_document_name()
  // Deliberately non-canonical insertion order verifies that embedded baseline
  // snapshots preserve protobuf map ordering closely enough for byte-identical
  // replayed read responses.
  input.fields["zz"] = string_value("last")
  input.fields["aa"] = string_value("first")
  input.fields["displayName"] = string_value("Alice")
  input.fields["score"] = integer_value(score)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(input)
  request
}

///|
async test "mutable parent creation snapshot is the operation log replay baseline" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  let parent = "deterministic-simulation-mutable-parent-create"
  let child = "deterministic-simulation-mutable-child-create"
  store.create_branch(parent, "main", 11L)
  ignore(
    store.create_document(
      parent,
      deterministic_simulation_create_fixed_request(),
      base + 1L,
    ),
  )
  ignore(
    store.update_document(
      parent,
      deterministic_simulation_update_score_request(5L),
      base + 2L,
    ),
  )
  store.create_branch(child, parent, 77L)

  // This later parent write must not leak into the child's replay baseline.
  ignore(
    store.update_document(
      parent,
      deterministic_simulation_update_score_request(6L),
      base + 3L,
    ),
  )
  let commit = execute_simulation_rpc_async(
    store,
    child,
    commit_path,
    document_crud_smoke_encode(deterministic_simulation_server_time_commit()),
  )
  assert_eq(commit.status, 0)
  let get = execute_simulation_rpc_async(
    store,
    child,
    get_document_path,
    document_crud_smoke_encode(deterministic_simulation_get_fixed_request()),
  )
  assert_eq(get.status, 0)
  assert_eq(
    store.get_document(child, deterministic_simulation_get_fixed_request()).fields["score"],
    integer_value(7L),
  )

  let log = operation_log(store, child)
  assert_eq(log.baseline_kind, OperationLogBaselineKind::MutableParent)
  assert_true(log.baseline_snapshot.length() > 0)
  let decoded = decode_operation_log(encode_operation_log(log))
  assert_eq(decoded, log)
  let state_before = encode_branch_state(store, child)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
  assert_eq(encode_branch_state(replay_store, child), state_before)
  assert_eq(
    replay_store.get_document(
      child,
      deterministic_simulation_get_fixed_request(),
    ).fields["score"],
    integer_value(7L),
  )
}

///|
async test "mutable parent reset snapshot is the operation log replay baseline" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  let parent = "deterministic-simulation-mutable-parent-reset"
  let child = "deterministic-simulation-mutable-child-reset"
  store.create_branch(parent, "main", 11L)
  ignore(
    store.create_document(
      parent,
      deterministic_simulation_create_fixed_request(),
      base + 1L,
    ),
  )
  ignore(
    store.update_document(
      parent,
      deterministic_simulation_update_score_request(5L),
      base + 2L,
    ),
  )
  store.create_branch(child, parent, 77L)

  ignore(
    store.update_document(
      parent,
      deterministic_simulation_update_score_request(8L),
      base + 3L,
    ),
  )
  store.reset_branch(child, parent, 88L)

  // The post-reset parent write must not leak into the reset baseline either.
  ignore(
    store.update_document(
      parent,
      deterministic_simulation_update_score_request(3L),
      base + 4L,
    ),
  )
  let commit = execute_simulation_rpc_async(
    store,
    child,
    commit_path,
    document_crud_smoke_encode(deterministic_simulation_server_time_commit()),
  )
  assert_eq(commit.status, 0)
  let get = execute_simulation_rpc_async(
    store,
    child,
    get_document_path,
    document_crud_smoke_encode(deterministic_simulation_get_fixed_request()),
  )
  assert_eq(get.status, 0)
  assert_eq(
    store.get_document(child, deterministic_simulation_get_fixed_request()).fields["score"],
    integer_value(10L),
  )

  let log = operation_log(store, child)
  let state_before = encode_branch_state(store, child)
  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log)
  assert_eq(replayed, log.entries)
  assert_eq(encode_branch_state(replay_store, child), state_before)
  assert_eq(
    replay_store.get_document(
      child,
      deterministic_simulation_get_fixed_request(),
    ).fields["score"],
    integer_value(10L),
  )
}

///|
async test "mutable parent replay rejects a mismatched embedded baseline explicitly" {
  let store = DocumentStore::new()
  let parent = "deterministic-simulation-mutable-parent-mismatch"
  let child = "deterministic-simulation-mutable-child-mismatch"
  store.create_branch(parent, "main", 11L)
  ignore(
    store.create_document(
      parent,
      deterministic_simulation_create_fixed_request(),
      simulation_initial_clock_millis() + 1L,
    ),
  )
  store.create_branch(child, parent, 77L)
  let commit = execute_simulation_rpc_async(
    store,
    child,
    commit_path,
    document_crud_smoke_encode(deterministic_simulation_server_time_commit()),
  )
  assert_eq(commit.status, 0)
  let log = operation_log(store, child)
  let mismatched = OperationLog::{
    branch: log.branch,
    seed: log.seed,
    initial_clock_millis: log.initial_clock_millis,
    baseline_kind: log.baseline_kind,
    baseline_fingerprint: log.baseline_fingerprint + "-mismatch",
    baseline_snapshot: log.baseline_snapshot,
    entries: log.entries,
  }

  let replay_store = DocumentStore::new()
  let message = try {
    ignore(replay_operation_log(replay_store, mismatched))
    ""
  } catch {
    @wire.StatusError(_, error_message) => error_message
    error => "unexpected error type: \{error}"
  }
  assert_true(message.contains("operation log baseline mismatch"))
}

///|
test "legacy FSELOG02 decodes as a main baseline log" {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSELOG02"[:])
  sim_write_len_string(buf, "deterministic-simulation-legacy-v2")
  buf.write_int64_be(77L)
  buf.write_int64_be(simulation_initial_clock_millis())
  sim_write_len_string(buf, "v1-legacy")
  buf.write_int_be(0)
  let decoded = decode_operation_log(buf.to_bytes())
  assert_eq(decoded.branch, "deterministic-simulation-legacy-v2")
  assert_eq(decoded.seed, 77L)
  assert_eq(decoded.baseline_kind, OperationLogBaselineKind::Main)
  assert_eq(decoded.baseline_fingerprint, "v1-legacy")
  assert_eq(decoded.baseline_snapshot, b"")
  assert_eq(decoded.entries.length(), 0)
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
    first_store.create_document(
      "main",
      deterministic_simulation_create_request("seeded"),
      1000L,
    ),
  )
  ignore(
    second_store.create_document(
      "main",
      deterministic_simulation_create_request("seeded"),
      1000L,
    ),
  )
  assert_eq(
    main_baseline_fingerprint(first_store),
    main_baseline_fingerprint(second_store),
  )

  let different_timestamp_store = DocumentStore::new()
  ignore(
    different_timestamp_store.create_document(
      "main",
      deterministic_simulation_create_request("seeded"),
      2000L,
    ),
  )
  assert_true(
    main_baseline_fingerprint(first_store) !=
    main_baseline_fingerprint(different_timestamp_store),
  )
  ignore(
    second_store.create_document(
      "main",
      deterministic_simulation_create_request("other"),
      1000L,
    ),
  )
  assert_true(
    main_baseline_fingerprint(first_store) !=
    main_baseline_fingerprint(second_store),
  )
}

///|
async test "branch RPC mutex copies share the same branch critical section" {
  let store = DocumentStore::new()
  let state = store.branch("deterministic-simulation-mutex")
  let acquired = state.rpc_lock
  acquired.acquire()
  assert_false(state.rpc_lock.try_acquire())
  acquired.release()
  assert_true(state.rpc_lock.try_acquire())
  state.rpc_lock.release()
}

///|
test "branch ID derives reproducible seeded random document IDs" {
  let branch = "deterministic-simulation-seed-reproduction-key"
  let first_store = DocumentStore::new()
  let second_store = DocumentStore::new()
  let other_store = DocumentStore::new()
  let first = first_store.create_document(
    branch,
    deterministic_simulation_create_request(""),
    1000L,
  )
  let second = second_store.create_document(
    branch,
    deterministic_simulation_create_request(""),
    2000L,
  )
  let other = other_store.create_document(
    "deterministic-simulation-other-seed",
    deterministic_simulation_create_request(""),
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
    simulation_seed_for_branch("deterministic-simulation-other-seed"),
  )
}
