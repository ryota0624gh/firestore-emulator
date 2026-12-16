///|
fn transaction_isolation_read_write_options() -> @firestore.TransactionOptions {
  let read_write : @firestore.TransactionOptions_ReadWrite = Default::default()
  read_write.concurrency_mode = @firestore.TransactionOptions_ConcurrencyMode::OPTIMISTIC
  let options : @firestore.TransactionOptions = Default::default()
  options.mode = @firestore.TransactionOptions_Mode::ReadWrite(read_write)
  options
}

///|
fn transaction_isolation_begin_read_write() -> @firestore.BeginTransactionRequest {
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = document_crud_database()
  request.options = Some(transaction_isolation_read_write_options())
  request
}

///|
fn transaction_isolation_begin_read_only(
  read_time : @wellknown.Timestamp,
) -> @firestore.BeginTransactionRequest {
  let read_only : @firestore.TransactionOptions_ReadOnly = Default::default()
  read_only.consistency_selector = @firestore.TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(
    read_time,
  )
  let options : @firestore.TransactionOptions = Default::default()
  options.mode = @firestore.TransactionOptions_Mode::ReadOnly(read_only)
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = document_crud_database()
  request.options = Some(options)
  request
}

///|
fn transaction_isolation_transactional_get(
  name : String,
  transaction : Bytes,
) -> @firestore.GetDocumentRequest {
  let request = document_crud_get_request(name)
  request.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::Transaction(
    transaction,
  )
  request
}

///|
fn transaction_isolation_score_write(
  name : String,
  score : Int64,
) -> @firestore.Write {
  let input : @firestore.Document = Default::default()
  input.name = name
  input.fields["score"] = integer_value(score)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  write.update_mask = Some(mask)
  write
}

///|
fn transaction_isolation_commit(
  transaction : Bytes,
  writes : Array[@firestore.Write],
) -> @firestore.CommitRequest {
  let request : @firestore.CommitRequest = Default::default()
  request.database = document_crud_database()
  request.transaction = transaction
  request.writes = writes
  request
}

///|
test "read-write transaction conflict aborts loser instead of official emulator lock-like serialization" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let first = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  let second = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2001L,
  )

  let first_read = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      first.transaction,
    ),
  )
  assert_eq(first_read.fields["score"], integer_value(1))
  let second_read = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      second.transaction,
    ),
  )
  assert_eq(second_read.fields["score"], integer_value(1))

  let first_commit = store.commit_documents(
    "branch-a",
    transaction_isolation_commit(first.transaction, [
      transaction_isolation_score_write(document_crud_alice(), 2L),
    ]),
    3000L,
  )
  assert_eq(first_commit.write_results.length(), 1)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(second.transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          3001L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
  let committed = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(committed.fields["score"], integer_value(2))
}

///|
test "read-write transaction snapshot starts at first read and then stays stable" {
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

  let before_first_read : @firestore.Document = Default::default()
  before_first_read.name = document_crud_alice()
  before_first_read.fields["score"] = integer_value(9)
  let before_first_read_update : @firestore.UpdateDocumentRequest = Default::default()
  before_first_read_update.document = Some(before_first_read)
  ignore(store.update_document("branch-a", before_first_read_update, 2500L))

  let first_read = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      transaction.transaction,
    ),
  )
  assert_eq(first_read.fields["score"], integer_value(9))

  let after_first_read : @firestore.Document = Default::default()
  after_first_read.name = document_crud_alice()
  after_first_read.fields["score"] = integer_value(10)
  let after_first_read_update : @firestore.UpdateDocumentRequest = Default::default()
  after_first_read_update.document = Some(after_first_read)
  ignore(store.update_document("branch-a", after_first_read_update, 2600L))

  let second_read = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      transaction.transaction,
    ),
  )
  assert_eq(second_read.fields["score"], integer_value(9))
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(transaction.transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
test "write after begin before first read joins the snapshot without conflict" {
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

  let input : @firestore.Document = Default::default()
  input.name = document_crud_alice()
  input.fields["score"] = integer_value(9)
  let outside_update : @firestore.UpdateDocumentRequest = Default::default()
  outside_update.document = Some(input)
  ignore(store.update_document("branch-a", outside_update, 2500L))

  let snapshot_read = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      transaction.transaction,
    ),
  )
  assert_eq(snapshot_read.fields["score"], integer_value(9))
  let committed = store.commit_documents(
    "branch-a",
    transaction_isolation_commit(transaction.transaction, [
      transaction_isolation_score_write(document_crud_alice(), 3L),
    ]),
    3000L,
  )
  assert_eq(committed.write_results.length(), 1)
}

