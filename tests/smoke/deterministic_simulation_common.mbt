///|
/// Shared deterministic-simulation request builders used by both whitebox tests and the
/// executable smoke mode.

///|
fn deterministic_simulation_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn deterministic_simulation_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn deterministic_simulation_fixed_document_name() -> String {
  deterministic_simulation_parent() + "/users/deterministic-simulation-fixed"
}

///|
fn deterministic_simulation_document() -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(1)
  document
}

///|
fn deterministic_simulation_create_request(
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let input = deterministic_simulation_document()
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = deterministic_simulation_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(input)
  request
}

///|
fn deterministic_simulation_create_fixed_request() -> @firestore.CreateDocumentRequest {
  deterministic_simulation_create_request("deterministic-simulation-fixed")
}

///|
fn deterministic_simulation_get_fixed_request() -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = deterministic_simulation_fixed_document_name()
  request
}

///|
fn deterministic_simulation_server_time_commit() -> @firestore.CommitRequest {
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
  transform.document = deterministic_simulation_fixed_document_name()
  transform.field_transforms.push(server_time)
  transform.field_transforms.push(increment)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Transform(transform)
  let request : @firestore.CommitRequest = Default::default()
  request.database = deterministic_simulation_database()
  request.writes.push(write)
  request
}

///|
fn deterministic_simulation_begin_transaction_request() -> @firestore.BeginTransactionRequest {
  let request : @firestore.BeginTransactionRequest = Default::default()
  request.database = deterministic_simulation_database()
  request
}

///|
fn deterministic_simulation_clock_payload(delta_millis : Int64) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_int64_be(delta_millis)
  buf.to_bytes()
}
