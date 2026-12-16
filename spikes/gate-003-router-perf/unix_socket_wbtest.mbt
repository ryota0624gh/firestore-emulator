///|
async test "unix domain socket round trip" {
  let path = "/tmp/gate003-test-\{coop_now_ns()}.sock"
  let listener = CoopUnixListener::listen(path)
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
    let client = CoopUnixConn::connect(path)
    defer client.close()
    client.write(b"abc")
    match client.read_some() {
      Some(chunk) => assert_eq(chunk, b"abc")
      None => fail("worker closed before echoing")
    }
  })
}
