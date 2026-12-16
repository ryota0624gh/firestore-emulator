///|
fn timestamp_precision_smoke_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn timestamp_precision_smoke_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn timestamp_precision_smoke_document_name(
  collection : String,
  id : String,
) -> String {
  timestamp_precision_smoke_parent() + "/" + collection + "/" + id
}

///|
fn timestamp_precision_smoke_timestamp(
  seconds : Int64,
  nanos : Int32,
) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
fn timestamp_precision_smoke_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_precision_smoke_timestamp(seconds, nanos),
  )
  value
}

///|
fn timestamp_precision_smoke_nested_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let fields : Map[String, @firestore.Value] = Map([])
  fields["inner"] = timestamp_precision_smoke_timestamp_value(seconds, nanos)
  let map : @firestore.MapValue = Default::default()
  map.fields = fields
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::MapValue(map)
  value
}

///|
fn timestamp_precision_smoke_array_value(
  values : Array[@firestore.Value],
) -> @firestore.Value {
  let array : @firestore.ArrayValue = Default::default()
  array.values = values
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::ArrayValue(array)
  value
}

///|
fn timestamp_precision_smoke_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("timestamp precision smoke: \{message}")
  }
}

///|
fn timestamp_precision_smoke_assert_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::TimestampValue(timestamp) =>
      timestamp_precision_smoke_expect(
        timestamp.seconds == seconds && timestamp.nanos == nanos,
        label +
        " was " +
        timestamp.seconds.to_string() +
        "." +
        timestamp.nanos.to_string() +
        ", expected " +
        seconds.to_string() +
        "." +
        nanos.to_string(),
      )
    _ =>
      raise Failure::Failure(
        "timestamp precision smoke: \{label} was not a timestamp",
      )
  }
}

///|
fn timestamp_precision_smoke_assert_nested_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::MapValue(map) =>
      match map.fields.get("inner") {
        Some(inner) =>
          timestamp_precision_smoke_assert_timestamp(
            inner, seconds, nanos, label,
          )
        None =>
          raise Failure::Failure(
            "timestamp precision smoke: \{label} did not contain nested.inner",
          )
      }
    _ =>
      raise Failure::Failure(
        "timestamp precision smoke: \{label} was not a map",
      )
  }
}

///|
fn timestamp_precision_smoke_assert_first_array_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      timestamp_precision_smoke_expect(
        array.values.length() == 1,
        label + " array length was not 1",
      )
      timestamp_precision_smoke_assert_timestamp(
        array.values[0],
        seconds,
        nanos,
        label,
      )
    }
    _ =>
      raise Failure::Failure(
        "timestamp precision smoke: \{label} was not an array",
      )
  }
}

///|
fn timestamp_precision_smoke_assert_empty_array(
  value : @firestore.Value,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      timestamp_precision_smoke_expect(
        array.values.length() == 0,
        label + " array length was not 0",
      )
    _ =>
      raise Failure::Failure(
        "timestamp precision smoke: \{label} was not an array",
      )
  }
}

///|
fn timestamp_precision_smoke_create_request(
  collection : String,
  id : String,
  fields : Map[String, @firestore.Value],
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields = fields
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = timestamp_precision_smoke_parent()
  request.collection_id = collection
  request.document_id = id
  request.document = Some(document)
  request
}

///|
fn timestamp_precision_smoke_get_request(
  name : String,
) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  request
}

///|
fn timestamp_precision_smoke_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn timestamp_precision_smoke_timestamp_filter(
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  nanos : Int32,
) -> @firestore.StructuredQuery_Filter {
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(timestamp_precision_smoke_field_reference("when"))
  field_filter.op = op
  field_filter.value = Some(
    timestamp_precision_smoke_timestamp_value(1704164645L, nanos),
  )
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  filter
}

///|
fn timestamp_precision_smoke_query() -> @firestore.StructuredQuery {
  let query : @firestore.StructuredQuery = Default::default()
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "times"
  query.from.push(selector)
  query
}

