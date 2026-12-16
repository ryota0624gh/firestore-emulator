///|
fn[T : @protobuf.Write] listen_write_streams_encode(message : T) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(message, writer)
  writer.to_bytes()
}

///|
fn[T : @protobuf.Read] listen_write_streams_decode(payload : Bytes) -> T raise {
  @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read
}

///|
fn listen_write_streams_database() -> String {
  "projects/e2e/databases/(default)"
}

///|
fn listen_write_streams_parent() -> String {
  listen_write_streams_database() + "/documents"
}

///|
fn listen_write_streams_document(name : String) -> String {
  listen_write_streams_parent() + "/users/" + name
}

///|
fn listen_write_streams_metadata(branch : String) -> Array[@header.Header] {
  [{ name: b"x-emulator-branch", value: @utf8.encode(branch), }]
}

///|
fn listen_write_streams_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("listen write streams smoke: \{message}")
  }
}

///|
async fn listen_write_streams_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=listen_write_streams_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
async fn listen_write_streams_recv(
  stream : @net.BidiStream,
  context : String,
) -> @firestore.ListenResponse {
  let item = (@async.with_timeout_opt(3000, () => stream.recv()) : Bytes??)
  match item {
    Some(Some(payload)) => listen_write_streams_decode(payload)
    Some(None) =>
      raise Failure::Failure(
        "listen write streams smoke: Listen stream ended before \{context}",
      )
    None =>
      raise Failure::Failure(
        "listen write streams smoke: timed out waiting for \{context}",
      )
  }
}

///|
fn listen_write_streams_target_change(
  response : @firestore.ListenResponse,
) -> @firestore.TargetChange? {
  match response.response_type {
    @firestore.ListenResponse_ResponseType::TargetChange(change) => Some(change)
    _ => None
  }
}

///|
fn listen_write_streams_document_change(
  response : @firestore.ListenResponse,
) -> @firestore.DocumentChange? {
  match response.response_type {
    @firestore.ListenResponse_ResponseType::DocumentChange(change) =>
      Some(change)
    _ => None
  }
}

///|
fn listen_write_streams_existence_filter(
  response : @firestore.ListenResponse,
) -> @firestore.ExistenceFilter? {
  match response.response_type {
    @firestore.ListenResponse_ResponseType::Filter(filter) => Some(filter)
    _ => None
  }
}

///|
fn listen_write_streams_int_array_contains(
  values : Array[Int32],
  needle : Int32,
) -> Bool {
  for value in values {
    if value == needle {
      return true
    }
  }
  false
}

///|
fn listen_write_streams_expect_target_change(
  response : @firestore.ListenResponse,
  change_type : @firestore.TargetChange_TargetChangeType,
  target_id : Int32,
  context : String,
) -> @firestore.TargetChange raise {
  let change = match listen_write_streams_target_change(response) {
    Some(value) => value
    None =>
      raise Failure::Failure(
        "listen write streams smoke: \{context} was not a targetChange",
      )
  }
  listen_write_streams_expect(
    change.target_change_type == change_type,
    "\{context} had an unexpected targetChange type",
  )
  listen_write_streams_expect(
    listen_write_streams_int_array_contains(change.target_ids, target_id),
    "\{context} did not name target \{target_id}",
  )
  change
}

///|
fn listen_write_streams_expect_document_change(
  response : @firestore.ListenResponse,
  target_id : Int32,
  name : String,
  context : String,
) -> @firestore.Document raise {
  let change = match listen_write_streams_document_change(response) {
    Some(value) => value
    None =>
      raise Failure::Failure(
        "listen write streams smoke: \{context} was not a documentChange",
      )
  }
  listen_write_streams_expect(
    listen_write_streams_int_array_contains(change.target_ids, target_id),
    "\{context} did not name target \{target_id}",
  )
  match change.document {
    Some(document) => {
      listen_write_streams_expect(
        document.name == name,
        "\{context} document was \{document.name}, expected \{name}",
      )
      document
    }
    None =>
      raise Failure::Failure(
        "listen write streams smoke: \{context} did not contain a document",
      )
  }
}

