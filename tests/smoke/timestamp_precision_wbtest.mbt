///|
fn timestamp_precision_timestamp(
  seconds : Int64,
  nanos : Int32,
) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
fn timestamp_precision_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_precision_timestamp(seconds, nanos),
  )
  value
}

///|
fn timestamp_precision_assert_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::TimestampValue(timestamp) => {
      assert_eq(timestamp.seconds, seconds)
      assert_eq(timestamp.nanos, nanos)
    }
    _ => fail("expected a timestamp value")
  }
}

///|
fn timestamp_precision_nested_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let fields : Map[String, @firestore.Value] = Map([])
  fields["inner"] = timestamp_precision_timestamp_value(seconds, nanos)
  let map : @firestore.MapValue = Default::default()
  map.fields = fields
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::MapValue(map)
  value
}

///|
fn timestamp_precision_assert_nested_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::MapValue(map) =>
      timestamp_precision_assert_timestamp(map.fields["inner"], seconds, nanos)
    _ => fail("expected a map value")
  }
}

///|
fn timestamp_precision_assert_first_array_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      assert_eq(array.values.length(), 1)
      timestamp_precision_assert_timestamp(array.values[0], seconds, nanos)
    }
    _ => fail("expected an array value")
  }
}

///|
fn timestamp_precision_assert_empty_array(
  value : @firestore.Value,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      assert_eq(array.values.length(), 0)
    _ => fail("expected an array value")
  }
}

///|
test "create update commit and transform writes truncate nested timestamps to microseconds" {
  let store = DocumentStore::new()
  let input = document_crud_document("")
  input.fields["when"] = timestamp_precision_timestamp_value(
    1704164645L, 123456789,
  )
  input.fields["nested"] = timestamp_precision_nested_timestamp_value(
    1704164645L, 987654321,
  )
  input.fields["items"] = structured_query_array_value([
    timestamp_precision_timestamp_value(1704164645L, 111111999),
  ])
  let created = store.create_document(
    "branch-a",
    document_crud_create_request("alice", input),
    1000L,
  )
  timestamp_precision_assert_timestamp(
    created.fields["when"],
    1704164645L,
    123456000,
  )
  timestamp_precision_assert_nested_timestamp(
    created.fields["nested"],
    1704164645L,
    987654000,
  )
  timestamp_precision_assert_first_array_timestamp(
    created.fields["items"],
    1704164645L,
    111111000,
  )

  let update_input : @firestore.Document = Default::default()
  update_input.name = document_crud_alice()
  update_input.fields["when"] = timestamp_precision_timestamp_value(
    1704164646L, 222222229,
  )
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  let updated = store.update_document("branch-a", update, 2000L)
  timestamp_precision_assert_timestamp(
    updated.fields["when"],
    1704164646L,
    222222000,
  )

  let commit_document : @firestore.Document = Default::default()
  commit_document.name = document_crud_parent() + "/users/commit"
  commit_document.fields["nested"] = timestamp_precision_nested_timestamp_value(
    1704164647L, 333333999,
  )
  let commit_write : @firestore.Write = Default::default()
  commit_write.operation = @firestore.Write_Operation::Update(commit_document)
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = document_crud_database()
  commit.writes.push(commit_write)
  ignore(store.commit_documents("branch-a", commit, 3000L))
  let committed = store.get_document(
    "branch-a",
    document_crud_get_request(commit_document.name),
  )
  timestamp_precision_assert_nested_timestamp(
    committed.fields["nested"],
    1704164647L,
    333333000,
  )

  let elements = document_crud_array([
    timestamp_precision_timestamp_value(1704164648L, 444444999),
  ])
  let append = document_crud_transform(
    "transformed",
    @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
      elements,
    ),
  )
  let transform_commit : @firestore.CommitRequest = Default::default()
  transform_commit.database = document_crud_database()
  transform_commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [append]),
  )
  ignore(store.commit_documents("branch-a", transform_commit, 4000L))
  ignore(store.commit_documents("branch-a", transform_commit, 5000L))
  let transformed = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  timestamp_precision_assert_first_array_timestamp(
    transformed.fields["transformed"],
    1704164648L,
    444444000,
  )

  let remove = document_crud_transform(
    "transformed",
    @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
      elements,
    ),
  )
  let remove_commit : @firestore.CommitRequest = Default::default()
  remove_commit.database = document_crud_database()
  remove_commit.writes.push(
    document_crud_transform_write(document_crud_alice(), [remove]),
  )
  ignore(store.commit_documents("branch-a", remove_commit, 6000L))
  let removed = store.get_document(
    "branch-a",
    document_crud_get_request(document_crud_alice()),
  )
  timestamp_precision_assert_empty_array(removed.fields["transformed"])
}

///|
fn timestamp_precision_put_timestamp(
  store : DocumentStore,
  id : String,
  nanos : Int32,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_parent() + "/users/" + id
  document.fields["when"] = timestamp_precision_timestamp_value(
    1704164645L, nanos,
  )
  structured_query_write_document(store, "branch-a", document)
}

///|
async test "query equality ordering and cursors keep operands at nanosecond precision" {
  let store = DocumentStore::new()
  timestamp_precision_put_timestamp(store, "a", 123456789)
  timestamp_precision_put_timestamp(store, "b", 123456123)

  let original_equal = structured_query_query("users")
  original_equal.where_ = Some(
    structured_query_field_filter(
      "when",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      timestamp_precision_timestamp_value(1704164645L, 123456789),
    ),
  )
  let original_matches = store.run_query(
    "branch-a",
    structured_query_run_request(original_equal),
    5000L,
  )
  assert_eq(structured_query_names(original_matches), [])

  let truncated_equal = structured_query_query("users")
  truncated_equal.where_ = Some(
    structured_query_field_filter(
      "when",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      timestamp_precision_timestamp_value(1704164645L, 123456000),
    ),
  )
  let truncated_matches = store.run_query(
    "branch-a",
    structured_query_run_request(truncated_equal),
    5000L,
  )
  assert_eq(structured_query_names(truncated_matches), [
    structured_query_user_name("a"),
    structured_query_user_name("b"),
  ])

  let ordered = structured_query_query("users")
  ordered.order_by.push(
    structured_query_order(
      "when",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  let ordered_matches = store.run_query(
    "branch-a",
    structured_query_run_request(ordered),
    5000L,
  )
  assert_eq(structured_query_names(ordered_matches), [
    structured_query_user_name("a"),
    structured_query_user_name("b"),
  ])

  let original_cursor_query = structured_query_query("users")
  original_cursor_query.order_by.push(
    structured_query_order(
      "when",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  original_cursor_query.start_at = Some(
    structured_query_cursor(true, [
      timestamp_precision_timestamp_value(1704164645L, 123456789),
    ]),
  )
  let original_cursor_matches = store.run_query(
    "branch-a",
    structured_query_run_request(original_cursor_query),
    5000L,
  )
  assert_eq(structured_query_names(original_cursor_matches), [])

  let truncated_cursor_query = structured_query_query("users")
  truncated_cursor_query.order_by.push(
    structured_query_order(
      "when",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  truncated_cursor_query.start_at = Some(
    structured_query_cursor(true, [
      timestamp_precision_timestamp_value(1704164645L, 123456000),
    ]),
  )
  let truncated_cursor_matches = store.run_query(
    "branch-a",
    structured_query_run_request(truncated_cursor_query),
    5000L,
  )
  assert_eq(structured_query_names(truncated_cursor_matches), [
    structured_query_user_name("a"),
    structured_query_user_name("b"),
  ])
}
