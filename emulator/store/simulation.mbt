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
fn next_random_index(state : BranchDocuments, modulo : Int32) -> Int32 {
  state.rng_state = (state.rng_state * 1103515245L + 12345L) % 2147483648L
  (state.rng_state / 32768L % modulo.to_int64()).to_int()
}

///|
fn next_seeded_document_id(state : BranchDocuments) -> String {
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".to_array()
  let chars : Array[Char] = []
  for _ in 0..<20 {
    chars.push(alphabet[next_random_index(state, alphabet.length())])
  }
  String::from_array(chars)
}

///|
fn DocumentStore::tick_branch_clock(
  self : DocumentStore,
  branch : String,
) -> Int64 {
  let state = self.branch(branch)
  state.clock_millis = state.clock_millis + 1L
  state.clock_millis
}

///|
pub fn DocumentStore::branch_clock_millis(
  self : DocumentStore,
  branch : String,
) -> Int64 {
  self.branch(branch).clock_millis
}

///|
pub fn DocumentStore::advance_branch_clock(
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
fn copy_entries(entries : Array[OperationLogEntry]) -> Array[OperationLogEntry] {
  let copied : Array[OperationLogEntry] = []
  for entry in entries {
    copied.push(entry)
  }
  copied
}

///|
pub fn DocumentStore::operation_log(
  self : DocumentStore,
  branch : String,
) -> OperationLog {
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
fn sim_write_len_bytes(buf : @buffer.Buffer, bytes : Bytes) -> Unit {
  buf.write_int_be(bytes.length())
  buf.write_bytesview(bytes[:])
}

///|
fn sim_write_len_string(buf : @buffer.Buffer, value : String) -> Unit {
  sim_write_len_bytes(buf, @utf8.encode(value))
}

///|
fn encode_logical_simulation_value(
  buf : @buffer.Buffer,
  value : @firestore.Value,
) -> Unit {
  match value.value_type {
    @firestore.Value_ValueType::NullValue(_) => buf.write_byte(b'\x00')
    @firestore.Value_ValueType::BooleanValue(boolean) => {
      buf.write_byte(b'\x01')
      buf.write_byte(if boolean { b'\x01' } else { b'\x00' })
    }
    @firestore.Value_ValueType::IntegerValue(integer) => {
      buf.write_byte(b'\x02')
      buf.write_int64_be(integer)
    }
    @firestore.Value_ValueType::DoubleValue(double) => {
      buf.write_byte(b'\x03')
      buf.write_uint64_le(double.reinterpret_as_uint64())
    }
    @firestore.Value_ValueType::TimestampValue(timestamp) => {
      buf.write_byte(b'\x04')
      buf.write_int64_be(timestamp.seconds)
      buf.write_int_be(timestamp.nanos)
    }
    @firestore.Value_ValueType::StringValue(text) => {
      buf.write_byte(b'\x05')
      sim_write_len_string(buf, text)
    }
    @firestore.Value_ValueType::BytesValue(bytes) => {
      buf.write_byte(b'\x06')
      sim_write_len_bytes(buf, bytes)
    }
    @firestore.Value_ValueType::ReferenceValue(reference) => {
      buf.write_byte(b'\x07')
      sim_write_len_string(buf, reference)
    }
    @firestore.Value_ValueType::GeoPointValue(point) => {
      buf.write_byte(b'\x08')
      buf.write_uint64_le(point.latitude.reinterpret_as_uint64())
      buf.write_uint64_le(point.longitude.reinterpret_as_uint64())
    }
    @firestore.Value_ValueType::ArrayValue(array) => {
      buf.write_byte(b'\x09')
      buf.write_int_be(array.values.length())
      for item in array.values {
        encode_logical_simulation_value(buf, item)
      }
    }
    @firestore.Value_ValueType::MapValue(map) => {
      buf.write_byte(b'\x0a')
      let keys = sorted_string_keys(map.fields)
      buf.write_int_be(keys.length())
      for key in keys {
        sim_write_len_string(buf, key)
        encode_logical_simulation_value(buf, map.fields[key])
      }
    }
    @firestore.Value_ValueType::FieldReferenceValue(reference) => {
      buf.write_byte(b'\x0b')
      sim_write_len_string(buf, reference)
    }
    @firestore.Value_ValueType::VariableReferenceValue(reference) => {
      buf.write_byte(b'\x0c')
      sim_write_len_string(buf, reference)
    }
    @firestore.Value_ValueType::FunctionValue(_) => buf.write_byte(b'\x0d')
    @firestore.Value_ValueType::PipelineValue(_) => buf.write_byte(b'\x0e')
    @firestore.Value_ValueType::NotSet => buf.write_byte(b'\x0f')
  }
}

///|
fn encode_logical_simulation_timestamp(
  buf : @buffer.Buffer,
  timestamp : @wellknown.Timestamp?,
) -> Unit {
  match timestamp {
    Some(value) => {
      buf.write_byte(b'\x01')
      buf.write_int64_be(value.seconds)
      buf.write_int_be(value.nanos)
    }
    None => buf.write_byte(b'\x00')
  }
}

///|
fn encode_logical_simulation_document(
  buf : @buffer.Buffer,
  document : @firestore.Document,
) -> Unit {
  sim_write_len_string(buf, document.name)
  let keys = sorted_string_keys(document.fields)
  buf.write_int_be(keys.length())
  for key in keys {
    sim_write_len_string(buf, key)
    encode_logical_simulation_value(buf, document.fields[key])
  }
  encode_logical_simulation_timestamp(buf, document.create_time)
  encode_logical_simulation_timestamp(buf, document.update_time)
}

///|
fn encode_logical_optional_simulation_document(
  buf : @buffer.Buffer,
  document : @firestore.Document?,
) -> Unit {
  match document {
    Some(value) => {
      buf.write_byte(b'\x01')
      encode_logical_simulation_document(buf, value)
    }
    None => buf.write_byte(b'\x00')
  }
}

///|
fn simulation_modular_hash(data : Bytes, modulus : Int64) -> Int64 {
  let mut hash = 146959810L
  for byte in data {
    hash = (hash * 131L + byte.to_int().to_int64()) % modulus
  }
  hash
}

///|
fn encode_composite_index_state(
  buf : @buffer.Buffer,
  name : String,
  index : CompositeIndexState,
) -> Unit {
  sim_write_len_string(buf, name)
  sim_write_len_string(buf, index.collection_id)
  buf.write_byte(if index.all_descendants { b'\x01' } else { b'\x00' })
  buf.write_int_be(index.fields.length())
  for field in index.fields {
    sim_write_len_string(buf, field.field_path)
    let mut flags = 0
    if field.descending {
      flags = flags | 1
    }
    if field.array_contains {
      flags = flags | 2
    }
    buf.write_byte(flags.to_byte())
  }
  buf.write_int64_be(index.ready_millis)
}

///|
/// Canonical fingerprint of the frozen main seed baseline state inherited by
/// non-main branches. It covers document contents and server timestamps,
/// baseline revision history, auto-ID state, and composite-index state in
/// sorted order. Differences in any replay-relevant baseline metadata therefore
/// fail explicitly instead of replaying against a silently different baseline.
fn branch_baseline_fingerprint(state : BranchDocuments) -> String {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSEBASE01"[:])
  buf.write_int64_be(state.next_auto_id)
  buf.write_int64_be(state.revision)

  let names = sorted_string_keys(state.documents)
  buf.write_int_be(names.length())
  for name in names {
    encode_logical_simulation_document(buf, state.documents[name])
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
      encode_logical_optional_simulation_document(buf, revision.document)
    }
  }

  let inherited_indexes = inherit_composite_indexes(
    state.composite_indexes,
    simulation_initial_clock_millis(),
  )
  let index_names = sorted_string_keys(inherited_indexes)
  buf.write_int_be(index_names.length())
  for name in index_names {
    encode_composite_index_state(buf, name, inherited_indexes[name])
  }

  let encoded = buf.to_bytes()
  "v1-" +
  simulation_modular_hash(encoded, 1000000007L).to_string() +
  "-" +
  simulation_modular_hash(encoded, 1000000009L).to_string() +
  "-" +
  simulation_modular_hash(encoded, 1000000021L).to_string() +
  "-" +
  simulation_modular_hash(encoded, 1000000033L).to_string()
}

///|
fn DocumentStore::main_baseline_fingerprint(self : DocumentStore) -> String {
  branch_baseline_fingerprint(self.branch("main"))
}

///|
fn capture_main_replay_baseline(state : BranchDocuments) -> Unit {
  state.replay_baseline_kind = OperationLogBaselineKind::Main
  state.replay_baseline_fingerprint = branch_baseline_fingerprint(state)
  state.replay_baseline_snapshot = b""
}

///|
fn replay_baseline_snapshot_fingerprint(data : Bytes) -> String {
  "v1e-" +
  simulation_modular_hash(data, 1000000007L).to_string() +
  "-" +
  simulation_modular_hash(data, 1000000009L).to_string() +
  "-" +
  simulation_modular_hash(data, 1000000021L).to_string() +
  "-" +
  simulation_modular_hash(data, 1000000033L).to_string()
}

///|
fn capture_mutable_parent_replay_baseline(
  state : BranchDocuments,
) -> Unit raise {
  let snapshot = encode_replay_baseline_snapshot(state)
  state.replay_baseline_kind = OperationLogBaselineKind::MutableParent
  state.replay_baseline_fingerprint = replay_baseline_snapshot_fingerprint(
    snapshot,
  )
  state.replay_baseline_snapshot = snapshot
}

///|
fn write_replay_baseline_document(
  buf : @buffer.Buffer,
  name : String,
  document : @firestore.Document,
) -> Unit raise {
  sim_write_len_string(buf, name)
  sim_write_len_bytes(buf, encode_document(document))
}

///|
/// Serialize the exact logical document snapshot used as a mutable parent's
/// branch baseline. Volatile branch execution state (clock, randomness,
/// transactions, fault hit counters, and the operation log itself) is excluded
/// because branch creation/reset reinitializes it.
fn encode_replay_baseline_snapshot(state : BranchDocuments) -> Bytes raise {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSEBRB02"[:])
  buf.write_int64_be(state.next_auto_id)
  buf.write_int64_be(state.revision)

  // Map order is part of the exact execution snapshot: some maintenance
  // operations iterate document maps, and protobuf responses preserve field
  // insertion order. The canonical fingerprint sorts keys separately.
  buf.write_int_be(state.documents.length())
  for name, document in state.documents {
    write_replay_baseline_document(buf, name, document)
  }

  buf.write_int_be(state.document_revisions.length())
  for name, document_revision in state.document_revisions {
    sim_write_len_string(buf, name)
    buf.write_int64_be(document_revision)
  }

  buf.write_int_be(state.history.length())
  for name, revisions in state.history {
    sim_write_len_string(buf, name)
    buf.write_int_be(revisions.length())
    for revision in revisions {
      buf.write_int64_be(revision.revision)
      buf.write_int64_be(revision.timestamp.seconds)
      buf.write_int_be(revision.timestamp.nanos)
      match revision.document {
        Some(document) => {
          buf.write_byte(b'\x01')
          sim_write_len_bytes(buf, encode_document(document))
        }
        None => buf.write_byte(b'\x00')
      }
    }
  }

  buf.write_int_be(state.composite_indexes.length())
  for name, index in state.composite_indexes {
    encode_composite_index_state(buf, name, index)
  }
  buf.to_bytes()
}

///|
fn operation_log_baseline_kind_name(kind : OperationLogBaselineKind) -> String {
  match kind {
    OperationLogBaselineKind::Main => "main"
    OperationLogBaselineKind::MutableParent => "mutable-parent"
  }
}

///|
fn parse_operation_log_baseline_kind(
  value : String,
) -> OperationLogBaselineKind raise {
  if value == "main" {
    OperationLogBaselineKind::Main
  } else if value == "mutable-parent" {
    OperationLogBaselineKind::MutableParent
  } else {
    raise invalid_argument("invalid operation log baseline kind: " + value)
  }
}

///|
/// Serialize an operation log in the emulator-internal FSELOG03 binary format.
/// The format is length-prefixed and stable across processes; it is not part of
/// the Firestore protobuf API. FSELOG03 identifies whether the baseline is the
/// frozen main seed or a mutable-parent snapshot. Mutable-parent snapshots are
/// embedded so replay uses the creation/reset-time state rather than the later
/// parent state. FSELOG02 logs remain decodable as main-baseline logs.
pub fn encode_operation_log(log : OperationLog) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSELOG03"[:])
  sim_write_len_string(buf, log.branch)
  buf.write_int64_be(log.seed)
  buf.write_int64_be(log.initial_clock_millis)
  sim_write_len_string(buf, operation_log_baseline_kind_name(log.baseline_kind))
  sim_write_len_string(buf, log.baseline_fingerprint)
  sim_write_len_bytes(buf, log.baseline_snapshot)
  buf.write_int_be(log.entries.length())
  for entry in log.entries {
    write_operation_log_entry(buf, entry)
  }
  buf.to_bytes()
}

