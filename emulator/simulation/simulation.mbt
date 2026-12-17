///|
/// Branch-scoped deterministic simulation primitives: virtual time, seeded
/// randomness, operation-log recording, serialization, and replay.

///|
pub let debug_echo_path : String = "/firestore.emulator.Debug/Echo"

///|
pub let advance_virtual_clock_path : String = "/firestore.emulator.Debug/AdvanceVirtualClock"

///|
pub let get_operation_log_path : String = "/firestore.emulator.Debug/GetOperationLog"

///|
pub let replay_operation_log_path : String = "/firestore.emulator.Debug/ReplayOperationLog"

///|
pub let get_branch_state_path : String = "/firestore.emulator.Debug/GetBranchState"

///|
pub let get_main_replication_state_path : String = "/firestore.emulator.Debug/GetMainReplicationState"

///|
pub let replay_main_baseline_path : String = "/firestore.emulator.Debug/ReplayMainBaseline"

///|
pub let configure_delivery_path : String = "/firestore.emulator.Debug/ConfigureDelivery"

///|
pub let get_delivery_state_path : String = "/firestore.emulator.Debug/GetDeliveryState"

///|
pub let process_delivery_path : String = "/firestore.emulator.Debug/ProcessDelivery"

///|
fn tick_branch_clock(self : DocumentStore, branch : String) -> Int64 {
  let state = self.branch(branch)
  state.clock_millis = state.clock_millis + 1L
  state.clock_millis
}

///|
pub fn branch_clock_millis(self : DocumentStore, branch : String) -> Int64 {
  self.branch(branch).clock_millis
}

///|
pub fn advance_branch_clock(
  self : DocumentStore,
  branch : String,
  delta_millis : Int64,
) -> Int64 raise {
  require_argument(
    delta_millis >= 0L,
    "virtual clock delta must not be negative",
  )
  let state = self.branch(branch)
  require_argument(
    state.clock_millis <= @int64.MAX_VALUE - delta_millis,
    "virtual clock advance overflows Int64",
  )
  state.clock_millis = state.clock_millis + delta_millis
  state.clock_millis
}

///|

///|
pub fn operation_log(self : DocumentStore, branch : String) -> OperationLog {
  let state = self.branch(branch)
  OperationLog::{
    branch,
    seed: state.initial_seed,
    initial_clock_millis: simulation_initial_clock_millis(),
    baseline_kind: state.replay_baseline_kind,
    baseline_fingerprint: state.replay_baseline_fingerprint,
    baseline_snapshot: state.replay_baseline_snapshot,
    entries: copy_entries(state.operation_log),
  }
}

///|
pub fn main_baseline_fingerprint(self : DocumentStore) -> String {
  branch_baseline_fingerprint(self.branch("main"))
}

