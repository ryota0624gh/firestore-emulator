///|
fn query_transaction_snapshot_create_user(
  store : DocumentStore,
  branch : String,
  id : String,
  now_millis : Int64,
) -> Unit raise {
  ignore(
    store.create_document(
      branch,
      document_crud_create_request(id, document_crud_document("")),
      now_millis,
    ),
  )
}

///|
fn query_transaction_snapshot_run_users(
  selector : @firestore.RunQueryRequest_ConsistencySelector,
) -> @firestore.RunQueryRequest {
  let request = structured_query_run_request(structured_query_query("users"))
  request.consistency_selector = selector
  request
}

///|
async test "run query read_time uses the MVCC snapshot" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  query_transaction_snapshot_create_user(
    store,
    "branch-a",
    "alice",
    base + 1000L,
  )
  query_transaction_snapshot_create_user(store, "branch-a", "bob", base + 2000L)
  let read_time = timestamp_from_unix_millis(base + 1500L)
  let responses = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::ReadTime(read_time),
    ),
    base + 3000L,
  )
  assert_eq(structured_query_names(responses), [document_crud_alice()])
  assert_eq(responses[0].read_time, Some(read_time))
}

///|
async test "read-only transaction query reads the transaction snapshot" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  query_transaction_snapshot_create_user(
    store,
    "branch-a",
    "alice",
    base + 1000L,
  )
  query_transaction_snapshot_create_user(store, "branch-a", "bob", base + 2000L)
  let read_time = timestamp_from_unix_millis(base + 1500L)
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_only(read_time),
    base + 3000L,
  )
  let responses = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    base + 3001L,
  )
  assert_eq(structured_query_names(responses), [document_crud_alice()])
  assert_eq(responses[0].read_time, Some(read_time))
}

