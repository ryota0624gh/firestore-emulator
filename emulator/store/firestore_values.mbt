///|
/// Shared helpers for Firestore protobuf values, resource names, field masks,
/// and document transforms.

///|
pub fn invalid_argument(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::InvalidArgument, message)
}

///|
pub fn failed_precondition(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::FailedPrecondition, message)
}

///|
pub fn not_found(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::NotFound, message)
}

///|
pub fn already_exists(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::AlreadyExists, message)
}

///|
fn aborted(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::Aborted, message)
}

///|
fn resource_exhausted(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::ResourceExhausted, message)
}

///|
pub fn require_argument(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise invalid_argument(message)
  }
}

///|
pub fn timestamp_from_unix_millis(millis : Int64) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = millis / 1000
  timestamp.nanos = (millis % 1000 * 1000000).to_int()
  timestamp
}

///|
fn timestamp_equal(
  left : @wellknown.Timestamp,
  right : @wellknown.Timestamp,
) -> Bool {
  left.seconds == right.seconds && left.nanos == right.nanos
}

///|
fn validate_resource_id(id : String, kind : String) -> Unit raise {
  require_argument(id.length() > 0, kind + " ID must not be empty")
  require_argument(id != "." && id != "..", kind + " ID is reserved")
  require_argument(
    !(id.has_prefix("__") && id.has_suffix("__")),
    kind + " ID must not use the reserved __*__ form",
  )
  require_argument(id.length() <= 1500, kind + " ID is too long")
}

///|
fn compare_int64(left : Int64, right : Int64) -> Int32 {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}

///|
fn compare_int32(left : Int32, right : Int32) -> Int32 {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}

///|
fn compare_bytes(left : Bytes, right : Bytes) -> Int32 {
  let shared = if left.length() < right.length() {
    left.length()
  } else {
    right.length()
  }
  for i in 0..<shared {
    if left[i] < right[i] {
      return -1
    }
    if left[i] > right[i] {
      return 1
    }
  }
  compare_int32(left.length(), right.length())
}

///|
fn split_resource_name(name : String) -> Array[String] {
  name.split("/").map(part => part.to_owned()).collect()
}

///|
fn validate_document_parts(parts : Array[String]) -> Unit raise {
  for i in 5..<parts.length() {
    validate_resource_id(parts[i], "document path segment")
  }
}

///|
fn validate_document_name(name : String) -> Unit raise {
  let parts = split_resource_name(name)
  require_argument(parts.length() >= 7, "document name is too short: " + name)
  require_argument(
    parts[0] == "projects",
    "document name must start with projects/",
  )
  require_argument(
    parts[2] == "databases",
    "document name must contain databases/",
  )
  require_argument(
    parts[4] == "documents",
    "document name must contain documents/",
  )
  require_argument(parts[1].length() > 0, "project ID must not be empty")
  require_argument(parts[3].length() > 0, "database ID must not be empty")
  require_argument(
    (parts.length() - 5) % 2 == 0,
    "document path must alternate collection and document IDs",
  )
  validate_document_parts(parts)
}

///|
fn validate_database_name(name : String) -> Unit raise {
  let parts = split_resource_name(name)
  require_argument(
    parts.length() == 4,
    "database name must be projects/{project}/databases/{database}",
  )
  require_argument(
    parts[0] == "projects",
    "database name must start with projects/",
  )
  require_argument(
    parts[2] == "databases",
    "database name must contain databases/",
  )
  require_argument(parts[1].length() > 0, "project ID must not be empty")
  require_argument(parts[3].length() > 0, "database ID must not be empty")
}

///|
fn database_name_of_document(name : String) -> String {
  let parts = split_resource_name(name)
  if parts.length() < 4 {
    return ""
  }
  parts[0] + "/" + parts[1] + "/" + parts[2] + "/" + parts[3]
}