///|
pub fn encode_branch_state(
  self : DocumentStore,
  branch : String,
) -> Bytes raise {
  let state = self.branch(branch)
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSESTATE07"[:])
  sim_write_len_string(buf, branch)
  buf.write_int64_be(state.clock_millis)
  buf.write_int64_be(state.rng_state)
  buf.write_int64_be(state.next_auto_id)
  buf.write_int64_be(state.next_transaction_id)
  buf.write_int64_be(state.revision)
  buf.write_byte(if state.copy_on_write { b'\x01' } else { b'\x00' })
  match state.pitr_enabled_at_millis {
    Some(enabled_at) => {
      buf.write_byte(b'\x01')
      buf.write_int64_be(enabled_at)
    }
    None => buf.write_byte(b'\x00')
  }
  buf.write_int64_be(state.fault_rng_state)
  buf.write_int_be(state.fault_hits.length())
  for hits in state.fault_hits {
    buf.write_int64_be(hits)
  }

  let hot_write_names = sorted_string_keys(state.hot_write_times)
  buf.write_int_be(hot_write_names.length())
  for name in hot_write_names {
    sim_write_len_string(buf, name)
    let times = state.hot_write_times[name]
    buf.write_int_be(times.length())
    for time in times {
      buf.write_int64_be(time)
    }
  }

  let index_names = sorted_string_keys(state.composite_indexes)
  buf.write_int_be(index_names.length())
  for name in index_names {
    encode_composite_index_state(buf, name, state.composite_indexes[name])
  }

  let ttl_collections = sorted_string_keys(state.ttl_policies)
  buf.write_int_be(ttl_collections.length())
  for collection_id in ttl_collections {
    sim_write_len_string(buf, collection_id)
    sim_write_len_string(buf, state.ttl_policies[collection_id])
  }

  let document_names = sorted_string_keys(state.documents)
  buf.write_int_be(document_names.length())
  for name in document_names {
    sim_write_len_string(buf, name)
    sim_write_len_bytes(
      buf,
      encode_canonical_simulation_document(state.documents[name]),
    )
  }

  let revision_names = sorted_string_keys(state.document_revisions)
  buf.write_int_be(revision_names.length())
  for name in revision_names {
    sim_write_len_string(buf, name)
    buf.write_int64_be(state.document_revisions[name])
  }

  let history_names = sorted_string_keys(state.history)
  buf.write_int_be(history_names.length())
  for name in history_names {
    sim_write_len_string(buf, name)
    let revisions = state.history[name]
    buf.write_int_be(revisions.length())
    for revision in revisions {
      buf.write_int64_be(revision.revision)
      buf.write_int64_be(revision.timestamp.seconds)
      buf.write_int_be(revision.timestamp.nanos)
      encode_optional_document(buf, revision.document)
    }
  }

  let transaction_keys : Array[String] = []
  for key, transaction in self.transactions {
    if transaction.branch == branch {
      transaction_keys.push(key)
    }
  }
  transaction_keys.sort_by(compare_plain_strings)
  buf.write_int_be(transaction_keys.length())
  for key in transaction_keys {
    let transaction = self.transactions[key]
    sim_write_len_string(buf, key)
    sim_write_len_string(buf, transaction.database)
    buf.write_byte(
      match transaction.mode {
        TransactionMode::ReadWrite => b'\x00'
        TransactionMode::ReadOnly => b'\x01'
      },
    )
    buf.write_int64_be(transaction.sequence)
    buf.write_byte(
      if transaction.snapshot_initialized {
        b'\x01'
      } else {
        b'\x00'
      },
    )
    buf.write_int64_be(transaction.snapshot_revision)
    buf.write_int64_be(transaction.snapshot_time.seconds)
    buf.write_int_be(transaction.snapshot_time.nanos)
    buf.write_byte(if transaction.active { b'\x01' } else { b'\x00' })

    let snapshot_names = sorted_string_keys(transaction.snapshot_documents)
    buf.write_int_be(snapshot_names.length())
    for name in snapshot_names {
      sim_write_len_string(buf, name)
      sim_write_len_bytes(
        buf,
        encode_canonical_simulation_document(
          transaction.snapshot_documents[name],
        ),
      )
    }

    let read_names = sorted_string_keys(transaction.read_names)
    buf.write_int_be(read_names.length())
    for name in read_names {
      sim_write_len_string(buf, name)
    }
    let write_names = sorted_string_keys(transaction.write_names)
    buf.write_int_be(write_names.length())
    for name in write_names {
      sim_write_len_string(buf, name)
    }

    buf.write_int_be(transaction.list_reads.length())
    for list_read in transaction.list_reads {
      sim_write_len_string(buf, list_read.parent)
      sim_write_len_string(buf, list_read.collection_id)
      buf.write_byte(if list_read.show_missing { b'\x01' } else { b'\x00' })
    }

    buf.write_int_be(transaction.query_reads.length())
    for query_read in transaction.query_reads {
      buf.write_int_be(query_read.parent_parts.length())
      for part in query_read.parent_parts {
        sim_write_len_string(buf, part)
      }
      sim_write_len_string(buf, query_read.selector.collection_id)
      buf.write_byte(
        if query_read.selector.all_descendants {
          b'\x01'
        } else {
          b'\x00'
        },
      )
      buf.write_int_be(query_read.orders.length())
      for order in query_read.orders {
        sim_write_len_string(buf, order.field_path)
        buf.write_byte(if order.descending { b'\x01' } else { b'\x00' })
      }
      let encoded_query = @buffer.Buffer()
      @protobuf.Write::write(query_read.query, encoded_query)
      sim_write_len_bytes(buf, encoded_query.to_bytes())
    }
  }
  buf.to_bytes()
}

