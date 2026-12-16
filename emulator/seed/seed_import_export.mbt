///|
/// Seed loading and frozen-main export. JSON fixtures are an
/// emulator-local deterministic format; official emulator exports are decoded
/// through the Datastore-v3/LevelDB format implemented in seed_export_format.

///|
pub let export_main_path : String = "/firestore.emulator.Debug/ExportMain"

///|
fn seed_import_error(message : String) -> Failure {
  Failure::Failure("invalid seed fixture: \{message}")
}

///|
fn seed_json_string_field(
  obj : Map[String, @json.Json],
  key : String,
  required~ : Bool = false,
  default~ : String = "",
) -> String raise {
  match obj.get(key) {
    Some(String(value)) => value
    Some(Null) | None =>
      if required {
        raise seed_import_error("\{key} is required")
      } else {
        default
      }
    Some(_) => raise seed_import_error("\{key} must be a string")
  }
}

///|
fn seed_json_number_field(
  obj : Map[String, @json.Json],
  key : String,
) -> Double raise {
  match obj.get(key) {
    Some(Number(value, ..)) => value
    Some(String(text)) =>
      @string.parse_double(text) catch {
        _ => raise seed_import_error("\{key} must be a number")
      }
    _ => raise seed_import_error("\{key} must be a number")
  }
}

///|
fn seed_json_int64_field(
  obj : Map[String, @json.Json],
  key : String,
  default~ : Int64 = 0L,
) -> Int64 raise {
  match obj.get(key) {
    None | Some(Null) => default
    Some(Number(value, ..)) => {
      if value != value.floor() {
        raise seed_import_error("\{key} must be an integer")
      }
      value.to_int64()
    }
    Some(String(text)) =>
      @string.parse_int64(text) catch {
        _ => raise seed_import_error("\{key} must be an integer")
      }
    Some(_) => raise seed_import_error("\{key} must be an integer")
  }
}

///|
fn seed_json_object(
  value : @json.Json,
  label : String,
) -> Map[String, @json.Json] raise {
  guard value is Object(obj) else {
    raise seed_import_error("\{label} must be an object")
  }
  obj
}

///|
fn fixture_document_name(
  project : String,
  database : String,
  path : String,
) -> String {
  "projects/" + project + "/databases/" + database + "/documents/" + path
}

///|
fn parse_seed_fixture_value(
  json : @json.Json,
  project : String,
  database : String,
) -> @firestore.Value raise {
  match json {
    Null => null_firestore_value()
    True => bool_firestore_value(true)
    False => bool_firestore_value(false)
    Number(number, ..) =>
      if number == number.floor() &&
        number >= -9007199254740991.0 &&
        number <= 9007199254740991.0 {
        integer_value(number.to_int64())
      } else {
        double_value(number)
      }
    String(text) => string_value(text)
    Array(values) => {
      let decoded : Array[@firestore.Value] = []
      for item in values {
        decoded.push(parse_seed_fixture_value(item, project, database))
      }
      array_value(decoded)
    }
    Object(obj) => {
      if obj.get("$timestamp") is Some(_) {
        let spec = seed_json_object(
          obj.get("$timestamp").unwrap_or(@json.Json::null()),
          "$timestamp",
        )
        let timestamp : @wellknown.Timestamp = Default::default()
        timestamp.seconds = seed_json_int64_field(spec, "seconds")
        timestamp.nanos = seed_json_int64_field(spec, "nanos").to_int()
        if timestamp.nanos < 0 || timestamp.nanos > 999999999 {
          raise seed_import_error("$timestamp.nanos must be in [0, 999999999]")
        }
        return timestamp_firestore_value(timestamp)
      }
      if obj.get("$geoPoint") is Some(_) {
        let spec = seed_json_object(
          obj.get("$geoPoint").unwrap_or(@json.Json::null()),
          "$geoPoint",
        )
        return geo_firestore_value(
          seed_json_number_field(spec, "latitude"),
          seed_json_number_field(spec, "longitude"),
        )
      }
      if obj.get("$reference") is Some(_) {
        let reference = match obj.get("$reference") {
          Some(String(value)) => value
          _ => raise seed_import_error("$reference must be a string")
        }
        let full = if reference.has_prefix("projects/") {
          reference
        } else {
          fixture_document_name(project, database, reference)
        }
        validate_document_name(full)
        return reference_firestore_value(full)
      }
      if obj.get("$bytes") is Some(_) {
        let encoded = match obj.get("$bytes") {
          Some(String(value)) => value
          _ => raise seed_import_error("$bytes must be a base64 string")
        }
        let bytes = @base64.decode(encoded) catch {
          _ => raise seed_import_error("$bytes must be valid base64")
        }
        return bytes_firestore_value(bytes)
      }
      if obj.get("$double") is Some(_) {
        let spec = obj.get("$double").unwrap_or(@json.Json::null())
        match spec {
          Number(value, ..) => return double_value(value)
          String(text) =>
            return double_value(
              @string.parse_double(text) catch {
                _ => raise seed_import_error("$double must be a number")
              },
            )
          _ => raise seed_import_error("$double must be a number")
        }
      }
      if obj.get("$integer") is Some(_) {
        let spec = obj.get("$integer").unwrap_or(@json.Json::null())
        match spec {
          Number(value, ..) => {
            if value != value.floor() {
              raise seed_import_error("$integer must be an integer")
            }
            return integer_value(value.to_int64())
          }
          String(text) =>
            return integer_value(
              @string.parse_int64(text) catch {
                _ => raise seed_import_error("$integer must be an integer")
              },
            )
          _ => raise seed_import_error("$integer must be an integer")
        }
      }
      let fields : Map[String, @firestore.Value] = Map([])
      for key, value in obj {
        if key.has_prefix("$") {
          raise seed_import_error("unknown fixture value tag: \{key}")
        }
        fields[key] = parse_seed_fixture_value(value, project, database)
      }
      map_value(fields)
    }
  }
}

