///|
async fn copy_tcp_to_unix(src : @socket.Tcp, dst : @ipc_unix.UnixConn) -> Unit {
  for ;; {
    match src.read_some(max_len=16384) {
      Some(chunk) => dst.write(chunk)
      None => break
    }
  }
}

///|
async fn copy_unix_to_tcp(src : @ipc_unix.UnixConn, dst : @socket.Tcp) -> Unit {
  for ;; {
    match src.read_some(max_len=16384) {
      Some(chunk) => dst.write(chunk)
      None => break
    }
  }
}

///|
async fn echo_connection(conn : @ipc_unix.UnixConn) -> Unit {
  defer conn.close()
  for ;; {
    match conn.read_some(max_len=16384) {
      Some(chunk) => conn.write(chunk)
      None => break
    }
  }
}

///|
async fn echo_coop_connection(conn : CoopUnixConn) -> Unit {
  defer conn.close()
  for ;; {
    match conn.read_some(max_len=16384) {
      Some(chunk) => conn.write(chunk)
      None => break
    }
  }
}

///|
async fn echo_tcp_connection(conn : @socket.Tcp) -> Unit {
  defer conn.close()
  for ;; {
    match conn.read_some(max_len=16384) {
      Some(chunk) => conn.write(chunk)
      None => break
    }
  }
}

///|
async fn direct_echo_main(listen_addr : String) -> Unit {
  let listener = @socket.TcpServer::TcpServer(
    @socket.Addr::parse(listen_addr),
    reuse_addr=true,
  )
  defer listener.close()
  @async.with_task_group(group => {
    for ;; {
      let (conn, _) = listener.accept()
      group.spawn_bg(allow_failure=true, () => echo_tcp_connection(conn))
    }
  })
}

///|
async fn worker_main(path : String) -> Unit {
  let listener = @ipc_unix.UnixListener::listen(path)
  defer listener.close()
  @async.with_task_group(group => {
    for ;; {
      let conn = listener.accept()
      group.spawn_bg(allow_failure=true, () => echo_connection(conn))
    }
  })
}

///|
async fn coop_worker_main(path : String) -> Unit {
  let listener = CoopUnixListener::listen(path)
  defer listener.close()
  @async.with_task_group(group => {
    for ;; {
      let conn = listener.accept()
      group.spawn_bg(allow_failure=true, () => echo_coop_connection(conn))
    }
  })
}

///|
async fn proxy_connection(client : @socket.Tcp, worker_path : String) -> Unit {
  defer client.close()
  let worker = @ipc_unix.UnixConn::connect(worker_path)
  defer worker.close()
  @async.with_task_group(group => {
    let forward = group.spawn(() => copy_tcp_to_unix(client, worker))
    errdefer forward.cancel()
    copy_unix_to_tcp(worker, client)
    forward.cancel()
  })
}

///|
async fn router_main(
  listen_addr : String,
  worker_paths : Array[String],
) -> Unit {
  let listener = @socket.TcpServer::TcpServer(
    @socket.Addr::parse(listen_addr),
    reuse_addr=true,
  )
  defer listener.close()
  let mut next_worker = 0
  @async.with_task_group(group => {
    for ;; {
      let (client, _) = listener.accept()
      let worker_path = worker_paths[next_worker]
      next_worker = (next_worker + 1) % worker_paths.length()
      group.spawn_bg(allow_failure=true, () => {
        proxy_connection(client, worker_path)
      })
    }
  })
}

///|
async fn bench_client(
  addr : @socket.Addr,
  payload : Bytes,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  latencies_ns : Array[Int64],
) -> Unit {
  let conn = @socket.Tcp::connect(addr)
  defer conn.close()
  for _ in 0..<warmup_requests {
    conn.write(payload)
    ignore(conn.read_exactly(payload.length()))
  }
  for _ in 0..<measured_requests {
    let start = @ipc_unix.now_ns()
    conn.write(payload)
    ignore(conn.read_exactly(payload.length()))
    let elapsed = @ipc_unix.now_ns() - start
    latencies_ns.push(elapsed)
  }
}

