///|
/// Declarative branch-scoped fault injection rules loaded from a JSON scenario
/// file. The scenario format is emulator-internal and deterministic: rules are
/// evaluated in file order, and rule hit counters and probability draws are
/// branch-local simulation state.
#derive(Eq, Debug)
pub(all) enum FaultAction {
  AbortRpc
  UnavailableRpc
  DeadlineExceededRpc
  VirtualDelay
  Disconnect
  FailBeforeCommit
  FailAfterCommit
  CrashAfterCommit
}

///|
/// Internal control flow for the crashAfterCommit fault action. Worker IPC
/// translates this into process termination before any response or journal
/// frame is emitted, reproducing a commit whose outcome never reached the router.
pub suberror FaultCrashAfterCommit

///|
#derive(Eq, Debug)
pub(all) struct FaultRule {
  branch : String
  rpc : String
  collection : String
  document_path : String
  first : Int32
  every : Int32
  probability : Double
  action : FaultAction
  delay_millis : Int32
  message : String
}

///|
priv struct FaultRequestContext {
  rpc_path : String
  rpc_name : String
  collections : Array[String]
  document_paths : Array[String]
}

///|
pub let fault_disconnect_status : Int32 = -1

///|
pub suberror FaultDisconnect

///|
fn fault_rng_state_from_seed(seed : Int64) -> Int64 {
  (seed * 1103515245L + 12345L) % 2147483648L
}

///|
fn fault_initial_rng_state(branch : String) -> Int64 {
  fault_rng_state_from_seed(simulation_seed_for_branch(branch))
}

///|
fn fault_initial_hits(rule_count : Int32) -> Array[Int64] {
  Array::make(rule_count, 0L)
}

///|
fn fault_scenario_error(message : String) -> Failure {
  Failure::Failure("invalid fault scenario: \{message}")
}

///|
fn fault_json_string(
  obj : Map[String, @json.Json],
  key : String,
  default_value : String,
) -> String raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(String(value)) => value
    Some(_) => raise fault_scenario_error("\{key} must be a string")
  }
}

///|
fn fault_json_int(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Int32,
) -> Int32 raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(Number(value, ..)) => {
      if value != value.floor() {
        raise fault_scenario_error("\{key} must be an integer")
      }
      if value < -2147483648.0 || value > 2147483647.0 {
        raise fault_scenario_error("\{key} is out of range")
      }
      value.to_int()
    }
    Some(_) => raise fault_scenario_error("\{key} must be a number")
  }
}

///|
fn fault_json_double(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Double,
) -> Double raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(Number(value, ..)) => value
    Some(_) => raise fault_scenario_error("\{key} must be a number")
  }
}

///|
fn parse_fault_action(value : String) -> FaultAction raise {
  if value == "aborted" || value == "ABORTED" {
    AbortRpc
  } else if value == "unavailable" || value == "UNAVAILABLE" {
    UnavailableRpc
  } else if value == "deadlineExceeded" || value == "DEADLINE_EXCEEDED" {
    DeadlineExceededRpc
  } else if value == "virtualDelay" || value == "delay" {
    VirtualDelay
  } else if value == "disconnect" {
    Disconnect
  } else if value == "failBeforeCommit" {
    FailBeforeCommit
  } else if value == "failAfterCommit" {
    FailAfterCommit
  } else if value == "crashAfterCommit" {
    CrashAfterCommit
  } else {
    raise fault_scenario_error("unknown action: \{value}")
  }
}

///|
fn validate_fault_rule(rule : FaultRule) -> Unit raise {
  if rule.first < 0 {
    raise fault_scenario_error("first must not be negative")
  }
  if rule.every < 0 {
    raise fault_scenario_error("every must not be negative")
  }
  if rule.probability.is_nan() ||
    rule.probability < 0.0 ||
    rule.probability > 1.0 {
    raise fault_scenario_error("probability must be between 0 and 1")
  }
  if rule.delay_millis < 0 {
    raise fault_scenario_error("delayMs must not be negative")
  }
  if rule.action is VirtualDelay && rule.delay_millis <= 0 {
    raise fault_scenario_error("virtualDelay requires delayMs > 0")
  }
  if (
      rule.action is FailBeforeCommit ||
      rule.action is FailAfterCommit ||
      rule.action is CrashAfterCommit
    ) &&
    !fault_wildcard(rule.rpc) &&
    rule.rpc != "Commit" &&
    rule.rpc != commit_path {
    raise fault_scenario_error(
      "failBeforeCommit/failAfterCommit/crashAfterCommit rules must target Commit",
    )
  }
}