///|
/// Parse the emulator-local JSON fixture format. Plain JSON null/bool/number/
/// string/array/object values map to their Firestore counterparts. Typed values
/// use `$timestamp`, `$geoPoint`, `$reference`, `$bytes`, `$integer`, and
/// `$double` tagged objects as documented in README.
pub fn parse_seed_fixture(text : String) -> Array[@firestore.Document] raise {
  let json = @json.parse(text) catch {
    error => raise seed_import_error("JSON parse failed: \{error}")
  }
  let root = seed_json_object(json, "top-level fixture")
  let version = match root.get("version") {
    None => 1L
    Some(Number(value, ..)) => value.to_int64()
    Some(_) => raise seed_import_error("version must be a number")
  }
  if version != 1L {
    raise seed_import_error("unsupported fixture version \{version}")
  }
  let project = seed_json_string_field(root, "project", required=true)
  let database = seed_json_string_field(root, "database", default="(default)")
  let document_values = match root.get("documents") {
    Some(Array(values)) => values
    Some(_) => raise seed_import_error("documents must be an array")
    None => raise seed_import_error("documents is required")
  }
  let documents : Array[@firestore.Document] = []
  for document_value in document_values {
    let document_obj = seed_json_object(document_value, "document")
    let path = seed_json_string_field(document_obj, "path")
    let explicit_name = seed_json_string_field(document_obj, "name")
    if path != "" && explicit_name != "" {
      raise seed_import_error("document must use either path or name, not both")
    }
    let name = if explicit_name != "" {
      explicit_name
    } else if path != "" {
      fixture_document_name(project, database, path)
    } else {
      raise seed_import_error("document path is required")
    }
    validate_document_name(name)
    let document : @firestore.Document = Default::default()
    document.name = name
    match document_obj.get("fields") {
      None | Some(Null) => ()
      Some(fields_value) => {
        let fields_obj = seed_json_object(fields_value, "document fields")
        for key, value in fields_obj {
          document.fields[key] = parse_seed_fixture_value(
            value, project, database,
          )
        }
      }
    }
    documents.push(document)
  }
  documents
}

