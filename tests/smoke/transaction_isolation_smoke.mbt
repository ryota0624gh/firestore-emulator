///|
fn transaction_isolation_smoke_decode_begin(
  payload : Bytes,
) -> @firestore.BeginTransactionResponse raise {
  document_crud_smoke_decode(payload)
}

///|
fn transaction_isolation_smoke_begin_read_write() -> @firestore.BeginTransactionRequest {
  let read_write : @firestore.TransactionOptions_ReadWrite = Default::default()
  read_write.concurrency_mode = @firestore.TransactionOptions_ConcurrencyMode::OPTIMISTIC
  let options : @firestore.TransactionOptions = Default::default()
  options.mode = @firestore.TransactionOptions_Mode::ReadWrite(read_write)
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = document_crud_smoke_database()
  request.options = Some(options)
  request
}

///|
fn transaction_isolation_smoke_begin_read_only(
  read_time : @wellknown.Timestamp,
) -> @firestore.BeginTransactionRequest {
  let read_only : @firestore.TransactionOptions_ReadOnly = Default::default()
  read_only.consistency_selector = @firestore.TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(
    read_time,
  )
  let options : @firestore.TransactionOptions = Default::default()
  options.mode = @firestore.TransactionOptions_Mode::ReadOnly(read_only)
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = document_crud_smoke_database()
  request.options = Some(options)
  request
}

///|
fn transaction_isolation_smoke_transactional_get(
  transaction : Bytes,
) -> @firestore.GetDocumentRequest {
  let request = document_crud_smoke_get_request()
  request.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::Transaction(
    transaction,
  )
  request
}

///|
fn transaction_isolation_smoke_score_write(score : Int64) -> @firestore.Write {
  let input : @firestore.Document = Default::default()
  input.name = document_crud_smoke_document_name()
  input.fields["score"] = integer_value(score)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  write.update_mask = Some(mask)
  write
}

///|
fn transaction_isolation_smoke_commit(
  transaction : Bytes,
  score : Int64,
) -> @firestore.CommitRequest {
  let request : @firestore.CommitRequest = Default::default()
  request.database = document_crud_smoke_database()
  request.transaction = transaction
  request.writes.push(transaction_isolation_smoke_score_write(score))
  request
}

///|
async fn transaction_isolation_smoke_begin(
  channel : @net.MuxChannel,
  request : @firestore.BeginTransactionRequest,
) -> @firestore.BeginTransactionResponse {
  let (status, messages, message) = document_crud_smoke_rpc(
    channel,
    "transaction-isolation-a",
    begin_transaction_path,
    document_crud_smoke_encode(request),
  )
  document_crud_smoke_expect(
    status == 0,
    "BeginTransaction failed with status \{status}: \{message}",
  )
  transaction_isolation_smoke_decode_begin(messages[0])
}