///|
fn write_operation_log_entry(
  buf : @buffer.Buffer,
  entry : OperationLogEntry,
) -> Unit {
  sim_write_len_string(buf, entry.path)
  sim_write_len_bytes(buf, entry.payload)
  buf.write_int_be(entry.status)
  sim_write_len_string(buf, entry.message)
  buf.write_int_be(entry.responses.length())
  for response in entry.responses {
    sim_write_len_bytes(buf, response)
  }
}

///|
/// Serialize one executed operation for router/worker IPC. The field layout is
/// the entry layout used by FSELOG03, without the log-level baseline header.
pub fn encode_operation_log_entry(entry : OperationLogEntry) -> Bytes {
  let buf = @buffer.Buffer()
  write_operation_log_entry(buf, entry)
  buf.to_bytes()
}

///|
priv struct OperationLogReader {
  data : Bytes
  mut offset : Int32
}

///|
fn OperationLogReader::read_exact(
  self : OperationLogReader,
  len : Int32,
) -> Bytes raise {
  if len < 0 || len > self.data.length() - self.offset {
    raise invalid_argument("truncated operation log")
  }
  let value = self.data[self.offset:self.offset + len].to_owned()
  self.offset += len
  value
}

///|
fn OperationLogReader::read_int(self : OperationLogReader) -> Int32 raise {
  let bytes = self.read_exact(4)
  (bytes[0].to_int() << 24) |
  (bytes[1].to_int() << 16) |
  (bytes[2].to_int() << 8) |
  bytes[3].to_int()
}

