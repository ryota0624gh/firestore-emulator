///|
#derive(Debug, Eq)
pub(all) enum Mode {
  Router
  Worker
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
  fault_scenario : String
  production_profile : String
  seed_import : String
}

///|
pub fn usage() -> String {
  (
    #|usage: firestore-emulator <mode> [options]
    #|
    #|modes:
    #|  router [--listen host:port] [--workers n] [--socket-dir dir] [--fault-scenario file] [--production-profile compat|strict] [--seed-import file-or-dir]
    #|      start as the router process and supervise the worker pool
    #|  worker <worker-id> [unix-socket-path] [fault-scenario-file] [seed-import-file-or-dir]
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
  fault_scenario : String,
  production_profile : String,
  seed_import~ : String = "",
) -> LaunchConfig {
  LaunchConfig::{
    mode: Router,
    worker_id: None,
    listen_addr,
    workers,
    socket_dir,
    worker_socket_path: None,
    fault_scenario,
    production_profile,
    seed_import,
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
  let mut fault_scenario = ""
  let mut production_profile = "compat"
  let mut seed_import = ""
  let mut index = 1
  while index < args.length() {
    let name = args[index]
    if name != "--listen" &&
      name != "--workers" &&
      name != "--socket-dir" &&
      name != "--fault-scenario" &&
      name != "--production-profile" &&
      name != "--seed-import" {
      raise Failure::Failure("unknown router option: \{name}")
    }
    let value = option_value(args, index, name)
    if name == "--listen" {
      listen_addr = value
    } else if name == "--workers" {
      workers = parse_nonnegative(value, "workers")
    } else if name == "--socket-dir" {
      socket_dir = value
    } else if name == "--fault-scenario" {
      fault_scenario = value
    } else if name == "--production-profile" {
      production_profile = value
    } else {
      seed_import = value
    }
    index += 2
  }
  if production_profile != "compat" && production_profile != "strict" {
    raise Failure::Failure("production-profile must be compat or strict")
  }
  router_config(
    listen_addr,
    workers,
    socket_dir,
    fault_scenario,
    production_profile,
    seed_import~,
  )
}

///|
fn worker_config(
  worker_id : String,
  socket_path : String,
  fault_scenario : String,
  seed_import : String,
) -> LaunchConfig raise {
  LaunchConfig::{
    mode: Worker,
    worker_id: Some(parse_worker_id(worker_id)),
    listen_addr: "",
    workers: 0,
    socket_dir: "",
    worker_socket_path: Some(socket_path),
    fault_scenario,
    production_profile: "compat",
    seed_import,
  }
}

///|
pub fn parse_launch_args(args : Array[String]) -> LaunchConfig raise {
  match args {
    [] => raise Failure::Failure("expected 'router' or 'worker <worker-id>'")
    ["router"] => parse_router_args(args)
    ["router", ..] => parse_router_args(args)
    ["worker", worker_id] =>
      worker_config(
        worker_id,
        "/tmp/firestore-emulator-worker-\{worker_id}.sock",
        "",
        "",
      )
    ["worker", worker_id, socket_path] =>
      worker_config(worker_id, socket_path, "", "")
    ["worker", worker_id, socket_path, fault_scenario] =>
      worker_config(worker_id, socket_path, fault_scenario, "")
    ["worker", worker_id, socket_path, fault_scenario, seed_import] =>
      worker_config(worker_id, socket_path, fault_scenario, seed_import)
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
  }
}
