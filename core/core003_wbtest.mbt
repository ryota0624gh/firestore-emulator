///|
fn core003_parent() -> String {
  "projects/demo/databases/(default)/documents"
}

///|
fn core003_database() -> String {
  "projects/demo/databases/(default)"
}

///|
fn core003_alice() -> String {
  core003_parent() + "/users/alice"
}

///|
fn core003_document(name : String) -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.name = name
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(1)
  document
}

///|
fn core003_create_request(
  document_id : String,
  document : @firestore.Document,
) -> @firestore.CreateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.fields = document.fields
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = core003_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(input)
  request
}

///|
fn core003_get_request(name : String) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  request
}

///|
fn core003_exists_precondition(exists : Bool) -> @firestore.Precondition {
  let precondition : @firestore.Precondition = Default::default()
  precondition.condition_type = @firestore.Precondition_ConditionType::Exists(
    exists,
  )
  precondition
}

///|
fn core003_update_time_precondition(
  update_time : @wellknown.Timestamp,
) -> @firestore.Precondition {
  let precondition : @firestore.Precondition = Default::default()
  precondition.condition_type = @firestore.Precondition_ConditionType::UpdateTime(
    update_time,
  )
  precondition
}

///|
fn expect_status_error(
  f : () -> Unit raise,
  expected : @moonrpc.Status,
) -> Unit raise {
  let matched = try {
    f()
    false
  } catch {
    @wire.StatusError(status, _) => status == expected
    _ => false
  }
  assert_true(matched)
}

///|
test "document create get update delete lifecycle and error codes" {
  let store = DocumentStore::new()
  let created = store.create_document(
    "branch-a",
    core003_create_request("alice", core003_document("")),
    1000L,
  )
  assert_eq(created.name, core003_alice())
  assert_eq(created.create_time, Some(timestamp_from_unix_millis(1000L)))
  assert_eq(created.update_time, Some(timestamp_from_unix_millis(1000L)))
  assert_eq(created.fields["displayName"], string_value("Alice"))

  expect_status_error(
    () => {
      ignore(
        store.create_document(
          "branch-a",
          core003_create_request("alice", core003_document("")),
          1001L,
        ),
      )
    },
    @moonrpc.Status::AlreadyExists,
  )

  let fetched = store.get_document(
    "branch-a",
    core003_get_request(core003_alice()),
  )
  assert_eq(fetched.fields["score"], integer_value(1))

  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["score"] = integer_value(5)
  let update_mask : @firestore.DocumentMask = Default::default()
  update_mask.field_paths.push("score")
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  update.update_mask = Some(update_mask)
  let updated = store.update_document("branch-a", update, 2000L)
  assert_eq(updated.fields["score"], integer_value(5))
  assert_eq(updated.fields["displayName"], string_value("Alice"))
  assert_eq(updated.create_time, Some(timestamp_from_unix_millis(1000L)))
  assert_eq(updated.update_time, Some(timestamp_from_unix_millis(2000L)))

  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = core003_alice()
  store.delete_document("branch-a", delete, 4000L)
  expect_status_error(
    () => {
      ignore(
        store.get_document("branch-a", core003_get_request(core003_alice())),
      )
    },
    @moonrpc.Status::NotFound,
  )

  // Firestore delete is idempotent unless a precondition says otherwise.
  store.delete_document("branch-a", delete, 4000L)
}

///|
test "preconditions enforce exists and exact update time" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["score"] = integer_value(2)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  update.current_document = Some(core003_exists_precondition(false))
  expect_status_error(
    () => ignore(store.update_document("branch-a", update, 2000L)),
    @moonrpc.Status::FailedPrecondition,
  )

  update.current_document = Some(
    core003_update_time_precondition(timestamp_from_unix_millis(1000L)),
  )
  let updated = store.update_document("branch-a", update, 2000L)
  assert_eq(updated.fields["score"], integer_value(2))

  update.current_document = Some(
    core003_update_time_precondition(timestamp_from_unix_millis(1000L)),
  )
  expect_status_error(
    () => ignore(store.update_document("branch-a", update, 3000L)),
    @moonrpc.Status::FailedPrecondition,
  )
}

