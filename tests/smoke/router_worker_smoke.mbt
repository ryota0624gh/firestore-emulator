///|
fn smoke_metadata(branch : String) -> Array[@header.Header] {
  [{ name: b"x-emulator-branch", value: @utf8.encode(branch), }]
}

///|
fn smoke_fail(message : String) -> Failure {
  Failure::Failure("router worker smoke: \{message}")
}

///|
fn smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise smoke_fail(message)
  }
}

///|
fn field_value(bytes : Bytes, field : String) -> String? {
  let text = @utf8.decode_lossy(bytes[:])
  for line in text.split("\n") {
    if line.has_prefix(field + "=") {
      return Some(line[field.length() + 1:].to_owned())
    }
  }
  None
}

///|
async fn echo_debug(
  channel : @net.MuxChannel,
  branch : String,
  payload : String,
) -> (Int32, Bytes) {
  let reply = channel.unary(
    debug_echo_path,
    @utf8.encode(payload),
    metadata=smoke_metadata(branch),
    timeout_millis=3000,
  )
  let body = if reply.messages.length() > 0 { reply.messages[0] } else { b"" }
  (reply.grpc_status, body)
}

///|
async fn connect_smoke_channel(host : String, port : Int32) -> @net.MuxChannel {
  for _ in 0..<200 {
    let connected = Some(@net.MuxChannel::connect(host, port)) catch {
      _ => None
    }
    match connected {
      Some(channel) => return channel
      None => @async.sleep(25)
    }
  }
  raise smoke_fail("router did not become ready")
}

///|
async fn read_worker_pid(socket_dir : String, worker_id : Int32) -> Int32 {
  let data = @fs.read_file(
    socket_dir + "/worker-" + worker_id.to_string() + ".pid",
  )
  let text = data.text() catch {
    _ => raise smoke_fail("worker pid file is not UTF-8")
  }
  @string.parse_int(text) catch {
    _ => raise smoke_fail("worker pid file is not numeric: \{text}")
  }
}

///|
async fn wait_worker_restart(
  socket_dir : String,
  worker_id : Int32,
  old_pid : Int32,
) -> Unit {
  for _ in 0..<200 {
    let current = read_worker_pid(socket_dir, worker_id) catch { _ => old_pid }
    if current != old_pid {
      return
    }
    @async.sleep(20)
  }
  raise smoke_fail("worker \{worker_id} was not restarted")
}

///|
/// End-to-end smoke check used by CI. It expects a router started with two
/// workers and verifies branch distribution, fixed affinity, router survival,
/// and worker restart after SIGKILL.
pub async fn run_router_worker_smoke(
  listen_addr : String,
  socket_dir : String,
) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let (status_a, body_a) = echo_debug(channel, "branch-a", "alpha")
    smoke_expect(status_a == 0, "branch-a echo failed with status \{status_a}")
    let (status_b, body_b) = echo_debug(channel, "branch-b", "beta")
    smoke_expect(status_b == 0, "branch-b echo failed with status \{status_b}")
    let (status_c, body_c) = echo_debug(channel, "branch-c", "gamma")
    smoke_expect(status_c == 0, "branch-c echo failed with status \{status_c}")

    let worker_a = field_value(body_a, "worker").unwrap_or("")
    let worker_b = field_value(body_b, "worker").unwrap_or("")
    let worker_c = field_value(body_c, "worker").unwrap_or("")
    smoke_expect(
      worker_a == "0",
      "branch-a was assigned to worker \{worker_a}, expected 0",
    )
    smoke_expect(
      worker_b == "1",
      "branch-b was assigned to worker \{worker_b}, expected 1",
    )
    smoke_expect(
      worker_c == "0",
      "branch-c was assigned to worker \{worker_c}, expected 0",
    )
    smoke_expect(
      field_value(body_a, "branch").unwrap_or("") == "branch-a",
      "branch-a metadata did not reach the worker",
    )
    smoke_expect(
      @utf8.decode_lossy(body_a[:]).has_suffix("alpha"),
      "request payload was not forwarded unchanged",
    )
    let deadline = field_value(body_a, "deadline").unwrap_or("")
    smoke_expect(
      deadline != "" && deadline != "-1",
      "deadline metadata was not propagated to the worker",
    )

    let (status_a2, body_a2) = echo_debug(channel, "branch-a", "again")
    smoke_expect(status_a2 == 0, "branch-a repeat echo failed")
    smoke_expect(
      field_value(body_a2, "worker").unwrap_or("") == worker_a,
      "branch-a moved across requests",
    )

    let old_pid = read_worker_pid(socket_dir, 0)
    @ipc.kill_pid(old_pid)

    // The router and the surviving worker continue serving other branches while
    // worker 0 is down.
    let (status_b2, body_b2) = echo_debug(channel, "branch-b", "survived")
    smoke_expect(status_b2 == 0, "branch-b failed while worker 0 was down")
    smoke_expect(
      field_value(body_b2, "worker").unwrap_or("") == "1",
      "branch-b moved while worker 0 was down",
    )

    wait_worker_restart(socket_dir, 0, old_pid)
    let mut recovered = false
    for _ in 0..<200 {
      let (status, body) = echo_debug(channel, "branch-a", "recovered")
      if status == 0 && field_value(body, "worker").unwrap_or("") == "0" {
        recovered = true
        break
      }
      @async.sleep(20)
    }
    smoke_expect(recovered, "branch-a did not recover on restarted worker 0")

    channel.close()
    pump.cancel()
    println("router-worker-smoke status=ok")
  })
}
