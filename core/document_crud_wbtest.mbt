///|
fn document_crud_parent() -> String {
  "projects/demo/databases/(default)/documents"
}

///|
fn document_crud_database() -> String {
  "projects/demo/databases/(default)"
}

///|
fn document_crud_alice() -> String {
  document_crud_parent() + "/users/alice"
}

///|
fn document_crud_document(name : String) -> @firestore.Document {
  let document : @firestore.Document = Default::default()
  document.name = name
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(1)
  document
}

///|
fn document_crud_create_request(
  document_id : String,
  document : @firestore.Document,
) -> @firestore.CreateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.fields = document.fields
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(input)
  request
}

///|
fn document_crud_get_request(name : String) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  request
}

///|
fn document_crud_exists_precondition(exists : Bool) -> @firestore.Precondition {
  let precondition : @firestore.Precondition = Default::default()
  precondition.condition_type = @firestore.Precondition_ConditionType::Exists(
    exists,
  )
  precondition
}

///|
fn document_crud_update_time_precondition(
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
    document_crud_create_request("alice", document_crud_document("")),
    1000L,
  )
  assert_eq(created.name, document_crud_alice())
  assert_eq(created.create_time, Some(timestamp_from_unix_millis(1000L)))
  assert_eq(created.update_time, Some(timestamp_from_unix_millis(1000L)))
  assert_eq(created.fields["displayName"], string_value("Alice"))

  expect_status_error(
    () => {
      ignore(
        store.create_document(
          "branch-a",
          document_crud_create_request("alice", document_crud_document("")),
          1001L,
        ),
      )
    },
    @moonrpc.Status::AlreadyExists,
  )

  let fetched = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(fetched.fields["score"], integer_value(1))

  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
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
  delete.name = document_crud_alice()
  store.delete_document("branch-a", delete, 4000L)
  expect_status_error(
    () => {
      ignore(
        store.get_document(
          "branch-a",
          document_crud_get_request(document_crud_alice()),
        ),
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
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
  update_input.fields["score"] = integer_value(2)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  update.current_document = Some(document_crud_exists_precondition(false))
  expect_status_error(
    () => ignore(store.update_document("branch-a", update, 2000L)),
    @moonrpc.Status::FailedPrecondition,
  )

  update.current_document = Some(
    document_crud_update_time_precondition(timestamp_from_unix_millis(1000L)),
  )
  let updated = store.update_document("branch-a", update, 2000L)
  assert_eq(updated.fields["score"], integer_value(2))

  update.current_document = Some(
    document_crud_update_time_precondition(timestamp_from_unix_millis(1000L)),
  )
  expect_status_error(
    () => ignore(store.update_document("branch-a", update, 3000L)),
    @moonrpc.Status::FailedPrecondition,
  )
}

///|
fn document_crud_transform(
  field_path : String,
  transform_type : @firestore.DocumentTransform_FieldTransform_TransformType,
) -> @firestore.DocumentTransform_FieldTransform {
  let transform : @firestore.DocumentTransform_FieldTransform = Default::default()
  transform.field_path = field_path
  transform.transform_type = transform_type
  transform
}

///|
fn document_crud_transform_write(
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
fn document_crud_array(
  elements : Array[@firestore.Value],
) -> @firestore.ArrayValue {
  let array : @firestore.ArrayValue = Default::default()
  array.values = elements
  array
}

///|
fn document_crud_timestamp_value(millis : Int64) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_from_unix_millis(millis),
  )
  value
}

///|
fn document_crud_assert_nan(value : @firestore.Value) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::DoubleValue(double) =>
      assert_true(double.is_nan())
    _ => fail("expected a NaN double value")
  }
}