///|
fn decode_clock_delta(payload : Bytes) -> Int64 raise {
  require_argument(
    payload.length() == 8,
    "AdvanceVirtualClock payload must be 8 bytes",
  )
  let mut value = 0L
  for i in 0..<8 {
    value = value * 256L + payload[i].to_int().to_int64()
  }
  value
}

///|
fn encode_clock_value(value : Int64) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_int64_be(value)
  buf.to_bytes()
}

///|
pub fn should_record_operation(path : String) -> Bool {
  (
    !branch_control_path(path) ||
    index_control_path(path) ||
    ttl_control_path(path)
  ) &&
  path != get_operation_log_path &&
  path != replay_operation_log_path &&
  path != get_branch_state_path &&
  path != get_main_replication_state_path &&
  path != replay_main_baseline_path &&
  path != get_delivery_state_path &&
  path != process_delivery_path &&
  path != export_main_path &&
  path != debug_echo_path
}

///|
fn reset_branch_for_replay(
  store : DocumentStore,
  branch : String,
  seed : Int64,
  log : OperationLog,
) -> Unit raise {
  require_argument(branch != "main", "main seed replay is not supported")
  let branch_fault_rules = match store.branches.get(branch) {
    Some(current) => current.fault_rules.copy()
    None => []
  }
  let fault_rule_count = store.fault_rules.length() +
    branch_fault_rules.length()
  let state = match log.baseline_kind {
    OperationLogBaselineKind::Main => {
      require_argument(
        log.baseline_snapshot.length() == 0,
        "operation log baseline mismatch: main baseline must not embed a snapshot",
      )
      let actual_baseline = main_baseline_fingerprint(store)
      require_argument(
        actual_baseline == log.baseline_fingerprint,
        "operation log baseline mismatch: log requires " +
        log.baseline_fingerprint +
        ", current main baseline is " +
        actual_baseline,
      )
      let main_state = store.branch("main")
      BranchDocuments::{
        documents: main_state.documents,
        next_auto_id: main_state.next_auto_id,
        revision: main_state.revision,
        document_revisions: main_state.document_revisions,
        history: main_state.history,
        copy_on_write: true,
        rng_state: seed,
        initial_seed: seed,
        clock_millis: simulation_initial_clock_millis(),
        pitr_enabled_at_millis: None,
        next_transaction_id: 0L,
        operation_log: [],
        replaying_operation_log: false,
        fault_rng_state: fault_rng_state_from_seed(seed),
        fault_rules: branch_fault_rules.copy(),
        fault_hits: fault_initial_hits(fault_rule_count),
        hot_write_times: Map([]),
        composite_indexes: inherit_composite_indexes(
          main_state.composite_indexes,
          simulation_initial_clock_millis(),
        ),
        ttl_policies: main_state.ttl_policies,
        rpc_lock: @async.Mutex::Mutex(),
        replay_baseline_kind: log.baseline_kind,
        replay_baseline_fingerprint: log.baseline_fingerprint,
        replay_baseline_snapshot: log.baseline_snapshot,
      }
    }
    OperationLogBaselineKind::MutableParent => {
      require_argument(
        log.baseline_snapshot.length() > 0,
        "operation log baseline mismatch: mutable-parent baseline snapshot is missing",
      )
      let decoded = decode_replay_baseline_state(
        log.baseline_snapshot,
        seed,
        store.fault_rules.length(),
        branch_fault_rules,
        log.baseline_fingerprint,
      )
      let actual_baseline = replay_baseline_snapshot_fingerprint(
        log.baseline_snapshot,
      )
      require_argument(
        actual_baseline == log.baseline_fingerprint,
        "operation log baseline mismatch: log requires " +
        log.baseline_fingerprint +
        ", embedded mutable-parent baseline is " +
        actual_baseline,
      )
      decoded
    }
  }
  state.pitr_enabled_at_millis = None
  match store.branches.get(branch) {
    Some(current) => state.rpc_lock = current.rpc_lock
    None => ()
  }
  store.branches[branch] = state
  store.reset_delivery_state_for_replay(branch)
}

///|
fn clear_operation_log_replay(state : BranchDocuments) -> Unit {
  state.replaying_operation_log = false
}

