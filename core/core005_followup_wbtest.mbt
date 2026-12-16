///|
fn core005_followup_timestamp(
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
fn core005_followup_begin_read_only_at(
  unix_millis : Int64,
) -> @firestore.BeginTransactionRequest {
  core005_begin_read_only(timestamp_from_unix_millis(unix_millis))
}

///|
test "read_time rejects future timestamps and the disabled-PITR old window" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      base + 1000L,
    ),
  )

  let exact_window = store.begin_transaction(
    "branch-a",
    core005_followup_begin_read_only_at(base + 1000L - 3600000L),
    base + 1000L,
  )
  let rollback : @firestore.RollbackRequest = Default::default()
  rollback.database = core003_database()
  rollback.transaction = exact_window.transaction
  store.rollback_transaction("branch-a", rollback)

  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          core005_followup_begin_read_only_at(base + 1000L - 3600001L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let future_submillisecond = core005_begin_read_only(
    core005_followup_timestamp(base + 1000L, 1000),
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
          core005_followup_begin_read_only_at(base + 1001L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  // The initial simulation epoch is minute-aligned. Two hours old is a valid
  // whole-minute PITR-shaped timestamp, but this emulator has no PITR-enable
  // configuration yet and therefore applies the disabled-PITR one-hour limit.
  expect_status_error(
    () => {
      ignore(
        store.begin_transaction(
          "branch-a",
          core005_followup_begin_read_only_at(base - 7200000L),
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
          core005_followup_begin_read_only_at(base - 8L * 86400000L),
          base + 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let unaligned = core005_begin_read_only(
    core005_followup_timestamp(base + 1000L, 1),
  )
  expect_status_error(
    () => ignore(store.begin_transaction("branch-a", unaligned, base + 1000L)),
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
      core003_create_request("alice", core003_document("")),
      base + 1000L,
    ),
  )
  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["score"] = integer_value(2L)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  ignore(store.update_document("branch-a", update, base + 2000L))

  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("bob", core003_document("")),
      base + 3602000L,
    ),
  )

  let state = store.branch("branch-a")
  match state.history.get(core003_alice()) {
    Some(revisions) => {
      assert_eq(revisions.length(), 1)
      assert_eq(
        revisions[0].timestamp,
        timestamp_from_unix_millis(base + 2000L),
      )
    }
    None => fail("compacted document history is missing")
  }

  let boundary_read = core003_get_request(core003_alice())
  boundary_read.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(
    timestamp_from_unix_millis(base + 2000L),
  )
  assert_eq(
    store.get_document("branch-a", boundary_read).fields["score"],
    integer_value(2L),
  )

  let compacted_away_read = core003_get_request(core003_alice())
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
    core005_begin_read_write(),
    base + 1000L,
  )
  ignore(
    store.commit_documents(
      "branch-a",
      core005_commit(committed.transaction, [
        core005_score_write(core003_alice(), 2L),
      ]),
      base + 1000L,
    ),
  )
  assert_eq(store.transactions.length(), 0)

  let rolled_back = store.begin_transaction(
    "branch-a",
    core005_begin_read_write(),
    base + 1000L,
  )
  let rollback : @firestore.RollbackRequest = Default::default()
  rollback.database = core003_database()
  rollback.transaction = rolled_back.transaction
  store.rollback_transaction("branch-a", rollback)
  assert_eq(store.transactions.length(), 0)

  let mut first_token = b""
  for i in 0..<129 {
    let begun = store.begin_transaction(
      "branch-a",
      core005_begin_read_write(),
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
          core005_transactional_get(core003_alice(), first_token),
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
      core003_create_request("alice", core003_document("")),
      base + 1000L,
    ),
  )
  ignore(
    store.begin_transaction(
      "branch-a",
      core005_begin_read_write(),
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
      core003_create_request("alice", core003_document("")),
      base + 2000L,
    ),
  )
  ignore(
    store.begin_transaction(
      "branch-a",
      core005_begin_read_write(),
      base + 2001L,
    ),
  )
  store.delete_branch("branch-a")
  assert_eq(store.transactions.length(), 0)
  assert_true(store.branches.get("branch-a") is None)
}
