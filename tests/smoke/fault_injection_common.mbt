///|
/// Shared fault-injection request builders used by whitebox tests and the executable
/// smoke mode.

///|
fn fault_injection_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn fault_injection_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn fault_injection_document_name(
  collection : String,
  document_id : String,
) -> String {
  fault_injection_parent() + "/" + collection + "/" + document_id
}

///|
fn fault_injection_document(score : Int64) -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.fields["score"] = integer_value(score)
  document
}

///|
fn fault_injection_create_request(
  collection : String,
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = fault_injection_parent()
  request.collection_id = collection
  request.document_id = document_id
  request.document = Some(fault_injection_document(1))
  request
}

///|
fn fault_injection_get_request(
  collection : String,
  document_id : String,
) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = fault_injection_document_name(collection, document_id)
  request
}

///|
fn fault_injection_commit_request(
  collection : String,
  document_id : String,
  score : Int64,
) -> @firestore.CommitRequest {
  let input = fault_injection_document(score)
  input.name = fault_injection_document_name(collection, document_id)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  write.update_mask = Some(mask)
  let request : @firestore.CommitRequest = Default::default()
  request.database = fault_injection_database()
  request.writes.push(write)
  request
}
