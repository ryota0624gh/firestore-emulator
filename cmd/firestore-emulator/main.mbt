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
fn runtime_socket_dir(config : @core.LaunchConfig) -> String {
  if config.socket_dir == "" {
    "/tmp/firestore-emulator-\{@env.now()}"
  } else {
    config.socket_dir
  }
}

///|
async fn run_config(config : @core.LaunchConfig) -> Unit {
  match config.mode {
    @core.Mode::Router =>
      @core.run_router(
        config.listen_addr,
        config.workers,
        runtime_socket_dir(config),
        config.fault_scenario,
        config.production_profile,
        config.seed_import,
      )
    @core.Mode::Worker =>
      match config.worker_id {
        Some(worker_id) =>
          @core.run_worker(
            worker_id,
            config.worker_socket_path.unwrap_or(
              "/tmp/firestore-emulator-worker-\{worker_id}.sock",
            ),
            config.fault_scenario,
            config.seed_import,
          )
        None => raise Failure::Failure("worker-id is required")
      }
    @core.Mode::RouterWorkerSmoke =>
      @core.run_router_worker_smoke(config.listen_addr, config.socket_dir)
    @core.Mode::DocumentCrudSmoke =>
      @core.run_document_crud_smoke(config.listen_addr)
    @core.Mode::StructuredQuerySmoke =>
      @core.run_structured_query_smoke(config.listen_addr)
    @core.Mode::TransactionIsolationSmoke =>
      @core.run_transaction_isolation_smoke(config.listen_addr)
    @core.Mode::TimestampPrecisionSmoke =>
      @core.run_timestamp_precision_smoke(config.listen_addr)
    @core.Mode::BranchSeedFreezeSmoke =>
      @core.run_branch_seed_freeze_smoke(config.listen_addr)
    @core.Mode::BranchControlLifecycleSmoke =>
      @core.run_branch_control_lifecycle_smoke(config.listen_addr)
    @core.Mode::BranchRestartRecoverySmoke =>
      @core.run_branch_restart_recovery_smoke(
        config.listen_addr,
        config.socket_dir,
      )
    @core.Mode::DeterministicSimulationSmoke =>
      @core.run_deterministic_simulation_smoke(config.listen_addr)
    @core.Mode::FaultInjectionSmoke =>
      @core.run_fault_injection_smoke(config.listen_addr)
    @core.Mode::ListenWriteStreamsSmoke =>
      @core.run_listen_write_streams_smoke(config.listen_addr)
    @core.Mode::ProductionStrictProfileSmoke =>
      @core.run_production_strict_profile_smoke(config.listen_addr)
    @core.Mode::SeedImportExportSmoke =>
      @core.run_seed_import_export_smoke(
        config.listen_addr,
        config.socket_dir,
        config.worker_socket_path.unwrap_or("json"),
      )
    @core.Mode::DeterministicRestartReplaySmoke =>
      @core.run_deterministic_restart_replay_smoke(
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
    println(@core.usage())
    return
  }
  let config = @core.parse_launch_args(args) catch {
    Failure::Failure(message) => {
      eprintln("firestore-emulator: \{message}")
      eprintln(@core.usage())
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