///|
/// Upsert imported seed documents into mutable main in document-name order.
/// Seeds are document sets; canonical input ordering keeps revision metadata
/// reproducible when frozen main is exported and imported again. Imported
/// create/update times are the branch's current virtual clock because neither
/// official exports nor JSON fixtures carry authoritative server timestamps.
pub fn import_seed_documents(
  self : DocumentStore,
  seed_documents : Array[@firestore.Document],
) -> Int32 raise {
  if self.main_frozen {
    raise frozen_main_error()
  }
  let state = self.branch("main")
  let timestamp = timestamp_from_unix_millis(state.clock_millis)
  let ordered = seed_documents.copy()
  ordered.sort_by(fn(left, right) {
    compare_plain_strings(left.name, right.name)
  })
  for seed_document in ordered {
    validate_document_name(seed_document.name)
    let document = clone_document(seed_document)
    document.fields = normalize_document_fields(document.fields)
    document.create_time = Some(timestamp)
    document.update_time = Some(timestamp)
    state.documents[document.name] = clone_document(document)
    record_document_revision(
      state,
      document.name,
      Some(document),
      state.clock_millis,
    )
  }
  ordered.length()
}

///|
/// Emulator-local composite index sidecar carried next to the official export
/// payload. The official files are left byte-compatible; consumers that do not
/// know this filename can ignore it.
let emulator_index_metadata_filename : String = "firestore-emulator-indexes.json"

///|
let emulator_index_metadata_kind : String = "firestore-emulator/composite-indexes"

///|
pub(all) struct SeedCompositeIndexMetadata {
  name : String
  collection_id : String
  all_descendants : Bool
  fields : Array[CompositeIndexField]
  ready_at_virtual_millis : Int64
}

///|
fn seed_json_bool_field(
  obj : Map[String, @json.Json],
  key : String,
) -> Bool raise {
  match obj.get(key) {
    Some(True) => true
    Some(False) => false
    Some(_) => raise seed_import_error("\{key} must be a boolean")
    None => raise seed_import_error("\{key} is required")
  }
}

///|
fn seed_index_field_mode(field : CompositeIndexField) -> String {
  if field.array_contains {
    "ARRAY_CONTAINS"
  } else if field.descending {
    "DESCENDING"
  } else {
    "ASCENDING"
  }
}

///|
fn encode_seed_index_metadata(
  indexes : Map[String, CompositeIndexState],
  exported_at_virtual_millis : Int64,
) -> String {
  let index_values : Array[@json.Json] = []
  for name in sorted_string_keys(indexes) {
    let index = indexes[name]
    let field_values : Array[@json.Json] = []
    for field in index.fields {
      let field_obj : Map[String, @json.Json] = Map([])
      field_obj["fieldPath"] = @json.Json::string(field.field_path)
      field_obj["mode"] = @json.Json::string(seed_index_field_mode(field))
      field_values.push(@json.Json::object(field_obj))
    }
    let index_obj : Map[String, @json.Json] = Map([])
    index_obj["name"] = @json.Json::string(name)
    index_obj["collectionId"] = @json.Json::string(index.collection_id)
    index_obj["allDescendants"] = @json.Json::boolean(index.all_descendants)
    index_obj["fields"] = @json.Json::array(field_values)
    index_obj["readyAtVirtualMillis"] = @json.Json::string(
      index.ready_millis.to_string(),
    )
    index_values.push(@json.Json::object(index_obj))
  }
  let root : Map[String, @json.Json] = Map([])
  root["kind"] = @json.Json::string(emulator_index_metadata_kind)
  root["version"] = @json.Json::number(1.0)
  root["exportedAtVirtualMillis"] = @json.Json::string(
    exported_at_virtual_millis.to_string(),
  )
  root["indexes"] = @json.Json::array(index_values)
  @json.Json::object(root).stringify(indent=2) + "\n"
}

///|
fn parse_seed_index_field(value : @json.Json) -> CompositeIndexField raise {
  let obj = seed_json_object(value, "index field")
  let field_path = seed_json_string_field(obj, "fieldPath", required=true)
  let mode = seed_json_string_field(obj, "mode", required=true)
  if mode == "ASCENDING" {
    CompositeIndexField::{
      field_path,
      descending: false,
      array_contains: false,
    }
  } else if mode == "DESCENDING" {
    CompositeIndexField::{
      field_path,
      descending: true,
      array_contains: false,
    }
  } else if mode == "ARRAY_CONTAINS" {
    CompositeIndexField::{
      field_path,
      descending: false,
      array_contains: true,
    }
  } else {
    raise seed_import_error("unknown index field mode: \{mode}")
  }
}