///|
fn validate_parent_name(parent : String) -> Unit raise {
  let parts = split_resource_name(parent)
  require_argument(parts.length() >= 5, "parent name is too short: " + parent)
  require_argument(
    parts[0] == "projects",
    "parent name must start with projects/",
  )
  require_argument(
    parts[2] == "databases",
    "parent name must contain databases/",
  )
  require_argument(
    parts[4] == "documents",
    "parent name must contain documents/",
  )
  require_argument(parts[1].length() > 0, "project ID must not be empty")
  require_argument(parts[3].length() > 0, "database ID must not be empty")
  if parts.length() > 5 {
    require_argument(
      (parts.length() - 5) % 2 == 0,
      "parent document path must alternate collection and document IDs",
    )
    validate_document_parts(parts)
  }
}

///|
fn validate_collection_id(collection_id : String) -> Unit raise {
  validate_resource_id(collection_id, "collection")
  require_argument(
    !collection_id.contains_char('/'),
    "collection ID must not contain '/'",
  )
}

///|
fn validate_document_id(document_id : String) -> Unit raise {
  validate_resource_id(document_id, "document")
  require_argument(
    !document_id.contains_char('/'),
    "document ID must not contain '/'",
  )
}

///|
fn is_simple_field_char(c : Char, first : Bool) -> Bool {
  if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_' {
    return true
  }
  !first && c >= '0' && c <= '9'
}

///|
/// Validate and push one field path segment.
fn push_field_path_segment(
  parts : Array[String],
  current : Array[Char],
  simple_segment : Bool,
  backquoted : Bool,
) -> Unit raise {
  require_argument(current.length() > 0, "field path contains an empty segment")
  let segment = String::from_array(current)
  require_argument(
    !(segment.has_prefix("__") && segment.has_suffix("__")),
    "field path segment must not use the reserved __*__ form",
  )
  require_argument(
    backquoted || simple_segment,
    "field path segment with special characters must be backquoted",
  )
  parts.push(segment)
}

///|
/// Parse the dotted Firestore field path syntax. Backquoted segments may
/// contain dots and other special characters. A backslash escapes the next
/// character inside a backquoted segment.
fn parse_field_path(path : String) -> Array[String] raise {
  require_argument(path.length() > 0, "field path must not be empty")
  let parts : Array[String] = []
  let current : Array[Char] = []
  let mut in_backticks = false
  let mut escaped = false
  let mut after_backtick = false
  let mut backquoted = false
  let mut simple_segment = true
  let mut segment_start = true
  for c in path {
    if escaped {
      current.push(c)
      escaped = false
      segment_start = false
      continue
    }
    if in_backticks {
      if c == '\\' {
        escaped = true
        continue
      }
      if c == '`' {
        in_backticks = false
        after_backtick = true
        continue
      }
      current.push(c)
      segment_start = false
      continue
    }
    if after_backtick {
      if c != '.' {
        raise invalid_argument(
          "backquoted field path segments must end at a dot or the path end",
        )
      }
      push_field_path_segment(parts, current, simple_segment, backquoted)
      current.clear()
      in_backticks = false
      escaped = false
      after_backtick = false
      backquoted = false
      simple_segment = true
      segment_start = true
      continue
    }
    if c == '`' {
      if current.length() != 0 {
        raise invalid_argument(
          "backquoted field path segments must start at a segment boundary",
        )
      }
      in_backticks = true
      backquoted = true
      continue
    }
    if c == '.' {
      push_field_path_segment(parts, current, simple_segment, backquoted)
      current.clear()
      simple_segment = true
      backquoted = false
      segment_start = true
      continue
    }
    if !is_simple_field_char(c, segment_start) {
      simple_segment = false
    }
    current.push(c)
    segment_start = false
  }
  require_argument(!escaped, "field path ends with an escape character")
  require_argument(
    !in_backticks,
    "field path has an unterminated backquoted segment",
  )
  push_field_path_segment(parts, current, simple_segment, backquoted)
  parts
}

