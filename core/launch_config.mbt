///|
#derive(Debug, Eq)
pub(all) enum Mode {
  Router
  Worker
  RouterWorkerSmoke
  DocumentCrudSmoke
  StructuredQuerySmoke
  TransactionIsolationSmoke
  TimestampPrecisionSmoke
  BranchSeedFreezeSmoke
  BranchControlLifecycleSmoke
  BranchRestartRecoverySmoke
  DeterministicSimulationSmoke
  FaultInjectionSmoke
  ListenWriteStreamsSmoke
  ProductionStrictProfileSmoke
  SeedImportExportSmoke
  DeterministicRestartReplaySmoke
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
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["worker", worker_id, socket_path] =>
      LaunchConfig::{
        mode: Worker,
        worker_id: Some(parse_worker_id(worker_id)),
        listen_addr: "",
        workers: 0,
        socket_dir: "",
        worker_socket_path: Some(socket_path),
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["worker", worker_id, socket_path, fault_scenario] =>
      LaunchConfig::{
        mode: Worker,
        worker_id: Some(parse_worker_id(worker_id)),
        listen_addr: "",
        workers: 0,
        socket_dir: "",
        worker_socket_path: Some(socket_path),
        fault_scenario,
        production_profile: "compat",
        seed_import: "",
      }
    ["worker", worker_id, socket_path, fault_scenario, seed_import] =>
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
    ["seed-import-export-smoke", listen_addr, output_dir, phase] =>
      LaunchConfig::{
        mode: SeedImportExportSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: output_dir,
        worker_socket_path: Some(phase),
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["deterministic-restart-replay-smoke", listen_addr, work_dir, phase] =>
      LaunchConfig::{
        mode: DeterministicRestartReplaySmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: work_dir,
        worker_socket_path: Some(phase),
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["router-worker-smoke", listen_addr, socket_dir] =>
      LaunchConfig::{
        mode: RouterWorkerSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir,
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["document-crud-smoke", listen_addr] =>
      LaunchConfig::{
        mode: DocumentCrudSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["structured-query-smoke", listen_addr] =>
      LaunchConfig::{
        mode: StructuredQuerySmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["transaction-isolation-smoke", listen_addr] =>
      LaunchConfig::{
        mode: TransactionIsolationSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["timestamp-precision-smoke", listen_addr] =>
      LaunchConfig::{
        mode: TimestampPrecisionSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["branch-seed-freeze-smoke", listen_addr] =>
      LaunchConfig::{
        mode: BranchSeedFreezeSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["branch-control-lifecycle-smoke", listen_addr] =>
      LaunchConfig::{
        mode: BranchControlLifecycleSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["branch-restart-recovery-smoke", listen_addr, socket_dir] =>
      LaunchConfig::{
        mode: BranchRestartRecoverySmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir,
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["deterministic-simulation-smoke", listen_addr] =>
      LaunchConfig::{
        mode: DeterministicSimulationSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["fault-injection-smoke", listen_addr] =>
      LaunchConfig::{
        mode: FaultInjectionSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["production-strict-profile-smoke", listen_addr] =>
      LaunchConfig::{
        mode: ProductionStrictProfileSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
      }
    ["listen-write-streams-smoke", listen_addr] =>
      LaunchConfig::{
        mode: ListenWriteStreamsSmoke,
        worker_id: None,
        listen_addr,
        workers: 0,
        socket_dir: "",
        worker_socket_path: None,
        fault_scenario: "",
        production_profile: "compat",
        seed_import: "",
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
    RouterWorkerSmoke =>
      "mode=router-worker-smoke listen=\{self.listen_addr} socket-dir=\{self.socket_dir}"
    DocumentCrudSmoke => "mode=document-crud-smoke listen=\{self.listen_addr}"
    StructuredQuerySmoke =>
      "mode=structured-query-smoke listen=\{self.listen_addr}"
    TransactionIsolationSmoke =>
      "mode=transaction-isolation-smoke listen=\{self.listen_addr}"
    TimestampPrecisionSmoke =>
      "mode=timestamp-precision-smoke listen=\{self.listen_addr}"
    BranchSeedFreezeSmoke =>
      "mode=branch-seed-freeze-smoke listen=\{self.listen_addr}"
    BranchControlLifecycleSmoke =>
      "mode=branch-control-lifecycle-smoke listen=\{self.listen_addr}"
    BranchRestartRecoverySmoke =>
      "mode=branch-restart-recovery-smoke listen=\{self.listen_addr} socket-dir=\{self.socket_dir}"
    DeterministicSimulationSmoke =>
      "mode=deterministic-simulation-smoke listen=\{self.listen_addr}"
    FaultInjectionSmoke =>
      "mode=fault-injection-smoke listen=\{self.listen_addr}"
    ListenWriteStreamsSmoke =>
      "mode=listen-write-streams-smoke listen=\{self.listen_addr}"
    ProductionStrictProfileSmoke =>
      "mode=production-strict-profile-smoke listen=\{self.listen_addr}"
    SeedImportExportSmoke =>
      "mode=seed-import-export-smoke listen=\{self.listen_addr} output=\{self.socket_dir}"
    DeterministicRestartReplaySmoke =>
      "mode=deterministic-restart-replay-smoke listen=\{self.listen_addr} work-dir=\{self.socket_dir}"
  }
}