///|
/// Reinstall successful ConfigureDelivery inputs after recovery replay has
/// reset volatile delivery state.
fn install_replayed_delivery_subscriptions(
  store : DocumentStore,
  branch : String,
  entries : Array[OperationLogEntry],
  delivery_active : Bool,
) -> Unit raise {
  if !delivery_active {
    return
  }
  for entry in entries {
    if entry.path == configure_delivery_path && entry.status == 0 {
      let text = @utf8.decode(entry.payload[:]) catch {
        _ =>
          raise invalid_argument(
            "replayed ConfigureDelivery payload must be UTF-8 JSON",
          )
      }
      store.configure_delivery_subscription(
        branch,
        @delivery.parse_delivery_subscription(text),
      )
    }
  }
}

///|
/// Restore main from the worker's captured post-import baseline and replay the
/// router-owned seed operation journal. The journal is authoritative once the
/// router accepts a replicated main RPC; replaying it is the recovery mechanism
/// for crashed or diverged replicas. Entries are intentionally recorded again
/// so the rebuilt worker has the same subsequent main operation log shape as
/// its replicas.
async fn replay_main_baseline_log(
  self : DocumentStore,
  log : OperationLog,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
  recovery_live_tail~ : Bool = false,
) -> Unit {
  require_argument(
    log.branch == "main",
    "main baseline log branch must be main",
  )
  require_argument(
    log.initial_clock_millis == simulation_initial_clock_millis(),
    "main baseline log initial clock does not match this emulator",
  )
  let was_frozen = self.main_frozen
  self.reset_main_to_seed_baseline()
  self.reset_delivery_state_for_replay("main")
  defer self.set_main_frozen(was_frozen)
  let replay_state = self.branch("main")
  replay_state.replaying_operation_log = true
  defer clear_operation_log_replay(replay_state)
  let replayed : Array[OperationLogEntry] = []
  for index, entry in log.entries {
    let live_tail_entry = recovery_live_tail &&
      index == log.entries.length() - 1
    if recovery_replay && live_tail_entry {
      install_replayed_delivery_subscriptions(
        self, "main", replayed, delivery_active,
      )
    }
    let historical_recovery = recovery_replay && !live_tail_entry
    replayed.push(
      execute_simulation_rpc_unlocked(
        self,
        "main",
        entry.path,
        entry.payload,
        delivery_active~,
        recovery_replay=historical_recovery,
      ),
    )
  }
  replay_state.operation_log = copy_entries(replayed)
  if recovery_replay {
    install_replayed_delivery_subscriptions(
      self, "main", replayed, delivery_active,
    )
  }
}

///|
/// Replay a branch operation log from its recorded baseline. Main-baseline logs
/// use the current frozen main state after fingerprint validation; mutable-parent
/// logs use the exact creation/reset-time snapshot embedded in the log. The
/// replayed outcomes become the branch's new in-memory operation log.
pub async fn replay_operation_log(
  self : DocumentStore,
  log : OperationLog,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
  recovery_live_tail~ : Bool = false,
) -> Array[OperationLogEntry] {
  require_argument(
    log.initial_clock_millis == simulation_initial_clock_millis(),
    "operation log initial clock does not match this emulator",
  )
  require_argument(log.seed > 0L, "operation log seed must be positive")
  reset_branch_for_replay(self, log.branch, log.seed, log)
  let replay_state = self.branch(log.branch)
  replay_state.replaying_operation_log = true
  defer clear_operation_log_replay(replay_state)
  let replayed : Array[OperationLogEntry] = []
  for index, entry in log.entries {
    let live_tail_entry = recovery_live_tail &&
      index == log.entries.length() - 1
    if recovery_replay && live_tail_entry {
      install_replayed_delivery_subscriptions(
        self,
        log.branch,
        replayed,
        delivery_active,
      )
    }
    let historical_recovery = recovery_replay && !live_tail_entry
    replayed.push(
      execute_simulation_rpc_unlocked(
        self,
        log.branch,
        entry.path,
        entry.payload,
        delivery_active~,
        recovery_replay=historical_recovery,
      ),
    )
  }
  replay_state.operation_log = copy_entries(replayed)
  if recovery_replay {
    install_replayed_delivery_subscriptions(
      self,
      log.branch,
      replayed,
      delivery_active,
    )
  }
  replayed
}