///|
async fn bench_unix_client(
  path : String,
  payload : Bytes,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  latencies_ns : Array[Int64],
) -> Unit {
  let conn = @ipc_unix.UnixConn::connect(path)
  defer conn.close()
  for _ in 0..<warmup_requests {
    conn.write(payload)
    conn.drop_exactly(payload.length())
  }
  for _ in 0..<measured_requests {
    let start = @ipc_unix.now_ns()
    conn.write(payload)
    conn.drop_exactly(payload.length())
    latencies_ns.push(@ipc_unix.now_ns() - start)
  }
}

///|
async fn bench_unix_clients(
  path : String,
  clients~ : Int32,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  payload_size~ : Int32,
) -> (Double, Int64, Int64, Int64, Int64) {
  let payload = Bytes::make(payload_size.to_int(), b'x')
  let latencies_ns : Array[Int64] = []
  let started = @ipc_unix.now_ns()
  @async.with_task_group(group => {
    for _ in 0..<clients {
      group.spawn_bg(() => {
        bench_unix_client(
          path,
          payload,
          warmup_requests~,
          measured_requests~,
          latencies_ns,
        )
      })
    }
  })
  let elapsed_ns = @ipc_unix.now_ns() - started
  latencies_ns.sort()
  let total = clients.to_int64() * measured_requests.to_int64()
  let throughput = if elapsed_ns > 0 {
    total.to_double() * 1000000000.0 / elapsed_ns.to_double()
  } else {
    0.0
  }
  (
    throughput,
    percentile_sorted(latencies_ns, 50),
    percentile_sorted(latencies_ns, 99),
    elapsed_ns / 1000000,
    total,
  )
}

///|
async fn bench_coop_unix_client(
  path : String,
  payload : Bytes,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  latencies_ns : Array[Int64],
) -> Unit {
  let conn = CoopUnixConn::connect(path)
  defer conn.close()
  for _ in 0..<warmup_requests {
    conn.write(payload)
    conn.drop_exactly(payload.length())
  }
  for _ in 0..<measured_requests {
    let start = coop_now_ns()
    conn.write(payload)
    conn.drop_exactly(payload.length())
    latencies_ns.push(coop_now_ns() - start)
  }
}

///|
async fn bench_coop_unix_clients(
  path : String,
  clients~ : Int32,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  payload_size~ : Int32,
) -> (Double, Int64, Int64, Int64, Int64) {
  let payload = Bytes::make(payload_size.to_int(), b'x')
  let latencies_ns : Array[Int64] = []
  let started = coop_now_ns()
  @async.with_task_group(group => {
    for _ in 0..<clients {
      group.spawn_bg(() => {
        bench_coop_unix_client(
          path,
          payload,
          warmup_requests~,
          measured_requests~,
          latencies_ns,
        )
      })
    }
  })
  let elapsed_ns = coop_now_ns() - started
  latencies_ns.sort()
  let total = clients.to_int64() * measured_requests.to_int64()
  let throughput = if elapsed_ns > 0 {
    total.to_double() * 1000000000.0 / elapsed_ns.to_double()
  } else {
    0.0
  }
  (
    throughput,
    percentile_sorted(latencies_ns, 50),
    percentile_sorted(latencies_ns, 99),
    elapsed_ns / 1000000,
    total,
  )
}

///|
fn percentile_sorted(sorted : Array[Int64], percentile : Int64) -> Int64 {
  if sorted.length() == 0 {
    return 0
  }
  let len = sorted.length().to_int64()
  let mut index = (len * percentile + 99) / 100 - 1
  if index < 0 {
    index = 0
  }
  if index >= len {
    index = len - 1
  }
  sorted[index.to_int()]
}

