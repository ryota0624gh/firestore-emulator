///|
fn core034_smoke_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn core034_smoke_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn core034_smoke_document_name(collection : String, id : String) -> String {
  core034_smoke_parent() + "/" + collection + "/" + id
}

///|
fn core034_smoke_timestamp(
  seconds : Int64,
  nanos : Int32,
) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
fn core034_smoke_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    core034_smoke_timestamp(seconds, nanos),
  )
  value
}

///|
fn core034_smoke_nested_timestamp_value(
  seconds : Int64,
  nanos : Int32,
) -> @firestore.Value {
  let fields : Map[String, @firestore.Value] = Map([])
  fields["inner"] = core034_smoke_timestamp_value(seconds, nanos)
  let map : @firestore.MapValue = Default::default()
  map.fields = fields
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::MapValue(map)
  value
}

///|
fn core034_smoke_array_value(
  values : Array[@firestore.Value],
) -> @firestore.Value {
  let array : @firestore.ArrayValue = Default::default()
  array.values = values
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::ArrayValue(array)
  value
}

///|
fn core034_smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("CORE-034 smoke: \{message}")
  }
}

///|
fn core034_smoke_assert_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::TimestampValue(timestamp) =>
      core034_smoke_expect(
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
    _ => raise Failure::Failure("CORE-034 smoke: \{label} was not a timestamp")
  }
}

///|
fn core034_smoke_assert_nested_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::MapValue(map) =>
      match map.fields.get("inner") {
        Some(inner) =>
          core034_smoke_assert_timestamp(inner, seconds, nanos, label)
        None =>
          raise Failure::Failure(
            "CORE-034 smoke: \{label} did not contain nested.inner",
          )
      }
    _ => raise Failure::Failure("CORE-034 smoke: \{label} was not a map")
  }
}

///|
fn core034_smoke_assert_first_array_timestamp(
  value : @firestore.Value,
  seconds : Int64,
  nanos : Int32,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      core034_smoke_expect(
        array.values.length() == 1,
        label + " array length was not 1",
      )
      core034_smoke_assert_timestamp(array.values[0], seconds, nanos, label)
    }
    _ => raise Failure::Failure("CORE-034 smoke: \{label} was not an array")
  }
}

///|
fn core034_smoke_assert_empty_array(
  value : @firestore.Value,
  label : String,
) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      core034_smoke_expect(
        array.values.length() == 0,
        label + " array length was not 0",
      )
    _ => raise Failure::Failure("CORE-034 smoke: \{label} was not an array")
  }
}

///|
fn core034_smoke_create_request(
  collection : String,
  id : String,
  fields : Map[String, @firestore.Value],
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields = fields
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = core034_smoke_parent()
  request.collection_id = collection
  request.document_id = id
  request.document = Some(document)
  request
}

///|
fn core034_smoke_get_request(name : String) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  request
}

///|
fn core034_smoke_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn core034_smoke_timestamp_filter(
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  nanos : Int32,
) -> @firestore.StructuredQuery_Filter {
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(core034_smoke_field_reference("when"))
  field_filter.op = op
  field_filter.value = Some(core034_smoke_timestamp_value(1704164645L, nanos))
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  filter
}

///|
fn core034_smoke_query() -> @firestore.StructuredQuery {
  let query : @firestore.StructuredQuery = Default::default()
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "times"
  query.from.push(selector)
  query
}

