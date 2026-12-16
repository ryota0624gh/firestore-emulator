///|
fn batch_list_transaction_snapshot_update_alice_score(
  store : DocumentStore,
  score : Int64,
  now_millis : Int64,
) -> Unit raise {
  let input : @firestore.Document = Default::default()
  input.name = document_crud_alice()
  input.fields["score"] = integer_value(score)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(input)
  ignore(store.update_document("branch-a", request, now_millis))
}

///|
fn batch_list_transaction_snapshot_batch_read(
  transaction : Bytes,
) -> @firestore.BatchGetDocumentsRequest {
  let request : @firestore.BatchGetDocumentsRequest = Default::default()
  request.database = document_crud_database()
  request.documents.push(document_crud_alice())
  request.consistency_selector = @firestore.BatchGetDocumentsRequest_ConsistencySelector::Transaction(
    transaction,
  )
  request
}

///|
fn batch_list_transaction_snapshot_list_read(
  transaction : Bytes,
) -> @firestore.ListDocumentsRequest {
  let request : @firestore.ListDocumentsRequest = Default::default()
  request.parent = document_crud_parent()
  request.collection_id = "users"
  request.consistency_selector = @firestore.ListDocumentsRequest_ConsistencySelector::Transaction(
    transaction,
  )
  request
}

///|
fn batch_list_transaction_snapshot_expect_aborted_commit(
  store : DocumentStore,
  transaction : Bytes,
) -> Unit raise {
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          4000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
test "batch get transaction snapshot starts at first read" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  batch_list_transaction_snapshot_update_alice_score(store, 9L, 2400L)

  let first = store.batch_get_documents(
    "branch-a",
    batch_list_transaction_snapshot_batch_read(transaction.transaction),
    2500L,
  )
  assert_eq(first[0].read_time, Some(timestamp_from_unix_millis(2500L)))
  match first[0].result {
    @firestore.BatchGetDocumentsResponse_Result::Found(document) =>
      assert_eq(document.fields["score"], integer_value(9))
    _ => fail("first batch read did not find alice")
  }

  batch_list_transaction_snapshot_update_alice_score(store, 10L, 2600L)
  let second = store.batch_get_documents(
    "branch-a",
    batch_list_transaction_snapshot_batch_read(transaction.transaction),
    2700L,
  )
  assert_eq(second[0].read_time, Some(timestamp_from_unix_millis(2500L)))
  match second[0].result {
    @firestore.BatchGetDocumentsResponse_Result::Found(document) =>
      assert_eq(document.fields["score"], integer_value(9))
    _ => fail("second batch read did not find alice")
  }
  batch_list_transaction_snapshot_expect_aborted_commit(
    store,
    transaction.transaction,
  )
}

///|
test "list documents transaction snapshot starts at first read" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  batch_list_transaction_snapshot_update_alice_score(store, 9L, 2400L)

  let first = store.list_documents(
    "branch-a",
    batch_list_transaction_snapshot_list_read(transaction.transaction),
  )
  assert_eq(first.documents.length(), 1)
  assert_eq(first.documents[0].fields["score"], integer_value(9))

  batch_list_transaction_snapshot_update_alice_score(store, 10L, 2600L)
  let second = store.list_documents(
    "branch-a",
    batch_list_transaction_snapshot_list_read(transaction.transaction),
  )
  assert_eq(second.documents.length(), 1)
  assert_eq(second.documents[0].fields["score"], integer_value(9))
  batch_list_transaction_snapshot_expect_aborted_commit(
    store,
    transaction.transaction,
  )
}

///|
test "list documents transaction detects a post-first-read phantom" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  let first = store.list_documents(
    "branch-a",
    batch_list_transaction_snapshot_list_read(transaction.transaction),
  )
  assert_eq(first.documents.length(), 1)

  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("bob", document_crud_document("")),
      2500L,
    ),
  )
  let second = store.list_documents(
    "branch-a",
    batch_list_transaction_snapshot_list_read(transaction.transaction),
  )
  assert_eq(second.documents.length(), 1)
  batch_list_transaction_snapshot_expect_aborted_commit(
    store,
    transaction.transaction,
  )
}

///|
test "batch get read_time response uses the requested snapshot time" {
  let store = DocumentStore::new()
  let base = simulation_initial_clock_millis()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      base + 1000L,
    ),
  )
  batch_list_transaction_snapshot_update_alice_score(store, 2L, base + 2000L)
  let request : @firestore.BatchGetDocumentsRequest = Default::default()
  request.database = document_crud_database()
  request.documents.push(document_crud_alice())
  let read_time = timestamp_from_unix_millis(base + 1500L)
  request.consistency_selector = @firestore.BatchGetDocumentsRequest_ConsistencySelector::ReadTime(
    read_time,
  )
  let responses = store.batch_get_documents("branch-a", request, base + 3000L)
  assert_eq(responses[0].read_time, Some(read_time))
  match responses[0].result {
    @firestore.BatchGetDocumentsResponse_Result::Found(document) =>
      assert_eq(document.fields["score"], integer_value(1))
    _ => fail("read_time batch read did not find alice")
  }
}
