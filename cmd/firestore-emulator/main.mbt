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
    @core.Mode::Core002Smoke =>
      @core.run_core002_smoke(config.listen_addr, config.socket_dir)
    @core.Mode::Core003Smoke => @core.run_core003_smoke(config.listen_addr)
    @core.Mode::Core004Smoke => @core.run_core004_smoke(config.listen_addr)
    @core.Mode::Core005Smoke => @core.run_core005_smoke(config.listen_addr)
    @core.Mode::Core034Smoke => @core.run_core034_smoke(config.listen_addr)
    @core.Mode::Branch001Smoke => @core.run_branch001_smoke(config.listen_addr)
    @core.Mode::Branch002Smoke => @core.run_branch002_smoke(config.listen_addr)
    @core.Mode::Branch036Smoke =>
      @core.run_branch036_smoke(config.listen_addr, config.socket_dir)
    @core.Mode::Sim001Smoke => @core.run_sim001_smoke(config.listen_addr)
    @core.Mode::Fault001Smoke => @core.run_fault001_smoke(config.listen_addr)
    @core.Mode::Listen001Smoke => @core.run_listen001_smoke(config.listen_addr)
    @core.Mode::Strict001Smoke => @core.run_strict001_smoke(config.listen_addr)
    @core.Mode::Import001Smoke =>
      @core.run_import001_smoke(
        config.listen_addr,
        config.socket_dir,
        config.worker_socket_path.unwrap_or("json"),
      )
    @core.Mode::Sim001RestartSmoke =>
      @core.run_sim001_restart_smoke(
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