///|
async fn bench_clients(
  listen_addr : String,
  clients~ : Int32,
  warmup_requests~ : Int32,
  measured_requests~ : Int32,
  payload_size~ : Int32,
) -> (Double, Int64, Int64, Int64, Int64) {
  let addr = @socket.Addr::parse(listen_addr)
  let payload = Bytes::make(payload_size.to_int(), b'x')
  let latencies_ns : Array[Int64] = []
  let started = @ipc_unix.now_ns()
  @async.with_task_group(group => {
    for _ in 0..<clients {
      group.spawn_bg(() => {
        bench_client(
          addr,
          payload,
          warmup_requests~,
          measured_requests~,
          latencies_ns,
        )
      })
    }
  })
  let elapsed_ns = @ipc_unix.now_ns() - started
  latencies_ns.sort()
  let total = clients.to_int64() * measured_requests.to_int64()
  let throughput = if elapsed_ns > 0 {
    total.to_double() * 1000000000.0 / elapsed_ns.to_double()
  } else {
    0.0
  }
  (
    throughput,
    percentile_sorted(latencies_ns, 50),
    percentile_sorted(latencies_ns, 99),
    elapsed_ns / 1000000,
    total,
  )
}

///|
async fn wait_tcp_ready(addr : String) -> Unit {
  let parsed = @socket.Addr::parse(addr)
  for _ in 0..<100 {
    let connected = try {
      let conn = @socket.Tcp::connect(parsed)
      conn.close()
      true
    } catch {
      _ => false
    }
    if connected {
      return
    }
    @async.sleep(20)
  }
  raise Failure::Failure("TCP listener did not become ready: \{addr}")
}

///|
async fn wait_unix_ready(path : String) -> Unit {
  for _ in 0..<100 {
    let connected = try {
      let conn = @ipc_unix.UnixConn::connect(path)
      conn.close()
      true
    } catch {
      _ => false
    }
    if connected {
      return
    }
    @async.sleep(20)
  }
  raise Failure::Failure("Unix listener did not become ready: \{path}")
}

///|
async fn integrated_main(
  workers : Int32,
  clients : Int32,
  warmup_requests : Int32,
  measured_requests : Int32,
  payload_size : Int32,
  port : Int32,
) -> Unit {
  let self_exe = @env.args()[0]
  let run_id = @env.now()
  let listen_addr = "127.0.0.1:\{port}"
  let worker_paths : Array[String] = []
  for i in 0..<workers {
    worker_paths.push("/tmp/gate003-\{run_id}-\{i}.sock")
  }
  @async.with_task_group(group => {
    for path in worker_paths {
      ignore(@process.spawn(group, self_exe, ["worker", path], no_wait=true))
    }
    for path in worker_paths {
      wait_unix_ready(path)
    }
    let router_args : Array[String] = ["router", listen_addr]
    for path in worker_paths {
      router_args.push(path)
    }
    ignore(@process.spawn(group, self_exe, router_args, no_wait=true))
    wait_tcp_ready(listen_addr)
    let (throughput, p50, p99, elapsed_ms, total) = bench_clients(
      listen_addr,
      clients~,
      warmup_requests~,
      measured_requests~,
      payload_size~,
    )
    println(
      "{\"workers\":\{workers},\"clients\":\{clients},\"measured_requests_per_client\":\{measured_requests},\"payload_size\":\{payload_size},\"total_requests\":\{total},\"elapsed_ms\":\{elapsed_ms},\"throughput_rps\":\{throughput},\"p50_us\":\{p50.to_double() / 1000.0},\"p99_us\":\{p99.to_double() / 1000.0}}",
    )
  })
  for path in worker_paths {
    @ipc_unix.unlink_unix_socket(path)
  }
}

///|
fn usage() -> Unit {
  println("usage:")
  println("  gate003 direct <tcp-addr>")
  println("  gate003 worker <unix-path>")
  println("  gate003 worker-coop <unix-path>")
  println("  gate003 router <tcp-addr> <unix-path>...")
  println(
    "  gate003 bench <tcp-addr> <clients> <warmup> <requests> <payload-size>",
  )
  println(
    "  gate003 bench-unix <unix-path> <clients> <warmup> <requests> <payload-size>",
  )
  println(
    "  gate003 bench-unix-coop <unix-path> <clients> <warmup> <requests> <payload-size>",
  )
  println(
    "  gate003 integrated <workers> <clients> <warmup> <requests> <payload-size> <port>",
  )
}

