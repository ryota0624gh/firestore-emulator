///|
/// Internal mutable state shared by the document store and feature packages.

///|
pub(all) struct DocumentRevision {
  revision : Int64
  timestamp : @wellknown.Timestamp
  document : @firestore.Document?
}

///|
pub(all) struct CompositeIndexState {
  collection_id : String
  all_descendants : Bool
  fields : Array[CompositeIndexField]
  ready_millis : Int64
}

///|
pub(all) struct BranchDocuments {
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
  mut ttl_policies : Map[String, String]
  mut rpc_lock : @async.Mutex
  mut replay_baseline_kind : OperationLogBaselineKind
  mut replay_baseline_fingerprint : String
  mut replay_baseline_snapshot : Bytes
}

///|
pub(all) enum TransactionMode {
  ReadWrite
  ReadOnly
}

///|
pub(all) struct TransactionQueryRead {
  parent_parts : Array[String]
  selector : @firestore.StructuredQuery_CollectionSelector
  query : @firestore.StructuredQuery
  orders : Array[QueryOrderSpec]
}

///|
pub(all) struct TransactionQueryConflictWindow {
  bounded : Bool
  boundary_keys : Array[@firestore.Value]
}

///|
pub(all) struct TransactionListRead {
  parent : String
  collection_id : String
  show_missing : Bool
}

///|
pub(all) struct TransactionState {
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
pub(all) struct QueryOrderSpec {
  field_path : String
  descending : Bool
}

///|

///|
/// Firestore read_time reads are valid for one hour when PITR is disabled and
/// for seven days when the emulator's database-wide PITR config is enabled.
pub let disabled_pitr_read_time_retention_window_millis : Int64 = 3600000L

///|
pub let pitr_read_time_retention_window_millis : Int64 = 604800000L

///|
pub fn read_time_retention_window_millis(state : BranchDocuments) -> Int64 {
  if state.pitr_enabled_at_millis is Some(_) {
    pitr_read_time_retention_window_millis
  } else {
    disabled_pitr_read_time_retention_window_millis
  }
}

///|
/// Copy only the document map ownership. Stored documents are immutable after
/// being written: update paths replace them with a new Document value instead
/// of mutating the stored value in place. Branch baselines, MVCC snapshots,
/// and transaction snapshots can therefore share the same document values.
pub fn share_documents(
  documents : Map[String, @firestore.Document],
) -> Map[String, @firestore.Document] {
  let copied : Map[String, @firestore.Document] = Map([])
  for name, document in documents {
    copied[name] = document
  }
  copied
}

///|
pub fn clone_document_revisions(
  revisions : Map[String, Int64],
) -> Map[String, Int64] {
  let cloned : Map[String, Int64] = Map([])
  for name, revision in revisions {
    cloned[name] = revision
  }
  cloned
}

///|
pub fn clone_history(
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
pub fn clone_hot_write_times(
  times : Map[String, Array[Int64]],
) -> Map[String, Array[Int64]] {
  let cloned : Map[String, Array[Int64]] = Map([])
  for name, values in times {
    cloned[name] = values.copy()
  }
  cloned
}

///|
pub fn clone_composite_index_state(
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
pub fn clone_composite_indexes(
  indexes : Map[String, CompositeIndexState],
) -> Map[String, CompositeIndexState] {
  let cloned : Map[String, CompositeIndexState] = Map([])
  for name, index in indexes {
    cloned[name] = clone_composite_index_state(index)
  }
  cloned
}

///|
pub fn clone_ttl_policies(
  policies : Map[String, String],
) -> Map[String, String] {
  let cloned : Map[String, String] = Map([])
  for collection_id, field_path in policies {
    cloned[collection_id] = field_path
  }
  cloned
}

///|
pub fn clone_branch(state : BranchDocuments) -> BranchDocuments {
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
    ttl_policies: clone_ttl_policies(state.ttl_policies),
    rpc_lock: @async.Mutex::Mutex(),
    replay_baseline_kind: state.replay_baseline_kind,
    replay_baseline_fingerprint: state.replay_baseline_fingerprint,
    replay_baseline_snapshot: state.replay_baseline_snapshot,
  }
}

///|
pub fn materialize_copy_on_write(state : BranchDocuments) -> Unit {
  if state.copy_on_write {
    state.documents = share_documents(state.documents)
    state.document_revisions = clone_document_revisions(
      state.document_revisions,
    )
    state.history = clone_history(state.history)
    state.hot_write_times = clone_hot_write_times(state.hot_write_times)
    state.composite_indexes = clone_composite_indexes(state.composite_indexes)
    state.ttl_policies = clone_ttl_policies(state.ttl_policies)
    state.copy_on_write = false
  }
}

///|
pub fn observe_branch_time(state : BranchDocuments, now_millis : Int64) -> Unit {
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
pub fn compact_history(state : BranchDocuments, now_millis : Int64) -> Unit {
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
pub fn record_document_revision(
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
pub fn composite_index_key_part(text : String) -> String {
  text.length().to_string() + ":" + text
}

///|
pub fn composite_index_key(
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
