///|
async test "evented unix domain socket round trip" {
  let path = "/tmp/evented-unix-socket-test-\{now_ns()}.sock"
  let listener = UnixListener::listen(path)
  @async.with_task_group(group => {
    defer listener.close()
    group.spawn_bg(() => {
      let conn = listener.accept()
      defer conn.close()
      match conn.read_some() {
        Some(chunk) => conn.write(chunk)
        None => fail("client closed before sending")
      }
    })
    let client = UnixConn::connect(path)
    defer client.close()
    client.write(b"abc")
    match client.read_some() {
      Some(chunk) => assert_eq(chunk, b"abc")
      None => fail("worker closed before echoing")
    }
  })
}

///|
async test "evented unix listener accepts multiple connections" {
  let path = "/tmp/evented-unix-socket-multi-\{now_ns()}.sock"
  let listener = UnixListener::listen(path)
  @async.with_task_group(group => {
    defer listener.close()
    group.spawn_bg(() => {
      for _ in 0..<3 {
        let conn = listener.accept()
        group.spawn_bg(() => {
          defer conn.close()
          match conn.read_some() {
            Some(chunk) => conn.write(chunk)
            None => ()
          }
        })
      }
    })
    for _ in 0..<3 {
      let client = UnixConn::connect(path)
      defer client.close()
      client.write(b"x")
      match client.read_some() {
        Some(chunk) => assert_eq(chunk, b"x")
        None => fail("worker closed before echoing")
      }
    }
  })
}

///|
async test "connect waits when listener backlog is full" {
  let path = "/tmp/evented-unix-socket-backlog-\{now_ns()}.sock"
  let listener = UnixListener::listen(path, backlog=1)
  let fillers : Array[Int32] = []
  for _ in 0..<4 {
    let fd = unix_socket()
    if fd < 0 {
      fail("failed to create backlog filler socket")
    }
    if unix_connect_ffi(fd, encode_path(path)) == 0 {
      fillers.push(fd)
    } else {
      ignore(close_fd(fd))
      break
    }
  }
  assert_true(fillers.length() >= 2)
  let client_count = 4
  let accept_count = fillers.length() + client_count
  @async.with_task_group(group => {
    defer listener.close()
    group.spawn_bg(() => {
      for _ in 0..<accept_count {
        let conn = listener.accept()
        conn.write(b"x")
        conn.close()
      }
    })
    let clients : Array[UnixConn] = []
    for _ in 0..<client_count {
      clients.push(UnixConn::connect(path))
    }
    for client in clients {
      defer client.close()
      match client.read_some() {
        Some(chunk) => assert_eq(chunk, b"x")
        None => fail("worker closed before acknowledging")
      }
    }
  })
  for fd in fillers {
    ignore(close_fd(fd))
  }
}
