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
}

///|
pub fn usage() -> String {
  (
    #|usage: firestore-emulator <mode>
    #|
    #|modes:
    #|  router              start as the router process
    #|  worker <worker-id>  start as a worker process
    #|
  )
}

///|
fn parse_worker_id(value : String) -> Int32 raise {
  let id = @string.parse_int(value) catch {
    _ => raise Failure::Failure("worker-id must be a non-negative integer")
  }
  if id < 0 {
    raise Failure::Failure("worker-id must be a non-negative integer")
  }
  id
}

///|
pub fn parse_launch_args(args : Array[String]) -> LaunchConfig raise {
  match args {
    ["router"] => LaunchConfig::{ mode: Router, worker_id: None, }
    ["worker", worker_id] =>
      LaunchConfig::{
        mode: Worker,
        worker_id: Some(parse_worker_id(worker_id)),
      }
    _ => raise Failure::Failure("expected 'router' or 'worker <worker-id>'")
  }
}

///|
pub fn LaunchConfig::describe(self : LaunchConfig) -> String {
  match self.worker_id {
    Some(worker_id) =>
      "mode=worker worker-id=\{worker_id} status=entrypoint-initialized"
    None => "mode=router status=entrypoint-initialized"
  }
}
