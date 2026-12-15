///|
fn string_value(text : String) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::StringValue(text)
  value
}

///|
fn integer_value(integer : Int64) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::IntegerValue(integer)
  value
}

///|
fn sample_document() -> @firestore.Document {
  let ts = timestamp(1730000000, 123456789)

  let array : @firestore.ArrayValue = Default::default()
  array.values.push(string_value("alpha"))
  array.values.push(integer_value(42))
  let array_value : @firestore.Value = Default::default()
  array_value.value_type = @firestore.Value_ValueType::ArrayValue(array)

  let nested : @firestore.MapValue = Default::default()
  nested.fields["enabled"] = {
    let value : @firestore.Value = Default::default()
    value.value_type = @firestore.Value_ValueType::BooleanValue(true)
    value
  }
  let nested_value : @firestore.Value = Default::default()
  nested_value.value_type = @firestore.Value_ValueType::MapValue(nested)

  let timestamp_value : @firestore.Value = Default::default()
  timestamp_value.value_type = @firestore.Value_ValueType::TimestampValue(ts)

  let document : @firestore.Document = Default::default()
  document.name = "projects/demo/databases/(default)/documents/users/alice"
  document.fields["displayName"] = string_value("Alice")
  document.fields["score"] = integer_value(9001)
  document.fields["tags"] = array_value
  document.fields["profile"] = nested_value
  document.fields["updatedAt"] = timestamp_value
  document.create_time = Some(ts)
  document.update_time = Some(ts)
  document
}

///|
test "Document round-trip preserves map fields and nested Value oneof" {
  let document = sample_document()
  let bytes = encode_document(document)
  assert_true(bytes.length() > 0)

  let decoded = decode_document(bytes)
  assert_eq(decoded, document)
  assert_eq(decoded.fields.length(), 5)
  match decoded.fields["tags"].value_type {
    @firestore.Value_ValueType::ArrayValue(values) =>
      assert_eq(values.values.length(), 2)
    _ => fail("tags did not round-trip as ArrayValue")
  }
  match decoded.fields["profile"].value_type {
    @firestore.Value_ValueType::MapValue(map_value) =>
      match map_value.fields["enabled"].value_type {
        @firestore.Value_ValueType::BooleanValue(enabled) =>
          assert_true(enabled)
        _ => fail("profile.enabled did not round-trip as BooleanValue")
      }
    _ => fail("profile did not round-trip as MapValue")
  }
}

///|
test "Value round-trip preserves scalar and bytes oneof variants" {
  let bytes_value : @firestore.Value = Default::default()
  bytes_value.value_type = @firestore.Value_ValueType::BytesValue(
    b"\x00\x01firestore",
  )
  let decoded_bytes = decode_value(encode_value(bytes_value))
  assert_eq(decoded_bytes, bytes_value)

  let double_value : @firestore.Value = Default::default()
  double_value.value_type = @firestore.Value_ValueType::DoubleValue(0.25)
  let decoded_double = decode_value(encode_value(double_value))
  assert_eq(decoded_double, double_value)

  let reference_value : @firestore.Value = Default::default()
  reference_value.value_type = @firestore.Value_ValueType::ReferenceValue(
    "projects/demo/databases/(default)/documents/users/alice",
  )
  let decoded_reference = decode_value(encode_value(reference_value))
  assert_eq(decoded_reference, reference_value)
}

///|
test "StructuredQuery round-trip preserves filter oneof and Int32Value wrapper" {
  let score_field : @firestore.StructuredQuery_FieldReference = Default::default()
  score_field.field_path = "score"

  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(score_field)
  field_filter.op = @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL
  field_filter.value = Some(integer_value(100))

  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )

  let collection : @firestore.StructuredQuery_CollectionSelector = Default::default()
  collection.collection_id = "users"
  collection.all_descendants = false

  let order_field : @firestore.StructuredQuery_FieldReference = Default::default()
  order_field.field_path = "score"
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(order_field)
  order.direction = @firestore.StructuredQuery_Direction::DESCENDING

  let query : @firestore.StructuredQuery = Default::default()
  query.from.push(collection)
  query.where_ = Some(filter)
  query.order_by.push(order)
  query.offset = 5
  query.limit = Some(int32_value(10))

  let decoded = decode_structured_query(encode_structured_query(query))
  assert_eq(decoded, query)
  assert_eq(decoded.limit.unwrap().value, 10)
  match decoded.where_.unwrap().filter_type {
    @firestore.StructuredQuery_Filter_FilterType::FieldFilter(decoded_filter) => {
      assert_eq(
        decoded_filter.op,
        @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      )
      assert_eq(decoded_filter.field.unwrap().field_path, "score")
    }
    _ => fail("where did not round-trip as FieldFilter")
  }
}

///|
test "CommitRequest round-trip preserves repeated Write oneof and transaction bytes" {
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(sample_document())

  let delete_write : @firestore.Write = Default::default()
  delete_write.operation = @firestore.Write_Operation::Delete(
    "projects/demo/databases/(default)/documents/users/old",
  )

  let options : @firestore.RequestOptions = Default::default()
  options.request_tags.push("gate-002")
  options.request_tags.push("roundtrip")

  let request : @firestore.CommitRequest = Default::default()
  request.database = "projects/demo/databases/(default)"
  request.writes.push(write)
  request.writes.push(delete_write)
  request.transaction = b"transaction-001"
  request.request_options = Some(options)

  let decoded = decode_commit_request(encode_commit_request(request))
  assert_eq(decoded, request)
  assert_eq(decoded.writes.length(), 2)
  assert_eq(decoded.transaction, b"transaction-001")
  assert_eq(decoded.request_options.unwrap().request_tags[0], "gate-002")
  match decoded.writes[0].operation {
    @firestore.Write_Operation::Update(document) =>
      assert_eq(
        document.fields["displayName"].value_type,
        string_value("Alice").value_type,
      )
    _ => fail("first write did not round-trip as Update")
  }
  match decoded.writes[1].operation {
    @firestore.Write_Operation::Delete(name) =>
      assert_eq(name, "projects/demo/databases/(default)/documents/users/old")
    _ => fail("second write did not round-trip as Delete")
  }
}