///|
fn listen_write_streams_documents_target(
  target_id : Int32,
  name : String,
  resume_token : Bytes,
) -> @firestore.Target {
  let documents : @firestore.Target_DocumentsTarget = Default::default()
  documents.documents.push(name)
  let target : @firestore.Target = Default::default()
  target.target_id = target_id
  target.target_type = @firestore.Target_TargetType::Documents(documents)
  if resume_token.length() > 0 {
    target.resume_type = @firestore.Target_ResumeType::ResumeToken(resume_token)
  }
  target
}

///|
fn listen_write_streams_query_target_with_expected_count(
  target_id : Int32,
  resume_token : Bytes,
  ordered : Bool,
  expected_count : Int32?,
) -> @firestore.Target {
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "users"
  let query : @firestore.StructuredQuery = Default::default()
  query.from.push(selector)
  if ordered {
    let field : @firestore.StructuredQuery_FieldReference = Default::default()
    field.field_path = "score"
    let order : @firestore.StructuredQuery_Order = Default::default()
    order.field = Some(field)
    order.direction = @firestore.StructuredQuery_Direction::DESCENDING
    query.order_by.push(order)
  }
  let query_target : @firestore.Target_QueryTarget = Default::default()
  query_target.parent = listen_write_streams_parent()
  query_target.query_type = @firestore.Target_QueryTarget_QueryType::StructuredQuery(
    query,
  )
  let target : @firestore.Target = Default::default()
  target.target_id = target_id
  target.target_type = @firestore.Target_TargetType::Query(query_target)
  if resume_token.length() > 0 {
    target.resume_type = @firestore.Target_ResumeType::ResumeToken(resume_token)
  }
  match expected_count {
    Some(count) => {
      let wrapped : @wellknown.Int32Value = Default::default()
      wrapped.value = count
      target.expected_count = Some(wrapped)
    }
    None => ()
  }
  target
}

///|
fn listen_write_streams_query_target(
  target_id : Int32,
  resume_token : Bytes,
  ordered : Bool,
) -> @firestore.Target {
  listen_write_streams_query_target_with_expected_count(
    target_id,
    resume_token,
    ordered,
    None,
  )
}

///|
fn listen_write_streams_add_request(
  target : @firestore.Target,
) -> @firestore.ListenRequest {
  let request : @firestore.ListenRequest = Default::default()
  request.database = listen_write_streams_database()
  request.target_change = @firestore.ListenRequest_TargetChange::AddTarget(
    target,
  )
  request
}

///|
fn listen_write_streams_remove_request(
  target_id : Int32,
) -> @firestore.ListenRequest {
  let request : @firestore.ListenRequest = Default::default()
  request.database = listen_write_streams_database()
  request.target_change = @firestore.ListenRequest_TargetChange::RemoveTarget(
    target_id,
  )
  request
}

///|
fn listen_write_streams_create_user(
  id : String,
  score : Int64,
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["score"] = integer_value(score)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = listen_write_streams_parent()
  request.collection_id = "users"
  request.document_id = id
  request.document = Some(document)
  request
}

///|
fn listen_write_streams_update_document_write(
  name : String,
  score : Int64,
) -> @firestore.Write {
  let document : @firestore.Document = Default::default()
  document.name = name
  document.fields["score"] = integer_value(score)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(document)
  write
}

///|
fn listen_write_streams_update_user_request(
  id : String,
  score : Int64,
) -> @firestore.UpdateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.name = listen_write_streams_document(id)
  document.fields["score"] = integer_value(score)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(document)
  request
}

///|
async fn listen_write_streams_create(
  channel : @net.MuxChannel,
  branch : String,
  id : String,
  score : Int64,
) -> Unit {
  let (status, _, message) = listen_write_streams_rpc(
    channel,
    branch,
    create_document_path,
    listen_write_streams_encode(listen_write_streams_create_user(id, score)),
  )
  listen_write_streams_expect(
    status == 0,
    "CreateDocument \{id} failed with status \{status}: \{message}",
  )
}

///|
async fn listen_write_streams_update(
  channel : @net.MuxChannel,
  branch : String,
  id : String,
  score : Int64,
) -> Unit {
  let (status, _, message) = listen_write_streams_rpc(
    channel,
    branch,
    update_document_path,
    listen_write_streams_encode(
      listen_write_streams_update_user_request(id, score),
    ),
  )
  listen_write_streams_expect(
    status == 0,
    "UpdateDocument \{id} failed with status \{status}: \{message}",
  )
}

