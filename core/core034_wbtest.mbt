///|
fn core034_timestamp(seconds : Int64, nanos : Int32) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
fn core034_timestamp_value(seconds : Int64, nanos : Int32) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    core034_timestamp(seconds, nanos),
  )
  value
}

///|
fn core034_assert_timestamp(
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
fn core034_nested_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let fields : Map[String, @firestore.Value] = Map([])
  fields["inner"] = core034_timestamp_value(seconds, nanos)
  let map : @firestore.MapValue = Default::default()
  map.fields = fields
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::MapValue(map)
  value
}

///|
fn core034_assert_nested_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::MapValue(map) =>
      core034_assert_timestamp(map.fields["inner"], seconds, nanos)
    _ => fail("expected a map value")
  }
}

///|
fn core034_assert_first_array_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      assert_eq(array.values.length(), 1)
      core034_assert_timestamp(array.values[0], seconds, nanos)
    }
    _ => fail("expected an array value")
  }
}

///|
fn core034_assert_empty_array(value : @firestore.Value) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      assert_eq(array.values.length(), 0)
    _ => fail("expected an array value")
  }
}

///|
test "create update commit and transform writes truncate nested timestamps to microseconds" {
  let store = DocumentStore::new()
  let input = core003_document("")
  input.fields["when"] = core034_timestamp_value(1704164645L, 123456789)
  input.fields["nested"] = core034_nested_timestamp_value(
    1704164645L, 987654321,
  )
  input.fields["items"] = core004_array_value([
    core034_timestamp_value(1704164645L, 111111999),
  ])
  let created = store.create_document(
    "branch-a",
    core003_create_request("alice", input),
    1000L,
  )
  core034_assert_timestamp(created.fields["when"], 1704164645L, 123456000)
  core034_assert_nested_timestamp(
    created.fields["nested"],
    1704164645L,
    987654000,
  )
  core034_assert_first_array_timestamp(
    created.fields["items"],
    1704164645L,
    111111000,
  )

  let update_input : @firestore.Document = Default::default()
  update_input.name = core003_alice()
  update_input.fields["when"] = core034_timestamp_value(1704164646L, 222222229)
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_input)
  let updated = store.update_document("branch-a", update, 2000L)
  core034_assert_timestamp(updated.fields["when"], 1704164646L, 222222000)

  let commit_document : @firestore.Document = Default::default()
  commit_document.name = core003_parent() + "/users/commit"
  commit_document.fields["nested"] = core034_nested_timestamp_value(
    1704164647L, 333333999,
  )
  let commit_write : @firestore.Write = Default::default()
  commit_write.operation = @firestore.Write_Operation::Update(commit_document)
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = core003_database()
  commit.writes.push(commit_write)
  ignore(store.commit_documents("branch-a", commit, 3000L))
  let committed = store.get_document(
    "branch-a",
    core003_get_request(commit_document.name),
  )
  core034_assert_nested_timestamp(
    committed.fields["nested"],
    1704164647L,
    333333000,
  )

  let elements = core003_array([core034_timestamp_value(1704164648L, 444444999)])
  let append = core003_transform(
    "transformed",
    @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
      elements,
    ),
  )
  let transform_commit : @firestore.CommitRequest = Default::default()
  transform_commit.database = core003_database()
  transform_commit.writes.push(
    core003_transform_write(core003_alice(), [append]),
  )
  ignore(store.commit_documents("branch-a", transform_commit, 4000L))
  ignore(store.commit_documents("branch-a", transform_commit, 5000L))
  let transformed = store.get_document(
    "branch-a",
    core003_get_request(core003_alice()),
  )
  core034_assert_first_array_timestamp(
    transformed.fields["transformed"],
    1704164648L,
    444444000,
  )

  let remove = core003_transform(
    "transformed",
    @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
      elements,
    ),
  )
  let remove_commit : @firestore.CommitRequest = Default::default()
  remove_commit.database = core003_database()
  remove_commit.writes.push(core003_transform_write(core003_alice(), [remove]))
  ignore(store.commit_documents("branch-a", remove_commit, 6000L))
  let removed = store.get_document(
    "branch-a",
    core003_get_request(core003_alice()),
  )
  core034_assert_empty_array(removed.fields["transformed"])
}

///|
fn core034_put_timestamp(
  store : DocumentStore,
  id : String,
  nanos : Int32,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_parent() + "/users/" + id
  document.fields["when"] = core034_timestamp_value(1704164645L, nanos)
  core004_write_document(store, "branch-a", document)
}

///|
async test "query equality ordering and cursors keep operands at nanosecond precision" {
  let store = DocumentStore::new()
  core034_put_timestamp(store, "a", 123456789)
  core034_put_timestamp(store, "b", 123456123)

  let original_equal = core004_query("users")
  original_equal.where_ = Some(
    core004_field_filter(
      "when",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      core034_timestamp_value(1704164645L, 123456789),
    ),
  )
  let original_matches = store.run_query(
    "branch-a",
    core004_run_request(original_equal),
    5000L,
  )
  assert_eq(core004_names(original_matches), [])

  let truncated_equal = core004_query("users")
  truncated_equal.where_ = Some(
    core004_field_filter(
      "when",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      core034_timestamp_value(1704164645L, 123456000),
    ),
  )
  let truncated_matches = store.run_query(
    "branch-a",
    core004_run_request(truncated_equal),
    5000L,
  )
  assert_eq(core004_names(truncated_matches), [
    core004_user_name("a"),
    core004_user_name("b"),
  ])

  let ordered = core004_query("users")
  ordered.order_by.push(
    core004_order("when", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  let ordered_matches = store.run_query(
    "branch-a",
    core004_run_request(ordered),
    5000L,
  )
  assert_eq(core004_names(ordered_matches), [
    core004_user_name("a"),
    core004_user_name("b"),
  ])

  let original_cursor_query = core004_query("users")
  original_cursor_query.order_by.push(
    core004_order("when", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  original_cursor_query.start_at = Some(
    core004_cursor(true, [core034_timestamp_value(1704164645L, 123456789)]),
  )
  let original_cursor_matches = store.run_query(
    "branch-a",
    core004_run_request(original_cursor_query),
    5000L,
  )
  assert_eq(core004_names(original_cursor_matches), [])

  let truncated_cursor_query = core004_query("users")
  truncated_cursor_query.order_by.push(
    core004_order("when", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  truncated_cursor_query.start_at = Some(
    core004_cursor(true, [core034_timestamp_value(1704164645L, 123456000)]),
  )
  let truncated_cursor_matches = store.run_query(
    "branch-a",
    core004_run_request(truncated_cursor_query),
    5000L,
  )
  assert_eq(core004_names(truncated_cursor_matches), [
    core004_user_name("a"),
    core004_user_name("b"),
  ])
}