///|
async test "read-write transaction query snapshot starts at first read and stays stable" {
  let store = DocumentStore::new()
  query_transaction_snapshot_create_user(store, "branch-a", "alice", 1000L)
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  query_transaction_snapshot_create_user(store, "branch-a", "bob", 2500L)
  let first = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    3000L,
  )
  assert_eq(structured_query_names(first), [
    document_crud_alice(),
    structured_query_user_name("bob"),
  ])

  query_transaction_snapshot_create_user(store, "branch-a", "carol", 3500L)
  let second = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::Transaction(
        transaction.transaction,
      ),
    ),
    3600L,
  )
  assert_eq(structured_query_names(second), [
    document_crud_alice(),
    structured_query_user_name("bob"),
  ])
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(transaction.transaction, [
            transaction_isolation_score_write(document_crud_alice(), 2L),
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
  query_transaction_snapshot_create_user(store, "branch-a", "alice", 1000L)
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  ignore(
    store.run_query(
      "branch-a",
      query_transaction_snapshot_run_users(
        @firestore.RunQueryRequest_ConsistencySelector::Transaction(
          transaction.transaction,
        ),
      ),
      3000L,
    ),
  )
  query_transaction_snapshot_create_user(store, "branch-a", "bob", 3500L)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(transaction.transaction, [
            transaction_isolation_score_write(document_crud_alice(), 2L),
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
  structured_query_put_user(store, "branch-a", "alice", 30L, ["x"], true)
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  let query = structured_query_query("users")
  query.where_ = Some(
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  )
  let request = structured_query_run_request(query)
  request.consistency_selector = @firestore.RunQueryRequest_ConsistencySelector::Transaction(
    transaction.transaction,
  )
  ignore(store.run_query("branch-a", request, 3000L))
  structured_query_put_user(store, "branch-a", "bob", 10L, ["x"], false)
  let committed = store.commit_documents(
    "branch-a",
    transaction_isolation_commit(transaction.transaction, [
      transaction_isolation_score_write(document_crud_alice(), 2L),
    ]),
    4000L,
  )
  assert_eq(committed.write_results.length(), 1)
}

///|
async test "run query new_transaction returns a leading transaction response" {
  let store = DocumentStore::new()
  query_transaction_snapshot_create_user(store, "branch-a", "alice", 1000L)
  let responses = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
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
  assert_eq(structured_query_names(responses), [document_crud_alice()])
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(responses[0].transaction, [
            transaction_isolation_score_write(document_crud_alice(), 2L),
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
  query_transaction_snapshot_create_user(store, "branch-a", "alice", 1000L)
  let responses = store.run_query(
    "branch-a",
    query_transaction_snapshot_run_users(
      @firestore.RunQueryRequest_ConsistencySelector::NewTransaction(
        transaction_isolation_read_write_options(),
      ),
    ),
    2000L,
  )
  assert_true(responses[0].transaction.length() > 0)
  query_transaction_snapshot_create_user(store, "branch-a", "bob", 2500L)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(responses[0].transaction, [
            transaction_isolation_score_write(document_crud_alice(), 2L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
fn query_transaction_snapshot_put_commit_target(
  store : DocumentStore,
  branch : String,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_parent() + "/meta/commit-target"
  document.fields["score"] = integer_value(1L)
  structured_query_write_document(store, branch, document)
}

///|
async fn query_transaction_snapshot_run_pagination_query_transaction(
  store : DocumentStore,
  query : @firestore.StructuredQuery,
  expected_names : Array[String],
) -> Bytes {
  query_transaction_snapshot_put_commit_target(store, "branch-a")
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  let request = structured_query_run_request(query)
  request.consistency_selector = @firestore.RunQueryRequest_ConsistencySelector::Transaction(
    transaction.transaction,
  )
  let responses = store.run_query("branch-a", request, 3000L)
  assert_eq(structured_query_names(responses), expected_names)
  transaction.transaction
}

///|
fn query_transaction_snapshot_commit_pagination_transaction(
  store : DocumentStore,
  transaction : Bytes,
) -> Unit raise {
  ignore(
    store.commit_documents(
      "branch-a",
      transaction_isolation_commit(transaction, [
        transaction_isolation_score_write(
          structured_query_parent() + "/meta/commit-target",
          2L,
        ),
      ]),
      4000L,
    ),
  )
}

///|
fn query_transaction_snapshot_expect_pagination_commit_aborted(
  store : DocumentStore,
  transaction : Bytes,
) -> Unit raise {
  expect_status_error(
    () => {
      query_transaction_snapshot_commit_pagination_transaction(
        store, transaction,
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
fn query_transaction_snapshot_age_ordered_users_query() -> @firestore.StructuredQuery {
  let query = structured_query_query("users")
  query.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  query
}

///|
fn query_transaction_snapshot_seed_ages(
  store : DocumentStore,
  branch : String,
) -> Unit raise {
  structured_query_put_user(store, branch, "alice", 10L, ["x"], true)
  structured_query_put_user(store, branch, "bob", 20L, ["x"], false)
  structured_query_put_user(store, branch, "carol", 30L, ["z"], true)
  structured_query_put_user(store, branch, "dave", 40L, [], false)
}

///|
fn query_transaction_snapshot_put_nested_user(
  store : DocumentStore,
  branch : String,
  group : String,
  id : String,
  age : Int64,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_parent() +
    "/groups/" +
    group +
    "/users/" +
    id
  document.fields["displayName"] = string_value(id)
  document.fields["age"] = integer_value(age)
  structured_query_write_document(store, branch, document)
}

///|
async test "transaction query cursor window ignores writes outside start and end" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.start_at = Some(structured_query_cursor(false, [integer_value(20L)]))
  query.end_at = Some(structured_query_cursor(false, [integer_value(30L)]))
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("carol")],
  )
  structured_query_put_user(store, "branch-a", "before-window", 10L, [], false)
  structured_query_put_user(store, "branch-a", "after-window", 50L, [], false)
  query_transaction_snapshot_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction query cursor window aborts a phantom inside start and end" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.start_at = Some(structured_query_cursor(false, [integer_value(20L)]))
  query.end_at = Some(structured_query_cursor(false, [integer_value(30L)]))
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("carol")],
  )
  structured_query_put_user(store, "branch-a", "inside-window", 25L, [], false)
  query_transaction_snapshot_expect_pagination_commit_aborted(
    store, transaction,
  )
}

///|
async test "transaction query limit ignores a write beyond the full page boundary" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("alice"), structured_query_user_name("bob")],
  )
  structured_query_put_user(store, "branch-a", "dave", 40L, ["changed"], true)
  query_transaction_snapshot_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction query limit aborts a phantom entering the full page" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("alice"), structured_query_user_name("bob")],
  )
  structured_query_put_user(store, "branch-a", "eve", 15L, [], false)
  query_transaction_snapshot_expect_pagination_commit_aborted(
    store, transaction,
  )
}

///|
async test "transaction query offset treats the skipped prefix as read" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 1
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("bob")],
  )
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = structured_query_user_name("alice")
  store.delete_document("branch-a", delete, 3500L)
  query_transaction_snapshot_expect_pagination_commit_aborted(
    store, transaction,
  )
}

///|
async test "transaction query offset and limit ignore a write beyond the result window" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 1
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("bob")],
  )
  structured_query_put_user(store, "branch-a", "carol", 30L, ["changed"], false)
  query_transaction_snapshot_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction collection group query ignores a write beyond the page boundary" {
  let store = DocumentStore::new()
  structured_query_put_user(store, "branch-a", "alice", 10L, ["x"], true)
  structured_query_put_user(store, "branch-a", "bob", 20L, ["x"], false)
  query_transaction_snapshot_put_nested_user(
    store, "branch-a", "one", "carol", 30L,
  )
  query_transaction_snapshot_put_nested_user(
    store, "branch-a", "two", "dave", 40L,
  )
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.from[0].all_descendants = true
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("alice"), structured_query_user_name("bob")],
  )
  query_transaction_snapshot_put_nested_user(
    store, "branch-a", "two", "dave", 40L,
  )
  query_transaction_snapshot_commit_pagination_transaction(store, transaction)
}

///|
async test "transaction collection group query aborts a nested phantom in the page" {
  let store = DocumentStore::new()
  structured_query_put_user(store, "branch-a", "alice", 10L, ["x"], true)
  structured_query_put_user(store, "branch-a", "bob", 20L, ["x"], false)
  query_transaction_snapshot_put_nested_user(
    store, "branch-a", "one", "carol", 30L,
  )
  let query = query_transaction_snapshot_age_ordered_users_query()
  query.from[0].all_descendants = true
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("alice"), structured_query_user_name("bob")],
  )
  query_transaction_snapshot_put_nested_user(
    store, "branch-a", "two", "eve", 15L,
  )
  query_transaction_snapshot_expect_pagination_commit_aborted(
    store, transaction,
  )
}

///|
async test "transaction query limit detects an intermediate phantom deleted before commit" {
  let store = DocumentStore::new()
  query_transaction_snapshot_seed_ages(store, "branch-a")
  let query = query_transaction_snapshot_age_ordered_users_query()
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let transaction = query_transaction_snapshot_run_pagination_query_transaction(
    store,
    query,
    [structured_query_user_name("alice"), structured_query_user_name("bob")],
  )
  structured_query_put_user(store, "branch-a", "ephemeral", 15L, [], false)
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = structured_query_user_name("ephemeral")
  store.delete_document("branch-a", delete, 3600L)
  query_transaction_snapshot_expect_pagination_commit_aborted(
    store, transaction,
  )
}
