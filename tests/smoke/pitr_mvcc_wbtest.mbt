///|
fn pitr_mvcc_timestamp(
  unix_millis : Int64,
  submillisecond_nanos : Int32,
) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = unix_millis / 1000L
  timestamp.nanos = (unix_millis % 1000L * 1000000L).to_int() +
    submillisecond_nanos
  timestamp
}

///|
fn pitr_mvcc_begin_read_only_at(
  unix_millis : Int64,
) -> @firestore.BeginTransactionRequest {
  transaction_isolation_begin_read_only(timestamp_from_unix_millis(unix_millis))
}

///|
test "read_time rejects future timestamps and the disabled-PITR old window" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 1000L,
    ),
  )

  let exact_window = store.begin_transaction(
    "branch-a",
    pitr_mvcc_begin_read_only_at(base + 1000L - 3600000L),
    base + 1000L,
  )
  let rollback : @firestore.RollbackRequest = Default::default()
  rollback.database = document_crud_database()
  rollback.transaction = exact_window.transaction
  store.rollback_transaction("branch-a", rollback)

  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          pitr_mvcc_begin_read_only_at(base + 1000L - 3600001L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let future_submillisecond = transaction_isolation_begin_read_only(
    pitr_mvcc_timestamp(base + 1000L, 1000),
  )
  expect_status_error(
    () => {
      ignore(
        store.begin_transaction("branch-a", future_submillisecond, base + 1000L),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          pitr_mvcc_begin_read_only_at(base + 1001L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  // The initial simulation epoch is minute-aligned. Two hours old is a valid
  // whole-minute PITR-shaped timestamp, but the default disabled-PITR config
  // applies the one-hour limit.
  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          pitr_mvcc_begin_read_only_at(base - 7200000L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          pitr_mvcc_begin_read_only_at(base - 8L * 86400000L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let unaligned = transaction_isolation_begin_read_only(
    pitr_mvcc_timestamp(base + 1000L, 1),
  )
  expect_status_error(
    () => ignore(store.begin_transaction("branch-a", unaligned, base + 1000L)),
    @moonrpc.Status::InvalidArgument,
  )
}

///|
fn pitr_mvcc_get_at(
  name : String,
  read_time : @wellknown.Timestamp,
) -> @firestore.GetDocumentRequest {
  let request = document_crud_get_request(name)
  request.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(
    read_time,
  )
  request
}

///|
test "pitr config wire roundtrip and earliest version time gate" {
  let encoded = encode_control_message(PitrConfig::{ enabled: true, })
  let decoded : PitrConfig = decode_control_message(encoded)
  assert_true(decoded.enabled)

  let store = DocumentStore::new()
  assert_true(!store.is_pitr_enabled())
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 60000L,
    ),
  )
  ignore(advance_branch_clock(store, "branch-a", 3600001L))

  store.set_pitr_enabled(true)
  assert_true(store.is_pitr_enabled())
  let enabled_at = base + 3660001L
  assert_eq(store.branch("branch-a").pitr_enabled_at_millis, Some(enabled_at))

  let before_earliest = pitr_mvcc_get_at(
    document_crud_alice(),
    timestamp_from_unix_millis(base + 3660000L),
  )
  expect_status_error(
    () => ignore(store.get_document("branch-a", before_earliest)),
    @moonrpc.Status::InvalidArgument,
  )

  ignore(advance_branch_clock(store, "branch-a", 59999L))
  let first_whole_minute = pitr_mvcc_get_at(
    document_crud_alice(),
    timestamp_from_unix_millis(base + 3720000L),
  )
  assert_eq(
    store.get_document("branch-a", first_whole_minute).fields["score"],
    integer_value(1L),
  )

  let not_whole_minute = pitr_mvcc_get_at(
    document_crud_alice(),
    pitr_mvcc_timestamp(enabled_at + 999L, 0),
  )
  expect_status_error(
    () => ignore(store.get_document("branch-a", not_whole_minute)),
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "pitr read_time seven-day window and retention compaction boundary" {
  let store = DocumentStore::new()
  store.set_pitr_enabled(true)
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 60000L,
    ),
  )
  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
  update_input.fields["score"] = integer_value(2L)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  ignore(store.update_document("branch-a", update, base + 120000L))

  let seven_days_after_create = base +
    60000L +
    pitr_read_time_retention_window_millis
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("bob", document_crud_document("")),
      seven_days_after_create,
    ),
  )

  match store.branch("branch-a").history.get(document_crud_alice()) {
    Some(revisions) => {
      assert_eq(revisions.length(), 2)
      assert_eq(
        revisions[0].timestamp,
        timestamp_from_unix_millis(base + 60000L),
      )
    }
    None => fail("PITR document history is missing")
  }

  let oldest_allowed = pitr_mvcc_get_at(
    document_crud_alice(),
    timestamp_from_unix_millis(base + 60000L),
  )
  assert_eq(
    store.get_document("branch-a", oldest_allowed).fields["score"],
    integer_value(1L),
  )

  ignore(advance_branch_clock(store, "branch-a", 1L))
  let now_outside_window = pitr_mvcc_get_at(
    document_crud_alice(),
    timestamp_from_unix_millis(base + 60000L),
  )
  expect_status_error(
    () => ignore(store.get_document("branch-a", now_outside_window)),
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "history compaction keeps the one-hour boundary snapshot" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 1000L,
    ),
  )
  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
  update_input.fields["score"] = integer_value(2L)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  ignore(store.update_document("branch-a", update, base + 2000L))

  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("bob", document_crud_document("")),
      base + 3602000L,
    ),
  )

  let state = store.branch("branch-a")
  match state.history.get(document_crud_alice()) {
    Some(revisions) => {
      assert_eq(revisions.length(), 1)
      assert_eq(
        revisions[0].timestamp,
        timestamp_from_unix_millis(base + 2000L),
      )
    }
    None => fail("compacted document history is missing")
  }

  let boundary_read = document_crud_get_request(document_crud_alice())
  boundary_read.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(
    timestamp_from_unix_millis(base + 2000L),
  )
  assert_eq(
    store.get_document("branch-a", boundary_read).fields["score"],
    integer_value(2L),
  )

  let compacted_away_read = document_crud_get_request(document_crud_alice())
  compacted_away_read.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(
    timestamp_from_unix_millis(base + 1500L),
  )
  expect_status_error(
    () => ignore(store.get_document("branch-a", compacted_away_read)),
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "transaction metadata is removed on close and abandoned transactions are capped" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  let committed = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    base + 1000L,
  )
  ignore(
    store.commit_documents(
      "branch-a",
      transaction_isolation_commit(committed.transaction, [
        transaction_isolation_score_write(document_crud_alice(), 2L),
      ]),
      base + 1000L,
    ),
  )
  assert_eq(store.transactions.length(), 0)

  let rolled_back = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    base + 1000L,
  )
  let rollback : @firestore.RollbackRequest = Default::default()
  rollback.database = document_crud_database()
  rollback.transaction = rolled_back.transaction
  store.rollback_transaction("branch-a", rollback)
  assert_eq(store.transactions.length(), 0)

  let mut first_token = b""
  for i in 0..<129 {
    let begun = store.begin_transaction(
      "branch-a",
      transaction_isolation_begin_read_write(),
      base + 2000L + i.to_int64(),
    )
    if i == 0 {
      first_token = begun.transaction
    }
  }
  assert_eq(store.transactions.length(), 128)
  expect_status_error(
    () => {
      ignore(
        store.get_document(
          "branch-a",
          transaction_isolation_transactional_get(
            document_crud_alice(),
            first_token,
          ),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "branch reset and delete release transaction metadata and MVCC history" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 1000L,
    ),
  )
  ignore(
    store.begin_transaction(
      "branch-a",
      transaction_isolation_begin_read_write(),
      base + 1001L,
    ),
  )
  assert_true(store.transactions.length() > 0)
  assert_true(store.branch("branch-a").history.length() > 0)

  store.reset_branch("branch-a", "main", 0L)
  assert_eq(store.transactions.length(), 0)
  assert_eq(store.branch("branch-a").history.length(), 0)

  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 2000L,
    ),
  )
  ignore(
    store.begin_transaction(
      "branch-a",
      transaction_isolation_begin_read_write(),
      base + 2001L,
    ),
  )
  store.delete_branch("branch-a")
  assert_eq(store.transactions.length(), 0)
  assert_true(store.branches.get("branch-a") is None)
}