///|
fn validate_mask(mask : @firestore.DocumentMask?) -> Unit raise {
  match mask {
    Some(document_mask) =>
      for path in document_mask.field_paths {
        ignore(parse_field_path(path))
      }
    None => ()
  }
}

///|
pub fn string_value(text : String) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::StringValue(text)
  value
}

///|
pub fn integer_value(integer : Int64) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::IntegerValue(integer)
  value
}

///|
pub fn double_value(double : Double) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::DoubleValue(double)
  value
}

///|
fn map_value(fields : Map[String, @firestore.Value]) -> @firestore.Value {
  let map : @firestore.MapValue = Default::default()
  map.fields = fields
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::MapValue(map)
  value
}

///|
fn array_value(values : Array[@firestore.Value]) -> @firestore.Value {
  let array : @firestore.ArrayValue = Default::default()
  array.values = values
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::ArrayValue(array)
  value
}

///|
fn clone_value(value : @firestore.Value) -> @firestore.Value {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      let values : Array[@firestore.Value] = []
      for item in array.values {
        values.push(clone_value(item))
      }
      array_value(values)
    }
    @firestore.Value_ValueType::MapValue(map) => {
      let fields : Map[String, @firestore.Value] = Map([])
      for key, item in map.fields {
        fields[key] = clone_value(item)
      }
      map_value(fields)
    }
    other => {
      let cloned : @firestore.Value = Default::default()
      cloned.value_type = other
      cloned
    }
  }
}

///|
/// Firestore document timestamps are stored at microsecond precision. Query
/// operands deliberately do not use this normalization: they keep the client's
/// original nanosecond value.
fn truncate_timestamp_to_micros(
  timestamp : @wellknown.Timestamp,
) -> @wellknown.Timestamp {
  let truncated : @wellknown.Timestamp = Default::default()
  truncated.seconds = timestamp.seconds
  truncated.nanos = timestamp.nanos - timestamp.nanos % 1000
  truncated
}

///|
fn normalize_document_value(value : @firestore.Value) -> @firestore.Value {
  match value.value_type {
    @firestore.Value_ValueType::TimestampValue(timestamp) => {
      let normalized : @firestore.Value = Default::default()
      normalized.value_type = @firestore.Value_ValueType::TimestampValue(
        truncate_timestamp_to_micros(timestamp),
      )
      normalized
    }
    @firestore.Value_ValueType::ArrayValue(array) => {
      let values : Array[@firestore.Value] = []
      for item in array.values {
        values.push(normalize_document_value(item))
      }
      array_value(values)
    }
    @firestore.Value_ValueType::MapValue(map) => {
      let fields : Map[String, @firestore.Value] = Map([])
      for key, item in map.fields {
        fields[key] = normalize_document_value(item)
      }
      map_value(fields)
    }
    _ => clone_value(value)
  }
}

///|
fn normalize_document_fields(
  fields : Map[String, @firestore.Value],
) -> Map[String, @firestore.Value] {
  let normalized : Map[String, @firestore.Value] = Map([])
  for key, value in fields {
    normalized[key] = normalize_document_value(value)
  }
  normalized
}

///|
pub fn clone_document(document : @firestore.Document) -> @firestore.Document {
  let cloned : @firestore.Document = Default::default()
  cloned.name = document.name
  for key, value in document.fields {
    cloned.fields[key] = clone_value(value)
  }
  cloned.create_time = document.create_time
  cloned.update_time = document.update_time
  cloned
}

///|
fn get_field_in_map(
  fields : Map[String, @firestore.Value],
  parts : Array[String],
  index : Int32,
) -> @firestore.Value? {
  if index >= parts.length() {
    return None
  }
  match fields.get(parts[index]) {
    Some(value) =>
      if index == parts.length() - 1 {
        Some(value)
      } else {
        match value.value_type {
          @firestore.Value_ValueType::MapValue(map) =>
            get_field_in_map(map.fields, parts, index + 1)
          _ => None
        }
      }
    None => None
  }
}

