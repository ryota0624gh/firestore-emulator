///|
/// Branch-scoped in-memory Firestore document store and unary/server-streaming
/// RPC dispatch for CORE-003 document operations.

///|
priv struct DocumentRevision {
  revision : Int64
  timestamp : @wellknown.Timestamp
  document : @firestore.Document?
}

///|
priv struct CompositeIndexState {
  collection_id : String
  all_descendants : Bool
  fields : Array[CompositeIndexField]
  ready_millis : Int64
}

///|
priv struct BranchDocuments {
  mut documents : Map[String, @firestore.Document]
  mut next_auto_id : Int64
  mut revision : Int64
  mut document_revisions : Map[String, Int64]
  mut history : Map[String, Array[DocumentRevision]]
  mut copy_on_write : Bool
  mut rng_state : Int64
  mut initial_seed : Int64
  mut clock_millis : Int64
  mut pitr_enabled_at_millis : Int64?
  mut next_transaction_id : Int64
  mut operation_log : Array[OperationLogEntry]
  mut replaying_operation_log : Bool
  mut fault_rng_state : Int64
  mut fault_rules : Array[FaultRule]
  mut fault_hits : Array[Int64]
  mut hot_write_times : Map[String, Array[Int64]]
  mut composite_indexes : Map[String, CompositeIndexState]
  mut rpc_lock : @async.Mutex
  mut replay_baseline_kind : OperationLogBaselineKind
  mut replay_baseline_fingerprint : String
  mut replay_baseline_snapshot : Bytes
}

///|
priv enum TransactionMode {
  ReadWrite
  ReadOnly
}

///|
priv struct TransactionQueryRead {
  parent_parts : Array[String]
  selector : @firestore.StructuredQuery_CollectionSelector
  query : @firestore.StructuredQuery
  orders : Array[QueryOrderSpec]
}

///|
priv struct TransactionQueryConflictWindow {
  bounded : Bool
  boundary_keys : Array[@firestore.Value]
}

///|
priv struct TransactionListRead {
  parent : String
  collection_id : String
  show_missing : Bool
}

///|
priv struct TransactionState {
  database : String
  branch : String
  mode : TransactionMode
  sequence : Int64
  mut snapshot_revision : Int64
  mut snapshot_time : @wellknown.Timestamp
  mut snapshot_documents : Map[String, @firestore.Document]
  mut snapshot_initialized : Bool
  read_names : Map[String, Bool]
  write_names : Map[String, Bool]
  query_reads : Array[TransactionQueryRead]
  list_reads : Array[TransactionListRead]
  mut active : Bool
}

///|
pub struct DocumentStore {
  priv branches : Map[String, BranchDocuments]
  priv transactions : Map[String, TransactionState]
  priv mut main_frozen : Bool
  priv mut main_seed_baseline : BranchDocuments?
  priv fault_rules : Array[FaultRule]
  priv mut production_strict : Bool
  priv mut pitr_enabled : Bool
}

///|
pub fn DocumentStore::new() -> DocumentStore {
  DocumentStore::new_with_fault_rules([])
}

///|
pub fn DocumentStore::new_with_fault_rules(
  fault_rules : Array[FaultRule],
) -> DocumentStore {
  DocumentStore::{
    branches: Map([]),
    transactions: Map([]),
    main_frozen: false,
    main_seed_baseline: None,
    fault_rules,
    production_strict: false,
    pitr_enabled: false,
  }
}

///|
pub fn DocumentStore::set_production_strict(
  self : DocumentStore,
  enabled : Bool,
) -> Unit {
  self.production_strict = enabled
}

///|
pub fn DocumentStore::is_production_strict(self : DocumentStore) -> Bool {
  self.production_strict
}

///|
fn set_branch_pitr_enabled(state : BranchDocuments, enabled : Bool) -> Unit {
  state.pitr_enabled_at_millis = if enabled {
    Some(state.clock_millis)
  } else {
    None
  }
}

///|
fn encode_pitr_config_transition(enabled : Bool) -> Bytes {
  if enabled {
    b"\x08\x01"
  } else {
    b""
  }
}

///|
fn pitr_transition_operation_entry(enabled : Bool) -> OperationLogEntry {
  let payload = encode_pitr_config_transition(enabled)
  OperationLogEntry::{
    path: set_pitr_config_path,
    payload,
    status: 0,
    message: "",
    responses: [payload],
  }
}

///|
/// Enable or disable database-wide PITR behavior. Activation is recorded on
/// each existing branch's virtual clock because branch clocks are the only
/// deterministic time base used by Firestore reads. Every accepted transition
/// is also journaled into each existing branch log as a branch-local replay
/// barrier; branches created while PITR is already enabled receive the same
/// transition as their initial log entry.
pub fn DocumentStore::set_pitr_enabled(
  self : DocumentStore,
  enabled : Bool,
) -> Unit {
  if self.pitr_enabled == enabled {
    return
  }
  self.pitr_enabled = enabled
  ignore(self.branch("main"))
  let entry = pitr_transition_operation_entry(enabled)
  for _branch, state in self.branches {
    set_branch_pitr_enabled(state, enabled)
    if !state.replaying_operation_log {
      state.operation_log.push(entry)
    }
  }
}

///|
/// Apply runtime metadata carried on worker IPC as the initial database-wide
/// default for later branch creation. Existing branch state is not rewritten:
/// explicit SetPitrConfig RPCs and their replayed journal entries are the only
/// branch-state transitions.
pub fn DocumentStore::apply_pitr_runtime_config(
  self : DocumentStore,
  enabled : Bool,
) -> Unit {
  self.pitr_enabled = enabled
}

///|
pub fn DocumentStore::is_pitr_enabled(self : DocumentStore) -> Bool {
  self.pitr_enabled
}

///|
pub fn DocumentStore::has_non_main_branch(self : DocumentStore) -> Bool {
  for branch, _state in self.branches {
    if branch != "main" {
      return true
    }
  }
  false
}

///|
fn initial_pitr_enabled_at(enabled : Bool, clock_millis : Int64) -> Int64? {
  if enabled {
    Some(clock_millis)
  } else {
    None
  }
}

///|
fn DocumentStore::branch(
  self : DocumentStore,
  branch : String,
) -> BranchDocuments {
  match self.branches.get(branch) {
    Some(state) => state
    None => {
      let state = if branch == "main" {
        BranchDocuments::{
          documents: Map([]),
          next_auto_id: 0L,
          revision: 0L,
          document_revisions: Map([]),
          history: Map([]),
          copy_on_write: false,
          rng_state: simulation_seed_for_branch(branch),
          initial_seed: simulation_seed_for_branch(branch),
          clock_millis: simulation_initial_clock_millis(),
          pitr_enabled_at_millis: initial_pitr_enabled_at(
            self.pitr_enabled,
            simulation_initial_clock_millis(),
          ),
          next_transaction_id: 0L,
          operation_log: [],
          replaying_operation_log: false,
          fault_rng_state: fault_initial_rng_state(branch),
          fault_rules: [],
          fault_hits: fault_initial_hits(self.fault_rules.length()),
          hot_write_times: Map([]),
          composite_indexes: Map([]),
          rpc_lock: @async.Mutex::Mutex(),
          replay_baseline_kind: OperationLogBaselineKind::Main,
          replay_baseline_fingerprint: "",
          replay_baseline_snapshot: b"",
        }
      } else {
        // The first non-main access is the seed boundary: main becomes frozen
        // and the new branch shares its immutable baseline until its first write.
        self.main_frozen = true
        let main_state = self.branch("main")
        BranchDocuments::{
          documents: main_state.documents,
          next_auto_id: main_state.next_auto_id,
          revision: main_state.revision,
          document_revisions: main_state.document_revisions,
          history: main_state.history,
          copy_on_write: true,
          rng_state: simulation_seed_for_branch(branch),
          initial_seed: simulation_seed_for_branch(branch),
          clock_millis: simulation_initial_clock_millis(),
          pitr_enabled_at_millis: initial_pitr_enabled_at(
            self.pitr_enabled,
            simulation_initial_clock_millis(),
          ),
          next_transaction_id: 0L,
          operation_log: [],
          replaying_operation_log: false,
          fault_rng_state: fault_initial_rng_state(branch),
          fault_rules: [],
          fault_hits: fault_initial_hits(self.fault_rules.length()),
          hot_write_times: Map([]),
          composite_indexes: inherit_composite_indexes(
            main_state.composite_indexes,
            simulation_initial_clock_millis(),
          ),
          rpc_lock: @async.Mutex::Mutex(),
          replay_baseline_kind: OperationLogBaselineKind::Main,
          replay_baseline_fingerprint: "",
          replay_baseline_snapshot: b"",
        }
      }
      if branch != "main" {
        capture_main_replay_baseline(state)
        if self.pitr_enabled {
          state.operation_log.push(pitr_transition_operation_entry(true))
        }
      }
      self.branches[branch] = state
      state
    }
  }
}

///|
/// Copy only the document map ownership. Stored documents are immutable after
/// being written: update paths replace them with a new Document value instead
/// of mutating the stored value in place. Branch baselines, MVCC snapshots,
/// and transaction snapshots can therefore share the same document values.
fn share_documents(
  documents : Map[String, @firestore.Document],
) -> Map[String, @firestore.Document] {
  let copied : Map[String, @firestore.Document] = Map([])
  for name, document in documents {
    copied[name] = document
  }
  copied
}

///|
fn clone_document_revisions(
  revisions : Map[String, Int64],
) -> Map[String, Int64] {
  let cloned : Map[String, Int64] = Map([])
  for name, revision in revisions {
    cloned[name] = revision
  }
  cloned
}

///|
fn clone_history(
  history : Map[String, Array[DocumentRevision]],
) -> Map[String, Array[DocumentRevision]] {
  let cloned : Map[String, Array[DocumentRevision]] = Map([])
  for name, revisions in history {
    let copied : Array[DocumentRevision] = []
    for revision in revisions {
      copied.push(revision)
    }
    cloned[name] = copied
  }
  cloned
}

