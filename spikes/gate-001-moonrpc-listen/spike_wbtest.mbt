///|
async test "built-in Pushed starts only after the client half-closes" {
  @async.with_task_group(group => {
    let server = @net.GrpcServer::new()
    server.register_handler(
      listen_path,
      @moonrpc.Handler::Pushed((_ctx, requests, out) => {
        if requests.length() > 0 {
          (out.send)([b"late"])
        }
        (out.finish)()
      }),
    )
    let addr = server.bind(port=0)
    let server_task = group.spawn(() => server.serve())
    let channel = @net.MuxChannel::connect("127.0.0.1", addr.port())
    let pump = group.spawn(() => channel.read_pump())
    let stream = channel.open_bidi(listen_path)
    stream.send(b"addTarget")

    // Even though addTarget has reached the server, the built-in driver has not
    // started the Pushed handler: it is queued only at request half-close.
    let early = (@async.with_timeout_opt(250, () => stream.recv()) : Bytes??)
    assert_true(early is None)

    stream.close_send()
    let late = (@async.with_timeout_opt(2000, () => stream.recv()) : Bytes??)
    match late {
      Some(Some(message)) => assert_eq(message, b"late")
      _ => fail("Pushed did not answer after half-close")
    }

    server_task.cancel()
    let _ = pump.wait()
    channel.close()
  })
}

///|
async test "custom driver pushes another client's write then ends on removeTarget and disconnect" {
  @async.with_task_group(group => {
    let server = SpikeServer::new()
    let addr = server.bind(port=0)
    let server_task = group.spawn(() => server.serve())

    let listen_channel = @net.MuxChannel::connect("127.0.0.1", addr.port())
    let listen_pump = group.spawn(() => listen_channel.read_pump())
    let write_channel = @net.MuxChannel::connect("127.0.0.1", addr.port())
    let write_pump = group.spawn(() => write_channel.read_pump())

    // Client A opens Listen and sends addTarget without half-closing the stream.
    let listen = listen_channel.open_bidi(listen_path)
    listen.send(b"addTarget")
    let added = (@async.with_timeout_opt(2000, () => listen.recv()) : Bytes??)
    match added {
      Some(Some(message)) => assert_eq(message, b"target-added")
      _ => fail("addTarget was not acknowledged on the open Listen stream")
    }
    assert_eq(server.active_listener_count(), 1)

    // Client B's independent unary write triggers a server-initiated message on A's stream.
    let write_reply = write_channel.unary(write_path, b"write")
    assert_eq(write_reply.grpc_status, 0)
    assert_eq(write_reply.messages.length(), 1)
    assert_eq(write_reply.messages[0], b"written")
    let pushed = (@async.with_timeout_opt(2000, () => listen.recv()) : Bytes??)
    match pushed {
      Some(Some(message)) => assert_eq(message, b"document-change")
      _ => fail("write did not push to the open Listen stream")
    }
    assert_eq(server.write_count(), 1)
    assert_eq(server.push_count(), 1)

    // removeTarget is a control message on the still-open request stream. The custom
    // driver unregisters the target and closes the response side with OK trailers.
    listen.send(b"removeTarget")
    let ended = (@async.with_timeout_opt(2000, () => listen.recv()) : Bytes??)
    assert_true(ended is Some(None))
    assert_eq(listen.reply().grpc_status, 0)
    assert_eq(server.active_listener_count(), 0)

    // A connection disconnect also removes the listener registration.
    let disconnected = listen_channel.open_bidi(listen_path)
    disconnected.send(b"addTarget")
    let second_added = (
      @async.with_timeout_opt(2000, () => disconnected.recv()) : Bytes??)
    match second_added {
      Some(Some(message)) => assert_eq(message, b"target-added")
      _ => fail("second addTarget was not acknowledged")
    }
    assert_eq(server.active_listener_count(), 1)
    listen_channel.close()
    let mut cleaned = false
    for _ in 0..<100 {
      if server.active_listener_count() == 0 {
        cleaned = true
        break
      }
      @async.sleep(10)
    }
    assert_true(cleaned)
    assert_true(server.disconnect_cleanup_count() >= 1)

    write_channel.close()
    server_task.cancel()
    let _ = write_pump.wait()
    let _ = listen_pump.wait()
  })
}