///|
fn timestamp_precision_smoke_run_request(
  query : @firestore.StructuredQuery,
) -> @firestore.RunQueryRequest {
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = timestamp_precision_smoke_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn timestamp_precision_smoke_order_and_cursor(
  query : @firestore.StructuredQuery,
  nanos : Int32?,
) -> @firestore.StructuredQuery {
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(timestamp_precision_smoke_field_reference("when"))
  order.direction = @firestore.StructuredQuery_Direction::ASCENDING
  query.order_by.push(order)
  match nanos {
    Some(value) => {
      let cursor : @firestore.Cursor = Default::default()
      cursor.before = true
      cursor.values.push(
        timestamp_precision_smoke_timestamp_value(1704164645L, value),
      )
      query.start_at = Some(cursor)
    }
    None => ()
  }
  query
}

///|
fn timestamp_precision_smoke_document_names(
  messages : Array[Bytes],
) -> Array[String] raise {
  let names : Array[String] = []
  for payload in messages {
    let response : @firestore.RunQueryResponse = structured_query_smoke_decode(
      payload,
    )
    match response.document {
      Some(document) => names.push(document.name)
      None => ()
    }
  }
  names
}

///|
async fn timestamp_precision_smoke_run_query_names(
  channel : @net.MuxChannel,
  query : @firestore.StructuredQuery,
  label : String,
) -> Array[String] {
  let (status, messages, message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    run_query_path,
    structured_query_smoke_encode(timestamp_precision_smoke_run_request(query)),
  )
  timestamp_precision_smoke_expect(
    status == 0,
    label +
    " RunQuery failed with status " +
    status.to_string() +
    ": " +
    message,
  )
  timestamp_precision_smoke_document_names(messages)
}

///|
async fn timestamp_precision_smoke_get_document(
  channel : @net.MuxChannel,
  name : String,
  label : String,
) -> @firestore.Document {
  let (status, messages, message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    get_document_path,
    structured_query_smoke_encode(timestamp_precision_smoke_get_request(name)),
  )
  timestamp_precision_smoke_expect(
    status == 0,
    label +
    " GetDocument failed with status " +
    status.to_string() +
    ": " +
    message,
  )
  timestamp_precision_smoke_expect(
    messages.length() == 1,
    label + " GetDocument response count was not 1",
  )
  document_crud_smoke_decode_document(messages[0])
}

///|
async fn timestamp_precision_smoke_verify_write_paths(
  channel : @net.MuxChannel,
) -> Unit {
  let create_fields : Map[String, @firestore.Value] = Map([])
  create_fields["when"] = timestamp_precision_smoke_timestamp_value(
    1704164645L, 123456789,
  )
  create_fields["nested"] = timestamp_precision_smoke_nested_timestamp_value(
    1704164645L, 987654321,
  )
  create_fields["items"] = timestamp_precision_smoke_array_value([
    timestamp_precision_smoke_timestamp_value(1704164645L, 111111999),
  ])
  let (create_status, create_messages, create_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    create_document_path,
    structured_query_smoke_encode(
      timestamp_precision_smoke_create_request("users", "alice", create_fields),
    ),
  )
  timestamp_precision_smoke_expect(
    create_status == 0,
    "CreateDocument failed with status " +
    create_status.to_string() +
    ": " +
    create_message,
  )
  let created = document_crud_smoke_decode_document(create_messages[0])
  timestamp_precision_smoke_assert_timestamp(
    created.fields["when"],
    1704164645L,
    123456000,
    "CreateDocument when",
  )
  timestamp_precision_smoke_assert_nested_timestamp(
    created.fields["nested"],
    1704164645L,
    987654000,
    "CreateDocument nested",
  )
  timestamp_precision_smoke_assert_first_array_timestamp(
    created.fields["items"],
    1704164645L,
    111111000,
    "CreateDocument items",
  )

  let update_document : @firestore.Document = Default::default()
  update_document.name = timestamp_precision_smoke_document_name(
    "users", "alice",
  )
  update_document.fields["when"] = timestamp_precision_smoke_timestamp_value(
    1704164646L, 222222229,
  )
  let update_mask : @firestore.DocumentMask = Default::default()
  update_mask.field_paths.push("when")
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_document)
  update.update_mask = Some(update_mask)
  let (update_status, update_messages, update_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    update_document_path,
    structured_query_smoke_encode(update),
  )
  timestamp_precision_smoke_expect(
    update_status == 0,
    "UpdateDocument failed with status " +
    update_status.to_string() +
    ": " +
    update_message,
  )
  let updated = document_crud_smoke_decode_document(update_messages[0])
  timestamp_precision_smoke_assert_timestamp(
    updated.fields["when"],
    1704164646L,
    222222000,
    "UpdateDocument when",
  )

  let commit_document : @firestore.Document = Default::default()
  commit_document.name = timestamp_precision_smoke_document_name(
    "users", "commit",
  )
  commit_document.fields["nested"] = timestamp_precision_smoke_nested_timestamp_value(
    1704164647L, 333333999,
  )
  let update_write : @firestore.Write = Default::default()
  update_write.operation = @firestore.Write_Operation::Update(commit_document)
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = timestamp_precision_smoke_database()
  commit.writes.push(update_write)
  let (commit_status, _, commit_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    commit_path,
    structured_query_smoke_encode(commit),
  )
  timestamp_precision_smoke_expect(
    commit_status == 0,
    "Commit update failed with status " +
    commit_status.to_string() +
    ": " +
    commit_message,
  )
  let committed = timestamp_precision_smoke_get_document(
    channel,
    commit_document.name,
    "Commit update",
  )
  timestamp_precision_smoke_assert_nested_timestamp(
    committed.fields["nested"],
    1704164647L,
    333333000,
    "Commit nested",
  )

  let elements : @firestore.ArrayValue = Default::default()
  elements.values.push(
    timestamp_precision_smoke_timestamp_value(1704164648L, 444444999),
  )
  let append : @firestore.DocumentTransform_FieldTransform = Default::default()
  append.field_path = "transformed"
  append.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
    elements,
  )
  let document_transform : @firestore.DocumentTransform = Default::default()
  document_transform.document = timestamp_precision_smoke_document_name(
    "users", "alice",
  )
  document_transform.field_transforms.push(append)
  let transform_write : @firestore.Write = Default::default()
  transform_write.operation = @firestore.Write_Operation::Transform(
    document_transform,
  )
  let transform_commit : @firestore.CommitRequest = Default::default()
  transform_commit.database = timestamp_precision_smoke_database()
  transform_commit.writes.push(transform_write)
  let (transform_status, _, transform_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    commit_path,
    structured_query_smoke_encode(transform_commit),
  )
  timestamp_precision_smoke_expect(
    transform_status == 0,
    "transform Commit failed with status " +
    transform_status.to_string() +
    ": " +
    transform_message,
  )
  let (second_transform_status, _, second_transform_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    commit_path,
    structured_query_smoke_encode(transform_commit),
  )
  timestamp_precision_smoke_expect(
    second_transform_status == 0,
    "second transform Commit failed with status " +
    second_transform_status.to_string() +
    ": " +
    second_transform_message,
  )
  let transformed = timestamp_precision_smoke_get_document(
    channel,
    timestamp_precision_smoke_document_name("users", "alice"),
    "transform Commit",
  )
  timestamp_precision_smoke_assert_first_array_timestamp(
    transformed.fields["transformed"],
    1704164648L,
    444444000,
    "transform Commit transformed",
  )

  let remove : @firestore.DocumentTransform_FieldTransform = Default::default()
  remove.field_path = "transformed"
  remove.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
    elements,
  )
  let remove_transform : @firestore.DocumentTransform = Default::default()
  remove_transform.document = timestamp_precision_smoke_document_name(
    "users", "alice",
  )
  remove_transform.field_transforms.push(remove)
  let remove_write : @firestore.Write = Default::default()
  remove_write.operation = @firestore.Write_Operation::Transform(
    remove_transform,
  )
  let remove_commit : @firestore.CommitRequest = Default::default()
  remove_commit.database = timestamp_precision_smoke_database()
  remove_commit.writes.push(remove_write)
  let (remove_status, _, remove_message) = structured_query_smoke_rpc(
    channel,
    "timestamp-precision-a",
    commit_path,
    structured_query_smoke_encode(remove_commit),
  )
  timestamp_precision_smoke_expect(
    remove_status == 0,
    "remove transform Commit failed with status " +
    remove_status.to_string() +
    ": " +
    remove_message,
  )
  let removed = timestamp_precision_smoke_get_document(
    channel,
    timestamp_precision_smoke_document_name("users", "alice"),
    "remove transform Commit",
  )
  timestamp_precision_smoke_assert_empty_array(
    removed.fields["transformed"],
    "remove transform Commit transformed",
  )
}