///|
fn clone_hot_write_times(
  times : Map[String, Array[Int64]],
) -> Map[String, Array[Int64]] {
  let cloned : Map[String, Array[Int64]] = Map([])
  for name, values in times {
    cloned[name] = values.copy()
  }
  cloned
}

///|
fn clone_composite_index_state(
  state : CompositeIndexState,
) -> CompositeIndexState {
  CompositeIndexState::{
    collection_id: state.collection_id,
    all_descendants: state.all_descendants,
    fields: clone_index_fields(state.fields),
    ready_millis: state.ready_millis,
  }
}

///|
fn clone_composite_indexes(
  indexes : Map[String, CompositeIndexState],
) -> Map[String, CompositeIndexState] {
  let cloned : Map[String, CompositeIndexState] = Map([])
  for name, index in indexes {
    cloned[name] = clone_composite_index_state(index)
  }
  cloned
}

///|
/// Copy index definitions into a newly created branch and start their
/// deterministic build anew on that branch clock. Branch inheritance is an
/// emulator-local copy operation rather than a production Firestore concept;
/// rebuilding avoids depending on the parent branch clock, which is not part of
/// the immutable document baseline and would make replay sensitive to unrelated
/// parent virtual-time advances.
fn inherit_composite_indexes(
  indexes : Map[String, CompositeIndexState],
  child_clock_millis : Int64,
) -> Map[String, CompositeIndexState] {
  let inherited : Map[String, CompositeIndexState] = Map([])
  for name, index in indexes {
    inherited[name] = CompositeIndexState::{
      collection_id: index.collection_id,
      all_descendants: index.all_descendants,
      fields: clone_index_fields(index.fields),
      ready_millis: child_clock_millis + strict_composite_index_build_millis,
    }
  }
  inherited
}

///|
fn clone_branch(state : BranchDocuments) -> BranchDocuments {
  BranchDocuments::{
    documents: share_documents(state.documents),
    next_auto_id: state.next_auto_id,
    revision: state.revision,
    document_revisions: clone_document_revisions(state.document_revisions),
    history: clone_history(state.history),
    copy_on_write: false,
    rng_state: state.rng_state,
    initial_seed: state.initial_seed,
    clock_millis: state.clock_millis,
    pitr_enabled_at_millis: state.pitr_enabled_at_millis,
    next_transaction_id: state.next_transaction_id,
    operation_log: state.operation_log.copy(),
    replaying_operation_log: false,
    fault_rng_state: state.fault_rng_state,
    fault_rules: state.fault_rules.copy(),
    fault_hits: state.fault_hits.copy(),
    hot_write_times: clone_hot_write_times(state.hot_write_times),
    composite_indexes: clone_composite_indexes(state.composite_indexes),
    rpc_lock: @async.Mutex::Mutex(),
    replay_baseline_kind: state.replay_baseline_kind,
    replay_baseline_fingerprint: state.replay_baseline_fingerprint,
    replay_baseline_snapshot: state.replay_baseline_snapshot,
  }
}

///|
/// Capture the post-import main baseline that worker replication recovery
/// rewinds to before replaying the router's seed operation journal.
pub fn DocumentStore::capture_main_seed_baseline(self : DocumentStore) -> Unit {
  self.main_seed_baseline = Some(clone_branch(self.branch("main")))
}

///|
/// Restore main to the captured post-import baseline without touching other
/// branches. Existing copy-on-write branches keep sharing the old immutable
/// baseline objects, which remains valid because frozen main is never mutated
/// in place.
fn DocumentStore::reset_main_to_seed_baseline(self : DocumentStore) -> Unit {
  let baseline = match self.main_seed_baseline {
    Some(state) => clone_branch(state)
    None => {
      self.branches.remove("main")
      clone_branch(self.branch("main"))
    }
  }
  baseline.pitr_enabled_at_millis = None
  match self.branches.get("main") {
    Some(current) => baseline.rpc_lock = current.rpc_lock
    None => ()
  }
  self.branches["main"] = baseline
  self.main_frozen = false
  self.remove_branch_transactions("main")
}

///|
fn DocumentStore::set_main_frozen(self : DocumentStore, frozen : Bool) -> Unit {
  self.main_frozen = frozen
}

///|
fn materialize_copy_on_write(state : BranchDocuments) -> Unit {
  if state.copy_on_write {
    state.documents = share_documents(state.documents)
    state.document_revisions = clone_document_revisions(
      state.document_revisions,
    )
    state.history = clone_history(state.history)
    state.hot_write_times = clone_hot_write_times(state.hot_write_times)
    state.composite_indexes = clone_composite_indexes(state.composite_indexes)
    state.copy_on_write = false
  }
}

///|
let strict_max_document_bytes : Int32 = 1048576

///|
let strict_hot_write_window_millis : Int64 = 1000L

///|
let strict_hot_write_burst : Int32 = 5

///|
let strict_max_document_name_bytes : Int32 = 6144

///|
let strict_max_field_name_bytes : Int32 = 1500

///|
let strict_max_value_depth : Int32 = 20

///|
/// Firestore read_time reads are valid for one hour when PITR is disabled and
/// for seven days when the emulator's database-wide PITR config is enabled.
let disabled_pitr_read_time_retention_window_millis : Int64 = 3600000L

///|
let pitr_read_time_retention_window_millis : Int64 = 604800000L

///|
fn read_time_retention_window_millis(state : BranchDocuments) -> Int64 {
  if state.pitr_enabled_at_millis is Some(_) {
    pitr_read_time_retention_window_millis
  } else {
    disabled_pitr_read_time_retention_window_millis
  }
}

///|
/// Emulator-local bound for abandoned active transactions. Closed transaction
/// metadata is removed immediately; this cap also keeps clients that never
/// commit or roll back from growing worker memory without bound.
let max_active_transactions_per_branch : Int32 = 128

///|
fn utf8_byte_length(text : String) -> Int32 {
  @utf8.encode(text).length()
}

///|
fn validate_strict_field_name(name : String, path : String) -> Unit raise {
  if utf8_byte_length(name) > strict_max_field_name_bytes {
    raise invalid_argument("field name exceeds the production limit: " + path)
  }
  if name.length() >= 4 && name.has_prefix("__") && name.has_suffix("__") {
    raise invalid_argument(
      "field name uses the reserved __*__ production form: " + path,
    )
  }
}

///|
fn validate_strict_value_depth(
  value : @firestore.Value,
  depth : Int32,
  path : String,
) -> Unit raise {
  if depth > strict_max_value_depth {
    raise invalid_argument(
      "document field depth exceeds the production limit at " + path,
    )
  }
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      for item in array.values {
        validate_strict_value_depth(item, depth + 1, path + "[]")
      }
    @firestore.Value_ValueType::MapValue(map) =>
      for key, item in map.fields {
        let child_path = path + "." + key
        validate_strict_field_name(key, child_path)
        validate_strict_value_depth(item, depth + 1, child_path)
      }
    _ => ()
  }
}

///|
fn validate_strict_document_limits(
  strict : Bool,
  document : @firestore.Document,
) -> Unit raise {
  if !strict {
    return
  }
  if utf8_byte_length(document.name) > strict_max_document_name_bytes {
    raise invalid_argument(
      "document name exceeds the production limit: " + document.name,
    )
  }
  for field, value in document.fields {
    validate_strict_field_name(field, field)
    validate_strict_value_depth(value, 1, field)
  }
  let size = encode_document(document).length()
  if size > strict_max_document_bytes {
    raise resource_exhausted(
      "document size " +
      size.to_string() +
      " bytes exceeds the production limit of " +
      strict_max_document_bytes.to_string() +
      " bytes",
    )
  }
}

///|
fn recent_hot_write_times(
  values : Array[Int64],
  now_millis : Int64,
) -> Array[Int64] {
  let recent : Array[Int64] = []
  for value in values {
    if value + strict_hot_write_window_millis > now_millis {
      recent.push(value)
    }
  }
  recent
}