///|
fn get_field(
  document : @firestore.Document,
  path : String,
) -> @firestore.Value? raise {
  let parts = parse_field_path(path)
  get_field_in_map(document.fields, parts, 0)
}

///|
fn set_field_in_map(
  fields : Map[String, @firestore.Value],
  parts : Array[String],
  index : Int32,
  value : @firestore.Value,
) -> Unit {
  let key = parts[index]
  if index == parts.length() - 1 {
    fields[key] = clone_value(value)
    return
  }
  let child = match fields.get(key) {
    Some(existing) =>
      match existing.value_type {
        @firestore.Value_ValueType::MapValue(_) => existing
        _ => {
          let replacement = map_value(Map([]))
          fields[key] = replacement
          replacement
        }
      }
    None => {
      let replacement = map_value(Map([]))
      fields[key] = replacement
      replacement
    }
  }
  match child.value_type {
    @firestore.Value_ValueType::MapValue(map) =>
      set_field_in_map(map.fields, parts, index + 1, value)
    _ => ()
  }
}

///|
fn set_field(
  document : @firestore.Document,
  path : String,
  value : @firestore.Value,
) -> Unit raise {
  let parts = parse_field_path(path)
  set_field_in_map(document.fields, parts, 0, value)
}

///|
fn delete_field_in_map(
  fields : Map[String, @firestore.Value],
  parts : Array[String],
  index : Int32,
) -> Unit {
  let key = parts[index]
  if index == parts.length() - 1 {
    fields.remove(key)
    return
  }
  match fields.get(key) {
    Some(value) =>
      match value.value_type {
        @firestore.Value_ValueType::MapValue(map) =>
          delete_field_in_map(map.fields, parts, index + 1)
        _ => ()
      }
    None => ()
  }
}

///|
fn delete_field(document : @firestore.Document, path : String) -> Unit raise {
  let parts = parse_field_path(path)
  delete_field_in_map(document.fields, parts, 0)
}

///|
fn apply_read_mask(
  document : @firestore.Document,
  mask : @firestore.DocumentMask?,
) -> @firestore.Document raise {
  validate_mask(mask)
  match mask {
    None => clone_document(document)
    Some(document_mask) => {
      let filtered : @firestore.Document = Default::default()
      filtered.name = document.name
      filtered.create_time = document.create_time
      filtered.update_time = document.update_time
      for path in document_mask.field_paths {
        match get_field(document, path) {
          Some(value) => set_field(filtered, path, value)
          None => ()
        }
      }
      filtered
    }
  }
}

///|
/// Firestore transform equality treats equivalent integer and double numeric
/// values as equal, and NaN as equal to NaN. Other values compare
/// structurally.
fn value_equal(left : @firestore.Value, right : @firestore.Value) -> Bool {
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::IntegerValue(left_int),
      @firestore.Value_ValueType::DoubleValue(right_double),
    ) => compare_int_double(left_int, right_double) == 0
    (
      @firestore.Value_ValueType::DoubleValue(left_double),
      @firestore.Value_ValueType::IntegerValue(right_int),
    ) => compare_int_double(right_int, left_double) == 0
    (
      @firestore.Value_ValueType::DoubleValue(left_double),
      @firestore.Value_ValueType::DoubleValue(right_double),
    ) => left_double.total_compare(right_double) == 0
    (
      @firestore.Value_ValueType::ArrayValue(left_array),
      @firestore.Value_ValueType::ArrayValue(right_array),
    ) => {
      if left_array.values.length() != right_array.values.length() {
        return false
      }
      for i in 0..<left_array.values.length() {
        if !value_equal(left_array.values[i], right_array.values[i]) {
          return false
        }
      }
      true
    }
    (
      @firestore.Value_ValueType::MapValue(left_map),
      @firestore.Value_ValueType::MapValue(right_map),
    ) => {
      if left_map.fields.length() != right_map.fields.length() {
        return false
      }
      for key, left_value in left_map.fields {
        match right_map.fields.get(key) {
          Some(right_value) =>
            if !value_equal(left_value, right_value) {
              return false
            }
          None => return false
        }
      }
      true
    }
    (left_type, right_type) => left_type == right_type
  }
}