///|
fn core003_transform(
  field_path : String,
  transform_type : @firestore.DocumentTransform_FieldTransform_TransformType,
) -> @firestore.DocumentTransform_FieldTransform {
  let transform : @firestore.DocumentTransform_FieldTransform = Default::default()
  transform.field_path = field_path
  transform.transform_type = transform_type
  transform
}

///|
fn core003_transform_write(
  name : String,
  transforms : Array[@firestore.DocumentTransform_FieldTransform],
) -> @firestore.Write {
  let document_transform : @firestore.DocumentTransform = Default::default()
  document_transform.document = name
  document_transform.field_transforms = transforms
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Transform(document_transform)
  write
}

///|
fn core003_array(elements : Array[@firestore.Value]) -> @firestore.ArrayValue {
  let array : @firestore.ArrayValue = Default::default()
  array.values = elements
  array
}

///|
test "commit applies increment server timestamp and array transforms atomically" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )

  let first_transforms = [
    core003_transform(
      "score",
      @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
        integer_value(2),
      ),
    ),
    core003_transform(
      "tags",
      @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
        core003_array([string_value("a"), string_value("b")]),
      ),
    ),
    core003_transform(
      "serverTime",
      @firestore.DocumentTransform_FieldTransform_TransformType::SetToServerValue(
        @firestore.DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME,
      ),
    ),
  ]
  let second_transforms = [
    core003_transform(
      "tags",
      @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
        core003_array([string_value("a")]),
      ),
    ),
  ]
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = core003_database()
  commit.writes.push(core003_transform_write(core003_alice(), first_transforms))
  commit.writes.push(
    core003_transform_write(core003_alice(), second_transforms),
  )
  let response = store.commit_documents("branch-a", commit, 5000L)
  assert_eq(response.write_results.length(), 2)
  assert_eq(response.commit_time, Some(timestamp_from_unix_millis(5000L)))

  let fetched = store.get_document(
    "branch-a",
    core003_get_request(core003_alice()),
  )
  assert_eq(fetched.fields["score"], integer_value(3))
  match fetched.fields["tags"].value_type {
    @firestore.Value_ValueType::ArrayValue(tags) => {
      assert_eq(tags.values.length(), 1)
      assert_eq(tags.values[0], string_value("b"))
    }
    _ => fail("tags was not an array")
  }
  assert_eq(
    fetched.fields["serverTime"].value_type,
    @firestore.Value_ValueType::TimestampValue(
      timestamp_from_unix_millis(5000L),
    ),
  )

  // A later precondition failure rolls back the earlier write in the same commit.
  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["score"] = integer_value(99)
  let update_write : @firestore.Write = Default::default()
  update_write.operation = @firestore.Write_Operation::Update(update_input)
  let failing_delete : @firestore.Write = Default::default()
  failing_delete.operation = @firestore.Write_Operation::Delete(core003_alice())
  failing_delete.current_document = Some(core003_exists_precondition(false))
  let atomic_commit : @firestore.CommitRequest = Default::default()
  atomic_commit.database = core003_database()
  atomic_commit.writes.push(update_write)
  atomic_commit.writes.push(failing_delete)
  expect_status_error(
    () => ignore(store.commit_documents("branch-a", atomic_commit, 6000L)),
    @moonrpc.Status::FailedPrecondition,
  )
  let after = store.get_document(
    "branch-a",
    core003_get_request(core003_alice()),
  )
  assert_eq(after.fields["score"], integer_value(3))
}

