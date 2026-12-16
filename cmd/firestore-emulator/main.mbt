///|
fn cli_args() -> Array[String] {
  let argv = @env.args()
  let args : Array[String] = []
  for i in 1..<argv.length() {
    args.push(argv[i])
  }
  args
}

///|
fn runtime_socket_dir(config : @launch.LaunchConfig) -> String {
  if config.socket_dir == "" {
    "/tmp/firestore-emulator-\{@env.now()}"
  } else {
    config.socket_dir
  }
}

///|
async fn run_config(config : @launch.LaunchConfig) -> Unit {
  match config.mode {
    @launch.Mode::Router =>
      @router.run_router(
        config.listen_addr,
        config.workers,
        runtime_socket_dir(config),
        config.fault_scenario,
        config.production_profile,
        config.seed_import,
      )
    @launch.Mode::Worker =>
      match config.worker_id {
        Some(worker_id) =>
          @router.run_worker(
            worker_id,
            config.worker_socket_path.unwrap_or(
              "/tmp/firestore-emulator-worker-\{worker_id}.sock",
            ),
            config.fault_scenario,
            config.seed_import,
          )
        None => raise Failure::Failure("worker-id is required")
      }
    @launch.Mode::RouterWorkerSmoke =>
      @smoke.run_router_worker_smoke(config.listen_addr, config.socket_dir)
    @launch.Mode::DocumentCrudSmoke =>
      @smoke.run_document_crud_smoke(config.listen_addr)
    @launch.Mode::StructuredQuerySmoke =>
      @smoke.run_structured_query_smoke(config.listen_addr)
    @launch.Mode::TransactionIsolationSmoke =>
      @smoke.run_transaction_isolation_smoke(config.listen_addr)
    @launch.Mode::TimestampPrecisionSmoke =>
      @smoke.run_timestamp_precision_smoke(config.listen_addr)
    @launch.Mode::BranchSeedFreezeSmoke =>
      @smoke.run_branch_seed_freeze_smoke(config.listen_addr)
    @launch.Mode::BranchControlLifecycleSmoke =>
      @smoke.run_branch_control_lifecycle_smoke(config.listen_addr)
    @launch.Mode::BranchRestartRecoverySmoke =>
      @smoke.run_branch_restart_recovery_smoke(
        config.listen_addr,
        config.socket_dir,
      )
    @launch.Mode::DeterministicSimulationSmoke =>
      @smoke.run_deterministic_simulation_smoke(config.listen_addr)
    @launch.Mode::FaultInjectionSmoke =>
      @smoke.run_fault_injection_smoke(config.listen_addr)
    @launch.Mode::ListenWriteStreamsSmoke =>
      @smoke.run_listen_write_streams_smoke(config.listen_addr)
    @launch.Mode::ProductionStrictProfileSmoke =>
      @smoke.run_production_strict_profile_smoke(config.listen_addr)
    @launch.Mode::SeedImportExportSmoke =>
      @smoke.run_seed_import_export_smoke(
        config.listen_addr,
        config.socket_dir,
        config.worker_socket_path.unwrap_or("json"),
      )
    @launch.Mode::DeterministicRestartReplaySmoke =>
      @smoke.run_deterministic_restart_replay_smoke(
        config.listen_addr,
        config.socket_dir,
        config.worker_socket_path.unwrap_or("record"),
      )
  }
}

///|
async fn main {
  let args = cli_args()
  if args == ["--help"] || args == ["help"] {
    println(@launch.usage())
    return
  }
  let config = @launch.parse_launch_args(args) catch {
    Failure::Failure(message) => {
      eprintln("firestore-emulator: \{message}")
      eprintln(@launch.usage())
      @env.exit(1)
      panic()
    }
    error => {
      eprintln("firestore-emulator: \{error}")
      @env.exit(1)
      panic()
    }
  }
  run_config(config) catch {
    Failure::Failure(message) => {
      eprintln("firestore-emulator: \{message}")
      @env.exit(1)
      panic()
    }
    error => {
      eprintln("firestore-emulator: \{error}")
      @env.exit(1)
      panic()
    }
  }
}