///|
fn hot_write_times_in_window(
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Array[Int64] {
  match state.hot_write_times.get(name) {
    Some(values) => recent_hot_write_times(values, now_millis)
    None => []
  }
}

///|
fn check_hot_document_write(
  strict : Bool,
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Unit raise {
  if !strict {
    return
  }
  if hot_write_times_in_window(state, name, now_millis).length() >=
    strict_hot_write_burst {
    raise resource_exhausted(
      "write rate for hot document exceeds the strict profile burst limit: " +
      name,
    )
  }
}

///|
fn record_hot_document_write(
  strict : Bool,
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Unit {
  if !strict {
    return
  }
  let recent = hot_write_times_in_window(state, name, now_millis)
  recent.push(now_millis)
  state.hot_write_times[name] = recent
}

///|
let strict_ttl_delete_delay_millis : Int64 = 86400000L

///|
fn timestamp_unix_millis(timestamp : @wellknown.Timestamp) -> Int64 {
  timestamp.seconds * 1000L + timestamp.nanos.to_int64() / 1000000L
}

///|
fn strict_ttl_expiration_millis(document : @firestore.Document) -> Int64? {
  match document.fields.get("ttl") {
    Some(value) =>
      match value.value_type {
        @firestore.Value_ValueType::TimestampValue(timestamp) =>
          Some(timestamp_unix_millis(timestamp))
        _ => None
      }
    None => None
  }
}

///|
/// Firestore TTL deletion is asynchronous in production. STRICT-001 uses the
/// emulator-local top-level `ttl` timestamp field as the enabled TTL field and
/// models the documented deletion delay deterministically as the 24 hour upper
/// bound on the branch virtual clock.
fn DocumentStore::cleanup_strict_ttl_documents(
  self : DocumentStore,
  branch : String,
  now_millis : Int64,
) -> Unit {
  if !self.production_strict {
    return
  }
  let state = self.branch(branch)
  let expired : Array[String] = []
  for name, document in state.documents {
    match strict_ttl_expiration_millis(document) {
      Some(expiration) =>
        if expiration + strict_ttl_delete_delay_millis <= now_millis {
          expired.push(name)
        }
      None => ()
    }
  }
  if expired.length() == 0 {
    return
  }
  materialize_copy_on_write(state)
  for name in expired {
    if state.documents.get(name) is Some(_) {
      state.documents.remove(name)
      record_document_revision(state, name, None, now_millis)
    }
  }
}

///|
fn frozen_main_error() -> @wire.StatusError {
  @wire.StatusError(
    @moonrpc.Status::FailedPrecondition,
    "main is frozen and accepts no writes",
  )
}

///|
fn DocumentStore::writable_branch(
  self : DocumentStore,
  branch : String,
) -> BranchDocuments raise {
  if branch == "main" && self.main_frozen {
    raise frozen_main_error()
  }
  let state = self.branch(branch)
  materialize_copy_on_write(state)
  state
}

///|
fn validate_branch_id(branch : String) -> Unit raise {
  validate_resource_id(branch, "branch")
  require_argument(!branch.contains_char('/'), "branch ID must not contain '/'")
}

///|
fn control_branch_seed(branch : String, seed : Int64) -> Int64 raise {
  require_argument(seed >= 0L, "seed must not be negative")
  require_argument(seed < 2147483648L, "seed must fit the 31-bit generator")
  if seed == 0L {
    simulation_seed_for_branch(branch)
  } else {
    seed
  }
}

///|
fn copy_baseline_from_parent(
  branch : String,
  parent_branch : String,
  parent_state : BranchDocuments,
  seed : Int64,
  scenario_fault_rule_count : Int32,
  branch_fault_rules : Array[FaultRule],
  pitr_enabled : Bool,
) -> BranchDocuments raise {
  let initial_seed = control_branch_seed(branch, seed)
  let fault_rule_count = scenario_fault_rule_count + branch_fault_rules.length()
  let baseline = if parent_branch == "main" {
    BranchDocuments::{
      documents: parent_state.documents,
      next_auto_id: parent_state.next_auto_id,
      revision: parent_state.revision,
      document_revisions: parent_state.document_revisions,
      history: parent_state.history,
      copy_on_write: true,
      rng_state: initial_seed,
      initial_seed,
      clock_millis: simulation_initial_clock_millis(),
      pitr_enabled_at_millis: initial_pitr_enabled_at(
        pitr_enabled,
        simulation_initial_clock_millis(),
      ),
      next_transaction_id: 0L,
      operation_log: [],
      replaying_operation_log: false,
      fault_rng_state: fault_rng_state_from_seed(initial_seed),
      fault_rules: branch_fault_rules.copy(),
      fault_hits: fault_initial_hits(fault_rule_count),
      hot_write_times: Map([]),
      composite_indexes: inherit_composite_indexes(
        parent_state.composite_indexes,
        simulation_initial_clock_millis(),
      ),
      rpc_lock: @async.Mutex::Mutex(),
      replay_baseline_kind: OperationLogBaselineKind::Main,
      replay_baseline_fingerprint: "",
      replay_baseline_snapshot: b"",
    }
  } else {
    let snapshot = clone_branch(parent_state)
    snapshot.rng_state = initial_seed
    snapshot.initial_seed = initial_seed
    snapshot.clock_millis = simulation_initial_clock_millis()
    snapshot.pitr_enabled_at_millis = initial_pitr_enabled_at(
      pitr_enabled,
      simulation_initial_clock_millis(),
    )
    snapshot.next_transaction_id = 0L
    snapshot.operation_log = []
    snapshot.hot_write_times = Map([])
    snapshot.fault_rng_state = fault_rng_state_from_seed(initial_seed)
    snapshot.fault_rules = branch_fault_rules.copy()
    snapshot.fault_hits = fault_initial_hits(fault_rule_count)
    snapshot.composite_indexes = inherit_composite_indexes(
      parent_state.composite_indexes,
      snapshot.clock_millis,
    )
    snapshot
  }
  if parent_branch == "main" {
    capture_main_replay_baseline(baseline)
  } else {
    capture_mutable_parent_replay_baseline(baseline)
  }
  if pitr_enabled {
    baseline.operation_log.push(pitr_transition_operation_entry(true))
  }
  baseline
}

///|
fn DocumentStore::existing_branch(
  self : DocumentStore,
  branch : String,
) -> BranchDocuments raise {
  match self.branches.get(branch) {
    Some(state) => state
    None => raise not_found("branch not found: " + branch)
  }
}

///|
fn DocumentStore::remove_branch_transactions(
  self : DocumentStore,
  branch : String,
) -> Unit {
  let keys : Array[String] = []
  for key, transaction in self.transactions {
    if transaction.branch == branch {
      keys.push(key)
    }
  }
  for key in keys {
    self.transactions.remove(key)
  }
}

///|
/// Create a branch as a snapshot of parent. A child of immutable main shares
/// the baseline copy-on-write; a child of a mutable branch starts with a full
/// snapshot so later parent writes cannot leak into the child.
pub fn DocumentStore::create_branch(
  self : DocumentStore,
  branch : String,
  parent_branch : String,
  seed : Int64,
) -> Unit raise {
  self.create_branch_with_fault_rules(branch, parent_branch, seed, [])
}

///|
pub fn DocumentStore::create_branch_with_fault_rules(
  self : DocumentStore,
  branch : String,
  parent_branch : String,
  seed : Int64,
  fault_rules : Array[FaultRule],
) -> Unit raise {
  validate_branch_id(branch)
  validate_branch_id(parent_branch)
  require_argument(branch != "main", "main is reserved and cannot be created")
  if self.branches.get(branch) is Some(_) {
    raise already_exists("branch already exists: " + branch)
  }
  let parent_state = self.branch(parent_branch)
  self.main_frozen = true
  self.branches[branch] = copy_baseline_from_parent(
    branch,
    parent_branch,
    parent_state,
    seed,
    self.fault_rules.length(),
    fault_rules,
    self.pitr_enabled,
  )
}

///|
pub fn DocumentStore::delete_branch(
  self : DocumentStore,
  branch : String,
) -> Unit raise {
  validate_branch_id(branch)
  require_argument(branch != "main", "main is reserved and cannot be deleted")
  ignore(self.existing_branch(branch))
  self.branches.remove(branch)
  self.remove_branch_transactions(branch)
}

///|
/// Delete worker-local branch state when present. Router-owned DeleteBranch is
/// retried after uncertain worker IPC outcomes, so worker deletion must be
/// idempotent even though external existence is controlled by the router.
fn DocumentStore::delete_branch_allow_missing(
  self : DocumentStore,
  branch : String,
) -> Unit raise {
  validate_branch_id(branch)
  require_argument(branch != "main", "main is reserved and cannot be deleted")
  self.branches.remove(branch)
  self.remove_branch_transactions(branch)
}

///|
/// Replace a branch with a fresh snapshot of its recorded parent. Transactions
/// in the discarded branch state are no longer valid.
pub fn DocumentStore::reset_branch(
  self : DocumentStore,
  branch : String,
  parent_branch : String,
  seed : Int64,
) -> Unit raise {
  self.reset_branch_with_fault_rules(branch, parent_branch, seed, [])
}

///|
pub fn DocumentStore::reset_branch_with_fault_rules(
  self : DocumentStore,
  branch : String,
  parent_branch : String,
  seed : Int64,
  fault_rules : Array[FaultRule],
) -> Unit raise {
  ignore(self.existing_branch(branch))
  self.reset_branch_with_fault_rules_allow_missing(
    branch, parent_branch, seed, fault_rules,
  )
}

///|
/// Reset as an upsert for router-initiated recovery after a worker restart.
/// The router remains the external existence authority, so a missing worker-local
/// branch means the in-memory state was already discarded rather than a client
/// request to reset a nonexistent branch.
fn DocumentStore::reset_branch_with_fault_rules_allow_missing(
  self : DocumentStore,
  branch : String,
  parent_branch : String,
  seed : Int64,
  fault_rules : Array[FaultRule],
) -> Unit raise {
  validate_branch_id(branch)
  validate_branch_id(parent_branch)
  require_argument(branch != "main", "main is reserved and cannot be reset")
  let parent_state = self.branch(parent_branch)
  // Router recovery can install the first branch on a fresh worker without any
  // prior lazy branch access. Existence of any non-main branch is still the
  // freeze boundary for worker-local main state.
  self.main_frozen = true
  self.branches[branch] = copy_baseline_from_parent(
    branch,
    parent_branch,
    parent_state,
    seed,
    self.fault_rules.length(),
    fault_rules,
    self.pitr_enabled,
  )
  self.remove_branch_transactions(branch)
}

///|
fn composite_index_key_part(text : String) -> String {
  text.length().to_string() + ":" + text
}

///|
fn composite_index_key(
  collection_id : String,
  all_descendants : Bool,
  fields : Array[CompositeIndexField],
) -> String {
  let mut key = "indexes/collection=" +
    composite_index_key_part(collection_id) +
    "|scope=" +
    (if all_descendants { "collection-group" } else { "collection" }) +
    "|fields="
  for field in fields {
    let kind = if field.array_contains {
      "array_contains"
    } else if field.descending {
      "descending"
    } else {
      "ascending"
    }
    key = key + composite_index_key_part(field.field_path) + "=" + kind + ";"
  }
  key
}

///|
fn validate_composite_index_definition(
  collection_id : String,
  fields : Array[CompositeIndexField],
) -> Unit raise {
  validate_collection_id(collection_id)
  require_argument(fields.length() > 0, "index must contain at least one field")
  let seen : Map[String, Bool] = Map([])
  let mut array_contains_count = 0
  for field in fields {
    validate_query_field_path(field.field_path)
    require_argument(
      field.field_path != "__name__",
      "__name__ is implicit and cannot be indexed explicitly",
    )
    if seen.get(field.field_path) is Some(_) {
      raise invalid_argument(
        "index contains a duplicate field: " + field.field_path,
      )
    }
    seen[field.field_path] = true
    if field.array_contains {
      array_contains_count += 1
      require_argument(
        !field.descending,
        "array_contains index fields cannot also be descending",
      )
    }
  }
  require_argument(
    array_contains_count <= 1,
    "index can contain at most one array_contains field",
  )
}

///|
fn composite_index_wire(
  name : String,
  index : CompositeIndexState,
  now_millis : Int64,
) -> CompositeIndex {
  CompositeIndex::{
    name,
    collection_id: index.collection_id,
    all_descendants: index.all_descendants,
    fields: clone_index_fields(index.fields),
    state: if index.ready_millis <= now_millis {
      "READY"
    } else {
      "BUILDING"
    },
    ready_at_virtual_millis: index.ready_millis,
  }
}

///|
fn DocumentStore::check_index_write_allowed(
  self : DocumentStore,
  branch : String,
) -> Unit raise {
  if branch == "main" && self.main_frozen {
    raise @wire.StatusError(
      @moonrpc.Status::FailedPrecondition,
      "main is frozen and accepts no index writes",
    )
  }
}

///|
/// Create an explicit branch-scoped index. Creation is idempotent for an
/// already-present identical canonical definition because the definition fully
/// determines its emulator-local name. New indexes become ready after the
/// deterministic strict-profile build delay on the branch virtual clock.
pub fn DocumentStore::create_index(
  self : DocumentStore,
  branch : String,
  request : CreateIndexRequest,
) -> CompositeIndex raise {
  validate_composite_index_definition(request.collection_id, request.fields)
  self.check_index_write_allowed(branch)
  let state = self.branch(branch)
  let name = composite_index_key(
    request.collection_id,
    request.all_descendants,
    request.fields,
  )
  match state.composite_indexes.get(name) {
    Some(existing) =>
      return composite_index_wire(name, existing, state.clock_millis)
    None => ()
  }
  materialize_copy_on_write(state)
  let now = self.tick_branch_clock(branch)
  require_argument(
    now <= @int64.MAX_VALUE - strict_composite_index_build_millis,
    "index build completion overflows Int64",
  )
  let index = CompositeIndexState::{
    collection_id: request.collection_id,
    all_descendants: request.all_descendants,
    fields: clone_index_fields(request.fields),
    ready_millis: now + strict_composite_index_build_millis,
  }
  state.composite_indexes[name] = index
  composite_index_wire(name, index, now)
}

///|
pub fn DocumentStore::delete_index(
  self : DocumentStore,
  branch : String,
  request : DeleteIndexRequest,
) -> Unit raise {
  require_argument(request.name != "", "index name must not be empty")
  self.check_index_write_allowed(branch)
  let state = self.branch(branch)
  materialize_copy_on_write(state)
  ignore(self.tick_branch_clock(branch))
  if state.composite_indexes.get(request.name) is None {
    raise not_found("index not found: " + request.name)
  }
  state.composite_indexes.remove(request.name)
}

///|
pub fn DocumentStore::list_indexes(
  self : DocumentStore,
  branch : String,
) -> CompositeIndexList {
  let state = self.branch(branch)
  let response : CompositeIndexList = Default::default()
  for name in sorted_string_keys(state.composite_indexes) {
    response.indexes.push(
      composite_index_wire(
        name,
        state.composite_indexes[name],
        state.clock_millis,
      ),
    )
  }
  response
}

///|
fn next_auto_document_id(state : BranchDocuments) -> String {
  state.next_auto_id = state.next_auto_id + 1
  next_seeded_document_id(state)
}

///|
fn observe_branch_time(state : BranchDocuments, now_millis : Int64) -> Unit {
  if now_millis > state.clock_millis {
    state.clock_millis = now_millis
  }
}

///|
/// Keep only the history needed by the branch's currently selected read_time
/// window. For each document, retain every revision newer than the cutoff plus
/// the newest live revision at or before it. The boundary revision is required
/// to answer a read exactly at the oldest valid timestamp. A tombstone at the
/// boundary can be dropped because absence already represents the deleted
/// state.
fn compact_history(state : BranchDocuments, now_millis : Int64) -> Unit {
  let retention_window_millis = read_time_retention_window_millis(state)
  if now_millis < retention_window_millis {
    return
  }
  let cutoff_millis = now_millis - retention_window_millis
  let empty_names : Array[String] = []
  for name, revisions in state.history {
    let compacted : Array[DocumentRevision] = []
    let mut boundary : DocumentRevision? = None
    let mut boundary_written = false
    for revision in revisions {
      if timestamp_unix_millis(revision.timestamp) <= cutoff_millis {
        boundary = Some(revision)
      } else {
        if !boundary_written {
          match boundary {
            Some(preserved) =>
              if preserved.document is Some(_) {
                compacted.push(preserved)
              }
            None => ()
          }
          boundary_written = true
        }
        compacted.push(revision)
      }
    }
    if !boundary_written {
      match boundary {
        Some(preserved) =>
          if preserved.document is Some(_) {
            compacted.push(preserved)
          }
        None => ()
      }
    }
    if compacted.length() == 0 {
      empty_names.push(name)
    } else {
      state.history[name] = compacted
    }
  }
  for name in empty_names {
    state.history.remove(name)
  }
}

///|
fn record_document_revision(
  state : BranchDocuments,
  name : String,
  document : @firestore.Document?,
  now_millis : Int64,
) -> Unit {
  observe_branch_time(state, now_millis)
  state.revision = state.revision + 1
  state.document_revisions[name] = state.revision
  let revision = DocumentRevision::{
    revision: state.revision,
    timestamp: timestamp_from_unix_millis(now_millis),
    document: match document {
      Some(current) => Some(clone_document(current))
      None => None
    },
  }
  match state.history.get(name) {
    Some(revisions) => revisions.push(revision)
    None => state.history[name] = [revision]
  }
  compact_history(state, now_millis)
}

///|
fn timestamp_compare(
  left : @wellknown.Timestamp,
  right : @wellknown.Timestamp,
) -> Int64 {
  if left.seconds < right.seconds {
    -1
  } else if left.seconds > right.seconds {
    1
  } else if left.nanos < right.nanos {
    -1
  } else if left.nanos > right.nanos {
    1
  } else {
    0
  }
}

///|
fn validate_read_time(
  state : BranchDocuments,
  read_time : @wellknown.Timestamp,
) -> Unit raise {
  require_argument(
    read_time.seconds >= 0,
    "read_time must not be before the Unix epoch",
  )
  require_argument(
    read_time.seconds <= 253402300799L,
    "read_time must be a valid protobuf timestamp",
  )
  require_argument(
    read_time.nanos >= 0 && read_time.nanos <= 999999999,
    "read_time nanos must be in [0, 999999999]",
  )
  require_argument(
    read_time.nanos % 1000 == 0,
    "read_time must be microsecond aligned",
  )
  let read_millis = timestamp_unix_millis(read_time)
  let submillisecond_nanos = read_time.nanos % 1000000
  if read_millis > state.clock_millis ||
    (read_millis == state.clock_millis && submillisecond_nanos > 0) {
    raise invalid_argument("read_time must not be in the future")
  }
  match state.pitr_enabled_at_millis {
    Some(enabled_at_millis) => {
      require_argument(
        read_time.nanos == 0 && read_time.seconds % 60L == 0L,
        "read_time must be a whole-minute timestamp when PITR is enabled",
      )
      if read_millis < enabled_at_millis {
        raise invalid_argument(
          "read_time is before the earliest version time for PITR",
        )
      }
      if state.clock_millis - read_millis >
        pitr_read_time_retention_window_millis {
        raise invalid_argument(
          "read_time is outside the seven-day window for PITR",
        )
      }
    }
    None =>
      if state.clock_millis - read_millis >
        disabled_pitr_read_time_retention_window_millis {
        raise invalid_argument(
          "read_time is outside the one-hour window because PITR is disabled in this emulator",
        )
      }
  }
}

///|
fn snapshot_at_read_time(
  state : BranchDocuments,
  read_time : @wellknown.Timestamp,
) -> Map[String, @firestore.Document] {
  let mut cutoff_revision = 0L
  for _name, revisions in state.history {
    for revision in revisions {
      if timestamp_compare(revision.timestamp, read_time) <= 0 &&
        revision.revision > cutoff_revision {
        cutoff_revision = revision.revision
      }
    }
  }
  let documents : Map[String, @firestore.Document] = Map([])
  for name, revisions in state.history {
    let mut selected : DocumentRevision? = None
    for revision in revisions {
      if revision.revision <= cutoff_revision {
        selected = Some(revision)
      } else {
        break
      }
    }
    match selected {
      Some(revision) =>
        match revision.document {
          Some(document) => documents[name] = document
          None => ()
        }
      None => ()
    }
  }
  documents
}

///|
fn transaction_key(transaction : Bytes) -> String {
  @utf8.decode_lossy(transaction[:])
}

///|
fn new_transaction_token(id : Int64, branch : String) -> Bytes {
  @utf8.encode(
    "core005:" +
    id.to_string() +
    ":" +
    branch.length().to_string() +
    ":" +
    branch,
  )
}

///|
fn DocumentStore::require_transaction(
  self : DocumentStore,
  branch : String,
  transaction : Bytes,
) -> TransactionState raise {
  require_argument(transaction.length() > 0, "transaction must not be empty")
  let key = transaction_key(transaction)
  match self.transactions.get(key) {
    Some(state) => {
      if !state.active {
        raise invalid_argument("transaction is no longer active")
      }
      if state.branch != branch {
        raise invalid_argument("transaction belongs to a different branch")
      }
      state
    }
    None => raise invalid_argument("transaction not found")
  }
}

///|
fn require_transaction_database(
  transaction : TransactionState,
  database : String,
) -> Unit raise {
  require_argument(
    transaction.database == database,
    "request database does not match the transaction database",
  )
}

///|
fn write_document_name(write : @firestore.Write) -> String {
  match write.operation {
    @firestore.Write_Operation::Update(document) => document.name
    @firestore.Write_Operation::Delete(name) => name
    @firestore.Write_Operation::Transform(transform) => transform.document
    @firestore.Write_Operation::NotSet => ""
  }
}

///|
fn check_precondition(
  precondition : @firestore.Precondition?,
  existing : @firestore.Document?,
) -> Unit raise {
  match precondition {
    None => ()
    Some(current) =>
      match current.condition_type {
        @firestore.Precondition_ConditionType::Exists(required) =>
          if required && existing is None {
            raise failed_precondition("the document does not exist")
          } else if !required && existing is Some(_) {
            raise failed_precondition("the document already exists")
          }
        @firestore.Precondition_ConditionType::UpdateTime(expected) => {
          require_argument(
            expected.nanos % 1000 == 0,
            "precondition update_time must be microsecond aligned",
          )
          match existing {
            Some(document) =>
              match document.update_time {
                Some(actual) =>
                  if !timestamp_equal(actual, expected) {
                    raise failed_precondition(
                      "the document update_time does not match",
                    )
                  }
                None =>
                  raise failed_precondition("the document has no update_time")
              }
            None => raise failed_precondition("the document does not exist")
          }
        }
        @firestore.Precondition_ConditionType::NotSet => ()
      }
  }
}

///|
fn DocumentStore::transaction_snapshot(
  self : DocumentStore,
  branch : String,
  transaction_bytes : Bytes,
  read_millis : Int64?,
) -> (Map[String, @firestore.Document], TransactionState) raise {
  let transaction = self.require_transaction(branch, transaction_bytes)
  if !transaction.snapshot_initialized {
    let state = self.branch(branch)
    let snapshot_millis = match read_millis {
      Some(value) => value
      None => state.clock_millis
    }
    transaction.snapshot_revision = state.revision
    transaction.snapshot_time = timestamp_from_unix_millis(snapshot_millis)
    transaction.snapshot_documents = share_documents(state.documents)
    transaction.snapshot_initialized = true
  }
  (transaction.snapshot_documents, transaction)
}

///|
fn require_document_in_transaction_database(
  transaction : TransactionState,
  name : String,
) -> Unit raise {
  require_argument(
    database_name_of_document(name) == transaction.database,
    "document is not a child of the transaction database: " + name,
  )
}

///|
fn record_transaction_read(
  transaction : TransactionState?,
  name : String,
) -> Unit {
  match transaction {
    Some(state) => state.read_names[name] = true
    None => ()
  }
}

///|
pub fn DocumentStore::get_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.GetDocumentRequest,
) -> @firestore.Document raise {
  validate_document_name(request.name)
  validate_mask(request.mask)
  let state = self.branch(branch)
  let mut transaction : TransactionState? = None
  let documents = match request.consistency_selector {
    @firestore.GetDocumentRequest_ConsistencySelector::NotSet => state.documents
    @firestore.GetDocumentRequest_ConsistencySelector::ReadTime(read_time) => {
      validate_read_time(state, read_time)
      snapshot_at_read_time(state, read_time)
    }
    @firestore.GetDocumentRequest_ConsistencySelector::Transaction(token) => {
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        token,
        None,
      )
      require_document_in_transaction_database(active_transaction, request.name)
      transaction = Some(active_transaction)
      snapshot
    }
  }
  record_transaction_read(transaction, request.name)
  match documents.get(request.name) {
    Some(document) => apply_read_mask(document, request.mask)
    None => raise not_found("document not found: " + request.name)
  }
}

///|
pub fn DocumentStore::create_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.CreateDocumentRequest,
  now_millis : Int64,
) -> @firestore.Document raise {
  validate_parent_name(request.parent)
  validate_collection_id(request.collection_id)
  validate_mask(request.mask)
  let input = match request.document {
    Some(document) => document
    None => raise invalid_argument("document is required")
  }
  require_argument(
    input.name == "",
    "CreateDocumentRequest.document.name must not be set",
  )
  let state = self.writable_branch(branch)
  let document_id = if request.document_id == "" {
    next_auto_document_id(state)
  } else {
    validate_document_id(request.document_id)
    request.document_id
  }
  let name = request.parent + "/" + request.collection_id + "/" + document_id
  validate_document_name(name)
  if state.documents.get(name) is Some(_) {
    raise already_exists("document already exists: " + name)
  }
  let timestamp = timestamp_from_unix_millis(now_millis)
  let stored : @firestore.Document = Default::default()
  stored.name = name
  stored.fields = normalize_document_fields(input.fields)
  stored.create_time = Some(timestamp)
  stored.update_time = Some(timestamp)
  validate_strict_document_limits(self.production_strict, stored)
  check_hot_document_write(self.production_strict, state, name, now_millis)
  state.documents[name] = stored
  record_document_revision(state, name, Some(stored), now_millis)
  record_hot_document_write(self.production_strict, state, name, now_millis)
  apply_read_mask(stored, request.mask)
}

