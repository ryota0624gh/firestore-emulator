///|
fn[T : @protobuf.Write] structured_query_smoke_encode(
  message : T,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(message, writer)
  writer.to_bytes()
}

///|
fn[T : @protobuf.Read] structured_query_smoke_decode(
  payload : Bytes,
) -> T raise {
  @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read
}

///|
fn structured_query_smoke_parent() -> String {
  "projects/e2e/databases/(default)/documents"
}

///|
fn structured_query_smoke_metadata(branch : String) -> Array[@header.Header] {
  [{ name: b"x-emulator-branch", value: @utf8.encode(branch), }]
}

///|
async fn structured_query_smoke_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=structured_query_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn structured_query_smoke_create_user(
  id : String,
  age : Int64,
  tag : String,
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value(id)
  document.fields["age"] = integer_value(age)
  let tags : @firestore.ArrayValue = Default::default()
  tags.values.push(string_value(tag))
  let tags_value : @firestore.Value = Default::default()
  tags_value.value_type = @firestore.Value_ValueType::ArrayValue(tags)
  document.fields["tags"] = tags_value
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = structured_query_smoke_parent()
  request.collection_id = "users"
  request.document_id = id
  request.document = Some(document)
  request
}

///|
fn structured_query_smoke_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn structured_query_smoke_field_filter(
  path : String,
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  value : @firestore.Value,
) -> @firestore.StructuredQuery_Filter {
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(structured_query_smoke_field_reference(path))
  field_filter.op = op
  field_filter.value = Some(value)
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  filter
}

///|
fn structured_query_smoke_composite_filter(
  filters : Array[@firestore.StructuredQuery_Filter],
) -> @firestore.StructuredQuery_Filter {
  let composite : @firestore.StructuredQuery_CompositeFilter = Default::default()
  composite.op = @firestore.StructuredQuery_CompositeFilter_Operator::AND
  composite.filters = filters
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(
    composite,
  )
  filter
}

///|
fn structured_query_smoke_run_query() -> @firestore.RunQueryRequest {
  let filter = structured_query_smoke_field_filter(
    "age",
    @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
    integer_value(20L),
  )
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(structured_query_smoke_field_reference("age"))
  order.direction = @firestore.StructuredQuery_Direction::ASCENDING
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "users"
  let query : @firestore.StructuredQuery = Default::default()
  query.from.push(selector)
  query.where_ = Some(filter)
  query.order_by.push(order)
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = structured_query_smoke_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn structured_query_smoke_invalid_array_contains_query() -> @firestore.RunQueryRequest {
  let request = structured_query_smoke_run_query()
  match request.query_type {
    @firestore.RunQueryRequest_QueryType::StructuredQuery(query) =>
      query.where_ = Some(
        structured_query_smoke_composite_filter([
          structured_query_smoke_field_filter(
            "tags",
            @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
            string_value("x"),
          ),
          structured_query_smoke_field_filter(
            "tags",
            @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
            string_value("z"),
          ),
        ]),
      )
    _ => ()
  }
  request
}

///|
fn structured_query_smoke_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("structured query smoke: \{message}")
  }
}

///|
fn structured_query_smoke_decode_query_response(
  payload : Bytes,
) -> @firestore.RunQueryResponse raise {
  structured_query_smoke_decode(payload)
}

///|
/// End-to-end structured query smoke check through router/worker IPC.
pub async fn run_structured_query_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    for user in [("alice", 30L, "x"), ("bob", 20L, "x"), ("carol", 40L, "z")] {
      let (id, age, tag) = user
      let (status, _, message) = structured_query_smoke_rpc(
        channel,
        "structured-query-a",
        create_document_path,
        structured_query_smoke_encode(
          structured_query_smoke_create_user(id, age, tag),
        ),
      )
      structured_query_smoke_expect(
        status == 0,
        "CreateDocument for \{id} failed with status \{status}: \{message}",
      )
    }

    let (query_status, query_messages, query_message) = structured_query_smoke_rpc(
      channel,
      "structured-query-a",
      run_query_path,
      structured_query_smoke_encode(structured_query_smoke_run_query()),
    )
    structured_query_smoke_expect(
      query_status == 0,
      "RunQuery failed with status \{query_status}: \{query_message}",
    )
    structured_query_smoke_expect(
      query_messages.length() == 2,
      "RunQuery returned \{query_messages.length()} messages, expected 2",
    )
    let first = structured_query_smoke_decode_query_response(query_messages[0])
    let second = structured_query_smoke_decode_query_response(query_messages[1])
    let first_name = match first.document {
      Some(document) => document.name
      None => ""
    }
    let second_name = match second.document {
      Some(document) => document.name
      None => ""
    }
    structured_query_smoke_expect(
      first_name == structured_query_smoke_parent() + "/users/bob",
      "first RunQuery result was \{first_name}, expected bob",
    )
    structured_query_smoke_expect(
      second_name == structured_query_smoke_parent() + "/users/alice",
      "second RunQuery result was \{second_name}, expected alice",
    )
    structured_query_smoke_expect(
      first.read_time is Some(_),
      "RunQuery response did not include read_time",
    )

    let (invalid_status, _, invalid_message) = structured_query_smoke_rpc(
      channel,
      "structured-query-a",
      run_query_path,
      structured_query_smoke_encode(
        structured_query_smoke_invalid_array_contains_query(),
      ),
    )
    structured_query_smoke_expect(
      invalid_status == @moonrpc.Status::FailedPrecondition.code(),
      "invalid array-contains RunQuery returned status \{invalid_status}, expected FailedPrecondition",
    )
    structured_query_smoke_expect(
      invalid_message ==
      "Only a single array-contains clause is allowed in a query",
      "invalid array-contains RunQuery message was \{invalid_message}",
    )

    let transaction_query = structured_query_smoke_run_query()
    transaction_query.consistency_selector = @firestore.RunQueryRequest_ConsistencySelector::NewTransaction(
      Default::default(),
    )
    let (tx_query_status, tx_query_messages, tx_query_message) = structured_query_smoke_rpc(
      channel,
      "structured-query-a",
      run_query_path,
      structured_query_smoke_encode(transaction_query),
    )
    structured_query_smoke_expect(
      tx_query_status == 0,
      "RunQuery new_transaction failed with status \{tx_query_status}: \{tx_query_message}",
    )
    structured_query_smoke_expect(
      tx_query_messages.length() == 3,
      "RunQuery new_transaction returned \{tx_query_messages.length()} messages, expected 3",
    )
    let transaction_response = structured_query_smoke_decode_query_response(
      tx_query_messages[0],
    )
    structured_query_smoke_expect(
      transaction_response.transaction.length() > 0,
      "RunQuery new_transaction first response did not include a transaction",
    )
    structured_query_smoke_expect(
      transaction_response.document is None &&
      transaction_response.read_time is None,
      "RunQuery new_transaction first response was not transaction-only",
    )
    let first_document_response = structured_query_smoke_decode_query_response(
      tx_query_messages[1],
    )
    structured_query_smoke_expect(
      first_document_response.document is Some(_),
      "RunQuery new_transaction second response did not include a document",
    )

    channel.close()
    pump.cancel()
    println("structured-query-smoke status=ok")
  })
}