///|
async fn execute_simulation_payload(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
  recovery_live_tail~ : Bool = false,
) -> Array[Bytes] {
  if branch_control_path(path) {
    if path == set_pitr_config_path &&
      store.branch(branch).replaying_operation_log {
      let request : PitrConfig = decode_control_message(payload)
      store.apply_replayed_pitr_transition(branch, request.enabled)
      let response = PitrConfig::{ enabled: request.enabled, }
      return [encode_control_message(response)]
    }
    return dispatch_branch_control_rpc(store, branch, path, payload)
  }
  if path == configure_delivery_path {
    let text = @utf8.decode(payload[:]) catch {
      _ =>
        raise invalid_argument(
          "ConfigureDelivery payload must be a UTF-8 JSON object",
        )
    }
    let subscription = @delivery.parse_delivery_subscription(text)
    if delivery_active && !recovery_replay {
      store.configure_delivery_subscription(branch, subscription)
    }
    return [@utf8.encode("{\"ok\":true}")]
  }
  if path == get_delivery_state_path {
    return [
      @utf8.encode(
        @delivery.encode_delivery_state_json(store.delivery_state(branch)),
      ),
    ]
  }
  if path == process_delivery_path {
    let state = store.delivery_state(branch)
    @delivery.process_due_deliveries(state, branch_clock_millis(store, branch))
    return [@utf8.encode(@delivery.encode_delivery_state_json(state))]
  }
  if path == get_main_replication_state_path {
    require_argument(
      branch == "main",
      "GetMainReplicationState must run on the main branch",
    )
    let state = store.branch("main")
    let encoded = @buffer.Buffer()
    encoded.write_bytesview(encode_branch_state(store, "main")[:])
    encoded.write_int64_be(state.operation_log.length().to_int64())
    return [encoded.to_bytes()]
  }
  if path == replay_main_baseline_path {
    require_argument(
      branch == "main",
      "ReplayMainBaseline must run on the main branch",
    )
    let log = decode_operation_log(payload)
    replay_main_baseline_log(
      store,
      log,
      delivery_active~,
      recovery_replay~,
      recovery_live_tail~,
    )
    return [encode_branch_state(store, "main")]
  }
  if path == get_operation_log_path {
    return [encode_operation_log(operation_log(store, branch))]
  }
  if path == get_branch_state_path {
    return [encode_branch_state(store, branch)]
  }
  if path == replay_operation_log_path {
    let log = decode_operation_log(payload)
    require_argument(
      log.branch == branch,
      "ReplayOperationLog metadata branch must match the log branch",
    )
    let replayed = replay_operation_log(
      store,
      log,
      delivery_active~,
      recovery_replay~,
      recovery_live_tail~,
    )
    return [
      encode_operation_log(OperationLog::{
        branch: log.branch,
        seed: log.seed,
        initial_clock_millis: log.initial_clock_millis,
        baseline_kind: log.baseline_kind,
        baseline_fingerprint: log.baseline_fingerprint,
        baseline_snapshot: log.baseline_snapshot,
        entries: replayed,
      }),
    ]
  }
  if path == export_main_path {
    require_argument(branch == "main", "ExportMain must run on the main branch")
    let output_dir = @utf8.decode(payload[:]) catch {
      _ =>
        raise invalid_argument(
          "ExportMain payload must be a UTF-8 directory path",
        )
    }
    let count = export_frozen_main(store, output_dir)
    return [
      @utf8.encode("documents=" + count.to_string() + " path=" + output_dir),
    ]
  }
  if path == advance_virtual_clock_path {
    let delta = decode_clock_delta(payload)
    let now = advance_branch_clock(store, branch, delta)
    cleanup_strict_ttl_documents(
      store.production_strict,
      store.branch(branch),
      now,
    )
    @delivery.process_due_deliveries(store.delivery_state(branch), now)
    return [encode_clock_value(now)]
  }
  let mut now = tick_branch_clock(store, branch)
  if path.has_prefix("/google.firestore.v1.Firestore/") {
    cleanup_strict_ttl_documents(
      store.production_strict,
      store.branch(branch),
      now,
    )
  }
  @delivery.process_due_deliveries(store.delivery_state(branch), now)
  let mut after_commit_message : String? = None
  let mut crash_after_commit = false
  let branch_fault_rule_count = store.branch(branch).fault_rules.length()
  if (store.fault_rules.length() > 0 || branch_fault_rule_count > 0) &&
    path.has_prefix("/google.firestore.v1.Firestore/") {
    let context = decode_fault_request_context(store, branch, path, payload)
    match triggered_fault_rule(store, branch, context) {
      Some((_, rule)) => {
        if rule.delay_millis > 0 {
          now = advance_branch_clock(
            store,
            branch,
            rule.delay_millis.to_int64(),
          )
        }
        match rule.action {
          FaultAction::AbortRpc
          | FaultAction::UnavailableRpc
          | FaultAction::DeadlineExceededRpc =>
            raise fault_status_error(rule.action, rule.message)
          FaultAction::Disconnect => raise FaultDisconnect
          FaultAction::FailBeforeCommit =>
            raise fault_before_commit_error(rule.message)
          FaultAction::FailAfterCommit =>
            after_commit_message = Some(rule.message)
          FaultAction::CrashAfterCommit => crash_after_commit = true
          FaultAction::VirtualDelay => ()
        }
      }
      None => ()
    }
  }
  let responses = dispatch_document_rpc_async(store, branch, path, payload, now)
  if crash_after_commit {
    raise FaultCrashAfterCommit
  }
  match after_commit_message {
    Some(message) => raise fault_after_commit_error(message)
    None => ()
  }
  responses
}