///|
/// Parse the emulator-local index sidecar. Unknown additional keys are ignored
/// so version 1 metadata can be extended without breaking this reader, but all
/// required version 1 fields and canonical names are validated strictly.
pub fn parse_seed_index_metadata(
  text : String,
) -> (Int64, Array[SeedCompositeIndexMetadata]) raise {
  let json = @json.parse(text) catch {
    error =>
      raise seed_import_error("index metadata JSON parse failed: \{error}")
  }
  let root = seed_json_object(json, "index metadata")
  let kind = seed_json_string_field(root, "kind", required=true)
  if kind != emulator_index_metadata_kind {
    raise seed_import_error("unsupported index metadata kind: \{kind}")
  }
  let version = seed_json_int64_field(root, "version")
  if version != 1L {
    raise seed_import_error("unsupported index metadata version \{version}")
  }
  if root.get("exportedAtVirtualMillis") is None {
    raise seed_import_error("exportedAtVirtualMillis is required")
  }
  let exported_at = seed_json_int64_field(root, "exportedAtVirtualMillis")
  if exported_at < 0L {
    raise seed_import_error("exportedAtVirtualMillis must not be negative")
  }
  let index_values = match root.get("indexes") {
    Some(Array(values)) => values
    Some(_) => raise seed_import_error("indexes must be an array")
    None => raise seed_import_error("indexes is required")
  }
  let indexes : Array[SeedCompositeIndexMetadata] = []
  let names : Map[String, Bool] = Map([])
  for index_value in index_values {
    let obj = seed_json_object(index_value, "index metadata entry")
    let name = seed_json_string_field(obj, "name", required=true)
    let collection_id = seed_json_string_field(
      obj,
      "collectionId",
      required=true,
    )
    let all_descendants = seed_json_bool_field(obj, "allDescendants")
    if obj.get("readyAtVirtualMillis") is None {
      raise seed_import_error("readyAtVirtualMillis is required")
    }
    let ready_at = seed_json_int64_field(obj, "readyAtVirtualMillis")
    if ready_at < 0L {
      raise seed_import_error("readyAtVirtualMillis must not be negative")
    }
    let field_values = match obj.get("fields") {
      Some(Array(values)) => values
      Some(_) => raise seed_import_error("index fields must be an array")
      None => raise seed_import_error("index fields is required")
    }
    let fields : Array[CompositeIndexField] = []
    for field_value in field_values {
      fields.push(parse_seed_index_field(field_value))
    }
    validate_composite_index_definition(collection_id, fields) catch {
      @wire.StatusError(_, message) =>
        raise seed_import_error("invalid index definition \{name}: \{message}")
      error => raise error
    }
    let canonical_name = composite_index_key(
      collection_id, all_descendants, fields,
    )
    if name != canonical_name {
      raise seed_import_error(
        "index name does not match its canonical definition: \{name}",
      )
    }
    if names.get(name) is Some(_) {
      raise seed_import_error("duplicate index metadata entry: \{name}")
    }
    names[name] = true
    indexes.push(SeedCompositeIndexMetadata::{
      name,
      collection_id,
      all_descendants,
      fields,
      ready_at_virtual_millis: ready_at,
    })
  }
  (exported_at, indexes)
}

///|
/// Install imported main indexes without consuming virtual clock time. The
/// sidecar stores the original exported/ready virtual timestamps, but import
/// deliberately normalizes them onto the fresh baseline clock: an index that
/// was READY at export is ready immediately, while a BUILDING index keeps only
/// its remaining build duration. This keeps portable replay deterministic even
/// though the official export does not carry the main virtual clock itself.
fn import_seed_composite_indexes(
  self : DocumentStore,
  exported_at_virtual_millis : Int64,
  indexes : Array[SeedCompositeIndexMetadata],
) -> Unit raise {
  if self.main_frozen {
    raise frozen_main_error()
  }
  let state = self.branch("main")
  for imported in indexes {
    let remaining = if imported.ready_at_virtual_millis <=
      exported_at_virtual_millis {
      0L
    } else {
      imported.ready_at_virtual_millis - exported_at_virtual_millis
    }
    if remaining > @int64.MAX_VALUE - state.clock_millis {
      raise seed_import_error(
        "index readyAtVirtualMillis overflows the import clock",
      )
    }
    state.composite_indexes[imported.name] = CompositeIndexState::{
      collection_id: imported.collection_id,
      all_descendants: imported.all_descendants,
      fields: clone_index_fields(imported.fields),
      ready_millis: state.clock_millis + remaining,
    }
  }
}

