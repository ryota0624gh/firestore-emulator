///|
/// IMPORT-001 seed loading and frozen-main export. JSON fixtures are an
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
pub fn DocumentStore::import_seed_documents(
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
fn DocumentStore::frozen_main_documents(
  self : DocumentStore,
) -> Array[@firestore.Document] {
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
pub async fn DocumentStore::export_frozen_main(
  self : DocumentStore,
  output_dir : String,
) -> Int32 {
  let documents = self.frozen_main_documents()
  let state = self.branch("main")
  write_official_seed_export(documents, output_dir, state.clock_millis * 1000L)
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
  let file_kind = @fs.kind(path)
  if file_kind is @fs.FileKind::Directory {
    let overall = path +
      "/firestore_export/firestore_export.overall_export_metadata"
    if !@fs.exists(overall) {
      raise seed_import_error(
        "export directory does not contain firestore_export/firestore_export.overall_export_metadata",
      )
    }
    for document in read_official_seed_export(overall) {
      documents.push(document)
    }
  } else if path.has_suffix(".overall_export_metadata") {
    for document in read_official_seed_export(path) {
      documents.push(document)
    }
  } else {
    let text = @fs.read_file(path).text()
    for document in parse_seed_fixture(text) {
      documents.push(document)
    }
  }
  store.import_seed_documents(documents)
}
