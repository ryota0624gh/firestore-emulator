///|
/// Shared SIM-001 request builders used by both whitebox tests and the
/// executable smoke mode.

///|
fn sim001_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn sim001_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn sim001_fixed_document_name() -> String {
  sim001_parent() + "/users/sim001-fixed"
}

///|
fn sim001_document() -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(1)
  document
}

///|
fn sim001_create_request(
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let input = sim001_document()
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = sim001_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(input)
  request
}

///|
fn sim001_create_fixed_request() -> @firestore.CreateDocumentRequest {
  sim001_create_request("sim001-fixed")
}

///|
fn sim001_get_fixed_request() -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = sim001_fixed_document_name()
  request
}

///|
fn sim001_server_time_commit() -> @firestore.CommitRequest {
  let server_time : @firestore.DocumentTransform_FieldTransform = Default::default()
  server_time.field_path = "serverTime"
  server_time.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::SetToServerValue(
    @firestore.DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME,
  )
  let increment : @firestore.DocumentTransform_FieldTransform = Default::default()
  increment.field_path = "score"
  increment.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
    integer_value(2),
  )
  let transform : @firestore.DocumentTransform = Default::default()
  transform.document = sim001_fixed_document_name()
  transform.field_transforms.push(server_time)
  transform.field_transforms.push(increment)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Transform(transform)
  let request : @firestore.CommitRequest = Default::default()
  request.database = sim001_database()
  request.writes.push(write)
  request
}

///|
fn sim001_begin_transaction_request() -> @firestore.BeginTransactionRequest {
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = sim001_database()
  request
}

///|
fn sim001_clock_payload(delta_millis : Int64) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_int64_be(delta_millis)
  buf.to_bytes()
}
