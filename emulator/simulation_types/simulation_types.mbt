///|
/// Deterministic simulation schema and seed/clock primitives shared with the store.
#derive(Eq, Debug)
pub(all) struct OperationLogEntry {
  path : String
  payload : Bytes
  status : Int32
  message : String
  responses : Array[Bytes]
}

///|
#derive(Eq, Debug)
pub(all) enum OperationLogBaselineKind {
  Main
  MutableParent
}

///|
#derive(Eq, Debug)
pub(all) struct OperationLog {
  branch : String
  seed : Int64
  initial_clock_millis : Int64
  baseline_kind : OperationLogBaselineKind
  baseline_fingerprint : String
  baseline_snapshot : Bytes
  entries : Array[OperationLogEntry]
}

///|
pub fn status_internal() -> Int32 {
  @moonrpc.Status::code(Internal)
}

///|
pub fn simulation_initial_clock_millis() -> Int64 {
  1704067200000L
}

///|
/// Derive the branch random seed from the branch ID. Tests can therefore use
/// the test name as the branch ID and as the reproduction key.
pub fn simulation_seed_for_branch(branch : String) -> Int64 {
  let modulus = 2147483647L
  let mut hash = 146959810L
  let encoded = @utf8.encode(branch)
  for i in 0..<encoded.length() {
    hash = (hash * 131L + encoded[i].to_int().to_int64()) % modulus
  }
  if hash == 0L {
    1L
  } else {
    hash
  }
}

///|