///|
fn OperationLogReader::read_int64(self : OperationLogReader) -> Int64 raise {
  let bytes = self.read_exact(8)
  let mut value = 0L
  for i in 0..<8 {
    value = value * 256L + bytes[i].to_int().to_int64()
  }
  value
}

///|
fn OperationLogReader::read_len_bytes(self : OperationLogReader) -> Bytes raise {
  self.read_exact(self.read_int())
}

///|
fn OperationLogReader::read_len_string(
  self : OperationLogReader,
) -> String raise {
  @utf8.decode_lossy(self.read_len_bytes()[:])
}

///|
fn read_replay_baseline_count(
  reader : OperationLogReader,
  label : String,
) -> Int32 raise {
  let count = reader.read_int()
  require_argument(count >= 0, "negative replay baseline " + label + " count")
  count
}

///|
fn decode_replay_baseline_document(
  payload : Bytes,
) -> @firestore.Document raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed replay baseline document protobuf")
  }
}

///|
fn decode_replay_baseline_timestamp(
  reader : OperationLogReader,
) -> @wellknown.Timestamp raise {
  let seconds = reader.read_int64()
  let nanos = reader.read_int()
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
/// Decode an embedded mutable-parent baseline directly into the initial branch
/// execution state used by replay. The embedded bytes are retained in branch
/// metadata so a later GetOperationLog round trip preserves the same baseline.
fn decode_replay_baseline_state(
  data : Bytes,
  seed : Int64,
  scenario_fault_rule_count : Int32,
  branch_fault_rules : Array[FaultRule],
  fingerprint : String,
) -> BranchDocuments raise {
  let reader = OperationLogReader::{ data, offset: 0, }
  require_argument(
    reader.read_exact(8) == b"FSEBRB02",
    "invalid replay baseline snapshot magic",
  )
  let next_auto_id = reader.read_int64()
  let revision = reader.read_int64()

  let documents : Map[String, @firestore.Document] = Map([])
  let document_count = read_replay_baseline_count(reader, "document")
  for _ in 0..<document_count {
    let name = reader.read_len_string()
    documents[name] = decode_replay_baseline_document(reader.read_len_bytes())
  }

  let document_revisions : Map[String, Int64] = Map([])
  let revision_count = read_replay_baseline_count(reader, "document revision")
  for _ in 0..<revision_count {
    let name = reader.read_len_string()
    document_revisions[name] = reader.read_int64()
  }

  let history : Map[String, Array[DocumentRevision]] = Map([])
  let history_count = read_replay_baseline_count(reader, "history")
  for _ in 0..<history_count {
    let name = reader.read_len_string()
    let revisions : Array[DocumentRevision] = []
    let entry_count = read_replay_baseline_count(reader, "history entry")
    for _ in 0..<entry_count {
      let revision_id = reader.read_int64()
      let timestamp = decode_replay_baseline_timestamp(reader)
      let has_document = reader.read_exact(1)[0]
      let document = if has_document == b'\x01' {
        Some(decode_replay_baseline_document(reader.read_len_bytes()))
      } else if has_document == b'\x00' {
        None
      } else {
        raise invalid_argument("invalid replay baseline optional document tag")
      }
      revisions.push(DocumentRevision::{
        revision: revision_id,
        timestamp,
        document,
      })
    }
    history[name] = revisions
  }

  let composite_indexes : Map[String, CompositeIndexState] = Map([])
  let index_count = read_replay_baseline_count(reader, "composite index")
  for _ in 0..<index_count {
    let name = reader.read_len_string()
    let collection_id = reader.read_len_string()
    let scope = reader.read_exact(1)[0]
    if scope != b'\x00' && scope != b'\x01' {
      raise invalid_argument("invalid replay baseline index scope")
    }
    let fields : Array[CompositeIndexField] = []
    let field_count = read_replay_baseline_count(
      reader, "composite index field",
    )
    for _ in 0..<field_count {
      let field_path = reader.read_len_string()
      let flags = reader.read_exact(1)[0].to_int()
      if flags < 0 || flags > 3 {
        raise invalid_argument("invalid replay baseline index field flags")
      }
      let descending = (flags & 1) != 0
      let array_contains = (flags & 2) != 0
      if descending && array_contains {
        raise invalid_argument("invalid replay baseline array index direction")
      }
      fields.push(CompositeIndexField::{
        field_path,
        descending,
        array_contains,
      })
    }
    composite_indexes[name] = CompositeIndexState::{
      collection_id,
      all_descendants: scope == b'\x01',
      fields,
      ready_millis: reader.read_int64(),
    }
  }
  require_argument(
    reader.offset == data.length(),
    "trailing bytes in replay baseline snapshot",
  )
  BranchDocuments::{
    documents,
    next_auto_id,
    revision,
    document_revisions,
    history,
    copy_on_write: false,
    rng_state: seed,
    initial_seed: seed,
    clock_millis: simulation_initial_clock_millis(),
    pitr_enabled_at_millis: None,
    next_transaction_id: 0L,
    operation_log: [],
    replaying_operation_log: false,
    fault_rng_state: fault_rng_state_from_seed(seed),
    fault_rules: branch_fault_rules.copy(),
    fault_hits: fault_initial_hits(
      scenario_fault_rule_count + branch_fault_rules.length(),
    ),
    hot_write_times: Map([]),
    composite_indexes,
    rpc_lock: @async.Mutex::Mutex(),
    replay_baseline_kind: OperationLogBaselineKind::MutableParent,
    replay_baseline_fingerprint: fingerprint,
    replay_baseline_snapshot: data,
  }
}

///|
fn read_operation_log_entry(
  reader : OperationLogReader,
) -> OperationLogEntry raise {
  let path = reader.read_len_string()
  let payload = reader.read_len_bytes()
  let status = reader.read_int()
  let message = reader.read_len_string()
  let response_count = reader.read_int()
  require_argument(response_count >= 0, "negative operation log response count")
  let responses : Array[Bytes] = []
  for _ in 0..<response_count {
    responses.push(reader.read_len_bytes())
  }
  OperationLogEntry::{ path, payload, status, message, responses, }
}

///|
pub fn decode_operation_log_entry(data : Bytes) -> OperationLogEntry raise {
  let reader = OperationLogReader::{ data, offset: 0, }
  let entry = read_operation_log_entry(reader)
  require_argument(
    reader.offset == data.length(),
    "trailing bytes in operation log entry",
  )
  entry
}

///|
pub fn decode_operation_log(data : Bytes) -> OperationLog raise {
  let reader = OperationLogReader::{ data, offset: 0, }
  let magic = reader.read_exact(8)
  if magic == b"FSELOG01" {
    raise invalid_argument(
      "FSELOG01 operation logs have no baseline binding; re-record as FSELOG03",
    )
  }
  require_argument(
    magic == b"FSELOG02" || magic == b"FSELOG03",
    "invalid operation log magic",
  )
  let branch = reader.read_len_string()
  let seed = reader.read_int64()
  let initial_clock_millis = reader.read_int64()
  let baseline_kind = if magic == b"FSELOG03" {
    parse_operation_log_baseline_kind(reader.read_len_string())
  } else {
    OperationLogBaselineKind::Main
  }
  let baseline_fingerprint = reader.read_len_string()
  let baseline_snapshot = if magic == b"FSELOG03" {
    reader.read_len_bytes()
  } else {
    b""
  }
  let entry_count = reader.read_int()
  require_argument(entry_count >= 0, "negative operation log entry count")
  let entries : Array[OperationLogEntry] = []
  for _ in 0..<entry_count {
    entries.push(read_operation_log_entry(reader))
  }
  require_argument(
    reader.offset == data.length(),
    "trailing bytes in operation log",
  )
  OperationLog::{
    branch,
    seed,
    initial_clock_millis,
    baseline_kind,
    baseline_fingerprint,
    baseline_snapshot,
    entries,
  }
}

///|
fn compare_plain_strings(left : String, right : String) -> Int32 {
  compare_bytes(@utf8.encode(left), @utf8.encode(right))
}

///|
fn[T] sorted_string_keys(map : Map[String, T]) -> Array[String] {
  let keys : Array[String] = []
  for key, _ in map {
    keys.push(key)
  }
  keys.sort_by(compare_plain_strings)
  keys
}

///|
fn canonical_simulation_value(value : @firestore.Value) -> @firestore.Value {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      let values : Array[@firestore.Value] = []
      for item in array.values {
        values.push(canonical_simulation_value(item))
      }
      array_value(values)
    }
    @firestore.Value_ValueType::MapValue(map) => {
      let fields : Map[String, @firestore.Value] = Map([])
      for key in sorted_string_keys(map.fields) {
        fields[key] = canonical_simulation_value(map.fields[key])
      }
      map_value(fields)
    }
    _ => clone_value(value)
  }
}