///|
/// Storage equality detects whether a write actually changed the document.
/// Unlike transform operand equality, integer and double values are different
/// types even when numerically equivalent; NaN is the same stored value as
/// NaN so repeated transforms do not look like mutations.
fn stored_value_equal(
  left : @firestore.Value,
  right : @firestore.Value,
) -> Bool {
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::DoubleValue(left_double),
      @firestore.Value_ValueType::DoubleValue(right_double),
    ) =>
      if left_double.is_nan() && right_double.is_nan() {
        true
      } else {
        left_double == right_double
      }
    (
      @firestore.Value_ValueType::ArrayValue(left_array),
      @firestore.Value_ValueType::ArrayValue(right_array),
    ) => {
      if left_array.values.length() != right_array.values.length() {
        return false
      }
      for i in 0..<left_array.values.length() {
        if !stored_value_equal(left_array.values[i], right_array.values[i]) {
          return false
        }
      }
      true
    }
    (
      @firestore.Value_ValueType::MapValue(left_map),
      @firestore.Value_ValueType::MapValue(right_map),
    ) => stored_fields_equal(left_map.fields, right_map.fields)
    (left_type, right_type) => left_type == right_type
  }
}

///|
fn stored_fields_equal(
  left : Map[String, @firestore.Value],
  right : Map[String, @firestore.Value],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for key, left_value in left {
    match right.get(key) {
      Some(right_value) =>
        if !stored_value_equal(left_value, right_value) {
          return false
        }
      None => return false
    }
  }
  true
}

///|
fn array_contains(
  values : Array[@firestore.Value],
  needle : @firestore.Value,
) -> Bool {
  for value in values {
    if value_equal(value, needle) {
      return true
    }
  }
  false
}

///|
fn numeric_increment(
  current : @firestore.Value?,
  operand : @firestore.Value,
) -> @firestore.Value raise {
  let operand_kind = operand.value_type
  match operand_kind {
    @firestore.Value_ValueType::IntegerValue(operand_int) =>
      match current {
        Some(existing) =>
          match existing.value_type {
            @firestore.Value_ValueType::IntegerValue(existing_int) => {
              if operand_int > 0 &&
                existing_int > @int64.MAX_VALUE - operand_int {
                return integer_value(@int64.MAX_VALUE)
              }
              if operand_int < 0 &&
                existing_int < @int64.MIN_VALUE - operand_int {
                return integer_value(@int64.MIN_VALUE)
              }
              integer_value(existing_int + operand_int)
            }
            @firestore.Value_ValueType::DoubleValue(existing_double) =>
              double_value(existing_double + operand_int.to_double())
            _ => clone_value(operand)
          }
        None => clone_value(operand)
      }
    @firestore.Value_ValueType::DoubleValue(operand_double) =>
      match current {
        Some(existing) =>
          match existing.value_type {
            @firestore.Value_ValueType::IntegerValue(existing_int) =>
              double_value(existing_int.to_double() + operand_double)
            @firestore.Value_ValueType::DoubleValue(existing_double) =>
              double_value(existing_double + operand_double)
            _ => clone_value(operand)
          }
        None => clone_value(operand)
      }
    _ =>
      raise invalid_argument(
        "increment transform requires an integer or double operand",
      )
  }
}

///|
fn compare_transform_int_double(left : Int64, right : Double) -> Int32 {
  if left == 0L && right == 0.0 {
    return 0
  }
  compare_int_double(left, right)
}

///|
fn compare_transform_doubles(left : Double, right : Double) -> Int32 {
  if left == 0.0 && right == 0.0 {
    0
  } else if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}