///|
test "read-only transaction reads the requested read time and rollback closes it" {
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
    store.update_document(
      "branch-a",
      {
        let input : @firestore.Document = Default::default()
        input.name = document_crud_alice()
        input.fields["score"] = integer_value(2)
        input.fields["displayName"] = string_value("Alice")
        let request : @firestore.UpdateDocumentRequest = Default::default()
        request.document = Some(input)
        request
      },
      base + 2000L,
    ),
  )

  let transaction = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_only(
      timestamp_from_unix_millis(base + 1500L),
    ),
    base + 3000L,
  )
  let snapshot = store.get_document(
    "branch-a",
    transaction_isolation_transactional_get(
      document_crud_alice(),
      transaction.transaction,
    ),
  )
  assert_eq(snapshot.fields["score"], integer_value(1))

  let direct_read_time = document_crud_get_request(document_crud_alice())
  direct_read_time.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(
    timestamp_from_unix_millis(base + 2500L),
  )
  let current_at_read_time = store.get_document("branch-a", direct_read_time)
  assert_eq(current_at_read_time.fields["score"], integer_value(2))

  let rollback : @firestore.RollbackRequest = Default::default()
  rollback.database = document_crud_database()
  rollback.transaction = transaction.transaction
  store.rollback_transaction("branch-a", rollback)
  expect_status_error(
    () => {
      ignore(
        store.get_document(
          "branch-a",
          transaction_isolation_transactional_get(
            document_crud_alice(),
            transaction.transaction,
          ),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "blind write-write transaction conflicts are detected" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let first = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2000L,
  )
  let second = store.begin_transaction(
    "branch-a",
    transaction_isolation_begin_read_write(),
    2001L,
  )
  ignore(
    store.commit_documents(
      "branch-a",
      transaction_isolation_commit(first.transaction, [
        transaction_isolation_score_write(document_crud_alice(), 2L),
      ]),
      3000L,
    ),
  )
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(second.transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          3001L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
test "batch get new_transaction returns a token and records conflict reads" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let batch : @firestore.BatchGetDocumentsRequest = Default::default()
  batch.database = document_crud_database()
  batch.documents.push(document_crud_alice())
  batch.consistency_selector = @firestore.BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(
    transaction_isolation_read_write_options(),
  )
  let responses = store.batch_get_documents("branch-a", batch, 2000L)
  assert_eq(responses.length(), 1)
  let transaction = responses[0].transaction
  assert_true(transaction.length() > 0)

  let input : @firestore.Document = Default::default()
  input.name = document_crud_alice()
  input.fields["score"] = integer_value(9)
  let outside_update : @firestore.UpdateDocumentRequest = Default::default()
  outside_update.document = Some(input)
  ignore(store.update_document("branch-a", outside_update, 2500L))

  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::Aborted,
  )
}

///|
test "batch get new_transaction defaults to read-only" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let batch : @firestore.BatchGetDocumentsRequest = Default::default()
  batch.database = document_crud_database()
  batch.documents.push(document_crud_alice())
  batch.consistency_selector = @firestore.BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(
    Default::default(),
  )
  let responses = store.batch_get_documents("branch-a", batch, 2000L)
  assert_eq(responses.length(), 1)
  expect_status_error(
    () => {
      ignore(
        store.commit_documents(
          "branch-a",
          transaction_isolation_commit(responses[0].transaction, [
            transaction_isolation_score_write(document_crud_alice(), 3L),
          ]),
          3000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}