///|
fn canonical_simulation_document(
  document : @firestore.Document,
) -> @firestore.Document {
  let canonical : @firestore.Document = Default::default()
  canonical.name = document.name
  for key in sorted_string_keys(document.fields) {
    canonical.fields[key] = canonical_simulation_value(document.fields[key])
  }
  canonical.create_time = document.create_time
  canonical.update_time = document.update_time
  canonical
}

///|
fn encode_canonical_simulation_document(
  document : @firestore.Document,
) -> Bytes raise {
  encode_document(canonical_simulation_document(document))
}

///|
fn encode_optional_document(
  buf : @buffer.Buffer,
  document : @firestore.Document?,
) -> Unit raise {
  match document {
    Some(value) => {
      buf.write_byte(b'\x01')
      sim_write_len_bytes(buf, encode_canonical_simulation_document(value))
    }
    None => buf.write_byte(b'\x00')
  }
}

///|
/// Serialize the replay-relevant branch state in a deterministic canonical
/// order. This includes document contents, revision history, transaction
/// snapshots and read/write metadata, the virtual clock, random generator
/// state, hot-write rate state, and composite-index build state. Document map
/// fields are sorted recursively so protobuf map insertion order does not
/// affect the fingerprint.
pub fn DocumentStore::encode_branch_state(
  self : DocumentStore,
  branch : String,
) -> Bytes raise {
  let state = self.branch(branch)
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSESTATE06"[:])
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
  (!branch_control_path(path) || index_control_path(path)) &&
  path != get_operation_log_path &&
  path != replay_operation_log_path &&
  path != get_branch_state_path &&
  path != get_main_replication_state_path &&
  path != replay_main_baseline_path &&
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
  require_argument(
    branch != "main",
    "main seed replay is outside SIM-001 scope",
  )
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
      let actual_baseline = store.main_baseline_fingerprint()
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
}

