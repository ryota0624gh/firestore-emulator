///|
#derive(Debug, Eq)
pub(all) enum Mode {
  Router
  Worker
  Core002Smoke
  Core003Smoke
  Core004Smoke
  Core005Smoke
  Branch001Smoke
  Branch002Smoke
  Sim001Smoke
}

///|
#derive(Debug, Eq)
pub(all) struct LaunchConfig {
  mode : Mode
  worker_id : Int32?
  listen_addr : String
  workers : Int32
  socket_dir : String
  worker_socket_path : String?
}

///|
pub fn usage() -> String {
  (
    #|usage: firestore-emulator <mode> [options]
    #|
    #|modes:
    #|  router [--listen host:port] [--workers n] [--socket-dir dir]
    #|      start as the router process and supervise the worker pool
    #|  worker <worker-id> [unix-socket-path]
    #|      start as a worker process (normally re-executed by the router)
    #|
  )
}

///|
fn parse_nonnegative(value : String, name : String) -> Int32 raise {
  let parsed = @string.parse_int(value) catch {
    _ => raise Failure::Failure("\{name} must be a non-negative integer")
  }
  if parsed < 0 {
    raise Failure::Failure("\{name} must be a non-negative integer")
  }
  parsed
}

///|
fn parse_worker_id(value : String) -> Int32 raise {
  parse_nonnegative(value, "worker-id")
}

///|
fn router_config(
  listen_addr : String,
  workers : Int32,
  socket_dir : String,
) -> LaunchConfig {
  LaunchConfig::{
    mode: Router,
    worker_id: None,
    listen_addr,
    workers,
    socket_dir,
    worker_socket_path: None,
  }
}

///|
fn option_value(
  args : Array[String],
  index : Int32,
  name : String,
) -> String raise {
  if index + 1 >= args.length() {
    raise Failure::Failure("missing value for \{name}")
  }
  args[(index + 1).to_int()]
}

///|
fn parse_router_args(args : Array[String]) -> LaunchConfig raise {
  let mut listen_addr = "127.0.0.1:8080"
  let mut workers = 0
  let mut socket_dir = ""
  let mut index = 1
  while index < args.length() {
    let name = args[index]
    if name != "--listen" && name != "--workers" && name != "--socket-dir" {
      raise Failure::Failure("unknown router option: \{name}")
    }
    let value = option_value(args, index, name)
    if name == "--listen" {
      listen_addr = value
    } else if name == "--workers" {
      workers = parse_nonnegative(value, "workers")
    } else {
      socket_dir = value
    }
    index += 2
  }
  router_config(listen_addr, workers, socket_dir)
}

///|
pub fn parse_launch_args(args : Array[String]) -> LaunchConfig raise {
  match args {
    [] => raise Failure::Failure("expected 'router' or 'worker <worker-id>'")
    ["router"] => parse_router_args(args)
    ["router", ..] => parse_router_args(args)
    ["worker", worker_id] =>
      LaunchConfig::{
        mode: Worker,
        worker_id: Some(parse_worker_id(worker_id)),
        listen_addr: "",
        workers: 0,
        socket_dir: "",
        worker_socket_path: Some(
          "/tmp/firestore-emulator-worker-\{worker_id}.sock",
        ),
      }
    ["worker", worker_id, socket_path] =>
      LaunchConfig::{
        mode: Worker,
        worker_id: Some(parse_worker_id(worker_id)),
        listen_addr: "",
        workers: 0,
        socket_dir: "",
        worker_socket_path: Some(socket_path),
      }
    ["core002-smoke", listen_addr, socket_dir] =>
      LaunchConfig::{
        mode: Core002Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir,
        worker_socket_path: None,
      }
    ["core003-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Core003Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    ["core004-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Core004Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    ["core005-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Core005Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    ["branch001-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Branch001Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    ["branch002-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Branch002Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    ["sim001-smoke", listen_addr] =>
      LaunchConfig::{
        mode: Sim001Smoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
      }
    _ => raise Failure::Failure("expected 'router' or 'worker <worker-id>'")
  }
}

///|
pub fn LaunchConfig::describe(self : LaunchConfig) -> String {
  match self.mode {
    Router =>
      "mode=router listen=\{self.listen_addr} workers=\{self.workers} socket-dir=\{self.socket_dir}"
    Worker =>
      "mode=worker worker-id=\{self.worker_id.unwrap_or(-1)} socket=\{self.worker_socket_path.unwrap_or("")}"
    Core002Smoke =>
      "mode=core002-smoke listen=\{self.listen_addr} socket-dir=\{self.socket_dir}"
    Core003Smoke => "mode=core003-smoke listen=\{self.listen_addr}"
    Core004Smoke => "mode=core004-smoke listen=\{self.listen_addr}"
    Core005Smoke => "mode=core005-smoke listen=\{self.listen_addr}"
    Branch001Smoke => "mode=branch001-smoke listen=\{self.listen_addr}"
    Branch002Smoke => "mode=branch002-smoke listen=\{self.listen_addr}"
    Sim001Smoke => "mode=sim001-smoke listen=\{self.listen_addr}"
  }
}
