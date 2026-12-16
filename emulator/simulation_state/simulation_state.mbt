///|
/// Deterministic branch-state serialization and seeded execution primitives.
fn next_random_index(state : BranchDocuments, modulo : Int32) -> Int32 {
  state.rng_state = (state.rng_state * 1103515245L + 12345L) % 2147483648L
  (state.rng_state / 32768L % modulo.to_int64()).to_int()
}

///|
pub fn next_seeded_document_id(state : BranchDocuments) -> String {
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".to_array()
  let chars : Array[Char] = []
  for _ in 0..<20 {
    chars.push(alphabet[next_random_index(state, alphabet.length())])
  }
  String::from_array(chars)
}

///|
pub fn copy_entries(
  entries : Array[OperationLogEntry],
) -> Array[OperationLogEntry] {
  let copied : Array[OperationLogEntry] = []
  for entry in entries {
    copied.push(entry)
  }
  copied
}

///|
pub fn sim_write_len_bytes(buf : @buffer.Buffer, bytes : Bytes) -> Unit {
  buf.write_int_be(bytes.length())
  buf.write_bytesview(bytes[:])
}

///|
pub fn sim_write_len_string(buf : @buffer.Buffer, value : String) -> Unit {
  sim_write_len_bytes(buf, @utf8.encode(value))
}

///|
pub fn encode_logical_simulation_value(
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
pub fn encode_logical_simulation_timestamp(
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
pub fn encode_logical_simulation_document(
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
pub fn encode_logical_optional_simulation_document(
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
pub fn simulation_modular_hash(data : Bytes, modulus : Int64) -> Int64 {
  let mut hash = 146959810L
  for byte in data {
    hash = (hash * 131L + byte.to_int().to_int64()) % modulus
  }
  hash
}

///|
pub fn encode_composite_index_state(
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
/// baseline revision history, auto-ID state, composite-index state, and TTL
/// policies in sorted order. Differences in any replay-relevant baseline
/// metadata therefore fail explicitly instead of replaying against a silently
/// different baseline.
pub fn branch_baseline_fingerprint(state : BranchDocuments) -> String {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSEBASE02"[:])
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

  let ttl_collections = sorted_string_keys(state.ttl_policies)
  buf.write_int_be(ttl_collections.length())
  for collection_id in ttl_collections {
    sim_write_len_string(buf, collection_id)
    sim_write_len_string(buf, state.ttl_policies[collection_id])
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
pub fn capture_main_replay_baseline(state : BranchDocuments) -> Unit {
  state.replay_baseline_kind = OperationLogBaselineKind::Main
  state.replay_baseline_fingerprint = branch_baseline_fingerprint(state)
  state.replay_baseline_snapshot = b""
}

///|
pub fn replay_baseline_snapshot_fingerprint(data : Bytes) -> String {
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
pub fn capture_mutable_parent_replay_baseline(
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
pub fn encode_replay_baseline_snapshot(state : BranchDocuments) -> Bytes raise {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSEBRB03"[:])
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

  buf.write_int_be(state.ttl_policies.length())
  for collection_id, field_path in state.ttl_policies {
    sim_write_len_string(buf, collection_id)
    sim_write_len_string(buf, field_path)
  }
  buf.to_bytes()
}

///|
pub fn operation_log_baseline_kind_name(
  kind : OperationLogBaselineKind,
) -> String {
  match kind {
    OperationLogBaselineKind::Main => "main"
    OperationLogBaselineKind::MutableParent => "mutable-parent"
  }
}

///|
pub fn parse_operation_log_baseline_kind(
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
pub fn decode_replay_baseline_state(
  data : Bytes,
  seed : Int64,
  scenario_fault_rule_count : Int32,
  branch_fault_rules : Array[FaultRule],
  fingerprint : String,
) -> BranchDocuments raise {
  let reader = OperationLogReader::{ data, offset: 0, }
  let magic = reader.read_exact(8)
  require_argument(
    magic == b"FSEBRB02" || magic == b"FSEBRB03",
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
  let ttl_policies : Map[String, String] = Map([])
  if magic == b"FSEBRB03" {
    let ttl_count = read_replay_baseline_count(reader, "TTL policy")
    for _ in 0..<ttl_count {
      let collection_id = reader.read_len_string()
      let field_path = reader.read_len_string()
      validate_collection_id(collection_id)
      ignore(parse_field_path(field_path))
      require_argument(
        field_path != "__name__",
        "__name__ cannot be a TTL policy field",
      )
      ttl_policies[collection_id] = field_path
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
    ttl_policies,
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
pub fn compare_plain_strings(left : String, right : String) -> Int32 {
  compare_bytes(@utf8.encode(left), @utf8.encode(right))
}

///|
pub fn[T] sorted_string_keys(map : Map[String, T]) -> Array[String] {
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
pub fn canonical_simulation_document(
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
pub fn encode_canonical_simulation_document(
  document : @firestore.Document,
) -> Bytes raise {
  encode_document(canonical_simulation_document(document))
}

///|
pub fn encode_optional_document(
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

///|
pub fn tick_branch_state_clock(state : BranchDocuments) -> Int64 {
  state.clock_millis = state.clock_millis + 1L
  state.clock_millis
}

///|
pub fn advance_branch_state_clock(
  state : BranchDocuments,
  delta_millis : Int64,
) -> Int64 raise {
  if delta_millis < 0L {
    raise Failure::Failure("virtual clock delta must not be negative")
  }
  if state.clock_millis > @int64.MAX_VALUE - delta_millis {
    raise Failure::Failure("virtual clock advance overflows Int64")
  }
  state.clock_millis = state.clock_millis + delta_millis
  state.clock_millis
}