///|
async fn read_seed_index_metadata(
  path : String,
) -> (Int64, Array[SeedCompositeIndexMetadata])? {
  if !@fs.exists(path) {
    return None
  }
  Some(parse_seed_index_metadata(@fs.read_file(path).text()))
}

///|
/// Emulator-local TTL policy sidecar carried next to the official export
/// payload. Like the composite-index sidecar, consumers that do not know this
/// filename can ignore it without changing official payload compatibility.
let emulator_ttl_metadata_filename : String = "firestore-emulator-ttl-policies.json"

///|
let emulator_ttl_metadata_kind : String = "firestore-emulator/ttl-policies"

///|
pub(all) struct SeedTtlPolicyMetadata {
  collection_id : String
  field_path : String
}

///|
fn encode_seed_ttl_metadata(
  policies : Map[String, String],
  exported_at_virtual_millis : Int64,
) -> String {
  let policy_values : Array[@json.Json] = []
  for collection_id in sorted_string_keys(policies) {
    let policy_obj : Map[String, @json.Json] = Map([])
    policy_obj["collectionId"] = @json.Json::string(collection_id)
    policy_obj["fieldPath"] = @json.Json::string(policies[collection_id])
    policy_values.push(@json.Json::object(policy_obj))
  }
  let root : Map[String, @json.Json] = Map([])
  root["kind"] = @json.Json::string(emulator_ttl_metadata_kind)
  root["version"] = @json.Json::number(1.0)
  root["exportedAtVirtualMillis"] = @json.Json::string(
    exported_at_virtual_millis.to_string(),
  )
  root["policies"] = @json.Json::array(policy_values)
  @json.Json::object(root).stringify(indent=2) + "\n"
}

///|
/// Parse the emulator-local TTL policy sidecar. Unknown additional keys are
/// ignored for forward-compatible version 1 readers, while required fields,
/// duplicates, unsupported kind/version, and invalid policy definitions fail
/// explicitly.
pub fn parse_seed_ttl_metadata(
  text : String,
) -> Array[SeedTtlPolicyMetadata] raise {
  let json = @json.parse(text) catch {
    error => raise seed_import_error("TTL metadata JSON parse failed: \{error}")
  }
  let root = seed_json_object(json, "TTL metadata")
  let kind = seed_json_string_field(root, "kind", required=true)
  if kind != emulator_ttl_metadata_kind {
    raise seed_import_error("unsupported TTL metadata kind: \{kind}")
  }
  let version = seed_json_int64_field(root, "version")
  if version != 1L {
    raise seed_import_error("unsupported TTL metadata version \{version}")
  }
  if root.get("exportedAtVirtualMillis") is None {
    raise seed_import_error("exportedAtVirtualMillis is required")
  }
  let exported_at = seed_json_int64_field(root, "exportedAtVirtualMillis")
  if exported_at < 0L {
    raise seed_import_error("exportedAtVirtualMillis must not be negative")
  }
  let policy_values = match root.get("policies") {
    Some(Array(values)) => values
    Some(_) => raise seed_import_error("policies must be an array")
    None => raise seed_import_error("policies is required")
  }
  let policies : Array[SeedTtlPolicyMetadata] = []
  let names : Map[String, Bool] = Map([])
  for policy_value in policy_values {
    let obj = seed_json_object(policy_value, "TTL metadata entry")
    let collection_id = seed_json_string_field(
      obj,
      "collectionId",
      required=true,
    )
    let field_path = seed_json_string_field(obj, "fieldPath", required=true)
    validate_ttl_policy_definition(collection_id, field_path) catch {
      @wire.StatusError(_, message) =>
        raise seed_import_error(
          "invalid TTL policy definition \{collection_id}: \{message}",
        )
      error => raise error
    }
    if names.get(collection_id) is Some(_) {
      raise seed_import_error("duplicate TTL metadata entry: \{collection_id}")
    }
    names[collection_id] = true
    policies.push(SeedTtlPolicyMetadata::{ collection_id, field_path, })
  }
  policies
}