///|
test "batch get list pagination read mask and branch isolation" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("bob", core003_document("")),
      1000L,
    ),
  )
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1001L,
    ),
  )

  let batch : @firestore.BatchGetDocumentsRequest = Default::default()
  batch.database = core003_database()
  batch.documents.push(core003_parent() + "/users/alice")
  batch.documents.push(core003_parent() + "/users/missing")
  batch.documents.push(core003_parent() + "/users/alice")
  let responses = store.batch_get_documents("branch-a", batch, 2000L)
  assert_eq(responses.length(), 2)
  match responses[0].result {
    @firestore.BatchGetDocumentsResponse_Result::Found(document) =>
      assert_eq(document.name, core003_parent() + "/users/alice")
    _ => fail("first batch result was not found")
  }
  match responses[1].result {
    @firestore.BatchGetDocumentsResponse_Result::Missing(name) =>
      assert_eq(name, core003_parent() + "/users/missing")
    _ => fail("second batch result was not missing")
  }
  assert_eq(responses[0].read_time, Some(timestamp_from_unix_millis(2000L)))

  let list : @firestore.ListDocumentsRequest = Default::default()
  list.parent = core003_parent()
  list.collection_id = "users"
  list.page_size = 1
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("displayName")
  list.mask = Some(mask)
  let page1 = store.list_documents("branch-a", list)
  assert_eq(page1.documents.length(), 1)
  assert_eq(page1.documents[0].name, core003_parent() + "/users/alice")
  assert_eq(page1.documents[0].fields.length(), 1)
  assert_true(page1.documents[0].fields.get("displayName") is Some(_))
  assert_eq(page1.next_page_token, "1")

  list.page_token = page1.next_page_token
  let page2 = store.list_documents("branch-a", list)
  assert_eq(page2.documents.length(), 1)
  assert_eq(page2.documents[0].name, core003_parent() + "/users/bob")
  assert_eq(page2.next_page_token, "")

  list.page_token = ""
  let empty_branch = store.list_documents("branch-b", list)
  assert_eq(empty_branch.documents.length(), 0)
}

///|
test "invalid names malformed protobuf and unknown transactions return canonical statuses" {
  let store = DocumentStore::new()
  let invalid_get = core003_get_request("bad/name")
  expect_status_error(
    () => ignore(store.get_document("branch-a", invalid_get)),
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        dispatch_document_rpc(
          store, "branch-a", get_document_path, b"\xff", 1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let transactional_get = core003_get_request(core003_alice())
  transactional_get.consistency_selector = @firestore.GetDocumentRequest_ConsistencySelector::Transaction(
    b"tx",
  )
  expect_status_error(
    () => ignore(store.get_document("branch-a", transactional_get)),
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "delete after commit removes transformed document" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  let increment : @firestore.DocumentTransform_FieldTransform = Default::default()
  increment.field_path = "score"
  increment.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
    integer_value(2),
  )
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = core003_database()
  commit.writes.push(core003_transform_write(core003_alice(), [increment]))
  ignore(store.commit_documents("branch-a", commit, 2000L))
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = core003_alice()
  store.delete_document("branch-a", delete, 4000L)
  expect_status_error(
    () => {
      ignore(
        store.get_document("branch-a", core003_get_request(core003_alice())),
      )
    },
    @moonrpc.Status::NotFound,
  )
}

///|
test "update mask merges deletes and upserts documents" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )

  let input : @firestore.Document = Default::default()
  input.name = core003_alice()
  input.fields["score"] = integer_value(7)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  mask.field_paths.push("displayName")
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(input)
  update.update_mask = Some(mask)
  let updated = store.update_document("branch-a", update, 2000L)
  assert_eq(updated.fields["score"], integer_value(7))
  assert_true(updated.fields.get("displayName") is None)

  let upsert_input : @firestore.Document = Default::default()
  upsert_input.name = core003_parent() + "/users/new"
  upsert_input.fields["score"] = integer_value(1)
  let upsert : @firestore.UpdateDocumentRequest = Default::default()
  upsert.document = Some(upsert_input)
  let inserted = store.update_document("branch-a", upsert, 3000L)
  assert_eq(inserted.create_time, Some(timestamp_from_unix_millis(3000L)))
  assert_eq(inserted.fields.length(), 1)
}