///|
fn compare_transform_numbers(
  left : @firestore.Value,
  right : @firestore.Value,
) -> Int32 {
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::IntegerValue(left_value),
      @firestore.Value_ValueType::IntegerValue(right_value),
    ) => compare_int64(left_value, right_value)
    (
      @firestore.Value_ValueType::IntegerValue(left_value),
      @firestore.Value_ValueType::DoubleValue(right_value),
    ) => compare_transform_int_double(left_value, right_value)
    (
      @firestore.Value_ValueType::DoubleValue(left_value),
      @firestore.Value_ValueType::IntegerValue(right_value),
    ) => -compare_transform_int_double(right_value, left_value)
    (
      @firestore.Value_ValueType::DoubleValue(left_value),
      @firestore.Value_ValueType::DoubleValue(right_value),
    ) => compare_transform_doubles(left_value, right_value)
    _ => 0
  }
}

///|
fn is_double_nan(value : @firestore.Value) -> Bool {
  match value.value_type {
    @firestore.Value_ValueType::DoubleValue(double) => double.is_nan()
    _ => false
  }
}

///|
fn numeric_minimum_maximum(
  current : @firestore.Value?,
  operand : @firestore.Value,
  maximum : Bool,
) -> @firestore.Value raise {
  match operand.value_type {
    @firestore.Value_ValueType::IntegerValue(_)
    | @firestore.Value_ValueType::DoubleValue(_) => ()
    _ => raise invalid_argument("Input must be int64 or double.")
  }
  match current {
    Some(existing) =>
      match existing.value_type {
        @firestore.Value_ValueType::IntegerValue(_)
        | @firestore.Value_ValueType::DoubleValue(_) => {
          if is_double_nan(existing) || is_double_nan(operand) {
            return if is_double_nan(existing) {
              clone_value(existing)
            } else {
              clone_value(operand)
            }
          }
          let compared = compare_transform_numbers(existing, operand)
          let use_operand = if maximum { compared < 0 } else { compared > 0 }
          if use_operand {
            clone_value(operand)
          } else {
            clone_value(existing)
          }
        }
        _ => clone_value(operand)
      }
    None => clone_value(operand)
  }
}

///|
fn current_array(current : @firestore.Value?) -> Array[@firestore.Value] {
  match current {
    Some(existing) =>
      match existing.value_type {
        @firestore.Value_ValueType::ArrayValue(array) => {
          let values : Array[@firestore.Value] = []
          for item in array.values {
            values.push(clone_value(item))
          }
          values
        }
        _ => []
      }
    None => []
  }
}

///|
fn apply_field_transform(
  document : @firestore.Document,
  transform : @firestore.DocumentTransform_FieldTransform,
  request_time : @wellknown.Timestamp,
) -> @firestore.Value raise {
  ignore(parse_field_path(transform.field_path))
  let current = get_field(document, transform.field_path)
  match transform.transform_type {
    @firestore.DocumentTransform_FieldTransform_TransformType::SetToServerValue(
      server_value,
    ) =>
      match server_value {
        @firestore.DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME => {
          let value : @firestore.Value = Default::default()
          value.value_type = @firestore.Value_ValueType::TimestampValue(
            request_time,
          )
          set_field(document, transform.field_path, value)
          value
        }
        _ => raise invalid_argument("set_to_server_value must be REQUEST_TIME")
      }
    @firestore.DocumentTransform_FieldTransform_TransformType::Increment(
      operand,
    ) => {
      let result = numeric_increment(current, operand)
      set_field(document, transform.field_path, result)
      result
    }
    @firestore.DocumentTransform_FieldTransform_TransformType::AppendMissingElements(
      elements,
    ) => {
      let values = current_array(current)
      let result : @firestore.Value = Default::default()
      for element in elements.values {
        let normalized_element = normalize_document_value(element)
        if !array_contains(values, normalized_element) {
          values.push(normalized_element)
        }
      }
      result.value_type = @firestore.Value_ValueType::ArrayValue({ values, })
      set_field(document, transform.field_path, result)
      let null_result : @firestore.Value = Default::default()
      null_result.value_type = @firestore.Value_ValueType::NullValue(
        @wellknown.NullValue::NULL_VALUE,
      )
      null_result
    }
    @firestore.DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(
      elements,
    ) => {
      let existing = current_array(current)
      let removals : Array[@firestore.Value] = []
      for element in elements.values {
        removals.push(normalize_document_value(element))
      }
      let values : Array[@firestore.Value] = []
      for element in existing {
        let mut remove = false
        for removal in removals {
          if value_equal(element, removal) {
            remove = true
            break
          }
        }
        if !remove {
          values.push(element)
        }
      }
      let result : @firestore.Value = Default::default()
      result.value_type = @firestore.Value_ValueType::ArrayValue({ values, })
      set_field(document, transform.field_path, result)
      let null_result : @firestore.Value = Default::default()
      null_result.value_type = @firestore.Value_ValueType::NullValue(
        @wellknown.NullValue::NULL_VALUE,
      )
      null_result
    }
    @firestore.DocumentTransform_FieldTransform_TransformType::Maximum(operand) => {
      let result = numeric_minimum_maximum(current, operand, true)
      set_field(document, transform.field_path, result)
      result
    }
    @firestore.DocumentTransform_FieldTransform_TransformType::Minimum(operand) => {
      let result = numeric_minimum_maximum(current, operand, false)
      set_field(document, transform.field_path, result)
      result
    }
    @firestore.DocumentTransform_FieldTransform_TransformType::NotSet =>
      raise invalid_argument("field transform type is required")
  }
}

