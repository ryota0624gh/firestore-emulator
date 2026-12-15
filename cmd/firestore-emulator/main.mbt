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
fn main {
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
  println(config.describe())
}