///|
/// End-to-end transaction isolation smoke check over real protobuf bytes and router/worker IPC.
pub async fn run_transaction_isolation_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let (create_status, create_messages, create_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      create_document_path,
      document_crud_smoke_encode(document_crud_smoke_create_request()),
    )
    document_crud_smoke_expect(
      create_status == 0,
      "CreateDocument failed with status \{create_status}: \{create_message}",
    )
    let created = document_crud_smoke_decode_document(create_messages[0])
    let create_time = match created.update_time {
      Some(timestamp) => timestamp
      None =>
        raise Failure::Failure(
          "transaction isolation smoke: create_time is missing",
        )
    }

    let first = transaction_isolation_smoke_begin(
      channel,
      transaction_isolation_smoke_begin_read_write(),
    )
    let second = transaction_isolation_smoke_begin(
      channel,
      transaction_isolation_smoke_begin_read_write(),
    )
    let first_get = document_crud_smoke_encode(
      transaction_isolation_smoke_transactional_get(first.transaction),
    )
    let (first_get_status, first_get_messages, first_get_message) = document_crud_smoke_rpc(
      channel, "transaction-isolation-a", get_document_path, first_get,
    )
    document_crud_smoke_expect(
      first_get_status == 0,
      "transactional GetDocument failed with status \{first_get_status}: \{first_get_message}",
    )
    let first_document = document_crud_smoke_decode_document(
      first_get_messages[0],
    )
    document_crud_smoke_expect(
      first_document.fields.get("score") == Some(integer_value(1)),
      "first transaction did not read score=1",
    )
    let second_get = document_crud_smoke_encode(
      transaction_isolation_smoke_transactional_get(second.transaction),
    )
    let (second_get_status, _, second_get_message) = document_crud_smoke_rpc(
      channel, "transaction-isolation-a", get_document_path, second_get,
    )
    document_crud_smoke_expect(
      second_get_status == 0,
      "second transactional GetDocument failed with status \{second_get_status}: \{second_get_message}",
    )

    let (first_commit_status, _, first_commit_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      commit_path,
      document_crud_smoke_encode(
        transaction_isolation_smoke_commit(first.transaction, 2L),
      ),
    )
    document_crud_smoke_expect(
      first_commit_status == 0,
      "first transactional Commit failed with status \{first_commit_status}: \{first_commit_message}",
    )
    let (second_commit_status, _, second_commit_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      commit_path,
      document_crud_smoke_encode(
        transaction_isolation_smoke_commit(second.transaction, 3L),
      ),
    )
    document_crud_smoke_expect(
      second_commit_status == @moonrpc.Status::Aborted.code(),
      "conflicting Commit returned status \{second_commit_status} (\{second_commit_message}), expected ABORTED",
    )

    let deferred = transaction_isolation_smoke_begin(
      channel,
      transaction_isolation_smoke_begin_read_write(),
    )
    let before_first_read : @firestore.Document = Default::default()
    before_first_read.name = document_crud_smoke_document_name()
    before_first_read.fields["score"] = integer_value(5)
    let before_first_read_update : @firestore.UpdateDocumentRequest = Default::default()
    before_first_read_update.document = Some(before_first_read)
    let (before_first_read_status, _, before_first_read_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      update_document_path,
      document_crud_smoke_encode(before_first_read_update),
    )
    document_crud_smoke_expect(
      before_first_read_status == 0,
      "pre-first-read UpdateDocument failed with status \{before_first_read_status}: \{before_first_read_message}",
    )
    let (deferred_get_status, deferred_get_messages, deferred_get_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      get_document_path,
      document_crud_smoke_encode(
        transaction_isolation_smoke_transactional_get(deferred.transaction),
      ),
    )
    document_crud_smoke_expect(
      deferred_get_status == 0,
      "first-read transactional GetDocument failed with status \{deferred_get_status}: \{deferred_get_message}",
    )
    let deferred_document = document_crud_smoke_decode_document(
      deferred_get_messages[0],
    )
    document_crud_smoke_expect(
      deferred_document.fields.get("score") == Some(integer_value(5)),
      "read-write transaction did not use a first-read snapshot",
    )
    let (deferred_commit_status, _, deferred_commit_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      commit_path,
      document_crud_smoke_encode(
        transaction_isolation_smoke_commit(deferred.transaction, 6L),
      ),
    )
    document_crud_smoke_expect(
      deferred_commit_status == 0,
      "pre-first-read write unexpectedly conflicted with status \{deferred_commit_status}: \{deferred_commit_message}",
    )

    // Keep the create and update timestamps distinct even on a millisecond clock.
    @async.sleep(5)
    let input : @firestore.Document = Default::default()
    input.name = document_crud_smoke_document_name()
    input.fields["score"] = integer_value(4)
    let update_request : @firestore.UpdateDocumentRequest = Default::default()
    update_request.document = Some(input)
    let (update_status, _, update_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      update_document_path,
      document_crud_smoke_encode(update_request),
    )
    document_crud_smoke_expect(
      update_status == 0,
      "UpdateDocument failed with status \{update_status}: \{update_message}",
    )

    let read_only = transaction_isolation_smoke_begin(
      channel,
      transaction_isolation_smoke_begin_read_only(create_time),
    )
    let (read_only_status, read_only_messages, read_only_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      get_document_path,
      document_crud_smoke_encode(
        transaction_isolation_smoke_transactional_get(read_only.transaction),
      ),
    )
    document_crud_smoke_expect(
      read_only_status == 0,
      "read-only transactional GetDocument failed with status \{read_only_status}: \{read_only_message}",
    )
    let historical = document_crud_smoke_decode_document(read_only_messages[0])
    document_crud_smoke_expect(
      historical.fields.get("score") == Some(integer_value(1)),
      "read-only transaction did not read the create-time snapshot",
    )

    let rollback : @firestore.RollbackRequest = Default::default()
    rollback.database = document_crud_smoke_database()
    rollback.transaction = read_only.transaction
    let (rollback_status, _, rollback_message) = document_crud_smoke_rpc(
      channel,
      "transaction-isolation-a",
      rollback_path,
      document_crud_smoke_encode(rollback),
    )
    document_crud_smoke_expect(
      rollback_status == 0,
      "Rollback failed with status \{rollback_status}: \{rollback_message}",
    )

    channel.close()
    pump.cancel()
    println("transaction-isolation-smoke status=ok")
  })
}