///|
fn merged_update_fields(
  existing : @firestore.Document?,
  input : @firestore.Document,
  update_mask : @firestore.DocumentMask?,
) -> Map[String, @firestore.Value] raise {
  validate_mask(update_mask)
  match update_mask {
    None => {
      let fields : Map[String, @firestore.Value] = Map([])
      for key, value in input.fields {
        fields[key] = clone_value(value)
      }
      fields
    }
    Some(mask) => {
      let fields : Map[String, @firestore.Value] = Map([])
      match existing {
        Some(document) =>
          for key, value in document.fields {
            fields[key] = clone_value(value)
          }
        None => ()
      }
      let scratch : @firestore.Document = Default::default()
      scratch.fields = fields
      for path in mask.field_paths {
        match get_field(input, path) {
          Some(value) => set_field(scratch, path, value)
          None => delete_field(scratch, path)
        }
      }
      scratch.fields
    }
  }
}

///|
fn update_document_in_state(
  state : BranchDocuments,
  input : @firestore.Document,
  update_mask : @firestore.DocumentMask?,
  current_document : @firestore.Precondition?,
  update_transforms : Array[@firestore.DocumentTransform_FieldTransform],
  now_millis : Int64,
  strict : Bool,
) -> (@firestore.Document, Array[@firestore.Value], Bool) raise {
  validate_document_name(input.name)
  let existing = state.documents.get(input.name)
  check_precondition(current_document, existing)
  check_hot_document_write(strict, state, input.name, now_millis)
  let request_time = timestamp_from_unix_millis(now_millis)
  let updated : @firestore.Document = Default::default()
  updated.name = input.name
  updated.fields = normalize_document_fields(
    merged_update_fields(existing, input, update_mask),
  )
  updated.create_time = match existing {
    Some(document) => document.create_time
    None => Some(request_time)
  }
  let transform_results = apply_field_transforms(
    updated, update_transforms, request_time,
  )
  updated.fields = normalize_document_fields(updated.fields)
  let changed = match existing {
    Some(document) => !stored_fields_equal(document.fields, updated.fields)
    None => true
  }
  updated.update_time = match existing {
    Some(document) =>
      if changed {
        Some(request_time)
      } else {
        document.update_time
      }
    None => Some(request_time)
  }
  validate_strict_document_limits(strict, updated)
  state.documents[input.name] = clone_document(updated)
  record_document_revision(state, input.name, Some(updated), now_millis)
  record_hot_document_write(strict, state, input.name, now_millis)
  (updated, transform_results, changed)
}

