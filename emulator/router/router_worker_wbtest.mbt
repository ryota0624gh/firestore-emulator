///|
test "branch affinity uses least loaded worker and never moves a branch" {
  let affinity = BranchAffinity::new(2)
  assert_eq(affinity.assign("branch-a"), 0)
  assert_eq(affinity.assign("branch-b"), 1)
  assert_eq(affinity.assign("branch-c"), 0)
  assert_eq(affinity.assign("branch-a"), 0)
  assert_eq(affinity.load(0), 2)
  assert_eq(affinity.load(1), 1)
}

///|
test "ipc frame round trip preserves opaque payload bytes" {
  let payload = Bytes::make(256, b'\xff')
  let frame = @ipc.IpcFrame::Message(payload)
  let encoded = @ipc.encode_frame(frame)
  let len = (encoded[0].to_int() << 24) |
    (encoded[1].to_int() << 16) |
    (encoded[2].to_int() << 8) |
    encoded[3].to_int()
  assert_eq(len, encoded.length() - 4)
  match @ipc.decode_frame_payload(encoded[4:].to_owned()) {
    @ipc.IpcFrame::Message(decoded) => assert_eq(decoded, payload)
    _ => fail("expected a message frame")
  }
}

///|
test "ipc open frame carries branch deadline and metadata" {
  let frame = @ipc.IpcFrame::Open(
    path="/firestore.emulator.Debug/Echo",
    branch="branch-a",
    deadline_millis=Some(250),
    metadata=[(b"x-emulator-branch", b"branch-a")],
  )
  match @ipc.decode_frame_payload(@ipc.encode_frame(frame)[4:].to_owned()) {
    @ipc.IpcFrame::Open(path~, branch~, deadline_millis~, metadata~) => {
      assert_eq(path, "/firestore.emulator.Debug/Echo")
      assert_eq(branch, "branch-a")
      assert_eq(deadline_millis, Some(250))
      assert_eq(metadata.length(), 1)
      assert_eq(metadata[0].0, b"x-emulator-branch")
      assert_eq(metadata[0].1, b"branch-a")
    }
    _ => fail("expected an open frame")
  }
}

///|
test "router options parse listen workers and socket dir" {
  let config = @launch.parse_launch_args([
    "router", "--listen", "127.0.0.1:19090", "--workers", "2", "--socket-dir", "/tmp/fe-test",
  ])
  assert_eq(config.mode, @launch.Mode::Router)
  assert_eq(config.listen_addr, "127.0.0.1:19090")
  assert_eq(config.workers, 2)
  assert_eq(config.socket_dir, "/tmp/fe-test")
}