///|
fn core034_smoke_run_request(
  query : @firestore.StructuredQuery,
) -> @firestore.RunQueryRequest {
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = core034_smoke_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn core034_smoke_order_and_cursor(
  query : @firestore.StructuredQuery,
  nanos : Int32?,
) -> @firestore.StructuredQuery {
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(core034_smoke_field_reference("when"))
  order.direction = @firestore.StructuredQuery_Direction::ASCENDING
  query.order_by.push(order)
  match nanos {
    Some(value) => {
      let cursor : @firestore.Cursor = Default::default()
      cursor.before = true
      cursor.values.push(core034_smoke_timestamp_value(1704164645L, value))
      query.start_at = Some(cursor)
    }
    None => ()
  }
  query
}

///|
fn core034_smoke_document_names(messages : Array[Bytes]) -> Array[String] raise {
  let names : Array[String] = []
  for payload in messages {
    let response : @firestore.RunQueryResponse = core004_smoke_decode(payload)
    match response.document {
      Some(document) => names.push(document.name)
      None => ()
    }
  }
  names
}

///|
async fn core034_smoke_run_query_names(
  channel : @net.MuxChannel,
  query : @firestore.StructuredQuery,
  label : String,
) -> Array[String] {
  let (status, messages, message) = core004_smoke_rpc(
    channel,
    "core034-a",
    run_query_path,
    core004_smoke_encode(core034_smoke_run_request(query)),
  )
  core034_smoke_expect(
    status == 0,
    label +
    " RunQuery failed with status " +
    status.to_string() +
    ": " +
    message,
  )
  core034_smoke_document_names(messages)
}

///|
async fn core034_smoke_get_document(
  channel : @net.MuxChannel,
  name : String,
  label : String,
) -> @firestore.Document {
  let (status, messages, message) = core004_smoke_rpc(
    channel,
    "core034-a",
    get_document_path,
    core004_smoke_encode(core034_smoke_get_request(name)),
  )
  core034_smoke_expect(
    status == 0,
    label +
    " GetDocument failed with status " +
    status.to_string() +
    ": " +
    message,
  )
  core034_smoke_expect(
    messages.length() == 1,
    label + " GetDocument response count was not 1",
  )
  core003_smoke_decode_document(messages[0])
}

///|
async fn core034_smoke_verify_write_paths(channel : @net.MuxChannel) -> Unit {
  let create_fields : Map[String, @firestore.Value] = Map([])
  create_fields["when"] = core034_smoke_timestamp_value(1704164645L, 123456789)
  create_fields["nested"] = core034_smoke_nested_timestamp_value(
    1704164645L, 987654321,
  )
  create_fields["items"] = core034_smoke_array_value([
    core034_smoke_timestamp_value(1704164645L, 111111999),
  ])
  let (create_status, create_messages, create_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    create_document_path,
    core004_smoke_encode(
      core034_smoke_create_request("users", "alice", create_fields),
    ),
  )
  core034_smoke_expect(
    create_status == 0,
    "CreateDocument failed with status " +
    create_status.to_string() +
    ": " +
    create_message,
  )
  let created = core003_smoke_decode_document(create_messages[0])
  core034_smoke_assert_timestamp(
    created.fields["when"],
    1704164645L,
    123456000,
    "CreateDocument when",
  )
  core034_smoke_assert_nested_timestamp(
    created.fields["nested"],
    1704164645L,
    987654000,
    "CreateDocument nested",
  )
  core034_smoke_assert_first_array_timestamp(
    created.fields["items"],
    1704164645L,
    111111000,
    "CreateDocument items",
  )

  let update_document : @firestore.Document = Default::default()
  update_document.name = core034_smoke_document_name("users", "alice")
  update_document.fields["when"] = core034_smoke_timestamp_value(
    1704164646L, 222222229,
  )
  let update_mask : @firestore.DocumentMask = Default::default()
  update_mask.field_paths.push("when")
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(update_document)
  update.update_mask = Some(update_mask)
  let (update_status, update_messages, update_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    update_document_path,
    core004_smoke_encode(update),
  )
  core034_smoke_expect(
    update_status == 0,
    "UpdateDocument failed with status " +
    update_status.to_string() +
    ": " +
    update_message,
  )
  let updated = core003_smoke_decode_document(update_messages[0])
  core034_smoke_assert_timestamp(
    updated.fields["when"],
    1704164646L,
    222222000,
    "UpdateDocument when",
  )

  let commit_document : @firestore.Document = Default::default()
  commit_document.name = core034_smoke_document_name("users", "commit")
  commit_document.fields["nested"] = core034_smoke_nested_timestamp_value(
    1704164647L, 333333999,
  )
  let update_write : @firestore.Write = Default::default()
  update_write.operation = @firestore.Write_Operation::Update(commit_document)
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = core034_smoke_database()
  commit.writes.push(update_write)
  let (commit_status, _, commit_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    commit_path,
    core004_smoke_encode(commit),
  )
  core034_smoke_expect(
    commit_status == 0,
    "Commit update failed with status " +
    commit_status.to_string() +
    ": " +
    commit_message,
  )
  let committed = core034_smoke_get_document(
    channel,
    commit_document.name,
    "Commit update",
  )
  core034_smoke_assert_nested_timestamp(
    committed.fields["nested"],
    1704164647L,
    333333000,
    "Commit nested",
  )

  let elements : @firestore.ArrayValue = Default::default()
  elements.values.push(core034_smoke_timestamp_value(1704164648L, 444444999))
  let append : @firestore.DocumentTransform_FieldTransform = Default::default()
  append.field_path = "transformed"
  append.transform_type = @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
    elements,
  )
  let document_transform : @firestore.DocumentTransform = Default::default()
  document_transform.document = core034_smoke_document_name("users", "alice")
  document_transform.field_transforms.push(append)
  let transform_write : @firestore.Write = Default::default()
  transform_write.operation = @firestore.Write_Operation::Transform(
    document_transform,
  )
  let transform_commit : @firestore.CommitRequest = Default::default()
  transform_commit.database = core034_smoke_database()
  transform_commit.writes.push(transform_write)
  let (transform_status, _, transform_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    commit_path,
    core004_smoke_encode(transform_commit),
  )
  core034_smoke_expect(
    transform_status == 0,
    "transform Commit failed with status " +
    transform_status.to_string() +
    ": " +
    transform_message,
  )
  let (second_transform_status, _, second_transform_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    commit_path,
    core004_smoke_encode(transform_commit),
  )
  core034_smoke_expect(
    second_transform_status == 0,
    "second transform Commit failed with status " +
    second_transform_status.to_string() +
    ": " +
    second_transform_message,
  )
  let transformed = core034_smoke_get_document(
    channel,
    core034_smoke_document_name("users", "alice"),
    "transform Commit",
  )
  core034_smoke_assert_first_array_timestamp(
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
  remove_transform.document = core034_smoke_document_name("users", "alice")
  remove_transform.field_transforms.push(remove)
  let remove_write : @firestore.Write = Default::default()
  remove_write.operation = @firestore.Write_Operation::Transform(
    remove_transform,
  )
  let remove_commit : @firestore.CommitRequest = Default::default()
  remove_commit.database = core034_smoke_database()
  remove_commit.writes.push(remove_write)
  let (remove_status, _, remove_message) = core004_smoke_rpc(
    channel,
    "core034-a",
    commit_path,
    core004_smoke_encode(remove_commit),
  )
  core034_smoke_expect(
    remove_status == 0,
    "remove transform Commit failed with status " +
    remove_status.to_string() +
    ": " +
    remove_message,
  )
  let removed = core034_smoke_get_document(
    channel,
    core034_smoke_document_name("users", "alice"),
    "remove transform Commit",
  )
  core034_smoke_assert_empty_array(
    removed.fields["transformed"],
    "remove transform Commit transformed",
  )
}

///|
async fn core034_smoke_verify_query_precision(
  channel : @net.MuxChannel,
) -> Unit {
  for item in [("a", 123456789), ("b", 123456123)] {
    let (id, nanos) = item
    let fields : Map[String, @firestore.Value] = Map([])
    fields["when"] = core034_smoke_timestamp_value(1704164645L, nanos)
    let (status, _, message) = core004_smoke_rpc(
      channel,
      "core034-a",
      create_document_path,
      core004_smoke_encode(core034_smoke_create_request("times", id, fields)),
    )
    core034_smoke_expect(
      status == 0,
      "times CreateDocument failed with status " +
      status.to_string() +
      ": " +
      message,
    )
  }

  let original_equal = core034_smoke_query()
  original_equal.where_ = Some(
    core034_smoke_timestamp_filter(
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      123456789,
    ),
  )
  let original_names = core034_smoke_run_query_names(
    channel, original_equal, "original-nanos equality",
  )
  core034_smoke_expect(
    original_names.length() == 0,
    "original-nanos equality unexpectedly matched a stored truncated timestamp",
  )

  let truncated_equal = core034_smoke_query()
  truncated_equal.where_ = Some(
    core034_smoke_timestamp_filter(
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      123456000,
    ),
  )
  let truncated_names = core034_smoke_run_query_names(
    channel, truncated_equal, "microsecond equality",
  )
  core034_smoke_expect(
    truncated_names ==
    [
      core034_smoke_document_name("times", "a"),
      core034_smoke_document_name("times", "b"),
    ],
    "microsecond equality returned unexpected documents",
  )

  let ordered_names = core034_smoke_run_query_names(
    channel,
    core034_smoke_order_and_cursor(core034_smoke_query(), None),
    "timestamp ordering",
  )
  core034_smoke_expect(
    ordered_names ==
    [
      core034_smoke_document_name("times", "a"),
      core034_smoke_document_name("times", "b"),
    ],
    "timestamp ordering did not use the truncated stored values",
  )

  let original_cursor_names = core034_smoke_run_query_names(
    channel,
    core034_smoke_order_and_cursor(core034_smoke_query(), Some(123456789)),
    "original-nanos cursor",
  )
  core034_smoke_expect(
    original_cursor_names.length() == 0,
    "original-nanos cursor unexpectedly matched a stored truncated timestamp",
  )

  let truncated_cursor_names = core034_smoke_run_query_names(
    channel,
    core034_smoke_order_and_cursor(core034_smoke_query(), Some(123456000)),
    "microsecond cursor",
  )
  core034_smoke_expect(
    truncated_cursor_names ==
    [
      core034_smoke_document_name("times", "a"),
      core034_smoke_document_name("times", "b"),
    ],
    "microsecond cursor returned unexpected documents",
  )
}

///|
/// End-to-end regression check for issue #34. The same generic gRPC payload
/// assertions can run against this emulator or the official emulator; no
/// client-language SDK is involved.
pub async fn run_core034_smoke(listen_addr : String) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    core034_smoke_verify_write_paths(channel)
    core034_smoke_verify_query_precision(channel)
    channel.close()
    pump.cancel()
    println("core034-smoke status=ok")
  })
}
