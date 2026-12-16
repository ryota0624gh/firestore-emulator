///|
fn[T : @protobuf.Write] document_crud_smoke_encode(message : T) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(message, writer)
  writer.to_bytes()
}

///|
fn[T : @protobuf.Read] document_crud_smoke_decode(payload : Bytes) -> T raise {
  @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read
}

///|
fn document_crud_smoke_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn document_crud_smoke_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn document_crud_smoke_document_name() -> String {
  document_crud_smoke_parent() + "/users/alice"
}

///|
fn document_crud_smoke_metadata(branch : String) -> Array[@header.Header] {
  [{ name: b"x-emulator-branch", value: @utf8.encode(branch), }]
}

///|
async fn document_crud_smoke_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=document_crud_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn document_crud_smoke_create_request() -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(1)
  document.fields["highScore"] = integer_value(3)
  document.fields["lowScore"] = integer_value(8)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_smoke_parent()
  request.collection_id = "users"
  request.document_id = "alice"
  request.document = Some(document)
  request
}

///|
fn document_crud_smoke_get_request() -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = document_crud_smoke_document_name()
  request
}

///|
fn document_crud_smoke_transform_commit() -> @firestore.CommitRequest {
  let increment : @firestore.DocumentTransform_FieldTransform = Default::default()
  increment.field_path = "score"
  increment.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
    integer_value(2),
  )
  let maximum : @firestore.DocumentTransform_FieldTransform = Default::default()
  maximum.field_path = "highScore"
  maximum.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
    integer_value(5),
  )
  let minimum : @firestore.DocumentTransform_FieldTransform = Default::default()
  minimum.field_path = "lowScore"
  minimum.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
    integer_value(6),
  )
  let transform : @firestore.DocumentTransform = Default::default()
  transform.document = document_crud_smoke_document_name()
  transform.field_transforms.push(increment)
  transform.field_transforms.push(maximum)
  transform.field_transforms.push(minimum)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Transform(transform)
  let request : @firestore.CommitRequest = Default::default()
  request.database = document_crud_smoke_database()
  request.writes.push(write)
  request
}

///|
fn document_crud_smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("document CRUD smoke: \{message}")
  }
}

///|
fn document_crud_smoke_decode_document(
  payload : Bytes,
) -> @firestore.Document raise {
  document_crud_smoke_decode(payload)
}

///|
fn document_crud_smoke_decode_list(
  payload : Bytes,
) -> @firestore.ListDocumentsResponse raise {
  document_crud_smoke_decode(payload)
}

///|
fn document_crud_smoke_decode_batch(
  payload : Bytes,
) -> @firestore.BatchGetDocumentsResponse raise {
  document_crud_smoke_decode(payload)
}

///|
fn document_crud_smoke_decode_commit(
  payload : Bytes,
) -> @firestore.CommitResponse raise {
  document_crud_smoke_decode(payload)
}