///|
fn parse_fault_rule(json : @json.Json) -> FaultRule raise {
  guard json is Object(obj) else {
    raise fault_scenario_error("each rule must be an object")
  }
  let action_value = fault_json_string(obj, "action", "")
  if action_value == "" {
    raise fault_scenario_error("action is required")
  }
  let rule = FaultRule::{
    branch: fault_json_string(obj, "branch", ""),
    rpc: fault_json_string(obj, "rpc", ""),
    collection: fault_json_string(obj, "collection", ""),
    document_path: fault_json_string(obj, "documentPath", ""),
    first: fault_json_int(obj, "first", 0),
    every: fault_json_int(obj, "every", 0),
    probability: fault_json_double(obj, "probability", 1.0),
    action: parse_fault_action(action_value),
    delay_millis: fault_json_int(obj, "delayMs", 0),
    message: fault_json_string(obj, "message", "injected fault"),
  }
  validate_fault_rule(rule)
  rule
}

///|
/// Parse a fault scenario. `delayMs` is virtual time, not wall-clock latency.
/// Empty or `*` selectors match every branch/RPC/collection/document.
pub fn parse_fault_scenario(text : String) -> Array[FaultRule] raise {
  let json = @json.parse(text) catch {
    error => raise fault_scenario_error("JSON parse failed: \{error}")
  }
  guard json is Object(root) else {
    raise fault_scenario_error("top-level value must be an object")
  }
  match root.get("rules") {
    Some(Array(rule_values)) => {
      let rules : Array[FaultRule] = []
      for value in rule_values {
        rules.push(parse_fault_rule(value))
      }
      rules
    }
    Some(_) => raise fault_scenario_error("rules must be an array")
    None => raise fault_scenario_error("rules is required")
  }
}

///|
pub async fn load_fault_scenario_file(path : String) -> Array[FaultRule] {
  let data = @fs.read_file(path)
  parse_fault_scenario(data.text())
}

///|
fn fault_wildcard(value : String) -> Bool {
  value == "" || value == "*"
}

///|
fn rpc_short_name(path : String) -> String {
  let parts = path.split("/").map(part => part.to_owned()).collect()
  if parts.length() == 0 {
    path
  } else {
    parts[parts.length() - 1]
  }
}

///|
fn push_unique(values : Array[String], value : String) -> Unit {
  if value == "" {
    return
  }
  for existing in values {
    if existing == value {
      return
    }
  }
  values.push(value)
}

///|
fn relative_document_path(name : String) -> String {
  let parts = split_resource_name(name)
  if parts.length() <= 5 || parts[4] != "documents" {
    return name
  }
  let mut relative = ""
  for i in 5..<parts.length() {
    if relative != "" {
      relative = relative + "/"
    }
    relative = relative + parts[i]
  }
  relative
}

///|
fn collection_of_document_path(name : String) -> String {
  let parts = split_resource_name(relative_document_path(name))
  if parts.length() >= 2 {
    parts[parts.length() - 2]
  } else {
    ""
  }
}

///|
fn fault_context(
  rpc_path : String,
  collections : Array[String],
  document_paths : Array[String],
) -> FaultRequestContext {
  for name in document_paths {
    push_unique(collections, collection_of_document_path(name))
  }
  FaultRequestContext::{
    rpc_path,
    rpc_name: rpc_short_name(rpc_path),
    collections,
    document_paths,
  }
}

///|
fn write_fault_document_name(write : @firestore.Write) -> String {
  match write.operation {
    @firestore.Write_Operation::Update(document) => document.name
    @firestore.Write_Operation::Delete(name) => name
    @firestore.Write_Operation::Transform(transform) => transform.document
    @firestore.Write_Operation::NotSet => ""
  }
}

///|
fn peek_seeded_document_id(state : BranchDocuments) -> String {
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".to_array()
  let chars : Array[Char] = []
  let mut rng_state = state.rng_state
  for _ in 0..<20 {
    rng_state = (rng_state * 1103515245L + 12345L) % 2147483648L
    let index = (rng_state / 32768L % alphabet.length().to_int64()).to_int()
    chars.push(alphabet[index])
  }
  String::from_array(chars)
}