///|
fn clear_operation_log_replay(state : BranchDocuments) -> Unit {
  state.replaying_operation_log = false
}

///|
/// Restore main from the worker's captured post-import baseline and replay the
/// router-owned seed operation journal. The journal is authoritative once the
/// router accepts a replicated main RPC; replaying it is the recovery mechanism
/// for crashed or diverged replicas. Entries are intentionally recorded again
/// so the rebuilt worker has the same subsequent main operation log shape as
/// its replicas.
async fn DocumentStore::replay_main_baseline_log(
  self : DocumentStore,
  log : OperationLog,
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
  defer self.set_main_frozen(was_frozen)
  let replay_state = self.branch("main")
  replay_state.replaying_operation_log = true
  defer clear_operation_log_replay(replay_state)
  let replayed : Array[OperationLogEntry] = []
  for entry in log.entries {
    replayed.push(
      execute_simulation_rpc_unlocked(self, "main", entry.path, entry.payload),
    )
  }
  replay_state.operation_log = copy_entries(replayed)
}

///|
/// Replay a branch operation log from its recorded baseline. Main-baseline logs
/// use the current frozen main state after fingerprint validation; mutable-parent
/// logs use the exact creation/reset-time snapshot embedded in the log. The
/// replayed outcomes become the branch's new in-memory operation log.
pub async fn DocumentStore::replay_operation_log(
  self : DocumentStore,
  log : OperationLog,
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
  for entry in log.entries {
    replayed.push(
      execute_simulation_rpc_unlocked(
        self,
        log.branch,
        entry.path,
        entry.payload,
      ),
    )
  }
  replay_state.operation_log = copy_entries(replayed)
  replayed
}