///|
pub fn apply_field_transforms(
  document : @firestore.Document,
  transforms : Array[@firestore.DocumentTransform_FieldTransform],
  request_time : @wellknown.Timestamp,
) -> Array[@firestore.Value] raise {
  let results : Array[@firestore.Value] = []
  for transform in transforms {
    results.push(apply_field_transform(document, transform, request_time))
  }
  results
}

///|
fn encode_document(document : @firestore.Document) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(document, writer)
  writer.to_bytes()
}

///|
fn encode_list_documents_response(
  response : @firestore.ListDocumentsResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
fn encode_batch_get_documents_response(
  response : @firestore.BatchGetDocumentsResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
fn encode_commit_response(response : @firestore.CommitResponse) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
fn encode_begin_transaction_response(
  response : @firestore.BeginTransactionResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
fn decode_begin_transaction_request(
  payload : Bytes,
) -> @firestore.BeginTransactionRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed BeginTransactionRequest protobuf")
  }
}

///|
fn decode_rollback_request(payload : Bytes) -> @firestore.RollbackRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed RollbackRequest protobuf")
  }
}

///|
fn decode_commit_request(payload : Bytes) -> @firestore.CommitRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed CommitRequest protobuf")
  }
}

///|
fn decode_get_document_request(
  payload : Bytes,
) -> @firestore.GetDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed GetDocumentRequest protobuf")
  }
}

///|
fn decode_create_document_request(
  payload : Bytes,
) -> @firestore.CreateDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed CreateDocumentRequest protobuf")
  }
}

///|
fn decode_update_document_request(
  payload : Bytes,
) -> @firestore.UpdateDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed UpdateDocumentRequest protobuf")
  }
}

///|
fn decode_delete_document_request(
  payload : Bytes,
) -> @firestore.DeleteDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed DeleteDocumentRequest protobuf")
  }
}

///|
fn decode_batch_get_documents_request(
  payload : Bytes,
) -> @firestore.BatchGetDocumentsRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed BatchGetDocumentsRequest protobuf")
  }
}

///|
fn decode_list_documents_request(
  payload : Bytes,
) -> @firestore.ListDocumentsRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed ListDocumentsRequest protobuf")
  }
}

///|
fn encode_run_query_response(
  response : @firestore.RunQueryResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
fn decode_run_query_request(
  payload : Bytes,
) -> @firestore.RunQueryRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed RunQueryRequest protobuf")
  }
}