///|
async fn listen_write_streams_expect_no_message(
  stream : @net.BidiStream,
  context : String,
) -> Unit {
  let item = (@async.with_timeout_opt(250, () => stream.recv()) : Bytes??)
  listen_write_streams_expect(
    item is None,
    "unexpected Listen message for \{context}",
  )
}

///|
async fn listen_write_streams_write_stream_check(
  channel : @net.MuxChannel,
  branch : String,
  document_name : String,
) -> Unit {
  let stream = channel.open_bidi(
    write_stream_path,
    metadata=listen_write_streams_metadata(branch),
  )
  let first : @firestore.WriteRequest = Default::default()
  first.database = listen_write_streams_database()
  stream.send(listen_write_streams_encode(first))
  let handshake_item = (
    @async.with_timeout_opt(3000, () => stream.recv()) : Bytes??)
  let handshake_payload = match handshake_item {
    Some(Some(payload)) => payload
    _ =>
      raise Failure::Failure(
        "listen write streams smoke: Write handshake did not arrive",
      )
  }
  let handshake : @firestore.WriteResponse = listen_write_streams_decode(
    handshake_payload,
  )
  listen_write_streams_expect(
    handshake.stream_id != "",
    "Write handshake did not assign a stream ID",
  )
  listen_write_streams_expect(
    handshake.stream_token.length() > 0,
    "Write handshake did not return a stream token",
  )
  listen_write_streams_expect(
    handshake.write_results.length() == 0,
    "Write handshake unexpectedly contained write results",
  )

  let second : @firestore.WriteRequest = Default::default()
  second.stream_token = handshake.stream_token
  second.writes.push(
    listen_write_streams_update_document_write(document_name, 9L),
  )
  stream.send(listen_write_streams_encode(second))
  let written_item = (
    @async.with_timeout_opt(3000, () => stream.recv()) : Bytes??)
  let written_payload = match written_item {
    Some(Some(payload)) => payload
    _ =>
      raise Failure::Failure(
        "listen write streams smoke: Write result did not arrive",
      )
  }
  let written : @firestore.WriteResponse = listen_write_streams_decode(
    written_payload,
  )
  listen_write_streams_expect(
    written.write_results.length() == 1,
    "Write response returned \{written.write_results.length()} write results",
  )
  listen_write_streams_expect(
    written.commit_time is Some(_),
    "Write response did not include commit_time",
  )
  listen_write_streams_expect(
    written.stream_token.length() > 0 &&
    written.stream_token != handshake.stream_token,
    "Write response did not advance the stream token",
  )
  stream.close_send()
  let end_item = (@async.with_timeout_opt(3000, () => stream.recv()) : Bytes??)
  listen_write_streams_expect(
    end_item is Some(None),
    "Write stream did not end cleanly after half-close",
  )
  listen_write_streams_expect(
    stream.reply().grpc_status == 0,
    "Write stream ended with non-OK status",
  )

  let resumed = channel.open_bidi(
    write_stream_path,
    metadata=listen_write_streams_metadata(branch),
  )
  let resume_first : @firestore.WriteRequest = Default::default()
  resume_first.database = listen_write_streams_database()
  resume_first.stream_id = handshake.stream_id
  resume_first.stream_token = written.stream_token
  resumed.send(listen_write_streams_encode(resume_first))
  let resumed_handshake_item = (
    @async.with_timeout_opt(3000, () => resumed.recv()) : Bytes??)
  let resumed_handshake_payload = match resumed_handshake_item {
    Some(Some(payload)) => payload
    _ =>
      raise Failure::Failure(
        "listen write streams smoke: resumed Write handshake did not arrive",
      )
  }
  let resumed_handshake : @firestore.WriteResponse = listen_write_streams_decode(
    resumed_handshake_payload,
  )
  listen_write_streams_expect(
    resumed_handshake.stream_id == handshake.stream_id,
    "resumed Write handshake did not preserve the stream ID",
  )
  listen_write_streams_expect(
    resumed_handshake.stream_token.length() > 0,
    "resumed Write handshake did not return a stream token",
  )
  listen_write_streams_expect(
    resumed_handshake.write_results.length() == 0,
    "resumed Write handshake unexpectedly contained write results",
  )

  let followup : @firestore.WriteRequest = Default::default()
  followup.stream_token = resumed_handshake.stream_token
  followup.writes.push(
    listen_write_streams_update_document_write(document_name, 10L),
  )
  resumed.send(listen_write_streams_encode(followup))
  let followup_item = (
    @async.with_timeout_opt(3000, () => resumed.recv()) : Bytes??)
  let followup_payload = match followup_item {
    Some(Some(payload)) => payload
    _ =>
      raise Failure::Failure(
        "listen write streams smoke: resumed Write result did not arrive",
      )
  }
  let followup_written : @firestore.WriteResponse = listen_write_streams_decode(
    followup_payload,
  )
  listen_write_streams_expect(
    followup_written.write_results.length() == 1,
    "resumed Write response returned \{followup_written.write_results.length()} write results",
  )
  listen_write_streams_expect(
    followup_written.stream_token.length() > 0 &&
    followup_written.stream_token != resumed_handshake.stream_token,
    "resumed Write response did not advance the stream token",
  )
  resumed.close_send()
  let resumed_end_item = (
    @async.with_timeout_opt(3000, () => resumed.recv()) : Bytes??)
  listen_write_streams_expect(
    resumed_end_item is Some(None),
    "resumed Write stream did not end cleanly after half-close",
  )
  listen_write_streams_expect(
    resumed.reply().grpc_status == 0,
    "resumed Write stream ended with non-OK status",
  )
}