///|
async fn timestamp_precision_smoke_verify_query_precision(
  channel : @net.MuxChannel,
) -> Unit {
  for item in [("a", 123456789), ("b", 123456123)] {
    let (id, nanos) = item
    let fields : Map[String, @firestore.Value] = Map([])
    fields["when"] = timestamp_precision_smoke_timestamp_value(
      1704164645L, nanos,
    )
    let (status, _, message) = structured_query_smoke_rpc(
      channel,
      "timestamp-precision-a",
      create_document_path,
      structured_query_smoke_encode(
        timestamp_precision_smoke_create_request("times", id, fields),
      ),
    )
    timestamp_precision_smoke_expect(
      status == 0,
      "times CreateDocument failed with status " +
      status.to_string() +
      ": " +
      message,
    )
  }

  let original_equal = timestamp_precision_smoke_query()
  original_equal.where_ = Some(
    timestamp_precision_smoke_timestamp_filter(
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      123456789,
    ),
  )
  let original_names = timestamp_precision_smoke_run_query_names(
    channel, original_equal, "original-nanos equality",
  )
  timestamp_precision_smoke_expect(
    original_names.length() == 0,
    "original-nanos equality unexpectedly matched a stored truncated timestamp",
  )

  let truncated_equal = timestamp_precision_smoke_query()
  truncated_equal.where_ = Some(
    timestamp_precision_smoke_timestamp_filter(
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      123456000,
    ),
  )
  let truncated_names = timestamp_precision_smoke_run_query_names(
    channel, truncated_equal, "microsecond equality",
  )
  timestamp_precision_smoke_expect(
    truncated_names ==
    [
      timestamp_precision_smoke_document_name("times", "a"),
      timestamp_precision_smoke_document_name("times", "b"),
    ],
    "microsecond equality returned unexpected documents",
  )

  let ordered_names = timestamp_precision_smoke_run_query_names(
    channel,
    timestamp_precision_smoke_order_and_cursor(
      timestamp_precision_smoke_query(),
      None,
    ),
    "timestamp ordering",
  )
  timestamp_precision_smoke_expect(
    ordered_names ==
    [
      timestamp_precision_smoke_document_name("times", "a"),
      timestamp_precision_smoke_document_name("times", "b"),
    ],
    "timestamp ordering did not use the truncated stored values",
  )

  let original_cursor_names = timestamp_precision_smoke_run_query_names(
    channel,
    timestamp_precision_smoke_order_and_cursor(
      timestamp_precision_smoke_query(),
      Some(123456789),
    ),
    "original-nanos cursor",
  )
  timestamp_precision_smoke_expect(
    original_cursor_names.length() == 0,
    "original-nanos cursor unexpectedly matched a stored truncated timestamp",
  )

  let truncated_cursor_names = timestamp_precision_smoke_run_query_names(
    channel,
    timestamp_precision_smoke_order_and_cursor(
      timestamp_precision_smoke_query(),
      Some(123456000),
    ),
    "microsecond cursor",
  )
  timestamp_precision_smoke_expect(
    truncated_cursor_names ==
    [
      timestamp_precision_smoke_document_name("times", "a"),
      timestamp_precision_smoke_document_name("times", "b"),
    ],
    "microsecond cursor returned unexpected documents",
  )
}

///|
/// End-to-end regression check for issue #34. The same generic gRPC payload
/// assertions can run against this emulator or the official emulator; no
/// client-language SDK is involved.
pub async fn run_timestamp_precision_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    timestamp_precision_smoke_verify_write_paths(channel)
    timestamp_precision_smoke_verify_query_precision(channel)
    channel.close()
    pump.cancel()
    println("timestamp-precision-smoke status=ok")
  })
}