///|
fn parse_arg(
  args : Array[String],
  index : Int32,
  name : String,
) -> String raise {
  if index.to_int() >= args.length() {
    raise Failure::Failure("missing argument: \{name}")
  }
  args[index.to_int()]
}

///|
async fn main {
  let args = @env.args()
  if args.length() < 2 {
    usage()
    @env.exit(2)
  }
  match args[1] {
    "direct" => direct_echo_main(parse_arg(args, 2, "tcp-addr"))
    "worker" => worker_main(parse_arg(args, 2, "unix-path"))
    "worker-coop" => coop_worker_main(parse_arg(args, 2, "unix-path"))
    "router" => {
      if args.length() < 4 {
        usage()
        @env.exit(2)
      }
      let worker_paths : Array[String] = []
      for i in 3..<args.length() {
        worker_paths.push(args[i])
      }
      router_main(args[2], worker_paths)
    }
    "bench" => {
      let clients = @string.parse_int(parse_arg(args, 3, "clients"))
      let warmup = @string.parse_int(parse_arg(args, 4, "warmup"))
      let requests = @string.parse_int(parse_arg(args, 5, "requests"))
      let payload_size = @string.parse_int(parse_arg(args, 6, "payload-size"))
      let (throughput, p50, p99, elapsed_ms, total) = bench_clients(
        args[2],
        clients~,
        warmup_requests=warmup,
        measured_requests=requests,
        payload_size~,
      )
      println(
        "{\"clients\":\{clients},\"total_requests\":\{total},\"elapsed_ms\":\{elapsed_ms},\"throughput_rps\":\{throughput},\"p50_us\":\{p50.to_double() / 1000.0},\"p99_us\":\{p99.to_double() / 1000.0}}",
      )
    }
    "bench-unix" => {
      let clients = @string.parse_int(parse_arg(args, 3, "clients"))
      let warmup = @string.parse_int(parse_arg(args, 4, "warmup"))
      let requests = @string.parse_int(parse_arg(args, 5, "requests"))
      let payload_size = @string.parse_int(parse_arg(args, 6, "payload-size"))
      let (throughput, p50, p99, elapsed_ms, total) = bench_unix_clients(
        args[2],
        clients~,
        warmup_requests=warmup,
        measured_requests=requests,
        payload_size~,
      )
      println(
        "{\"clients\":\{clients},\"total_requests\":\{total},\"elapsed_ms\":\{elapsed_ms},\"throughput_rps\":\{throughput},\"p50_us\":\{p50.to_double() / 1000.0},\"p99_us\":\{p99.to_double() / 1000.0}}",
      )
    }
    "bench-unix-coop" => {
      let clients = @string.parse_int(parse_arg(args, 3, "clients"))
      let warmup = @string.parse_int(parse_arg(args, 4, "warmup"))
      let requests = @string.parse_int(parse_arg(args, 5, "requests"))
      let payload_size = @string.parse_int(parse_arg(args, 6, "payload-size"))
      let (throughput, p50, p99, elapsed_ms, total) = bench_coop_unix_clients(
        args[2],
        clients~,
        warmup_requests=warmup,
        measured_requests=requests,
        payload_size~,
      )
      println(
        "{\"clients\":\{clients},\"total_requests\":\{total},\"elapsed_ms\":\{elapsed_ms},\"throughput_rps\":\{throughput},\"p50_us\":\{p50.to_double() / 1000.0},\"p99_us\":\{p99.to_double() / 1000.0}}",
      )
    }
    "integrated" => {
      let workers = @string.parse_int(parse_arg(args, 2, "workers"))
      let clients = @string.parse_int(parse_arg(args, 3, "clients"))
      let warmup = @string.parse_int(parse_arg(args, 4, "warmup"))
      let requests = @string.parse_int(parse_arg(args, 5, "requests"))
      let payload_size = @string.parse_int(parse_arg(args, 6, "payload-size"))
      let port = @string.parse_int(parse_arg(args, 7, "port"))
      integrated_main(workers, clients, warmup, requests, payload_size, port)
    }
    _ => {
      usage()
      @env.exit(2)
    }
  }
}