///|
/// End-to-end listen write streams smoke check through real h2c/gRPC framing and
/// router/worker IPC. It covers document and query listeners, disconnect
/// resume, branch isolation, removeTarget, and the Write stream state machine.
pub async fn run_listen_write_streams_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let branch = "listen-write-streams-a"
    let isolated_branch = "listen-write-streams-isolated"
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let main_document = listen_write_streams_parent() + "/stream-seed/main"
    let main_listen = channel.open_bidi(
      listen_stream_path,
      metadata=listen_write_streams_metadata("main"),
    )
    main_listen.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_documents_target(91, main_document, b""),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(main_listen, "main initial ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        91,
        "main initial ADD",
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(main_listen, "main initial CURRENT"),
        @firestore.TargetChange_TargetChangeType::CURRENT,
        91,
        "main initial CURRENT",
      ),
    )
    listen_write_streams_write_stream_check(channel, "main", main_document)
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(main_listen, "main live document push"),
        91,
        main_document,
        "main live document push",
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(main_listen, "main live NO_CHANGE"),
        @firestore.TargetChange_TargetChangeType::NO_CHANGE,
        91,
        "main live NO_CHANGE",
      ),
    )
    let resumed_main_document = listen_write_streams_expect_document_change(
      listen_write_streams_recv(main_listen, "main resumed Write push"),
      91,
      main_document,
      "main resumed Write push",
    )
    listen_write_streams_expect(
      resumed_main_document.fields.get("score") == Some(integer_value(10L)),
      "main resumed Write push did not contain score=10",
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(main_listen, "main resumed NO_CHANGE"),
        @firestore.TargetChange_TargetChangeType::NO_CHANGE,
        91,
        "main resumed NO_CHANGE",
      ),
    )
    main_listen.close_send()
    let main_listen_end = (
      @async.with_timeout_opt(3000, () => main_listen.recv()) : Bytes??)
    listen_write_streams_expect(
      main_listen_end is Some(None),
      "main Listen stream did not end cleanly after half-close",
    )
    listen_write_streams_expect(
      main_listen.reply().grpc_status == 0,
      "main Listen stream ended with non-OK status",
    )

    let listen = channel.open_bidi(
      listen_stream_path,
      metadata=listen_write_streams_metadata(branch),
    )
    listen.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_documents_target(
            1,
            listen_write_streams_document("alice"),
            b"",
          ),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(listen, "initial ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        1,
        "initial ADD",
      ),
    )
    let initial_current = listen_write_streams_expect_target_change(
      listen_write_streams_recv(listen, "initial CURRENT"),
      @firestore.TargetChange_TargetChangeType::CURRENT,
      1,
      "initial CURRENT",
    )
    listen_write_streams_expect(
      initial_current.resume_token.length() > 0,
      "initial CURRENT did not include a resume token",
    )

    let replicated_get : @firestore.GetDocumentRequest = Default::default()
    replicated_get.name = main_document
    let (replicated_status, _, replicated_message) = listen_write_streams_rpc(
      channel,
      branch,
      get_document_path,
      listen_write_streams_encode(replicated_get),
    )
    listen_write_streams_expect(
      replicated_status == 0,
      "main Write stream document was not replicated into the branch baseline: status \{replicated_status}: \{replicated_message}",
    )

    listen_write_streams_create(channel, branch, "alice", 1L)
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(listen, "live document push"),
        1,
        listen_write_streams_document("alice"),
        "live document push",
      ),
    )
    let live_no_change = listen_write_streams_expect_target_change(
      listen_write_streams_recv(listen, "live NO_CHANGE"),
      @firestore.TargetChange_TargetChangeType::NO_CHANGE,
      1,
      "live NO_CHANGE",
    )
    let resume_token = live_no_change.resume_token
    listen_write_streams_expect(
      resume_token.length() > 0,
      "live NO_CHANGE did not include a resume token",
    )

    listen.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_query_target(2, b"", false),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(listen, "query ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        2,
        "query ADD",
      ),
    )
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(listen, "query initial document"),
        2,
        listen_write_streams_document("alice"),
        "query initial document",
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(listen, "query CURRENT"),
        @firestore.TargetChange_TargetChangeType::CURRENT,
        2,
        "query CURRENT",
      ),
    )
    listen_write_streams_create(channel, branch, "bob", 2L)
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(listen, "query live push"),
        2,
        listen_write_streams_document("bob"),
        "query live push",
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(listen, "query live NO_CHANGE"),
        @firestore.TargetChange_TargetChangeType::NO_CHANGE,
        2,
        "query live NO_CHANGE",
      ),
    )

    let isolated = channel.open_bidi(
      listen_stream_path,
      metadata=listen_write_streams_metadata(isolated_branch),
    )
    isolated.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_documents_target(
            1,
            listen_write_streams_document("alice"),
            b"",
          ),
        ),
      ),
    )
    ignore(listen_write_streams_recv(isolated, "isolated ADD"))
    ignore(listen_write_streams_recv(isolated, "isolated CURRENT"))
    listen_write_streams_create(channel, branch, "carol", 3L)
    listen_write_streams_expect_no_message(isolated, "another branch")
    ignore(listen_write_streams_recv(listen, "drain query carol push"))
    ignore(listen_write_streams_recv(listen, "drain query carol NO_CHANGE"))

    channel.close()
    pump.cancel()

    let writer_channel = connect_smoke_channel(host, port)
    let writer_pump = group.spawn(allow_failure=true, () => {
      writer_channel.read_pump()
    })
    listen_write_streams_update(writer_channel, branch, "alice", 4L)
    listen_write_streams_update(writer_channel, isolated_branch, "zeta", 99L)
    writer_channel.close()
    writer_pump.cancel()

    let resumed_channel = connect_smoke_channel(host, port)
    let resumed_pump = group.spawn(allow_failure=true, () => {
      resumed_channel.read_pump()
    })
    let resumed = resumed_channel.open_bidi(
      listen_stream_path,
      metadata=listen_write_streams_metadata(branch),
    )
    resumed.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_documents_target(
            1,
            listen_write_streams_document("alice"),
            resume_token,
          ),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "resume ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        1,
        "resume ADD",
      ),
    )
    let resumed_document = listen_write_streams_expect_document_change(
      listen_write_streams_recv(resumed, "resume differential document"),
      1,
      listen_write_streams_document("alice"),
      "resume differential document",
    )
    listen_write_streams_expect(
      resumed_document.fields.get("score") == Some(integer_value(4L)),
      "resume differential document did not contain the disconnected update",
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "resume CURRENT"),
        @firestore.TargetChange_TargetChangeType::CURRENT,
        1,
        "resume CURRENT",
      ),
    )

    resumed.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_query_target_with_expected_count(
            2,
            resume_token,
            false,
            Some(1),
          ),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "query resume ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        2,
        "query resume ADD",
      ),
    )
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(resumed, "query resume bob"),
        2,
        listen_write_streams_document("bob"),
        "query resume bob",
      ),
    )
    ignore(
      listen_write_streams_expect_document_change(
        listen_write_streams_recv(resumed, "query resume carol"),
        2,
        listen_write_streams_document("carol"),
        "query resume carol",
      ),
    )
    let resumed_query_alice = listen_write_streams_expect_document_change(
      listen_write_streams_recv(resumed, "query resume alice"),
      2,
      listen_write_streams_document("alice"),
      "query resume alice",
    )
    listen_write_streams_expect(
      resumed_query_alice.fields.get("score") == Some(integer_value(4L)),
      "query resume alice did not contain the disconnected update",
    )
    let existence_filter = match
      listen_write_streams_existence_filter(
        listen_write_streams_recv(resumed, "query resume existence filter"),
      ) {
      Some(filter) => filter
      None =>
        raise Failure::Failure(
          "listen write streams smoke: query resume did not include an existence filter",
        )
    }
    listen_write_streams_expect(
      existence_filter.target_id == 2,
      "query resume existence filter did not name target 2",
    )
    listen_write_streams_expect(
      existence_filter.count == 3,
      "query resume existence filter count was not branch-local current count 3",
    )
    match existence_filter.unchanged_names {
      Some(unchanged) =>
        match unchanged.bits {
          Some(bits) =>
            listen_write_streams_expect(
              unchanged.hash_count > 0 && bits.bitmap.length() > 0,
              "query resume existence filter omitted a non-empty unchanged_names bloom filter",
            )
          None =>
            raise Failure::Failure(
              "listen write streams smoke: unchanged_names omitted bits",
            )
        }
      None =>
        raise Failure::Failure(
          "listen write streams smoke: query resume omitted unchanged_names",
        )
    }
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "query resume CURRENT"),
        @firestore.TargetChange_TargetChangeType::CURRENT,
        2,
        "query resume CURRENT",
      ),
    )

    resumed.send(
      listen_write_streams_encode(
        listen_write_streams_add_request(
          listen_write_streams_query_target(3, b"", true),
        ),
      ),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "ordered query ADD"),
        @firestore.TargetChange_TargetChangeType::ADD,
        3,
        "ordered query ADD",
      ),
    )
    for ordered_name in ["alice", "carol", "bob"] {
      ignore(
        listen_write_streams_expect_document_change(
          listen_write_streams_recv(
            resumed,
            "ordered query initial \{ordered_name}",
          ),
          3,
          listen_write_streams_document(ordered_name),
          "ordered query initial \{ordered_name}",
        ),
      )
    }
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "ordered query CURRENT"),
        @firestore.TargetChange_TargetChangeType::CURRENT,
        3,
        "ordered query CURRENT",
      ),
    )
    resumed.send(
      listen_write_streams_encode(listen_write_streams_remove_request(3)),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "ordered query REMOVE"),
        @firestore.TargetChange_TargetChangeType::REMOVE,
        3,
        "ordered query REMOVE",
      ),
    )

    resumed.send(
      listen_write_streams_encode(listen_write_streams_remove_request(1)),
    )
    ignore(
      listen_write_streams_expect_target_change(
        listen_write_streams_recv(resumed, "removeTarget REMOVE"),
        @firestore.TargetChange_TargetChangeType::REMOVE,
        1,
        "removeTarget REMOVE",
      ),
    )
    resumed.close_send()
    let listen_end = (
      @async.with_timeout_opt(3000, () => resumed.recv()) : Bytes??)
    listen_write_streams_expect(
      listen_end is Some(None),
      "Listen stream did not end cleanly after half-close",
    )
    listen_write_streams_expect(
      resumed.reply().grpc_status == 0,
      "Listen stream ended with non-OK status",
    )

    listen_write_streams_write_stream_check(
      resumed_channel,
      branch,
      listen_write_streams_document("streamed"),
    )
    let get_request : @firestore.GetDocumentRequest = Default::default()
    get_request.name = listen_write_streams_document("streamed")
    let (get_status, get_messages, get_message) = listen_write_streams_rpc(
      resumed_channel,
      branch,
      get_document_path,
      listen_write_streams_encode(get_request),
    )
    listen_write_streams_expect(
      get_status == 0,
      "GetDocument for Write stream result failed with status \{get_status}: \{get_message}",
    )
    let streamed : @firestore.Document = listen_write_streams_decode(
      get_messages[0],
    )
    listen_write_streams_expect(
      streamed.fields.get("score") == Some(integer_value(10L)),
      "Write stream document did not contain score=10",
    )

    resumed_channel.close()
    resumed_pump.cancel()
    println("listen-write-streams-smoke status=ok")
  })
}
