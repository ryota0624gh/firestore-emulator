///|
async test "cleartext HTTP transport POSTs a CloudEvent and treats 2xx as ack" {
  let seen_head : Ref[String] = Ref("")
  let seen_body : Ref[Bytes] = Ref(b"")
  let handler = async fn(conn : @tcp.Conn, _peer : @socket.Addr) {
    seen_head.val = conn.read_until("\r\n\r\n").unwrap_or("")
    seen_body.val = conn.read_exactly(2)
    conn.write(
      "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
    )
  }
  @async.with_timeout(5000, () => {
    @async.with_task_group(group => {
      let listener = @tcp.listen(host="127.0.0.1", port=0)
      let server = group.spawn(() => listener.serve(handler))
      let port = listener.addr().port()
      let result = post_http_cloudevent(
        "http://127.0.0.1:" + port.to_string() + "/events",
        "transport-branch",
        "{}",
      )
      assert_eq(result, DeliveryPushResult::PushAck)
      server.cancel()
    })
  })
  assert_true(seen_head.val.contains("POST /events HTTP/1.1"))
  assert_true(
    seen_head.val.contains(
      "Content-Type: application/cloudevents+json; charset=utf-8",
    ),
  )
  assert_true(seen_head.val.contains("x-emulator-branch: transport-branch"))
  assert_eq(seen_body.val, @utf8.encode("{}"))
}

///|
async test "cleartext HTTP transport treats non-2xx as nack" {
  let handler = async fn(conn : @tcp.Conn, _peer : @socket.Addr) {
    ignore(conn.read_until("\r\n\r\n"))
    conn.write(
      "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
    )
  }
  @async.with_timeout(5000, () => {
    @async.with_task_group(group => {
      let listener = @tcp.listen(host="127.0.0.1", port=0)
      let server = group.spawn(() => listener.serve(handler))
      let port = listener.addr().port()
      let result = post_http_cloudevent(
        "http://127.0.0.1:" + port.to_string() + "/events",
        "transport-branch",
        "{}",
      )
      assert_eq(result, DeliveryPushResult::PushNack)
      server.cancel()
    })
  })
}

///|
async test "subscription delivery POSTs an enqueued document event to local HTTP" {
  let seen_head : Ref[String] = Ref("")
  let handler = async fn(conn : @tcp.Conn, _peer : @socket.Addr) {
    seen_head.val = conn.read_until("\r\n\r\n").unwrap_or("")
    conn.write(
      "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
    )
  }
  @async.with_timeout(5000, () => {
    @async.with_task_group(group => {
      let listener = @tcp.listen(host="127.0.0.1", port=0)
      let server = group.spawn(() => listener.serve(handler))
      let state = DeliveryState::new("http-integration", 1L)
      let port = listener.addr().port()
      let config = "{\"subscriptionId\":\"local\",\"endpoint\":\"http://127.0.0.1:" +
        port.to_string() +
        "/events\",\"maxAttempts\":2}"
      state.subscriptions["local"] = parse_delivery_subscription(config)
      let document : @firestore.Document = Default::default()
      document.name = "projects/p/databases/(default)/documents/users/alpha"
      enqueue_document_mutation(state, None, Some(document), 1L)
      process_due_deliveries(state, 1L)
      assert_eq(state.attempts.length(), 1)
      assert_eq(state.attempts[0].outcome, "ack")
      assert_eq(state.messages[0].status, DeliveryMessageStatus::Acked)
      server.cancel()
    })
  })
  assert_true(seen_head.val.contains("POST /events HTTP/1.1"))
  assert_true(
    seen_head.val.contains(
      "Content-Type: application/cloudevents+json; charset=utf-8",
    ),
  )
  assert_true(seen_head.val.contains("x-emulator-branch: http-integration"))
}