///|
test "maximum and minimum transforms implement official numeric semantics" {
  let store = DocumentStore::new()
  let input = document_crud_document("")
  input.fields["textMax"] = string_value("not numeric")
  input.fields["maxMixed"] = integer_value(3)
  input.fields["maxKeep"] = integer_value(5)
  input.fields["minMixed"] = integer_value(3)
  input.fields["minKeep"] = double_value(3.0)
  input.fields["eqInt"] = integer_value(3)
  input.fields["eqDouble"] = double_value(3.0)
  input.fields["zeroInt"] = integer_value(0)
  input.fields["zeroDouble"] = double_value(-0.0)
  input.fields["nanInput"] = integer_value(3)
  input.fields["nanCurrent"] = double_value(0.0 / 0.0)
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", input),
      1000L,
    ),
  )

  let nan = double_value(0.0 / 0.0)
  let transforms = [
    document_crud_transform(
      "missingMax",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        integer_value(5),
      ),
    ),
    document_crud_transform(
      "textMax",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        integer_value(2),
      ),
    ),
    document_crud_transform(
      "maxMixed",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        double_value(3.5),
      ),
    ),
    document_crud_transform(
      "maxKeep",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        double_value(4.5),
      ),
    ),
    document_crud_transform(
      "minMixed",
      @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
        double_value(2.5),
      ),
    ),
    document_crud_transform(
      "minKeep",
      @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
        integer_value(4),
      ),
    ),
    document_crud_transform(
      "eqInt",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        double_value(3.0),
      ),
    ),
    document_crud_transform(
      "eqDouble",
      @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
        integer_value(3),
      ),
    ),
    document_crud_transform(
      "zeroInt",
      @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
        double_value(-0.0),
      ),
    ),
    document_crud_transform(
      "zeroDouble",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
        integer_value(0),
      ),
    ),
    document_crud_transform(
      "nanInput",
      @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(nan),
    ),
    document_crud_transform(
      "nanCurrent",
      @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
        integer_value(1),
      ),
    ),
  ]
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = document_crud_database()
  commit.writes.push(
    document_crud_transform_write(document_crud_alice(), transforms),
  )
  let response = store.commit_documents("branch-a", commit, 5000L)
  assert_eq(response.write_results.length(), 1)
  let results = response.write_results[0].transform_results
  assert_eq(results.length(), 12)
  assert_eq(results[0], integer_value(5))
  assert_eq(results[1], integer_value(2))
  assert_eq(results[2], double_value(3.5))
  assert_eq(results[3], integer_value(5))
  assert_eq(results[4], double_value(2.5))
  assert_eq(results[5], double_value(3.0))
  assert_eq(results[6], integer_value(3))
  assert_eq(results[7], double_value(3.0))
  assert_eq(results[8], integer_value(0))
  document_crud_assert_nan(results[10])
  document_crud_assert_nan(results[11])

  let fetched = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(fetched.fields["missingMax"], integer_value(5))
  assert_eq(fetched.fields["textMax"], integer_value(2))
  assert_eq(fetched.fields["maxMixed"], double_value(3.5))
  assert_eq(fetched.fields["maxKeep"], integer_value(5))
  assert_eq(fetched.fields["minMixed"], double_value(2.5))
  assert_eq(fetched.fields["minKeep"], double_value(3.0))
  assert_eq(fetched.fields["eqInt"], integer_value(3))
  assert_eq(fetched.fields["eqDouble"], double_value(3.0))
  assert_eq(fetched.fields["zeroInt"], integer_value(0))
  match fetched.fields["zeroDouble"].value_type {
    @firestore.Value_ValueType::DoubleValue(zero) =>
      assert_true(1.0 / zero < 0.0)
    _ => fail("zeroDouble did not keep the stored double type")
  }
  document_crud_assert_nan(fetched.fields["nanInput"])
  document_crud_assert_nan(fetched.fields["nanCurrent"])

  // Numerically equivalent maximum/minimum operations and an already-NaN
  // minimum do not mutate the document, so WriteResult keeps the previous
  // update_time while still returning the resulting field values.
  let unchanged_commit : @firestore.CommitRequest = Default::default()
  unchanged_commit.database = document_crud_database()
  unchanged_commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [
      document_crud_transform(
        "eqInt",
        @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
          double_value(3.0),
        ),
      ),
      document_crud_transform(
        "nanCurrent",
        @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
          integer_value(1),
        ),
      ),
    ]),
  )
  let unchanged_response = store.commit_documents(
    "branch-a", unchanged_commit, 6000L,
  )
  assert_eq(
    unchanged_response.write_results[0].update_time,
    Some(timestamp_from_unix_millis(5000L)),
  )
  assert_eq(unchanged_response.write_results[0].transform_results.length(), 2)
}

///|
test "maximum and minimum reject non numeric operands" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )

  let timestamp_commit : @firestore.CommitRequest = Default::default()
  timestamp_commit.database = document_crud_database()
  timestamp_commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [
      document_crud_transform(
        "score",
        @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(
          document_crud_timestamp_value(1000L),
        ),
      ),
    ]),
  )
  expect_status_error(
    () => ignore(store.commit_documents("branch-a", timestamp_commit, 2000L)),
    @moonrpc.Status::InvalidArgument,
  )

  let string_commit : @firestore.CommitRequest = Default::default()
  string_commit.database = document_crud_database()
  string_commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [
      document_crud_transform(
        "score",
        @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(
          string_value("1"),
        ),
      ),
    ]),
  )
  expect_status_error(
    () => ignore(store.commit_documents("branch-a", string_commit, 2000L)),
    @moonrpc.Status::InvalidArgument,
  )
  let fetched = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(fetched.fields["score"], integer_value(1))
}

