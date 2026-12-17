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
fn usage() -> String {
  (
    #|usage: firestore-emulator-smoke <smoke-mode> [options]
    #|
    #|smoke modes:
    #|  router-worker-smoke <listen> <socket-dir>
    #|  document-crud-smoke <listen>
    #|  structured-query-smoke <listen>
    #|  transaction-isolation-smoke <listen>
    #|  timestamp-precision-smoke <listen>
    #|  branch-seed-freeze-smoke <listen>
    #|  branch-control-lifecycle-smoke <listen>
    #|  branch-restart-recovery-smoke <listen> <socket-dir>
    #|  deterministic-simulation-smoke <listen>
    #|  fault-injection-smoke <listen>
    #|  listen-write-streams-smoke <listen>
    #|  production-strict-profile-smoke <listen>
    #|  eventarc-delivery-smoke <listen>
    #|  delivery-restart-recovery-smoke <listen> <socket-dir>
    #|  seed-import-export-smoke <listen> <output-dir> <json|official|captured>
    #|  deterministic-restart-replay-smoke <listen> <work-dir> <record|replay>
    #|
  )
}

///|
async fn run_smoke(args : Array[String]) -> Unit {
  match args {
    ["router-worker-smoke", listen_addr, socket_dir] =>
      @smoke.run_router_worker_smoke(listen_addr, socket_dir)
    ["document-crud-smoke", listen_addr] =>
      @smoke.run_document_crud_smoke(listen_addr)
    ["structured-query-smoke", listen_addr] =>
      @smoke.run_structured_query_smoke(listen_addr)
    ["transaction-isolation-smoke", listen_addr] =>
      @smoke.run_transaction_isolation_smoke(listen_addr)
    ["timestamp-precision-smoke", listen_addr] =>
      @smoke.run_timestamp_precision_smoke(listen_addr)
    ["branch-seed-freeze-smoke", listen_addr] =>
      @smoke.run_branch_seed_freeze_smoke(listen_addr)
    ["branch-control-lifecycle-smoke", listen_addr] =>
      @smoke.run_branch_control_lifecycle_smoke(listen_addr)
    ["branch-restart-recovery-smoke", listen_addr, socket_dir] =>
      @smoke.run_branch_restart_recovery_smoke(listen_addr, socket_dir)
    ["deterministic-simulation-smoke", listen_addr] =>
      @smoke.run_deterministic_simulation_smoke(listen_addr)
    ["fault-injection-smoke", listen_addr] =>
      @smoke.run_fault_injection_smoke(listen_addr)
    ["listen-write-streams-smoke", listen_addr] =>
      @smoke.run_listen_write_streams_smoke(listen_addr)
    ["production-strict-profile-smoke", listen_addr] =>
      @smoke.run_production_strict_profile_smoke(listen_addr)
    ["eventarc-delivery-smoke", listen_addr] =>
      @smoke.run_eventarc_delivery_smoke(listen_addr)
    ["delivery-restart-recovery-smoke", listen_addr, socket_dir] =>
      @smoke.run_delivery_restart_recovery_smoke(listen_addr, socket_dir)
    ["seed-import-export-smoke", listen_addr, output_dir, phase] =>
      @smoke.run_seed_import_export_smoke(listen_addr, output_dir, phase)
    ["deterministic-restart-replay-smoke", listen_addr, work_dir, phase] =>
      @smoke.run_deterministic_restart_replay_smoke(
        listen_addr, work_dir, phase,
      )
    _ => raise Failure::Failure("expected a smoke mode")
  }
}

///|
async fn main {
  let args = cli_args()
  if args == ["--help"] || args == ["help"] {
    println(usage())
    return
  }
  run_smoke(args) catch {
    Failure::Failure(message) => {
      eprintln("firestore-emulator-smoke: \{message}")
      eprintln(usage())
      @env.exit(1)
      panic()
    }
    error => {
      eprintln("firestore-emulator-smoke: \{error}")
      @env.exit(1)
      panic()
    }
  }
}
