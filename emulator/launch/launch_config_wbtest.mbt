///|
fn failure_message(f : () -> Unit raise) -> String {
  try f() catch {
    Failure::Failure(message) => message
    error => "unexpected error type: \{error}"
  } noraise {
    _ => "expected an error, but the operation succeeded"
  }
}

///|
test "parse router mode" {
  let config = parse_launch_args(["router"])
  assert_eq(config.mode, Mode::Router)
  assert_eq(config.worker_id, None)
  assert_eq(config.production_profile, "compat")
}

///|
test "parse router production profile" {
  let config = parse_launch_args(["router", "--production-profile", "strict"])
  assert_eq(config.production_profile, "strict")
  assert_eq(
    failure_message(() => {
      parse_launch_args(["router", "--production-profile", "permissive"])
      |> ignore
    }),
    "production-profile must be compat or strict",
  )
}

///|
test "parse worker mode with worker id" {
  let config = parse_launch_args(["worker", "7"])
  assert_eq(config.mode, Mode::Worker)
  assert_eq(config.worker_id, Some(7))
}

///|
test "worker id must be numeric" {
  assert_eq(
    failure_message(() => parse_launch_args(["worker", "x"]) |> ignore),
    "worker-id must be a non-negative integer",
  )
}

///|
test "worker id must be non-negative" {
  assert_eq(
    failure_message(() => parse_launch_args(["worker", "-1"]) |> ignore),
    "worker-id must be a non-negative integer",
  )
}

///|
test "mode is required" {
  assert_eq(
    failure_message(() => parse_launch_args([]) |> ignore),
    "expected 'router' or 'worker <worker-id>'",
  )
}

///|
test "unknown mode is rejected" {
  assert_eq(
    failure_message(() => parse_launch_args(["server"]) |> ignore),
    "expected 'router' or 'worker <worker-id>'",
  )
}

///|
test "smoke mode is rejected by the production launcher" {
  assert_eq(
    failure_message(() => {
      parse_launch_args(["document-crud-smoke", "127.0.0.1:8080"]) |> ignore
    }),
    "expected 'router' or 'worker <worker-id>'",
  )
}

///|
test "launch config description includes the selected mode" {
  assert_eq(
    parse_launch_args(["router"]).describe(),
    "mode=router listen=127.0.0.1:8080 workers=0 socket-dir=",
  )
  assert_eq(
    parse_launch_args(["worker", "3"]).describe(),
    "mode=worker worker-id=3 socket=/tmp/firestore-emulator-worker-3.sock",
  )
}