///|
test "commit applies increment server timestamp and array transforms atomically" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )

  let first_transforms = [
    document_crud_transform(
      "score",
      @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
        integer_value(2),
      ),
    ),
    document_crud_transform(
      "tags",
      @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
        document_crud_array([string_value("a"), string_value("b")]),
      ),
    ),
    document_crud_transform(
      "serverTime",
      @firestore.DocumentTransform_FieldTransform_TransformType::SetToServerValue(
        @firestore.DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME,
      ),
    ),
  ]
  let second_transforms = [
    document_crud_transform(
      "tags",
      @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
        document_crud_array([string_value("a")]),
      ),
    ),
  ]
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = document_crud_database()
  commit.writes.push(
    document_crud_transform_write(document_crud_alice(), first_transforms),
  )
  commit.writes.push(
    document_crud_transform_write(document_crud_alice(), second_transforms),
  )
  let response = store.commit_documents("branch-a", commit, 5000L)
  assert_eq(response.write_results.length(), 2)
  assert_eq(response.commit_time, Some(timestamp_from_unix_millis(5000L)))

  let fetched = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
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
  update_input.name = document_crud_alice()
  update_input.fields["score"] = integer_value(99)
  let update_write : @firestore.Write = Default::default()
  update_write.operation = @firestore.Write_Operation::Update(update_input)
  let failing_delete : @firestore.Write = Default::default()
  failing_delete.operation = @firestore.Write_Operation::Delete(
    document_crud_alice(),
  )
  failing_delete.current_document = Some(
    document_crud_exists_precondition(false),
  )
  let atomic_commit : @firestore.CommitRequest = Default::default()
  atomic_commit.database = document_crud_database()
  atomic_commit.writes.push(update_write)
  atomic_commit.writes.push(failing_delete)
  expect_status_error(
    () => ignore(store.commit_documents("branch-a", atomic_commit, 6000L)),
    @moonrpc.Status::FailedPrecondition,
  )
  let after = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  assert_eq(after.fields["score"], integer_value(3))
}

///|
test "batch get list pagination read mask and branch isolation" {
  let store = DocumentStore::new()
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("bob", document_crud_document("")),
      1000L,
    ),
  )
  ignore(
    store.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1001L,
    ),
  )

  let batch : @firestore.BatchGetDocumentsRequest = Default::default()
  batch.database = document_crud_database()
  batch.documents.push(document_crud_parent() + "/users/alice")
  batch.documents.push(document_crud_parent() + "/users/missing")
  batch.documents.push(document_crud_parent() + "/users/alice")
  let responses = store.batch_get_documents("branch-a", batch, 2000L)
  assert_eq(responses.length(), 2)
  match responses[0].result {
    @firestore.BatchGetDocumentsResponse_Result::Found(document) =>
      assert_eq(document.name, document_crud_parent() + "/users/alice")
    _ => fail("first batch result was not found")
  }
  match responses[1].result {
    @firestore.BatchGetDocumentsResponse_Result::Missing(name) =>
      assert_eq(name, document_crud_parent() + "/users/missing")
    _ => fail("second batch result was not missing")
  }
  assert_eq(responses[0].read_time, Some(timestamp_from_unix_millis(2000L)))

  let list : @firestore.ListDocumentsRequest = Default::default()
  list.parent = document_crud_parent()
  list.collection_id = "users"
  list.page_size = 1
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("displayName")
  list.mask = Some(mask)
  let page1 = store.list_documents("branch-a", list)
  assert_eq(page1.documents.length(), 1)
  assert_eq(page1.documents[0].name, document_crud_parent() + "/users/alice")
  assert_eq(page1.documents[0].fields.length(), 1)
  assert_true(page1.documents[0].fields.get("displayName") is Some(_))
  assert_eq(page1.next_page_token, "1")

  list.page_token = page1.next_page_token
  let page2 = store.list_documents("branch-a", list)
  assert_eq(page2.documents.length(), 1)
  assert_eq(page2.documents[0].name, document_crud_parent() + "/users/bob")
  assert_eq(page2.next_page_token, "")

  list.page_token = ""
  let empty_branch = store.list_documents("branch-b", list)
  assert_eq(empty_branch.documents.length(), 0)
}

///|
test "invalid names malformed protobuf and unknown transactions return canonical statuses" {
  let store = DocumentStore::new()
  let invalid_get = document_crud_get_request("bad/name")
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

  let transactional_get = document_crud_get_request(document_crud_alice())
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
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  let increment : @firestore.DocumentTransform_FieldTransform = Default::default()
  increment.field_path = "score"
  increment.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
    integer_value(2),
  )
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = document_crud_database()
  commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [increment]),
  )
  ignore(store.commit_documents("branch-a", commit, 2000L))
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = document_crud_alice()
  store.delete_document("branch-a", delete, 4000L)
  expect_status_error(
    () => {
      ignore(
        store.get_document(
          "branch-a",
          document_crud_get_request(document_crud_alice()),
        ),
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
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )

  let input : @firestore.Document = Default::default()
  input.name = document_crud_alice()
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
  upsert_input.name = document_crud_parent() + "/users/new"
  upsert_input.fields["score"] = integer_value(1)
  let upsert : @firestore.UpdateDocumentRequest = Default::default()
  upsert.document = Some(upsert_input)
  let inserted = store.update_document("branch-a", upsert, 3000L)
  assert_eq(inserted.create_time, Some(timestamp_from_unix_millis(3000L)))
  assert_eq(inserted.fields.length(), 1)
}
