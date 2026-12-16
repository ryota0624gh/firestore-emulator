///|
/// Shared FAULT-001 request builders used by whitebox tests and the executable
/// smoke mode.

///|
fn fault001_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn fault001_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn fault001_document_name(collection : String, document_id : String) -> String {
  fault001_parent() + "/" + collection + "/" + document_id
}

///|
fn fault001_document(score : Int64) -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.fields["score"] = integer_value(score)
  document
}

///|
fn fault001_create_request(
  collection : String,
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = fault001_parent()
  request.collection_id = collection
  request.document_id = document_id
  request.document = Some(fault001_document(1))
  request
}

///|
fn fault001_get_request(
  collection : String,
  document_id : String,
) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = fault001_document_name(collection, document_id)
  request
}

///|
fn fault001_commit_request(
  collection : String,
  document_id : String,
  score : Int64,
) -> @firestore.CommitRequest {
  let input = fault001_document(score)
  input.name = fault001_document_name(collection, document_id)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  write.update_mask = Some(mask)
  let request : @firestore.CommitRequest = Default::default()
  request.database = fault001_database()
  request.writes.push(write)
  request
}