///|
pub fn DocumentStore::update_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.UpdateDocumentRequest,
  now_millis : Int64,
) -> @firestore.Document raise {
  validate_mask(request.update_mask)
  validate_mask(request.mask)
  let input = match request.document {
    Some(document) => document
    None => raise invalid_argument("document is required")
  }
  validate_document_name(input.name)
  let state = self.writable_branch(branch)
  let (updated, _, _) = update_document_in_state(
    state,
    input,
    request.update_mask,
    request.current_document,
    [],
    now_millis,
    self.production_strict,
  )
  apply_read_mask(updated, request.mask)
}

///|
pub fn DocumentStore::delete_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.DeleteDocumentRequest,
  now_millis : Int64,
) -> Unit raise {
  validate_document_name(request.name)
  let state = self.writable_branch(branch)
  let existing = state.documents.get(request.name)
  check_precondition(request.current_document, existing)
  check_hot_document_write(
    self.production_strict,
    state,
    request.name,
    now_millis,
  )
  state.documents.remove(request.name)
  if existing is Some(_) {
    record_document_revision(state, request.name, None, now_millis)
  }
  record_hot_document_write(
    self.production_strict,
    state,
    request.name,
    now_millis,
  )
}

///|
fn compare_resource_names(left : String, right : String) -> Int32 {
  let left_parts = split_resource_name(left)
  let right_parts = split_resource_name(right)
  let shared = if left_parts.length() < right_parts.length() {
    left_parts.length()
  } else {
    right_parts.length()
  }
  for i in 0..<shared {
    let compared = compare_bytes(
      @utf8.encode(left_parts[i]),
      @utf8.encode(right_parts[i]),
    )
    if compared != 0 {
      return compared
    }
  }
  compare_int32(left_parts.length(), right_parts.length())
}

///|
fn parse_page_token(token : String) -> Int32 raise {
  if token == "" {
    return 0
  }
  let offset = @string.parse_int(token) catch {
    _ => raise invalid_argument("invalid page token")
  }
  if offset < 0 {
    raise invalid_argument("invalid page token")
  }
  offset
}

///|
fn first_path_segment(path : String) -> String {
  match path.split_once("/") {
    Some((first, _)) => first.to_owned()
    None => path
  }
}

///|
fn add_missing_list_document(
  names : Array[String],
  missing : Map[String, Bool],
  name : String,
) -> Unit {
  if missing.get(name) is Some(_) {
    return
  }
  missing[name] = true
  names.push(name)
}