///|
/// Decode just enough of a request to evaluate fault-rule selectors. Malformed
/// requests raise the same protobuf decoding errors that normal dispatch would
/// raise; stores without rules skip this work entirely.
fn decode_fault_request_context(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
) -> FaultRequestContext raise {
  if path == get_document_path {
    let request = decode_get_document_request(payload)
    fault_context(path, [], [request.name])
  } else if path == create_document_path {
    let request = decode_create_document_request(payload)
    let document_id = if request.document_id == "" {
      peek_seeded_document_id(store.branch(branch))
    } else {
      request.document_id
    }
    fault_context(path, [request.collection_id], [
      request.parent + "/" + request.collection_id + "/" + document_id,
    ])
  } else if path == update_document_path {
    let request = decode_update_document_request(payload)
    match request.document {
      Some(document) => fault_context(path, [], [document.name])
      None => fault_context(path, [], [])
    }
  } else if path == delete_document_path {
    let request = decode_delete_document_request(payload)
    fault_context(path, [], [request.name])
  } else if path == batch_get_documents_path {
    let request = decode_batch_get_documents_request(payload)
    fault_context(path, [], request.documents)
  } else if path == commit_path {
    let request = decode_commit_request(payload)
    let names : Array[String] = []
    for write in request.writes {
      push_unique(names, write_fault_document_name(write))
    }
    fault_context(path, [], names)
  } else if path == list_documents_path {
    let request = decode_list_documents_request(payload)
    fault_context(path, [request.collection_id], [])
  } else if path == run_query_path {
    let request = decode_run_query_request(payload)
    let collections : Array[String] = []
    match request.query_type {
      @firestore.RunQueryRequest_QueryType::StructuredQuery(query) =>
        for selector in query.from {
          push_unique(collections, selector.collection_id)
        }
      @firestore.RunQueryRequest_QueryType::NotSet => ()
    }
    fault_context(path, collections, [])
  } else {
    fault_context(path, [], [])
  }
}

///|
fn fault_rpc_matches(selector : String, context : FaultRequestContext) -> Bool {
  fault_wildcard(selector) ||
  selector == context.rpc_name ||
  selector == context.rpc_path
}

///|
fn fault_collection_matches(
  selector : String,
  context : FaultRequestContext,
) -> Bool {
  if fault_wildcard(selector) {
    return true
  }
  for collection in context.collections {
    if collection == selector {
      return true
    }
  }
  false
}

///|
fn fault_document_matches(
  selector : String,
  context : FaultRequestContext,
) -> Bool {
  if fault_wildcard(selector) {
    return true
  }
  for document in context.document_paths {
    if document == selector || relative_document_path(document) == selector {
      return true
    }
  }
  false
}

///|
fn fault_target_matches(
  rule : FaultRule,
  branch : String,
  context : FaultRequestContext,
) -> Bool {
  if !fault_wildcard(rule.branch) && rule.branch != branch {
    return false
  }
  if !fault_rpc_matches(rule.rpc, context) {
    return false
  }
  if (
      rule.action is FailBeforeCommit ||
      rule.action is FailAfterCommit ||
      rule.action is CrashAfterCommit
    ) &&
    context.rpc_path != commit_path {
    return false
  }
  fault_collection_matches(rule.collection, context) &&
  fault_document_matches(rule.document_path, context)
}

///|
fn next_fault_random(state : BranchDocuments) -> Int32 {
  state.fault_rng_state = (state.fault_rng_state * 1103515245L + 12345L) %
    2147483648L
  (state.fault_rng_state / 32768L % 65536L).to_int()
}

///|
fn fault_condition_matches(
  rule : FaultRule,
  state : BranchDocuments,
  rule_index : Int32,
) -> Bool {
  let hits = state.fault_hits[rule_index] + 1L
  state.fault_hits[rule_index] = hits
  if rule.first > 0 && hits > rule.first.to_int64() {
    return false
  }
  if rule.every > 0 && hits % rule.every.to_int64() != 0L {
    return false
  }
  if rule.probability < 1.0 {
    let sample = next_fault_random(state)
    if sample.to_double() >= rule.probability * 65536.0 {
      return false
    }
  }
  true
}

///|
/// Return the first triggered rule in scenario-file order followed by
/// branch-scoped CreateBranch order. Every evaluated matching rule consumes one
/// hit even when its condition rejects this invocation, making first/every/
/// probability behavior deterministic under replay.
fn DocumentStore::triggered_fault_rule(
  self : DocumentStore,
  branch : String,
  context : FaultRequestContext,
) -> (Int32, FaultRule)? {
  let state = self.branch(branch)
  for index, rule in self.fault_rules {
    if fault_target_matches(rule, branch, context) &&
      fault_condition_matches(rule, state, index) {
      return Some((index, rule))
    }
  }
  let scenario_rule_count = self.fault_rules.length()
  for branch_index, rule in state.fault_rules {
    let index = scenario_rule_count + branch_index
    if fault_target_matches(rule, branch, context) &&
      fault_condition_matches(rule, state, index) {
      return Some((index, rule))
    }
  }
  None
}

///|
fn fault_status_error(
  action : FaultAction,
  message : String,
) -> @wire.StatusError {
  if action is AbortRpc {
    @wire.StatusError(@moonrpc.Status::Aborted, message)
  } else if action is DeadlineExceededRpc {
    @wire.StatusError(@moonrpc.Status::DeadlineExceeded, message)
  } else {
    @wire.StatusError(@moonrpc.Status::Unavailable, message)
  }
}

///|
fn fault_before_commit_error(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::Aborted, message)
}

///|
fn fault_after_commit_error(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::Unavailable, message)
}