///|
fn import_seed_ttl_policies(
  self : DocumentStore,
  policies : Array[SeedTtlPolicyMetadata],
) -> Unit raise {
  if self.main_frozen {
    raise frozen_main_error()
  }
  let state = self.branch("main")
  for imported in policies {
    state.ttl_policies[imported.collection_id] = imported.field_path
  }
}

///|
async fn read_seed_ttl_metadata(path : String) -> Array[SeedTtlPolicyMetadata]? {
  if !@fs.exists(path) {
    return None
  }
  Some(parse_seed_ttl_metadata(@fs.read_file(path).text()))
}

///|
fn frozen_main_documents(self : DocumentStore) -> Array[@firestore.Document] {
  // The router owns the cross-worker logical freeze decision. Worker-local
  // main_frozen is only set on workers that have materialized a non-main
  // branch, so it cannot be used here without making ExportMain depend on
  // branch/worker affinity.
  let state = self.branch("main")
  let names = state.documents.keys().collect()
  names.sort_by(compare_plain_strings)
  let documents : Array[@firestore.Document] = []
  for name in names {
    documents.push(clone_document(state.documents[name]))
  }
  documents
}

///|
/// Export frozen main in the official emulator export directory shape.
pub async fn export_frozen_main(
  self : DocumentStore,
  output_dir : String,
) -> Int32 {
  let documents = frozen_main_documents(self)
  let state = self.branch("main")
  let count = write_official_seed_export(
    documents,
    output_dir,
    state.clock_millis * 1000L,
  )
  @fs.write_file(
    output_dir + "/firestore_export/" + emulator_index_metadata_filename,
    encode_seed_index_metadata(state.composite_indexes, state.clock_millis),
    create_mode=CreateOrTruncate,
  )
  @fs.write_file(
    output_dir + "/firestore_export/" + emulator_ttl_metadata_filename,
    encode_seed_ttl_metadata(state.ttl_policies, state.clock_millis),
    create_mode=CreateOrTruncate,
  )
  count
}

///|
/// Load either a JSON fixture or an official emulator export into main. A
/// directory input is interpreted as a firebase-tools export root containing
/// `firestore_export/firestore_export.overall_export_metadata`.
pub async fn load_seed_import_file(
  store : DocumentStore,
  path : String,
) -> Int32 {
  if path == "" {
    return 0
  }
  let documents : Array[@firestore.Document] = []
  let mut index_metadata : (Int64, Array[SeedCompositeIndexMetadata])? = None
  let mut ttl_metadata : Array[SeedTtlPolicyMetadata]? = None
  let file_kind = @fs.kind(path)
  if file_kind is @fs.FileKind::Directory {
    let overall = path +
      "/firestore_export/firestore_export.overall_export_metadata"
    if !@fs.exists(overall) {
      raise seed_import_error(
        "export directory does not contain firestore_export/firestore_export.overall_export_metadata",
      )
    }
    index_metadata = read_seed_index_metadata(
      path + "/firestore_export/" + emulator_index_metadata_filename,
    )
    ttl_metadata = read_seed_ttl_metadata(
      path + "/firestore_export/" + emulator_ttl_metadata_filename,
    )
    for document in read_official_seed_export(overall) {
      documents.push(document)
    }
  } else if path.has_suffix(".overall_export_metadata") {
    index_metadata = read_seed_index_metadata(
      export_path_join(
        export_path_parent(path),
        emulator_index_metadata_filename,
      ),
    )
    ttl_metadata = read_seed_ttl_metadata(
      export_path_join(export_path_parent(path), emulator_ttl_metadata_filename),
    )
    for document in read_official_seed_export(path) {
      documents.push(document)
    }
  } else {
    let text = @fs.read_file(path).text()
    for document in parse_seed_fixture(text) {
      documents.push(document)
    }
  }
  let count = import_seed_documents(store, documents)
  match index_metadata {
    Some((exported_at, indexes)) =>
      import_seed_composite_indexes(store, exported_at, indexes)
    None => ()
  }
  match ttl_metadata {
    Some(policies) => import_seed_ttl_policies(store, policies)
    None => ()
  }
  count
}