///|
pub fn DocumentStore::list_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.ListDocumentsRequest,
) -> @firestore.ListDocumentsResponse raise {
  validate_parent_name(request.parent)
  validate_mask(request.mask)
  if request.collection_id != "" {
    validate_collection_id(request.collection_id)
  }
  let descending = match request.order_by {
    "" | "__name__" | "__name__ asc" | "__name__ ASC" => false
    "__name__ desc" | "__name__ DESC" => true
    _ =>
      raise @wire.StatusError(
        @moonrpc.Status::Unimplemented,
        "ListDocuments field ordering is implemented with query ordering in CORE-004",
      )
  }
  if request.show_missing && request.order_by != "" {
    raise invalid_argument("show_missing requests may not specify order_by")
  }
  if request.page_size < 0 {
    raise invalid_argument("page_size must not be negative")
  }
  let state = self.branch(branch)
  let mut transaction : TransactionState? = None
  let documents = match request.consistency_selector {
    @firestore.ListDocumentsRequest_ConsistencySelector::NotSet =>
      state.documents
    @firestore.ListDocumentsRequest_ConsistencySelector::ReadTime(read_time) => {
      validate_read_time(state, read_time)
      snapshot_at_read_time(state, read_time)
    }
    @firestore.ListDocumentsRequest_ConsistencySelector::Transaction(token) => {
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        token,
        None,
      )
      require_transaction_database(
        active_transaction,
        database_name_of_document(request.parent),
      )
      transaction = Some(active_transaction)
      snapshot
    }
  }
  let names : Array[String] = []
  let missing_names : Map[String, Bool] = Map([])
  let parent_prefix = request.parent + "/"
  let collection_prefix = if request.collection_id == "" {
    parent_prefix
  } else {
    parent_prefix + request.collection_id + "/"
  }
  for name, _document in documents {
    if request.collection_id == "" {
      if name.has_prefix(parent_prefix) &&
        name.length() > parent_prefix.length() {
        names.push(name)
      }
    } else if name.has_prefix(collection_prefix) {
      let rest = name[collection_prefix.length():].to_owned()
      if rest.length() > 0 && !rest.contains_char('/') {
        names.push(name)
      } else if request.show_missing && rest.length() > 0 {
        let missing_name = collection_prefix + first_path_segment(rest)
        if documents.get(missing_name) is None {
          add_missing_list_document(names, missing_names, missing_name)
        }
      }
    }
  }
  names.sort_by(compare_resource_names)
  if descending {
    names.rev_in_place()
  }
  let offset = parse_page_token(request.page_token)
  if offset > names.length() {
    raise invalid_argument("invalid page token")
  }
  let limit = if request.page_size == 0 {
    names.length() - offset
  } else if request.page_size > names.length() - offset {
    names.length() - offset
  } else {
    request.page_size
  }
  let end = offset + limit
  let response : @firestore.ListDocumentsResponse = Default::default()
  for i in offset..<end {
    let name = names[i]
    record_transaction_read(transaction, name)
    match documents.get(name) {
      Some(document) =>
        response.documents.push(apply_read_mask(document, request.mask))
      None =>
        if missing_names.get(name) is Some(_) {
          let missing : @firestore.Document = Default::default()
          missing.name = name
          response.documents.push(missing)
        }
    }
  }
  if end < names.length() {
    response.next_page_token = end.to_string()
  }
  match transaction {
    Some(active_transaction) =>
      active_transaction.list_reads.push(TransactionListRead::{
        parent: request.parent,
        collection_id: request.collection_id,
        show_missing: request.show_missing,
      })
    None => ()
  }
  response
}

///|
pub fn DocumentStore::batch_get_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.BatchGetDocumentsRequest,
  now_millis : Int64,
) -> Array[@firestore.BatchGetDocumentsResponse] raise {
  validate_database_name(request.database)
  validate_mask(request.mask)
  let state = self.branch(branch)
  let mut transaction : TransactionState? = None
  let mut response_transaction = b""
  let mut response_read_time = timestamp_from_unix_millis(now_millis)
  let documents = match request.consistency_selector {
    @firestore.BatchGetDocumentsRequest_ConsistencySelector::NotSet =>
      state.documents
    @firestore.BatchGetDocumentsRequest_ConsistencySelector::ReadTime(read_time) => {
      validate_read_time(state, read_time)
      response_read_time = read_time
      snapshot_at_read_time(state, read_time)
    }
    @firestore.BatchGetDocumentsRequest_ConsistencySelector::Transaction(token) => {
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        token,
        Some(now_millis),
      )
      require_transaction_database(active_transaction, request.database)
      transaction = Some(active_transaction)
      response_read_time = active_transaction.snapshot_time
      snapshot
    }
    @firestore.BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(
      options,
    ) => {
      let begin_options = match options.mode {
        @firestore.TransactionOptions_Mode::NotSet => {
          // BatchGetDocuments.new_transaction defaults to read-only, unlike
          // BeginTransaction which defaults to read-write.
          let read_only : @firestore.TransactionOptions_ReadOnly = Default::default()
          let defaulted : @firestore.TransactionOptions = Default::default()
          defaulted.mode = @firestore.TransactionOptions_Mode::ReadOnly(
            read_only,
          )
          defaulted
        }
        _ => options
      }
      let begin_request : @firestore.BeginTransactionRequest = Default::default()
      begin_request.database = request.database
      begin_request.options = Some(begin_options)
      let begun = self.begin_transaction(branch, begin_request, now_millis)
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        begun.transaction,
        Some(now_millis),
      )
      transaction = Some(active_transaction)
      response_transaction = begun.transaction
      response_read_time = active_transaction.snapshot_time
      snapshot
    }
  }
  let responses : Array[@firestore.BatchGetDocumentsResponse] = []
  let seen : Array[String] = []
  let mut first_response = true
  for name in request.documents {
    validate_document_name(name)
    require_argument(
      database_name_of_document(name) == request.database,
      "document is not a child of the requested database: " + name,
    )
    let mut duplicate = false
    for existing_name in seen {
      if existing_name == name {
        duplicate = true
        break
      }
    }
    if duplicate {
      continue
    }
    seen.push(name)
    record_transaction_read(transaction, name)
    let response : @firestore.BatchGetDocumentsResponse = Default::default()
    if first_response {
      response.transaction = response_transaction
      first_response = false
    }
    response.read_time = Some(response_read_time)
    match documents.get(name) {
      Some(document) =>
        response.result = @firestore.BatchGetDocumentsResponse_Result::Found(
          apply_read_mask(document, request.mask),
        )
      None =>
        response.result = @firestore.BatchGetDocumentsResponse_Result::Missing(
          name,
        )
    }
    responses.push(response)
  }
  if responses.length() == 0 && response_transaction.length() > 0 {
    let response : @firestore.BatchGetDocumentsResponse = Default::default()
    response.transaction = response_transaction
    response.read_time = Some(response_read_time)
    responses.push(response)
  }
  responses
}

///|
fn write_result(
  update_time : @wellknown.Timestamp?,
  transform_results : Array[@firestore.Value],
) -> @firestore.WriteResult {
  let result : @firestore.WriteResult = Default::default()
  result.update_time = update_time
  result.transform_results = transform_results
  result
}

///|
/// Apply one protobuf Write inside a branch. This is the shared write engine
/// used by the transform tests now and by Commit/BatchWrite in later issues.
pub fn DocumentStore::apply_write(
  self : DocumentStore,
  branch : String,
  write : @firestore.Write,
  now_millis : Int64,
) -> @firestore.WriteResult raise {
  let state = self.writable_branch(branch)
  match write.operation {
    @firestore.Write_Operation::Update(input) => {
      validate_document_name(input.name)
      let (updated, transform_results, changed) = update_document_in_state(
        state,
        input,
        write.update_mask,
        write.current_document,
        write.update_transforms,
        now_millis,
        self.production_strict,
      )
      ignore(changed)
      write_result(updated.update_time, transform_results)
    }
    @firestore.Write_Operation::Delete(name) => {
      validate_document_name(name)
      require_argument(
        write.update_mask is None,
        "update_mask is valid only for an update write",
      )
      require_argument(
        write.update_transforms.length() == 0,
        "update_transforms are valid only for an update write",
      )
      let existing = state.documents.get(name)
      check_precondition(write.current_document, existing)
      check_hot_document_write(self.production_strict, state, name, now_millis)
      state.documents.remove(name)
      if existing is Some(_) {
        record_document_revision(state, name, None, now_millis)
      }
      record_hot_document_write(self.production_strict, state, name, now_millis)
      write_result(None, [])
    }
    @firestore.Write_Operation::Transform(transform) => {
      validate_document_name(transform.document)
      require_argument(
        write.update_mask is None,
        "update_mask is valid only for an update write",
      )
      require_argument(
        write.update_transforms.length() == 0,
        "update_transforms are valid only for an update write",
      )
      require_argument(
        transform.field_transforms.length() > 0,
        "DocumentTransform.field_transforms must not be empty",
      )
      let existing = state.documents.get(transform.document)
      check_precondition(write.current_document, existing)
      match existing {
        Some(document) => {
          check_hot_document_write(
            self.production_strict,
            state,
            transform.document,
            now_millis,
          )
          let request_time = timestamp_from_unix_millis(now_millis)
          let updated = clone_document(document)
          let results = apply_field_transforms(
            updated,
            transform.field_transforms,
            request_time,
          )
          updated.fields = normalize_document_fields(updated.fields)
          let changed = !stored_fields_equal(updated.fields, document.fields)
          if changed {
            updated.update_time = Some(request_time)
          }
          validate_strict_document_limits(self.production_strict, updated)
          state.documents[transform.document] = clone_document(updated)
          record_document_revision(
            state,
            transform.document,
            Some(updated),
            now_millis,
          )
          record_hot_document_write(
            self.production_strict,
            state,
            transform.document,
            now_millis,
          )
          write_result(updated.update_time, results)
        }
        None => raise not_found("document not found: " + transform.document)
      }
    }
    @firestore.Write_Operation::NotSet =>
      raise invalid_argument("write operation is required")
  }
}