///|
async fn execute_simulation_rpc_unlocked(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
  recovery_live_tail~ : Bool = false,
) -> OperationLogEntry {
  let mut status = 0
  let mut error_message = ""
  let responses = execute_simulation_payload(
    store,
    branch,
    path,
    payload,
    delivery_active~,
    recovery_replay~,
    recovery_live_tail~,
  ) catch {
    FaultCrashAfterCommit => raise FaultCrashAfterCommit
    FaultDisconnect => {
      status = fault_disconnect_status
      error_message = "injected connection disconnect"
      []
    }
    @wire.StatusError(error_status, message) => {
      status = error_status.code()
      error_message = message
      []
    }
    error => {
      status = status_internal()
      error_message = "internal Firestore dispatch error: \{error}"
      []
    }
  }
  let outcome = OperationLogEntry::{
    path,
    payload,
    status,
    message: error_message,
    responses,
  }
  if should_record_operation(path) &&
    !store.branch(branch).replaying_operation_log {
    store.branch(branch).operation_log.push(outcome)
  }
  outcome
}

///|
fn control_parent_for_lock(path : String, payload : Bytes) -> String? {
  if path != create_branch_path && path != reset_branch_path {
    return None
  }
  try {
    let info : BranchInfo = decode_control_message(payload)
    if info.parent_branch == "" {
      Some("main")
    } else {
      Some(info.parent_branch)
    }
  } catch {
    _ => None
  }
}

///|
/// Execute one RPC under the branch simulation context and return its complete
/// outcome, including error status. Branch RPCs are serialized even when query
/// encoding yields inside the worker event loop, making operation-log order the
/// same as state mutation order. Mutating simulation operations are appended to
/// the branch operation log unless the store is currently replaying one.
pub async fn execute_simulation_rpc_async(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  delivery_active~ : Bool = true,
  recovery_replay~ : Bool = false,
  recovery_live_tail~ : Bool = false,
) -> OperationLogEntry {
  if branch_control_path(path) {
    let locks : Array[@async.Mutex] = []
    match store.branches.get(branch) {
      Some(state) => locks.push(state.rpc_lock)
      None => ()
    }
    match control_parent_for_lock(path, payload) {
      Some(parent) =>
        if parent != branch {
          match store.branches.get(parent) {
            Some(parent_state) => locks.push(parent_state.rpc_lock)
            None => ()
          }
        }
      None => ()
    }
    for lock in locks {
      lock.acquire()
    }
    defer (for lock in locks {
      lock.release()
    })
    return execute_simulation_rpc_unlocked(
      store,
      branch,
      path,
      payload,
      delivery_active~,
      recovery_replay~,
      recovery_live_tail~,
    )
  }
  let lock = store.branch(branch).rpc_lock
  lock.acquire()
  defer lock.release()
  execute_simulation_rpc_unlocked(
    store,
    branch,
    path,
    payload,
    delivery_active~,
    recovery_replay~,
    recovery_live_tail~,
  )
}
