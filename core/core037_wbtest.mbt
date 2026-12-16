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

///|
fn core037_put_commit_target(
  store : DocumentStore,
  branch : String,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_parent() + "/meta/commit-target"
  document.fields["score"] = integer_value(1L)
  core004_write_document(store, branch, document)
}

///|
async fn core037_run_pagination_query_transaction(
  store : DocumentStore,
  query : @firestore.StructuredQuery,
  expected_names : Array[String],
) -> Bytes {
  core037_put_commit_target(store, "branch-a")
  let transaction = store.begin_transaction(
    "branch-a",
    core005_begin_read_write(),
    2000L,
  )
  let request = core004_run_request(query)
  request.consistency_selector = @firestore.RunQueryRequest_ConsistencySelector::Transaction(
    transaction.transaction,
  )
  let responses = store.run_query("branch-a", request, 3000L)
  assert_eq(core004_names(responses), expected_names)
  transaction.transaction
}

///|
fn core037_commit_pagination_transaction(
  store : DocumentStore,
  transaction : Bytes,
) -> Unit raise {
  ignore(
    store.commit_documents(
      "branch-a",
      core005_commit(transaction, [
        core005_score_write(core004_parent() + "/meta/commit-target", 2L),
      ]),
      4000L,
    ),
  )
}

///|
fn core037_expect_pagination_commit_aborted(
  store : DocumentStore,
  transaction : Bytes,
) -> Unit raise {
  expect_status_error(
    () => core037_commit_pagination_transaction(store, transaction),
    @moonrpc.Status::Aborted,
  )
}

///|
fn core037_age_ordered_users_query() -> @firestore.StructuredQuery {
  let query = core004_query("users")
  query.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  query
}

///|
fn core037_seed_ages(store : DocumentStore, branch : String) -> Unit raise {
  core004_put_user(store, branch, "alice", 10L, ["x"], true)
  core004_put_user(store, branch, "bob", 20L, ["x"], false)
  core004_put_user(store, branch, "carol", 30L, ["z"], true)
  core004_put_user(store, branch, "dave", 40L, [], false)
}

///|
fn core037_put_nested_user(
  store : DocumentStore,
  branch : String,
  group : String,
  id : String,
  age : Int64,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_parent() + "/groups/" + group + "/users/" + id
  document.fields["displayName"] = string_value(id)
  document.fields["age"] = integer_value(age)
  core004_write_document(store, branch, document)
}

///|
async test "transaction query cursor window ignores writes outside start and end" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  query.start_at = Some(core004_cursor(false, [integer_value(20L)]))
  query.end_at = Some(core004_cursor(false, [integer_value(30L)]))
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("carol"),
  ])
  core004_put_user(store, "branch-a", "before-window", 10L, [], false)
  core004_put_user(store, "branch-a", "after-window", 50L, [], false)
  core037_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction query cursor window aborts a phantom inside start and end" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  query.start_at = Some(core004_cursor(false, [integer_value(20L)]))
  query.end_at = Some(core004_cursor(false, [integer_value(30L)]))
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("carol"),
  ])
  core004_put_user(store, "branch-a", "inside-window", 25L, [], false)
  core037_expect_pagination_commit_aborted(store, transaction)
}

///|
async test "transaction query limit ignores a write beyond the full page boundary" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("alice"),
    core004_user_name("bob"),
  ])
  core004_put_user(store, "branch-a", "dave", 40L, ["changed"], true)
  core037_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction query limit aborts a phantom entering the full page" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("alice"),
    core004_user_name("bob"),
  ])
  core004_put_user(store, "branch-a", "eve", 15L, [], false)
  core037_expect_pagination_commit_aborted(store, transaction)
}

///|
async test "transaction query offset treats the skipped prefix as read" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 1
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("bob"),
  ])
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = core004_user_name("alice")
  store.delete_document("branch-a", delete, 3500L)
  core037_expect_pagination_commit_aborted(store, transaction)
}

///|
async test "transaction query offset and limit ignore a write beyond the result window" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 1
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("bob"),
  ])
  core004_put_user(store, "branch-a", "carol", 30L, ["changed"], false)
  core037_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction collection group query ignores a write beyond the page boundary" {
  let store = DocumentStore::new()
  core004_put_user(store, "branch-a", "alice", 10L, ["x"], true)
  core004_put_user(store, "branch-a", "bob", 20L, ["x"], false)
  core037_put_nested_user(store, "branch-a", "one", "carol", 30L)
  core037_put_nested_user(store, "branch-a", "two", "dave", 40L)
  let query = core037_age_ordered_users_query()
  query.from[0].all_descendants = true
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("alice"),
    core004_user_name("bob"),
  ])
  core037_put_nested_user(store, "branch-a", "two", "dave", 40L)
  core037_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction collection group query aborts a nested phantom in the page" {
  let store = DocumentStore::new()
  core004_put_user(store, "branch-a", "alice", 10L, ["x"], true)
  core004_put_user(store, "branch-a", "bob", 20L, ["x"], false)
  core037_put_nested_user(store, "branch-a", "one", "carol", 30L)
  let query = core037_age_ordered_users_query()
  query.from[0].all_descendants = true
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("alice"),
    core004_user_name("bob"),
  ])
  core037_put_nested_user(store, "branch-a", "two", "eve", 15L)
  core037_expect_pagination_commit_aborted(store, transaction)
}

///|
async test "transaction query limit detects an intermediate phantom deleted before commit" {
  let store = DocumentStore::new()
  core037_seed_ages(store, "branch-a")
  let query = core037_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = core037_run_pagination_query_transaction(store, query, [
    core004_user_name("alice"),
    core004_user_name("bob"),
  ])
  core004_put_user(store, "branch-a", "ephemeral", 15L, [], false)
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = core004_user_name("ephemeral")
  store.delete_document("branch-a", delete, 3600L)
  core037_expect_pagination_commit_aborted(store, transaction)
}