///|
fn validate_write_database(
  database : String,
  write : @firestore.Write,
) -> Unit raise {
  let name = match write.operation {
    @firestore.Write_Operation::Update(document) => document.name
    @firestore.Write_Operation::Delete(name) => name
    @firestore.Write_Operation::Transform(transform) => transform.document
    @firestore.Write_Operation::NotSet => ""
  }
  if name != "" {
    validate_document_name(name)
    require_argument(
      database_name_of_document(name) == database,
      "write document is not a child of the requested database: " + name,
    )
  }
}

///|
fn DocumentStore::enforce_transaction_retention(
  self : DocumentStore,
  branch : String,
) -> Unit {
  let mut count = 0
  for _key, transaction in self.transactions {
    if transaction.branch == branch {
      count = count + 1
    }
  }
  while count > max_active_transactions_per_branch {
    let mut oldest_key = ""
    let mut oldest_sequence = @int64.MAX_VALUE
    let mut found = false
    for key, transaction in self.transactions {
      if transaction.branch == branch && transaction.sequence < oldest_sequence {
        oldest_key = key
        oldest_sequence = transaction.sequence
        found = true
      }
    }
    if !found {
      return
    }
    self.transactions.remove(oldest_key)
    count = count - 1
  }
}

///|
pub fn DocumentStore::begin_transaction(
  self : DocumentStore,
  branch : String,
  request : @firestore.BeginTransactionRequest,
  now_millis : Int64,
) -> @firestore.BeginTransactionResponse raise {
  validate_database_name(request.database)
  let state = self.branch(branch)
  observe_branch_time(state, now_millis)
  let mut mode = TransactionMode::ReadWrite
  let mut snapshot_time = timestamp_from_unix_millis(now_millis)
  let snapshot_documents_empty : Map[String, @firestore.Document] = Map([])
  let mut snapshot_documents = snapshot_documents_empty
  let mut snapshot_initialized = false
  match request.options {
    None => ()
    Some(options) =>
      match options.mode {
        @firestore.TransactionOptions_Mode::NotSet => ()
        @firestore.TransactionOptions_Mode::ReadWrite(read_write) => {
          match read_write.concurrency_mode {
            @firestore.TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED
            | @firestore.TransactionOptions_ConcurrencyMode::OPTIMISTIC => ()
            @firestore.TransactionOptions_ConcurrencyMode::PESSIMISTIC =>
              raise @wire.StatusError(
                @moonrpc.Status::Unimplemented,
                "pessimistic transaction concurrency is outside CORE-005 scope",
              )
            _ => raise invalid_argument("unknown transaction concurrency mode")
          }
          ignore(read_write.retry_transaction)
        }
        @firestore.TransactionOptions_Mode::ReadOnly(read_only) => {
          mode = TransactionMode::ReadOnly
          snapshot_initialized = true
          snapshot_documents = share_documents(state.documents)
          match read_only.consistency_selector {
            @firestore.TransactionOptions_ReadOnly_ConsistencySelector::NotSet =>
              ()
            @firestore.TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(
              read_time,
            ) => {
              validate_read_time(state, read_time)
              snapshot_time = read_time
              snapshot_documents = snapshot_at_read_time(state, read_time)
            }
          }
        }
      }
  }
  state.next_transaction_id = state.next_transaction_id + 1
  let token = new_transaction_token(state.next_transaction_id, branch)
  let transaction = TransactionState::{
    database: request.database,
    branch,
    mode,
    sequence: state.next_transaction_id,
    snapshot_revision: state.revision,
    snapshot_time,
    snapshot_documents,
    snapshot_initialized,
    read_names: Map([]),
    write_names: Map([]),
    query_reads: [],
    list_reads: [],
    active: true,
  }
  self.transactions[transaction_key(token)] = transaction
  self.enforce_transaction_retention(branch)
  let response : @firestore.BeginTransactionResponse = Default::default()
  response.transaction = token
  response
}

///|
fn document_changed_since(
  state : BranchDocuments,
  name : String,
  revision : Int64,
) -> Bool {
  match state.document_revisions.get(name) {
    Some(document_revision) => document_revision > revision
    None => false
  }
}

///|
fn transaction_query_document_matches(
  query_read : TransactionQueryRead,
  name : String,
  document : @firestore.Document,
) -> Bool raise {
  if !document_matches_collection(
      name,
      query_read.parent_parts,
      query_read.selector,
    ) {
    return false
  }
  let filter_matches = match query_read.query.where_ {
    Some(filter) => eval_query_filter(document, filter)
    None => true
  }
  if !filter_matches {
    return false
  }
  make_query_entry(document, query_read.orders) is Some(_)
}

///|
fn compare_query_key_arrays(
  left : Array[@firestore.Value],
  right : Array[@firestore.Value],
  orders : Array[QueryOrderSpec],
) -> Int32 {
  for i in 0..<orders.length() {
    let mut compared = compare_values(left[i], right[i])
    if orders[i].descending {
      compared = -compared
    }
    if compared != 0 {
      return compared
    }
  }
  0
}

///|
fn transaction_query_snapshot_entries(
  query_read : TransactionQueryRead,
  transaction : TransactionState,
) -> Array[QueryEntry] raise {
  let entries : Array[QueryEntry] = []
  for name, document in transaction.snapshot_documents {
    if !document_matches_collection(
        name,
        query_read.parent_parts,
        query_read.selector,
      ) {
      continue
    }
    let matches = match query_read.query.where_ {
      Some(filter) => eval_query_filter(document, filter)
      None => true
    }
    if !matches {
      continue
    }
    match make_query_entry(document, query_read.orders) {
      Some(entry) =>
        if entry_after_start_cursor(
            entry,
            query_read.query.start_at,
            query_read.orders,
          ) &&
          entry_before_end_cursor(
            entry,
            query_read.query.end_at,
            query_read.orders,
          ) {
          entries.push(entry)
        }
      None => ()
    }
  }
  entries.sort_by((left, right) => {
    compare_query_entries(left, right, query_read.orders)
  })
  entries
}

///|
/// Compute the ordered scan prefix that can affect the originally returned
/// page. Cursor bounds are absolute query predicates, so they always narrow
/// validation. Offset and limit are relative pagination operators: when the
/// original page was full, only the prefix through the end of that page is
/// validation-critical. A short page is kept unbounded because a later
/// insertion can append to or extend the page.
fn transaction_query_conflict_window(
  query_read : TransactionQueryRead,
  transaction : TransactionState,
) -> TransactionQueryConflictWindow raise {
  let entries = transaction_query_snapshot_entries(query_read, transaction)
  match query_read.query.limit {
    Some(limit) => {
      let window_size = query_read.query.offset + limit.value.to_int()
      if limit.value > 0 && window_size > 0 && entries.length() >= window_size {
        TransactionQueryConflictWindow::{
          bounded: true,
          boundary_keys: entries[window_size - 1].keys.copy(),
        }
      } else {
        TransactionQueryConflictWindow::{ bounded: false, boundary_keys: [], }
      }
    }
    None =>
      TransactionQueryConflictWindow::{ bounded: false, boundary_keys: [], }
  }
}

///|
fn transaction_query_document_in_conflict_window(
  query_read : TransactionQueryRead,
  window : TransactionQueryConflictWindow,
  name : String,
  document : @firestore.Document,
) -> Bool raise {
  if !transaction_query_document_matches(query_read, name, document) {
    return false
  }
  match make_query_entry(document, query_read.orders) {
    Some(entry) => {
      if !entry_after_start_cursor(
          entry,
          query_read.query.start_at,
          query_read.orders,
        ) ||
        !entry_before_end_cursor(
          entry,
          query_read.query.end_at,
          query_read.orders,
        ) {
        return false
      }
      if !window.bounded {
        return true
      }
      compare_query_key_arrays(
        entry.keys,
        window.boundary_keys,
        query_read.orders,
      ) <=
      0
    }
    None => false
  }
}

///|
fn transaction_query_optional_document_in_conflict_window(
  query_read : TransactionQueryRead,
  window : TransactionQueryConflictWindow,
  name : String,
  document : @firestore.Document?,
) -> Bool raise {
  match document {
    Some(value) =>
      transaction_query_document_in_conflict_window(
        query_read, window, name, value,
      )
    None => false
  }
}

///|
fn transaction_query_endpoint_conflicts(
  query_read : TransactionQueryRead,
  window : TransactionQueryConflictWindow,
  name : String,
  before : @firestore.Document?,
  after : @firestore.Document?,
) -> Bool raise {
  transaction_query_optional_document_in_conflict_window(
    query_read, window, name, before,
  ) ||
  transaction_query_optional_document_in_conflict_window(
    query_read, window, name, after,
  )
}

///|
fn transaction_list_document_matches(
  list_read : TransactionListRead,
  name : String,
) -> Bool {
  let parent_prefix = list_read.parent + "/"
  if !name.has_prefix(parent_prefix) || name.length() <= parent_prefix.length() {
    return false
  }
  if list_read.collection_id == "" {
    return true
  }
  let collection_prefix = parent_prefix + list_read.collection_id + "/"
  if !name.has_prefix(collection_prefix) {
    return false
  }
  let rest = name[collection_prefix.length():].to_owned()
  if rest.length() == 0 {
    return false
  }
  if !rest.contains_char('/') {
    return true
  }
  list_read.show_missing
}

///|
fn transaction_list_revision_conflicts(
  state : BranchDocuments,
  transaction : TransactionState,
) -> Bool {
  for name, revision in state.document_revisions {
    if revision <= transaction.snapshot_revision {
      continue
    }
    for list_read in transaction.list_reads {
      if transaction_list_document_matches(list_read, name) {
        return true
      }
    }
  }
  false
}