///|
async fn execute_simulation_payload(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
) -> Array[Bytes] {
  if branch_control_path(path) {
    if path == set_pitr_config_path &&
      store.branch(branch).replaying_operation_log {
      let request : PitrConfig = decode_control_message(payload)
      let state = store.branch(branch)
      set_branch_pitr_enabled(state, request.enabled)
      store.pitr_enabled = request.enabled
      let response = PitrConfig::{ enabled: request.enabled, }
      return [encode_control_message(response)]
    }
    return dispatch_branch_control_rpc(store, branch, path, payload)
  }
  if path == get_main_replication_state_path {
    require_argument(
      branch == "main",
      "GetMainReplicationState must run on the main branch",
    )
    let state = store.branch("main")
    let encoded = @buffer.Buffer()
    encoded.write_bytesview(store.encode_branch_state("main")[:])
    encoded.write_int64_be(state.operation_log.length().to_int64())
    return [encoded.to_bytes()]
  }
  if path == replay_main_baseline_path {
    require_argument(
      branch == "main",
      "ReplayMainBaseline must run on the main branch",
    )
    let log = decode_operation_log(payload)
    store.replay_main_baseline_log(log)
    return [store.encode_branch_state("main")]
  }
  if path == get_operation_log_path {
    return [encode_operation_log(store.operation_log(branch))]
  }
  if path == get_branch_state_path {
    return [store.encode_branch_state(branch)]
  }
  if path == replay_operation_log_path {
    let log = decode_operation_log(payload)
    require_argument(
      log.branch == branch,
      "ReplayOperationLog metadata branch must match the log branch",
    )
    let replayed = store.replay_operation_log(log)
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
    let count = store.export_frozen_main(output_dir)
    return [
      @utf8.encode("documents=" + count.to_string() + " path=" + output_dir),
    ]
  }
  if path == advance_virtual_clock_path {
    let delta = decode_clock_delta(payload)
    let now = store.advance_branch_clock(branch, delta)
    store.cleanup_strict_ttl_documents(branch, now)
    return [encode_clock_value(now)]
  }
  let mut now = store.tick_branch_clock(branch)
  if path.has_prefix("/google.firestore.v1.Firestore/") {
    store.cleanup_strict_ttl_documents(branch, now)
  }
  let mut after_commit_message : String? = None
  let mut crash_after_commit = false
  let branch_fault_rule_count = store.branch(branch).fault_rules.length()
  if (store.fault_rules.length() > 0 || branch_fault_rule_count > 0) &&
    path.has_prefix("/google.firestore.v1.Firestore/") {
    let context = decode_fault_request_context(store, branch, path, payload)
    match store.triggered_fault_rule(branch, context) {
      Some((_, rule)) => {
        if rule.delay_millis > 0 {
          now = store.advance_branch_clock(branch, rule.delay_millis.to_int64())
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
) -> OperationLogEntry {
  let mut status = 0
  let mut error_message = ""
  let responses = execute_simulation_payload(store, branch, path, payload) catch {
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
    return execute_simulation_rpc_unlocked(store, branch, path, payload)
  }
  let lock = store.branch(branch).rpc_lock
  lock.acquire()
  defer lock.release()
  execute_simulation_rpc_unlocked(store, branch, path, payload)
}