///|
/// End-to-end document CRUD smoke check. It expects a running router and exercises
/// real protobuf bytes through router/worker IPC, including success and gRPC
/// error status propagation.
pub async fn run_document_crud_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let create_bytes = document_crud_smoke_encode(
      document_crud_smoke_create_request(),
    )
    let (create_status, create_messages, create_message) = document_crud_smoke_rpc(
      channel, "document-crud-a", create_document_path, create_bytes,
    )
    document_crud_smoke_expect(
      create_status == 0,
      "CreateDocument failed with status \{create_status}: \{create_message}",
    )
    document_crud_smoke_expect(
      create_messages.length() == 1,
      "CreateDocument returned \{create_messages.length()} messages",
    )
    let created = document_crud_smoke_decode_document(create_messages[0])
    document_crud_smoke_expect(
      created.name == document_crud_smoke_document_name(),
      "CreateDocument returned unexpected name \{created.name}",
    )
    document_crud_smoke_expect(
      created.fields.get("score") == Some(integer_value(1)),
      "CreateDocument did not store score",
    )

    let (duplicate_status, _, _) = document_crud_smoke_rpc(
      channel, "document-crud-a", create_document_path, create_bytes,
    )
    document_crud_smoke_expect(
      duplicate_status == @moonrpc.Status::AlreadyExists.code(),
      "duplicate CreateDocument returned status \{duplicate_status}, expected ALREADY_EXISTS",
    )

    let beta_list_request : @firestore.ListDocumentsRequest = Default::default()
    beta_list_request.parent = document_crud_smoke_parent()
    beta_list_request.collection_id = "users"
    let (beta_status, beta_messages, _) = document_crud_smoke_rpc(
      channel,
      "document-crud-b",
      list_documents_path,
      document_crud_smoke_encode(beta_list_request),
    )
    document_crud_smoke_expect(
      beta_status == 0,
      "ListDocuments on empty branch failed",
    )
    let beta_list = document_crud_smoke_decode_list(beta_messages[0])
    document_crud_smoke_expect(
      beta_list.documents.length() == 0,
      "branch isolation leaked a document into document-crud-b",
    )

    let (commit_status, commit_messages, commit_message) = document_crud_smoke_rpc(
      channel,
      "document-crud-a",
      commit_path,
      document_crud_smoke_encode(document_crud_smoke_transform_commit()),
    )
    document_crud_smoke_expect(
      commit_status == 0,
      "Commit transform failed with status \{commit_status}: \{commit_message}",
    )
    let commit_response = document_crud_smoke_decode_commit(commit_messages[0])
    document_crud_smoke_expect(
      commit_response.write_results.length() == 1,
      "Commit returned unexpected write result count",
    )
    let transform_results = commit_response.write_results[0].transform_results
    document_crud_smoke_expect(
      transform_results.length() == 3,
      "Commit returned unexpected transform result count",
    )
    document_crud_smoke_expect(
      transform_results.get(1) == Some(integer_value(5)),
      "maximum transform result was not highScore=5",
    )
    document_crud_smoke_expect(
      transform_results.get(2) == Some(integer_value(6)),
      "minimum transform result was not lowScore=6",
    )

    let get_bytes = document_crud_smoke_encode(
      document_crud_smoke_get_request(),
    )
    let (get_status, get_messages, get_message) = document_crud_smoke_rpc(
      channel, "document-crud-a", get_document_path, get_bytes,
    )
    document_crud_smoke_expect(
      get_status == 0,
      "GetDocument failed with status \{get_status}: \{get_message}",
    )
    let fetched = document_crud_smoke_decode_document(get_messages[0])
    document_crud_smoke_expect(
      fetched.fields.get("score") == Some(integer_value(3)),
      "increment transform did not produce score=3",
    )
    document_crud_smoke_expect(
      fetched.fields.get("highScore") == Some(integer_value(5)),
      "maximum transform did not produce highScore=5",
    )
    document_crud_smoke_expect(
      fetched.fields.get("lowScore") == Some(integer_value(6)),
      "minimum transform did not produce lowScore=6",
    )

    let batch_request : @firestore.BatchGetDocumentsRequest = Default::default()
    batch_request.database = document_crud_smoke_database()
    batch_request.documents.push(document_crud_smoke_document_name())
    batch_request.documents.push(
      document_crud_smoke_parent() + "/users/missing",
    )
    let (batch_status, batch_messages, batch_message) = document_crud_smoke_rpc(
      channel,
      "document-crud-a",
      batch_get_documents_path,
      document_crud_smoke_encode(batch_request),
    )
    document_crud_smoke_expect(
      batch_status == 0,
      "BatchGetDocuments failed with status \{batch_status}: \{batch_message}",
    )
    document_crud_smoke_expect(
      batch_messages.length() == 2,
      "BatchGetDocuments returned \{batch_messages.length()} messages",
    )
    let batch_found = document_crud_smoke_decode_batch(batch_messages[0])
    let batch_missing = document_crud_smoke_decode_batch(batch_messages[1])
    document_crud_smoke_expect(
      batch_found.result
      is @firestore.BatchGetDocumentsResponse_Result::Found(_),
      "first BatchGetDocuments result was not found",
    )
    document_crud_smoke_expect(
      batch_missing.result
      is @firestore.BatchGetDocumentsResponse_Result::Missing(_),
      "second BatchGetDocuments result was not missing",
    )

    let delete_request : @firestore.DeleteDocumentRequest = Default::default()
    delete_request.name = document_crud_smoke_document_name()
    let (delete_status, _, delete_message) = document_crud_smoke_rpc(
      channel,
      "document-crud-a",
      delete_document_path,
      document_crud_smoke_encode(delete_request),
    )
    document_crud_smoke_expect(
      delete_status == 0,
      "DeleteDocument failed with status \{delete_status}: \{delete_message}",
    )
    let (missing_status, _, _) = document_crud_smoke_rpc(
      channel, "document-crud-a", get_document_path, get_bytes,
    )
    document_crud_smoke_expect(
      missing_status == @moonrpc.Status::NotFound.code(),
      "GetDocument after delete returned status \{missing_status}, expected NOT_FOUND",
    )

    channel.close()
    pump.cancel()
    println("document-crud-smoke status=ok")
  })
}