///|
async test "pitr enable disable transitions replay compaction and earliest version gate" {
  let store = DocumentStore::new()
  let branch = "pitr-transition-replay"
  let base = simulation_initial_clock_millis()
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  ignore(
    execute_simulation_rpc_async(
      store,
      branch,
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(7200000L),
    ),
  )
  store.set_pitr_enabled(true)
  let enabled_first_update = execute_simulation_rpc_async(
    store,
    branch,
    update_document_path,
    document_crud_smoke_encode(
      deterministic_simulation_update_score_request(2L),
    ),
  )
  assert_eq(enabled_first_update.status, 0)
  ignore(
    execute_simulation_rpc_async(
      store,
      branch,
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(7200000L),
    ),
  )
  store.set_pitr_enabled(false)
  let disabled_update = execute_simulation_rpc_async(
    store,
    branch,
    update_document_path,
    document_crud_smoke_encode(
      deterministic_simulation_update_score_request(3L),
    ),
  )
  assert_eq(disabled_update.status, 0)
  ignore(
    execute_simulation_rpc_async(
      store,
      branch,
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(60000L),
    ),
  )
  store.set_pitr_enabled(true)
  ignore(
    execute_simulation_rpc_async(
      store,
      branch,
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(59997L),
    ),
  )

  let enabled_at = match store.branch(branch).pitr_enabled_at_millis {
    Some(value) => value
    None =>
      fail("final PITR enable transition did not set earliest version time")
  }
  assert_eq(enabled_at, base + 14460003L)
  let state_before = encode_branch_state(store, branch)
  let log = operation_log(store, branch)
  let mut transition_count = 0
  for entry in log.entries {
    if entry.path == set_pitr_config_path {
      transition_count += 1
    }
  }
  assert_eq(transition_count, 3)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log)
  assert_eq(replayed, log.entries)
  assert_eq(encode_branch_state(replay_store, branch), state_before)
  assert_eq(
    replay_store.branch(branch).pitr_enabled_at_millis,
    Some(enabled_at),
  )

  let before_earliest = pitr_mvcc_get_at(
    deterministic_simulation_fixed_document_name(),
    timestamp_from_unix_millis(base + 14460000L),
  )
  expect_status_error(
    () => ignore(replay_store.get_document(branch, before_earliest)),
    @moonrpc.Status::InvalidArgument,
  )
  let at_first_whole_minute = pitr_mvcc_get_at(
    deterministic_simulation_fixed_document_name(),
    timestamp_from_unix_millis(base + 14520000L),
  )
  assert_eq(
    replay_store.get_document(branch, at_first_whole_minute).fields["score"],
    integer_value(3L),
  )
}

