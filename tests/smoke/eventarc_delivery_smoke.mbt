///|
fn eventarc_delivery_smoke_branch() -> String {
  "eventarc-delivery-e2e"
}

///|
fn eventarc_delivery_smoke_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("eventarc delivery smoke: \{message}")
  }
}

///|
async fn eventarc_delivery_smoke_rpc(
  channel : @net.MuxChannel,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=document_crud_smoke_metadata(eventarc_delivery_smoke_branch()),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn eventarc_delivery_smoke_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  eventarc_delivery_smoke_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  eventarc_delivery_smoke_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
fn eventarc_delivery_content_length(head : String) -> Int32 {
  match head.split_once("Content-Length: ") {
    Some((_before, suffix)) =>
      match suffix.split_once("\r\n") {
        Some((digits, _rest)) =>
          @string.parse_int(digits.to_owned()) catch {
            _ => 0
          }
        None => 0
      }
    None => 0
  }
}

///|
fn eventarc_delivery_header_value(head : String, name : String) -> String {
  match head.split_once(name + ": ") {
    Some((_before, suffix)) =>
      match suffix.split_once("\r\n") {
        Some((value, _rest)) => value.to_owned()
        None => ""
      }
    None => ""
  }
}

///|
fn eventarc_delivery_receiver_write_request() -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("receiver-write")
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_smoke_parent()
  request.collection_id = "users"
  request.document_id = "receiver-write"
  request.document = Some(document)
  request
}

///|
fn eventarc_delivery_receiver_get_request() -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = document_crud_smoke_parent() + "/users/receiver-write"
  request
}

///|
/// End-to-end Eventarc delivery smoke check. The receiver is a real cleartext
/// local HTTP server and every emulator RPC crosses router/worker IPC.
pub async fn run_eventarc_delivery_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  let received_bodies : Ref[Array[String]] = Ref([])
  let received_heads : Ref[Array[String]] = Ref([])
  let handler = async fn(conn : @tcp.Conn, _peer : @socket.Addr) {
    let head = conn.read_until("\r\n\r\n").unwrap_or("")
    let body = conn.read_exactly(eventarc_delivery_content_length(head))
    received_heads.val.push(head)
    received_bodies.val.push(@utf8.decode(body[:]) catch { _ => "" })
    conn.write(
      "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
    )
  }
  @async.with_timeout(10000, () => {
    @async.with_task_group(group => {
      let listener = @tcp.listen(host="127.0.0.1", port=0)
      let receiver = group.spawn(() => listener.serve(handler))
      let channel = connect_smoke_channel(host, port)
      let pump = group.spawn(allow_failure=true, () => channel.read_pump())
      let receiver_port = listener.addr().port()
      let config = "{\"subscriptionId\":\"events\",\"endpoint\":\"http://127.0.0.1:" +
        receiver_port.to_string() +
        "/events\",\"duplicateProbability\":1.0,\"ackDeadlineMs\":1000,\"retryInitialBackoffMs\":10,\"retryMaxBackoffMs\":20,\"maxAttempts\":2}"
      ignore(
        eventarc_delivery_smoke_single_response(
          eventarc_delivery_smoke_rpc(
            channel,
            @simulation.configure_delivery_path,
            @utf8.encode(config),
          ),
          "ConfigureDelivery",
        ),
      )
      ignore(
        eventarc_delivery_smoke_single_response(
          document_crud_smoke_rpc(
            channel,
            eventarc_delivery_smoke_branch(),
            create_document_path,
            document_crud_smoke_encode(document_crud_smoke_create_request()),
          ),
          "CreateDocument",
        ),
      )
      ignore(
        eventarc_delivery_smoke_single_response(
          eventarc_delivery_smoke_rpc(
            channel,
            advance_virtual_clock_path,
            deterministic_simulation_clock_payload(0L),
          ),
          "AdvanceVirtualClock delivery processing",
        ),
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val.length() == 2,
        "receiver got \{received_bodies.val.length()} requests, expected original plus duplicate",
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val[0] == received_bodies.val[1],
        "duplicate payload differed from the original payload",
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val[0].contains(
          "\"type\":\"google.cloud.firestore.document.v1.created\"",
        ),
        "CloudEvent type was not delivered",
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val[0].contains("users/alice"),
        "document subject was not delivered",
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val[0].contains("\"time\":\"2024-01-01T00:00:00.001Z\""),
        "CloudEvent virtual RFC3339 time was not delivered",
      )
      eventarc_delivery_smoke_expect(
        received_bodies.val[0].contains(
          "\"emulatorbranch\":\"\{eventarc_delivery_smoke_branch()}\"",
        ),
        "CloudEvent branch extension was not delivered",
      )
      let delivered_branch = eventarc_delivery_header_value(
        received_heads.val[0],
        "x-emulator-branch",
      )
      eventarc_delivery_smoke_expect(
        delivered_branch == eventarc_delivery_smoke_branch(),
        "receiver got branch header \{delivered_branch}, expected \{eventarc_delivery_smoke_branch()}",
      )
      eventarc_delivery_smoke_expect(
        eventarc_delivery_header_value(
          received_heads.val[1],
          "x-emulator-branch",
        ) ==
        delivered_branch,
        "duplicate request did not carry the same branch header",
      )
      let state_payload = eventarc_delivery_smoke_single_response(
        eventarc_delivery_smoke_rpc(
          channel, @simulation.get_delivery_state_path, b"",
        ),
        "GetDeliveryState",
      )
      let state_text = @utf8.decode(state_payload[:]) catch {
        _ =>
          raise Failure::Failure(
            "eventarc delivery smoke: GetDeliveryState returned non-UTF-8 JSON",
          )
      }
      eventarc_delivery_smoke_expect(
        state_text.contains("duplicateAck"),
        "delivery state did not record duplicateAck",
      )
      ignore(
        eventarc_delivery_smoke_single_response(
          document_crud_smoke_rpc(
            channel,
            delivered_branch,
            create_document_path,
            document_crud_smoke_encode(
              eventarc_delivery_receiver_write_request(),
            ),
          ),
          "receiver-branch CreateDocument",
        ),
      )
      let receiver_get_payload = eventarc_delivery_smoke_single_response(
        document_crud_smoke_rpc(
          channel,
          delivered_branch,
          get_document_path,
          document_crud_smoke_encode(eventarc_delivery_receiver_get_request()),
        ),
        "receiver-branch GetDocument",
      )
      let receiver_document = document_crud_smoke_decode_document(
        receiver_get_payload,
      )
      eventarc_delivery_smoke_expect(
        receiver_document.fields.get("displayName") ==
        Some(string_value("receiver-write")),
        "receiver could not read its write on the delivered branch",
      )
      channel.close()
      pump.cancel()
      receiver.cancel()
      println("eventarc-delivery-smoke status=ok")
    })
  })
}
