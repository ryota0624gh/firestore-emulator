///|
fn core037_create_user(
  store : DocumentStore,
  branch : String,
  id : String,
  now_millis : Int64,
) -> Unit raise {
  ignore(
    store.create_document(
      branch,
      core003_create_request(id, core003_document("")),
      now_millis,
    ),
  )
}

///|
fn core037_run_users(
  selector : @firestore.RunQueryRequest_ConsistencySelector,
) -> @firestore.RunQueryRequest {
  let request = core004_run_request(core004_query("users"))
  request.consistency_selector = selector
  request
}

///|
async test "run query read_time uses the MVCC snapshot" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  core037_create_user(store, "branch-a", "alice", base + 1000L)
  core037_create_user(store, "branch-a", "bob", base + 2000L)
  let read_time = timestamp_from_unix_millis(base + 1500L)
  let responses = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::ReadTime(read_time),
    ),
    base + 3000L,
  )
  assert_eq(core004_names(responses), [core003_alice()])
  assert_eq(responses[0].read_time, Some(read_time))
}

///|
async test "read-only transaction query reads the transaction snapshot" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  core037_create_user(store, "branch-a", "alice", base + 1000L)
  core037_create_user(store, "branch-a", "bob", base + 2000L)
  let read_time = timestamp_from_unix_millis(base + 1500L)
  let transaction = store.begin_transaction(
    "branch-a",
    core005_begin_read_only(read_time),
    base + 3000L,
  )
  let responses = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    base + 3001L,
  )
  assert_eq(core004_names(responses), [core003_alice()])
  assert_eq(responses[0].read_time, Some(read_time))
}

///|
async test "read-write transaction query snapshot starts at first read and stays stable" {
  let store = DocumentStore::new()
  core037_create_user(store, "branch-a", "alice", 1000L)
  let transaction = store.begin_transaction(
    "branch-a",
    core005_begin_read_write(),
    2000L,
  )
  core037_create_user(store, "branch-a", "bob", 2500L)
  let first = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    3000L,
  )
  assert_eq(core004_names(first), [core003_alice(), core004_user_name("bob")])

  core037_create_user(store, "branch-a", "carol", 3500L)
  let second = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    3600L,
  )
  assert_eq(core004_names(second), [core003_alice(), core004_user_name("bob")])
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          core005_commit(transaction.transaction, [
            core005_score_write(core003_alice(), 2L),
          ]),
          4000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
async test "transaction query phantom write aborts commit" {
  let store = DocumentStore::new()
  core037_create_user(store, "branch-a", "alice", 1000L)
  let transaction = store.begin_transaction(
    "branch-a",
    core005_begin_read_write(),
    2000L,
  )
  ignore(
    store.run_query(
      "branch-a",
      core037_run_users(
        @firestore.RunQueryRequest_ConsistencySelector::Transaction(
          transaction.transaction,
        ),
      ),
      3000L,
    ),
  )
  core037_create_user(store, "branch-a", "bob", 3500L)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          core005_commit(transaction.transaction, [
            core005_score_write(core003_alice(), 2L),
          ]),
          4000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
async test "transaction query ignores a phantom outside the filter" {
  let store = DocumentStore::new()
  core004_put_user(store, "branch-a", "alice", 30L, ["x"], true)
  let transaction = store.begin_transaction(
    "branch-a",
    core005_begin_read_write(),
    2000L,
  )
  let query = core004_query("users")
  query.where_ = Some(
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  )
  let request = core004_run_request(query)
  request.consistency_selector = @firestore.RunQueryRequest_ConsistencySelector::Transaction(
    transaction.transaction,
  )
  ignore(store.run_query("branch-a", request, 3000L))
  core004_put_user(store, "branch-a", "bob", 10L, ["x"], false)
  let committed = store.commit_documents(
    "branch-a",
    core005_commit(transaction.transaction, [
      core005_score_write(core003_alice(), 2L),
    ]),
    4000L,
  )
  assert_eq(committed.write_results.length(), 1)
}

///|
async test "run query new_transaction returns a leading transaction response" {
  let store = DocumentStore::new()
  core037_create_user(store, "branch-a", "alice", 1000L)
  let responses = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::NewTransaction(
        Default::default(),
      ),
    ),
    2000L,
  )
  assert_eq(responses.length(), 2)
  assert_true(responses[0].transaction.length() > 0)
  assert_true(responses[0].document is None)
  assert_true(responses[0].read_time is None)
  assert_eq(core004_names(responses), [core003_alice()])
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          core005_commit(responses[0].transaction, [
            core005_score_write(core003_alice(), 2L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}

///|
async test "run query new_transaction read-write records query conflict reads" {
  let store = DocumentStore::new()
  core037_create_user(store, "branch-a", "alice", 1000L)
  let responses = store.run_query(
    "branch-a",
    core037_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::NewTransaction(
        core005_read_write_options(),
      ),
    ),
    2000L,
  )
  assert_true(responses[0].transaction.length() > 0)
  core037_create_user(store, "branch-a", "bob", 2500L)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          core005_commit(responses[0].transaction, [
            core005_score_write(core003_alice(), 2L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}