///|
async test "branch created while pitr is enabled replays its initial transition" {
  let store = DocumentStore::new()
  store.set_pitr_enabled(true)
  let branch = "pitr-enabled-at-creation-replay"
  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_fixed_request()),
  )
  assert_eq(created.status, 0)

  let log = operation_log(store, branch)
  assert_true(log.entries.length() >= 2)
  assert_eq(log.entries[0].path, set_pitr_config_path)
  assert_eq(log.entries[0].payload, b"\x08\x01")
  let state_before = encode_branch_state(store, branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log)
  assert_eq(replayed, log.entries)
  assert_eq(encode_branch_state(replay_store, branch), state_before)
  assert_eq(
    replay_store.branch(branch).pitr_enabled_at_millis,
    Some(simulation_initial_clock_millis()),
  )
}

///|
async test "main baseline replay reproduces pitr transition compaction" {
  let store = DocumentStore::new()
  store.capture_main_seed_baseline()
  let created = execute_simulation_rpc_async(
    store,
    "main",
    create_document_path,
    document_crud_smoke_encode(deterministic_simulation_create_fixed_request()),
  )
  assert_eq(created.status, 0)
  ignore(
    execute_simulation_rpc_async(
      store,
      "main",
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(7200000L),
    ),
  )
  store.set_pitr_enabled(true)
  let enabled_update = execute_simulation_rpc_async(
    store,
    "main",
    update_document_path,
    document_crud_smoke_encode(
      deterministic_simulation_update_score_request(2L),
    ),
  )
  assert_eq(enabled_update.status, 0)
  ignore(
    execute_simulation_rpc_async(
      store,
      "main",
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(7200000L),
    ),
  )
  store.set_pitr_enabled(false)
  let disabled_update = execute_simulation_rpc_async(
    store,
    "main",
    update_document_path,
    document_crud_smoke_encode(
      deterministic_simulation_update_score_request(3L),
    ),
  )
  assert_eq(disabled_update.status, 0)

  let log = operation_log(store, "main")
  let state_before = encode_branch_state(store, "main")
  let replay_store = DocumentStore::new()
  replay_store.capture_main_seed_baseline()
  let replayed_main = execute_simulation_rpc_async(
    replay_store,
    "main",
    replay_main_baseline_path,
    encode_operation_log(log),
  )
  assert_eq(replayed_main.status, 0)
  assert_eq(encode_branch_state(replay_store, "main"), state_before)
  assert_eq(operation_log(replay_store, "main").entries, log.entries)
}