///|
fn transaction_query_revision_conflicts(
  state : BranchDocuments,
  transaction : TransactionState,
) -> Bool raise {
  let windows : Array[TransactionQueryConflictWindow] = []
  for query_read in transaction.query_reads {
    windows.push(transaction_query_conflict_window(query_read, transaction))
  }
  for name, revision in state.document_revisions {
    if revision <= transaction.snapshot_revision {
      continue
    }
    for i in 0..<transaction.query_reads.length() {
      let query_read = transaction.query_reads[i]
      if !document_matches_collection(
          name,
          query_read.parent_parts,
          query_read.selector,
        ) {
        continue
      }
      let before = transaction.snapshot_documents.get(name)
      let after = state.documents.get(name)
      let mut found_post_snapshot_revision = false
      match state.history.get(name) {
        Some(revisions) =>
          for document_revision in revisions {
            if document_revision.revision <= transaction.snapshot_revision {
              continue
            }
            found_post_snapshot_revision = true
            if transaction_query_optional_document_in_conflict_window(
                query_read,
                windows[i],
                name,
                before,
              ) ||
              transaction_query_optional_document_in_conflict_window(
                query_read,
                windows[i],
                name,
                document_revision.document,
              ) {
              return true
            }
          }
        None => ()
      }
      if !found_post_snapshot_revision &&
        transaction_query_endpoint_conflicts(
          query_read,
          windows[i],
          name,
          before,
          after,
        ) {
        return true
      }
    }
  }
  false
}

///|
fn transaction_has_conflict(
  state : BranchDocuments,
  transaction : TransactionState,
) -> Bool raise {
  for name, _ in transaction.read_names {
    if document_changed_since(state, name, transaction.snapshot_revision) {
      return true
    }
  }
  for name, _ in transaction.write_names {
    if document_changed_since(state, name, transaction.snapshot_revision) {
      return true
    }
  }
  transaction_list_revision_conflicts(state, transaction) ||
  transaction_query_revision_conflicts(state, transaction)
}

///|
fn adopt_working_branch(
  state : BranchDocuments,
  working_state : BranchDocuments,
) -> Unit {
  state.documents = working_state.documents
  state.next_auto_id = working_state.next_auto_id
  state.revision = working_state.revision
  state.document_revisions = working_state.document_revisions
  state.history = working_state.history
  state.rng_state = working_state.rng_state
  state.clock_millis = working_state.clock_millis
  state.next_transaction_id = working_state.next_transaction_id
  state.fault_rng_state = working_state.fault_rng_state
  state.fault_rules = working_state.fault_rules
  state.fault_hits = working_state.fault_hits
  state.hot_write_times = working_state.hot_write_times
  state.composite_indexes = working_state.composite_indexes
}

///|
fn DocumentStore::commit_transaction(
  self : DocumentStore,
  branch : String,
  request : @firestore.CommitRequest,
  now_millis : Int64,
) -> @firestore.CommitResponse raise {
  if branch == "main" && self.main_frozen {
    raise frozen_main_error()
  }
  let transaction = self.require_transaction(branch, request.transaction)
  require_transaction_database(transaction, request.database)
  match transaction.mode {
    TransactionMode::ReadWrite => ()
    TransactionMode::ReadOnly =>
      raise invalid_argument("read-only transactions cannot commit writes")
  }
  for write in request.writes {
    validate_write_database(request.database, write)
    let name = write_document_name(write)
    require_argument(name != "", "write operation is required")
    transaction.write_names[name] = true
  }
  let state = self.branch(branch)
  if transaction_has_conflict(state, transaction) {
    transaction.active = false
    self.transactions.remove(transaction_key(request.transaction))
    raise aborted(
      "transaction aborted because a read or written document changed after the transaction snapshot",
    )
  }
  transaction.active = false
  self.transactions.remove(transaction_key(request.transaction))
  let working_state = clone_branch(state)
  let working = DocumentStore::new()
  working.production_strict = self.production_strict
  working.branches[branch] = working_state
  let results : Array[@firestore.WriteResult] = []
  for write in request.writes {
    results.push(working.apply_write(branch, write, now_millis))
  }
  adopt_working_branch(state, working_state)
  let response : @firestore.CommitResponse = Default::default()
  response.write_results = results
  response.commit_time = Some(timestamp_from_unix_millis(now_millis))
  response
}

///|
pub fn DocumentStore::rollback_transaction(
  self : DocumentStore,
  branch : String,
  request : @firestore.RollbackRequest,
) -> Unit raise {
  validate_database_name(request.database)
  let transaction = self.require_transaction(branch, request.transaction)
  require_transaction_database(transaction, request.database)
  transaction.active = false
  self.transactions.remove(transaction_key(request.transaction))
}

///|
/// Apply a non-transactional Commit atomically. Transactional Commit uses
/// optimistic conflict detection against every document read or written after
/// the transaction snapshot. Read-write snapshots are materialized at the
/// first transactional read; a transaction with no reads uses its Begin
/// revision so blind write-write conflicts remain visible.
pub fn DocumentStore::commit_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.CommitRequest,
  now_millis : Int64,
) -> @firestore.CommitResponse raise {
  validate_database_name(request.database)
  if branch == "main" && self.main_frozen {
    raise frozen_main_error()
  }
  if request.transaction.length() > 0 {
    return self.commit_transaction(branch, request, now_millis)
  }
  require_argument(
    request.writes.length() > 0,
    "CommitRequest.writes must not be empty",
  )
  let state = self.branch(branch)
  let working_state = clone_branch(state)
  let working = DocumentStore::new()
  working.production_strict = self.production_strict
  working.branches[branch] = working_state
  let results : Array[@firestore.WriteResult] = []
  for write in request.writes {
    validate_write_database(request.database, write)
    results.push(working.apply_write(branch, write, now_millis))
  }
  adopt_working_branch(state, working_state)
  let response : @firestore.CommitResponse = Default::default()
  response.write_results = results
  response.commit_time = Some(timestamp_from_unix_millis(now_millis))
  response
}

///|
pub let get_document_path : String = "/google.firestore.v1.Firestore/GetDocument"

///|
pub let create_document_path : String = "/google.firestore.v1.Firestore/CreateDocument"

///|
pub let update_document_path : String = "/google.firestore.v1.Firestore/UpdateDocument"

///|
pub let delete_document_path : String = "/google.firestore.v1.Firestore/DeleteDocument"

///|
pub let batch_get_documents_path : String = "/google.firestore.v1.Firestore/BatchGetDocuments"

///|
pub let commit_path : String = "/google.firestore.v1.Firestore/Commit"

///|
pub let begin_transaction_path : String = "/google.firestore.v1.Firestore/BeginTransaction"

///|
pub let rollback_path : String = "/google.firestore.v1.Firestore/Rollback"

///|
pub let list_documents_path : String = "/google.firestore.v1.Firestore/ListDocuments"

///|
pub let run_query_path : String = "/google.firestore.v1.Firestore/RunQuery"

///|
/// Dispatch one unary request payload. BatchGetDocuments is server-streaming,
/// so every dispatch returns the response messages to write before OK.
pub fn dispatch_document_rpc(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  now_millis : Int64,
) -> Array[Bytes] raise {
  if path == get_document_path {
    let request = decode_get_document_request(payload)
    let response = store.get_document(branch, request)
    [encode_document(response)]
  } else if path == create_document_path {
    let request = decode_create_document_request(payload)
    let response = store.create_document(branch, request, now_millis)
    [encode_document(response)]
  } else if path == update_document_path {
    let request = decode_update_document_request(payload)
    let response = store.update_document(branch, request, now_millis)
    [encode_document(response)]
  } else if path == delete_document_path {
    let request = decode_delete_document_request(payload)
    store.delete_document(branch, request, now_millis)
    [b""]
  } else if path == batch_get_documents_path {
    let request = decode_batch_get_documents_request(payload)
    let responses = store.batch_get_documents(branch, request, now_millis)
    let encoded : Array[Bytes] = []
    for response in responses {
      encoded.push(encode_batch_get_documents_response(response))
    }
    encoded
  } else if path == commit_path {
    let request = decode_commit_request(payload)
    let response = store.commit_documents(branch, request, now_millis)
    [encode_commit_response(response)]
  } else if path == begin_transaction_path {
    let request = decode_begin_transaction_request(payload)
    let response = store.begin_transaction(branch, request, now_millis)
    [encode_begin_transaction_response(response)]
  } else if path == rollback_path {
    let request = decode_rollback_request(payload)
    store.rollback_transaction(branch, request)
    [b""]
  } else if path == list_documents_path {
    let request = decode_list_documents_request(payload)
    let response = store.list_documents(branch, request)
    [encode_list_documents_response(response)]
  } else if path == write_stream_path {
    let request = decode_write_stream_request(payload)
    let response = store.apply_write_stream_request(branch, request, now_millis)
    [encode_stream_proto(response)]
  } else {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "Firestore RPC is implemented by CORE-005 and later issues: " + path,
    )
  }
}

///|
/// Async dispatch used by worker processes. RunQuery copies a lightweight
/// snapshot first, then scans/filters/encodes in bounded chunks and yields
/// between chunks to reduce head-of-line blocking in the worker event loop.
pub async fn dispatch_document_rpc_async(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  now_millis : Int64,
) -> Array[Bytes] {
  if branch_control_path(path) {
    return dispatch_branch_control_rpc(store, branch, path, payload)
  }
  if path != run_query_path {
    return dispatch_document_rpc(store, branch, path, payload, now_millis)
  }
  let request = decode_run_query_request(payload)
  let responses = store.run_query(branch, request, now_millis)
  let encoded : Array[Bytes] = []
  let mut count = 0
  for response in responses {
    encoded.push(encode_run_query_response(response))
    count += 1
    if count % query_scan_chunk == 0 {
      @async.sleep(0)
    }
  }
  encoded
}
