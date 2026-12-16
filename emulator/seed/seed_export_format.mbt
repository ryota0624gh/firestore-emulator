///|
/// Official Firestore emulator export format primitives. The format is the
/// Datastore-v3 EntityProto payload framed as LevelDB log records; this file
/// implements the small proto2 wire subset needed by those records.

///|
priv enum WireValue {
  Varint(UInt64)
  Fixed64(UInt64)
  BytesValue(Bytes)
  GroupValue(Array[WireField])
}

///|
priv struct WireField {
  number : Int32
  value : WireValue
}

///|
priv struct WireReader {
  data : Bytes
  mut position : Int32
}

///|
fn seed_format_error(message : String) -> Failure {
  Failure::Failure("invalid seed export: \{message}")
}

///|
fn WireReader::remaining(self : WireReader) -> Int32 {
  self.data.length() - self.position
}

///|
fn WireReader::read_byte(self : WireReader) -> Byte raise {
  if self.position >= self.data.length() {
    raise seed_format_error("truncated protobuf input")
  }
  let value = self.data[self.position]
  self.position += 1
  value
}

///|
fn WireReader::read_varint(self : WireReader) -> UInt64 raise {
  let mut value = 0UL
  let mut shift = 0
  for ;; {
    if shift >= 70 {
      raise seed_format_error("protobuf varint is too long")
    }
    let byte = self.read_byte().to_int()
    value = value | ((byte & 0x7f).to_uint64() << shift)
    if (byte & 0x80) == 0 {
      return value
    }
    shift += 7
  }
  raise seed_format_error("unreachable protobuf varint state")
}

///|
fn WireReader::read_exact(self : WireReader, length : Int32) -> Bytes raise {
  if length < 0 || self.remaining() < length {
    raise seed_format_error("truncated protobuf field")
  }
  let start = self.position
  self.position += length
  self.data[start:self.position].to_owned()
}

///|
fn WireReader::read_fixed64(self : WireReader) -> UInt64 raise {
  let bytes = self.read_exact(8)
  let mut value = 0UL
  for i in 0..<8 {
    value = value | (bytes[i].to_int().to_uint64() << (i * 8))
  }
  value
}

///|
fn read_wire_fields_until(
  reader : WireReader,
  closing_group : Int32?,
) -> Array[WireField] raise {
  let fields : Array[WireField] = []
  while reader.remaining() > 0 {
    let key = reader.read_varint()
    let number = (key >> 3).to_int()
    let wire_type = (key & 7UL).to_int()
    if wire_type == 4 {
      match closing_group {
        Some(expected) =>
          if number == expected {
            return fields
          } else {
            raise seed_format_error("protobuf end-group field mismatch")
          }
        None => raise seed_format_error("unexpected protobuf end group")
      }
    }
    if number <= 0 {
      raise seed_format_error("protobuf field number must be positive")
    }
    let value = match wire_type {
      0 => WireValue::Varint(reader.read_varint())
      1 => WireValue::Fixed64(reader.read_fixed64())
      2 => {
        let length = reader.read_varint().to_int()
        WireValue::BytesValue(reader.read_exact(length))
      }
      3 => WireValue::GroupValue(read_wire_fields_until(reader, Some(number)))
      _ =>
        raise seed_format_error("unsupported protobuf wire type \{wire_type}")
    }
    fields.push(WireField::{ number, value, })
  }
  match closing_group {
    Some(_) => raise seed_format_error("truncated protobuf group")
    None => fields
  }
}

///|
fn parse_wire_fields(data : Bytes) -> Array[WireField] raise {
  read_wire_fields_until(WireReader::{ data, position: 0, }, None)
}

///|
fn wire_values(fields : Array[WireField], number : Int32) -> Array[WireValue] {
  let values : Array[WireValue] = []
  for field in fields {
    if field.number == number {
      values.push(field.value)
    }
  }
  values
}

///|
fn wire_optional(fields : Array[WireField], number : Int32) -> WireValue? {
  for field in fields {
    if field.number == number {
      return Some(field.value)
    }
  }
  None
}

///|
fn wire_bytes(value : WireValue) -> Bytes raise {
  match value {
    WireValue::BytesValue(bytes) => bytes
    _ => raise seed_format_error("expected a length-delimited protobuf field")
  }
}

///|
fn wire_group(value : WireValue) -> Array[WireField] raise {
  match value {
    WireValue::GroupValue(fields) => fields
    _ => raise seed_format_error("expected a protobuf group field")
  }
}

///|
fn wire_varint(value : WireValue) -> UInt64 raise {
  match value {
    WireValue::Varint(number) => number
    _ => raise seed_format_error("expected a protobuf varint field")
  }
}

///|
fn wire_fixed64(value : WireValue) -> UInt64 raise {
  match value {
    WireValue::Fixed64(number) => number
    _ => raise seed_format_error("expected a protobuf fixed64 field")
  }
}

///|
fn wire_string_bytes(bytes : Bytes) -> String raise {
  @utf8.decode(bytes[:]) catch {
    _ => raise seed_format_error("protobuf string is not valid UTF-8")
  }
}

///|
fn wire_string(value : WireValue) -> String raise {
  wire_string_bytes(wire_bytes(value))
}

///|
fn proto_write_varint(buf : @buffer.Buffer, value : UInt64) -> Unit {
  let mut rest = value
  for ;; {
    if rest < 0x80UL {
      buf.write_byte(rest.to_byte())
      return
    }
    buf.write_byte(((rest & 0x7fUL) | 0x80UL).to_byte())
    rest = rest >> 7
  }
}

///|
fn proto_write_key(
  buf : @buffer.Buffer,
  number : Int32,
  wire_type : Int32,
) -> Unit {
  proto_write_varint(buf, ((number << 3) | wire_type).to_uint64())
}

///|
fn proto_write_raw_varint_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : UInt64,
) -> Unit {
  proto_write_key(buf, number, 0)
  proto_write_varint(buf, value)
}

///|
fn proto_write_int64_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : Int64,
) -> Unit {
  proto_write_raw_varint_field(buf, number, value.reinterpret_as_uint64())
}

///|
fn proto_write_bool_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : Bool,
) -> Unit {
  proto_write_raw_varint_field(buf, number, if value { 1UL } else { 0UL })
}

///|
fn proto_write_fixed64_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : UInt64,
) -> Unit {
  proto_write_key(buf, number, 1)
  buf.write_uint64_le(value)
}

///|
fn proto_write_bytes_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : Bytes,
) -> Unit {
  proto_write_key(buf, number, 2)
  proto_write_varint(buf, value.length().to_uint64())
  buf.write_bytesview(value[:])
}

///|
fn proto_write_string_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : String,
) -> Unit {
  proto_write_bytes_field(buf, number, @utf8.encode(value))
}

///|
fn proto_write_message_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : Bytes,
) -> Unit {
  proto_write_bytes_field(buf, number, value)
}

///|
fn proto_write_group_field(
  buf : @buffer.Buffer,
  number : Int32,
  value : Bytes,
) -> Unit {
  proto_write_key(buf, number, 3)
  buf.write_bytesview(value[:])
  proto_write_key(buf, number, 4)
}

///|
fn crc32c_append(initial : UInt32, data : Bytes) -> UInt32 {
  let polynomial = 0x82f63b78U
  let mut crc = 0xffffffffU - initial
  for byte in data {
    crc = crc ^ byte.to_int().reinterpret_as_uint()
    for _ in 0..<8 {
      if (crc & 1U) == 1U {
        crc = (crc >> 1) ^ polynomial
      } else {
        crc = crc >> 1
      }
    }
  }
  0xffffffffU - crc
}

///|
fn crc32c_append_byte(initial : UInt32, byte : Byte) -> UInt32 {
  crc32c_append(initial, Bytes::make(1, byte))
}

///|
pub fn leveldb_masked_crc(kind : Int32, payload : Bytes) -> UInt32 {
  let first = crc32c_append_byte(0U, kind.to_byte())
  let crc = crc32c_append(first, payload)
  ((crc >> 15) | (crc << 17)) + 0xa282ead8U
}

///|
pub(all) struct LevelLogWriter {
  buf : @buffer.Buffer
  mut block_position : Int32
}

///|
pub fn LevelLogWriter::new() -> LevelLogWriter {
  LevelLogWriter::{ buf: @buffer.Buffer(), block_position: 0, }
}

///|
fn level_log_write_fragment(
  writer : LevelLogWriter,
  kind : Int32,
  payload : Bytes,
) -> Unit {
  let crc = leveldb_masked_crc(kind, payload)
  writer.buf.write_uint_le(crc)
  writer.buf.write_byte((payload.length() & 0xff).to_byte())
  writer.buf.write_byte(((payload.length() >> 8) & 0xff).to_byte())
  writer.buf.write_byte(kind.to_byte())
  writer.buf.write_bytesview(payload[:])
  writer.block_position += 7 + payload.length()
  if writer.block_position == 32768 {
    writer.block_position = 0
  }
}

///|
pub fn LevelLogWriter::write_record(
  self : LevelLogWriter,
  record : Bytes,
) -> Unit {
  let mut position = 0
  let mut first = true
  for ;; {
    let remaining_in_block = 32768 - self.block_position
    if remaining_in_block < 7 {
      for _ in 0..<remaining_in_block {
        self.buf.write_byte(b'\x00')
      }
      self.block_position = 0
    }
    let capacity = 32768 - self.block_position - 7
    let remaining = record.length() - position
    let length = if remaining < capacity { remaining } else { capacity }
    let last = length == remaining
    let kind = if first && last {
      1
    } else if first {
      2
    } else if last {
      4
    } else {
      3
    }
    let payload = record[position:position + length].to_owned()
    level_log_write_fragment(self, kind, payload)
    if last {
      return
    }
    position += length
    first = false
  }
}

///|
pub fn LevelLogWriter::bytes(self : LevelLogWriter) -> Bytes {
  self.buf.to_bytes()
}

///|
pub(all) struct LevelLogReader {
  data : Bytes
  mut position : Int32
  mut assembly : Array[Byte]?
}

///|
pub fn LevelLogReader::new(data : Bytes) -> LevelLogReader {
  LevelLogReader::{ data, position: 0, assembly: None, }
}

///|
fn level_log_read_u16_le(data : Bytes, offset : Int32) -> Int32 {
  data[offset].to_int() | (data[offset + 1].to_int() << 8)
}

///|
fn level_log_read_u32_le(data : Bytes, offset : Int32) -> UInt32 {
  let mut value = 0U
  for i in 0..<4 {
    value = value | (data[offset + i].to_int().reinterpret_as_uint() << (i * 8))
  }
  value
}

///|
fn level_log_zeroes(data : Bytes, start : Int32, end : Int32) -> Bool {
  for i in start..<end {
    if data[i] != b'\x00' {
      return false
    }
  }
  true
}

///|
fn LevelLogReader::read_fragment(
  self : LevelLogReader,
) -> (Int32, Bytes)? raise {
  for ;; {
    if self.position >= self.data.length() {
      return None
    }
    let block_offset = self.position % 32768
    let block_end = self.position + (32768 - block_offset)
    let data_end = if block_end < self.data.length() {
      block_end
    } else {
      self.data.length()
    }
    let remaining = data_end - self.position
    if remaining < 7 {
      if !level_log_zeroes(self.data, self.position, data_end) {
        raise seed_format_error("truncated LevelDB log fragment header")
      }
      self.position = data_end
      continue
    }
    let checksum = level_log_read_u32_le(self.data, self.position)
    let length = level_log_read_u16_le(self.data, self.position + 4)
    let kind = self.data[self.position + 6].to_int()
    if checksum == 0U && length == 0 && kind == 0 {
      if !level_log_zeroes(self.data, self.position, data_end) {
        raise seed_format_error("invalid zero LevelDB log fragment header")
      }
      self.position = data_end
      continue
    }
    if kind < 1 || kind > 4 {
      raise seed_format_error("invalid LevelDB log fragment type \{kind}")
    }
    let payload_start = self.position + 7
    let payload_end = payload_start + length
    if payload_end > data_end {
      raise seed_format_error("truncated LevelDB log fragment payload")
    }
    let payload = self.data[payload_start:payload_end].to_owned()
    let actual = leveldb_masked_crc(kind, payload)
    if actual != checksum {
      raise seed_format_error("LevelDB log checksum mismatch")
    }
    self.position = payload_end
    return Some((kind, payload))
  }
  raise seed_format_error("unreachable LevelDB reader state")
}

///|
fn bytes_append(target : Array[Byte], bytes : Bytes) -> Unit {
  for byte in bytes {
    target.push(byte)
  }
}

///|
fn bytes_from_array(bytes : Array[Byte]) -> Bytes {
  let buf = @buffer.Buffer()
  for byte in bytes {
    buf.write_byte(byte)
  }
  buf.to_bytes()
}

///|
pub fn LevelLogReader::next_record(self : LevelLogReader) -> Bytes? raise {
  for ;; {
    let fragment = self.read_fragment()
    match fragment {
      None => {
        if self.assembly is Some(_) {
          raise seed_format_error("incomplete LevelDB log record")
        }
        return None
      }
      Some((kind, payload)) =>
        match kind {
          1 => {
            if self.assembly is Some(_) {
              raise seed_format_error("FULL fragment interrupted a record")
            }
            if payload.length() > 16777216 {
              raise seed_format_error("LevelDB log record is too large")
            }
            return Some(payload)
          }
          2 => {
            if self.assembly is Some(_) {
              raise seed_format_error("FIRST fragment interrupted a record")
            }
            let assembled : Array[Byte] = []
            bytes_append(assembled, payload)
            if assembled.length() > 16777216 {
              raise seed_format_error("LevelDB log record is too large")
            }
            self.assembly = Some(assembled)
          }
          3 =>
            match self.assembly {
              Some(assembled) => {
                bytes_append(assembled, payload)
                if assembled.length() > 16777216 {
                  raise seed_format_error("LevelDB log record is too large")
                }
              }
              None => raise seed_format_error("MIDDLE fragment without FIRST")
            }
          4 =>
            match self.assembly {
              Some(assembled) => {
                bytes_append(assembled, payload)
                if assembled.length() > 16777216 {
                  raise seed_format_error("LevelDB log record is too large")
                }
                self.assembly = None
                return Some(bytes_from_array(assembled))
              }
              None => raise seed_format_error("LAST fragment without FIRST")
            }
          _ => raise seed_format_error("invalid LevelDB log fragment type")
        }
    }
  }
  raise seed_format_error("unreachable LevelDB record reader state")
}

///|
#derive(Eq)
priv struct ExportPathElement {
  collection : String
  name : String
}

///|
priv struct ExportProperty {
  meaning : Int64
  name : String
  multiple : Bool
  value_fields : Array[WireField]
}

///|
priv struct ExportAccumulatedValue {
  array : Array[@firestore.Value]?
  scalar : @firestore.Value?
}

///|
fn export_required_field(
  fields : Array[WireField],
  number : Int32,
  label : String,
) -> WireValue raise {
  match wire_optional(fields, number) {
    Some(value) => value
    None => raise seed_format_error("missing required protobuf field: \{label}")
  }
}

///|
fn export_string_field(
  fields : Array[WireField],
  number : Int32,
  label : String,
) -> String raise {
  wire_string(export_required_field(fields, number, label))
}

///|
fn export_bytes_field(
  fields : Array[WireField],
  number : Int32,
  label : String,
) -> Bytes raise {
  wire_bytes(export_required_field(fields, number, label))
}

///|
fn export_project_id(application_id : String) -> String raise {
  let project = match application_id.split_once("~") {
    Some((_, project)) => project.to_owned()
    None => application_id
  }
  if project == "" || project.contains_char('/') {
    raise seed_format_error("invalid export application id: \{application_id}")
  }
  project
}

///|
fn decode_export_path_elements(data : Bytes) -> Array[ExportPathElement] raise {
  let fields = parse_wire_fields(data)
  let elements : Array[ExportPathElement] = []
  for value in wire_values(fields, 1) {
    let element_fields = wire_group(value)
    let collection = export_string_field(element_fields, 2, "path collection")
    if collection == "" {
      raise seed_format_error("entity path has an empty collection id")
    }
    if wire_optional(element_fields, 3) is Some(_) {
      raise seed_format_error(
        "numeric Datastore ids are not Firestore document ids",
      )
    }
    let name = match wire_optional(element_fields, 4) {
      Some(value) => wire_string(value)
      None =>
        raise seed_format_error("entity path element has no document name")
    }
    if name == "" {
      raise seed_format_error("entity path element has an empty document name")
    }
    elements.push(ExportPathElement::{ collection, name, })
  }
  elements
}

///|
fn export_path_string(elements : Array[ExportPathElement]) -> String {
  let mut path = ""
  for element in elements {
    if path != "" {
      path = path + "/"
    }
    path = path + element.collection + "/" + element.name
  }
  path
}

///|
fn decode_export_reference_value_fields(
  fields : Array[WireField],
) -> String raise {
  match wire_optional(fields, 20) {
    Some(value) =>
      if wire_string(value) != "" {
        raise seed_format_error(
          "Firestore reference contains a Datastore namespace",
        )
      }
    None => ()
  }
  let application_id = export_string_field(fields, 13, "reference application")
  let project = export_project_id(application_id)
  let database = match wire_optional(fields, 23) {
    Some(value) => {
      let database = wire_string(value)
      if database == "" {
        "(default)"
      } else {
        database
      }
    }
    None => "(default)"
  }
  let elements : Array[ExportPathElement] = []
  for value in wire_values(fields, 14) {
    let element_fields = wire_group(value)
    let collection = export_string_field(
      element_fields, 15, "reference collection",
    )
    if wire_optional(element_fields, 16) is Some(_) {
      raise seed_format_error(
        "numeric Datastore ids are not Firestore references",
      )
    }
    let name = match wire_optional(element_fields, 17) {
      Some(name_value) => wire_string(name_value)
      None =>
        raise seed_format_error("reference path element has no document name")
    }
    elements.push(ExportPathElement::{ collection, name, })
  }
  let path = export_path_string(elements)
  if path == "" {
    raise seed_format_error("document reference path is empty")
  }
  "projects/" + project + "/databases/" + database + "/documents/" + path
}

///|
fn timestamp_from_export_micros(micros : Int64) -> @wellknown.Timestamp {
  let mut seconds = micros / 1000000L
  let mut remainder = micros % 1000000L
  if remainder < 0L {
    seconds = seconds - 1L
    remainder = remainder + 1000000L
  }
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = (remainder * 1000L).to_int()
  timestamp
}

///|
fn export_micros_from_timestamp(
  timestamp : @wellknown.Timestamp,
) -> Int64 raise {
  let micros = timestamp.seconds * 1000000L +
    (timestamp.nanos / 1000).to_int64()
  if timestamp.seconds != 0L && micros / 1000000L != timestamp.seconds {
    raise seed_format_error(
      "export timestamp exceeds the int64 microsecond range",
    )
  }
  micros
}

///|
pub fn null_firestore_value() -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::NullValue(
    @wellknown.NullValue::NULL_VALUE,
  )
  value
}

///|
pub fn bool_firestore_value(boolean : Bool) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::BooleanValue(boolean)
  value
}

///|
pub fn bytes_firestore_value(bytes : Bytes) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::BytesValue(bytes)
  value
}

///|
pub fn reference_firestore_value(reference : String) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::ReferenceValue(reference)
  value
}

///|
pub fn timestamp_firestore_value(
  timestamp : @wellknown.Timestamp,
) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(timestamp)
  value
}

///|
pub fn geo_firestore_value(
  latitude : Double,
  longitude : Double,
) -> @firestore.Value {
  let point : @latlng.LatLng = Default::default()
  point.latitude = latitude
  point.longitude = longitude
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::GeoPointValue(point)
  value
}

///|
fn decode_export_property(data : Bytes) -> ExportProperty raise {
  let fields = parse_wire_fields(data)
  if wire_optional(fields, 2) is Some(_) ||
    wire_optional(fields, 6) is Some(_) ||
    wire_optional(fields, 7) is Some(_) {
    raise seed_format_error("unsupported Datastore property metadata")
  }
  let meaning = match wire_optional(fields, 1) {
    Some(value) => wire_varint(value).reinterpret_as_int64()
    None => 0L
  }
  let name = export_string_field(fields, 3, "property name")
  let multiple = match wire_optional(fields, 4) {
    Some(value) => wire_varint(value) != 0UL
    None => raise seed_format_error("missing property multiple flag")
  }
  let value_bytes = export_bytes_field(fields, 5, "property value")
  ExportProperty::{
    meaning,
    name,
    multiple,
    value_fields: parse_wire_fields(value_bytes),
  }
}

///|
fn decode_embedded_export_map(bytes : Bytes) -> @firestore.Value raise {
  let entity_fields = parse_wire_fields(bytes)
  let key_fields = parse_wire_fields(
    export_bytes_field(entity_fields, 13, "embedded entity key"),
  )
  let application_id = export_string_field(
    key_fields, 13, "embedded application",
  )
  let path_bytes = export_bytes_field(key_fields, 14, "embedded path")
  let group_bytes = export_bytes_field(
    entity_fields, 16, "embedded entity group",
  )
  if application_id != "" ||
    path_bytes.length() != 0 ||
    group_bytes.length() != 0 ||
    wire_optional(key_fields, 20) is Some(_) ||
    wire_optional(key_fields, 23) is Some(_) {
    raise seed_format_error(
      "embedded map entity contains document identity fields",
    )
  }
  map_value(decode_export_entity_properties(entity_fields))
}

///|
fn decode_export_scalar_value(
  fields : Array[WireField],
  meaning : Int64,
) -> @firestore.Value raise {
  let mut populated = 0
  for number in [1, 2, 3, 4, 5, 12] {
    if wire_optional(fields, number) is Some(_) {
      populated += 1
    }
  }
  if populated > 1 {
    raise seed_format_error("property value contains more than one value kind")
  }
  match wire_optional(fields, 1) {
    Some(value) => {
      let integer = wire_varint(value).reinterpret_as_int64()
      if meaning == 0L {
        return integer_value(integer)
      }
      if meaning == 7L {
        return timestamp_firestore_value(timestamp_from_export_micros(integer))
      }
      raise seed_format_error(
        "property meaning \{meaning} is invalid for integer",
      )
    }
    None => ()
  }
  match wire_optional(fields, 2) {
    Some(value) => {
      if meaning != 0L {
        raise seed_format_error(
          "property meaning \{meaning} is invalid for boolean",
        )
      }
      return bool_firestore_value(wire_varint(value) != 0UL)
    }
    None => ()
  }
  match wire_optional(fields, 3) {
    Some(value) => {
      let bytes = wire_bytes(value)
      if meaning == 0L || meaning == 15L {
        return string_value(wire_string_bytes(bytes))
      }
      if meaning == 14L || meaning == 16L {
        return bytes_firestore_value(bytes)
      }
      if meaning == 19L {
        return decode_embedded_export_map(bytes)
      }
      raise seed_format_error(
        "property meaning \{meaning} is invalid for bytes",
      )
    }
    None => ()
  }
  match wire_optional(fields, 4) {
    Some(value) => {
      if meaning != 0L {
        raise seed_format_error(
          "property meaning \{meaning} is invalid for double",
        )
      }
      return double_value(wire_fixed64(value).reinterpret_as_double())
    }
    None => ()
  }
  match wire_optional(fields, 5) {
    Some(value) => {
      if meaning != 9L {
        raise seed_format_error(
          "property meaning \{meaning} is invalid for geo point",
        )
      }
      let point_fields = wire_group(value)
      let latitude = wire_fixed64(
        export_required_field(point_fields, 6, "geo latitude"),
      ).reinterpret_as_double()
      let longitude = wire_fixed64(
        export_required_field(point_fields, 7, "geo longitude"),
      ).reinterpret_as_double()
      return geo_firestore_value(latitude, longitude)
    }
    None => ()
  }
  match wire_optional(fields, 12) {
    Some(value) => {
      if meaning != 0L {
        raise seed_format_error(
          "property meaning \{meaning} is invalid for reference",
        )
      }
      return reference_firestore_value(
        decode_export_reference_value_fields(wire_group(value)),
      )
    }
    None => ()
  }
  if meaning != 0L {
    raise seed_format_error("property meaning \{meaning} is invalid for null")
  }
  null_firestore_value()
}

///|
fn decode_export_entity_properties(
  entity_fields : Array[WireField],
) -> Map[String, @firestore.Value] raise {
  let accumulated : Map[String, ExportAccumulatedValue] = Map([])
  let property_data : Array[Bytes] = []
  for value in wire_values(entity_fields, 14) {
    property_data.push(wire_bytes(value))
  }
  for value in wire_values(entity_fields, 15) {
    property_data.push(wire_bytes(value))
  }
  for data in property_data {
    let property = decode_export_property(data)
    let entry = if property.meaning == 24L {
      if property.multiple || property.value_fields.length() != 0 {
        raise seed_format_error(
          "invalid empty-list marker for field \{property.name}",
        )
      }
      ExportAccumulatedValue::{ array: None, scalar: Some(array_value([])), }
    } else {
      let decoded = decode_export_scalar_value(
        property.value_fields,
        property.meaning,
      )
      if property.multiple {
        ExportAccumulatedValue::{ array: Some([decoded]), scalar: None, }
      } else {
        ExportAccumulatedValue::{ array: None, scalar: Some(decoded), }
      }
    }
    match accumulated.get(property.name) {
      None => accumulated[property.name] = entry
      Some(existing) =>
        match (existing.array, entry.array) {
          (Some(values), Some(next)) =>
            for value in next {
              values.push(value)
            }
          _ =>
            raise seed_format_error(
              "inconsistent repeated encoding for field \{property.name}",
            )
        }
    }
  }
  let fields : Map[String, @firestore.Value] = Map([])
  for name, entry in accumulated {
    match entry.array {
      Some(values) => fields[name] = array_value(values)
      None =>
        match entry.scalar {
          Some(value) => fields[name] = value
          None => ()
        }
    }
  }
  fields
}

///|
pub fn decode_export_entity(record : Bytes) -> @firestore.Document raise {
  let entity_fields = parse_wire_fields(record)
  let key_fields = parse_wire_fields(
    export_bytes_field(entity_fields, 13, "entity key"),
  )
  match wire_optional(key_fields, 20) {
    Some(value) =>
      if wire_string(value) != "" {
        raise seed_format_error(
          "Firestore entity key contains a Datastore namespace",
        )
      }
    None => ()
  }
  let application_id = export_string_field(key_fields, 13, "entity application")
  let project = export_project_id(application_id)
  let database = match wire_optional(key_fields, 23) {
    Some(value) => {
      let database = wire_string(value)
      if database == "" {
        "(default)"
      } else {
        database
      }
    }
    None => "(default)"
  }
  let path_elements = decode_export_path_elements(
    export_bytes_field(key_fields, 14, "entity path"),
  )
  let path = export_path_string(path_elements)
  if path == "" {
    raise seed_format_error("entity key path is empty")
  }
  let group_elements = decode_export_path_elements(
    export_bytes_field(entity_fields, 16, "entity group"),
  )
  if group_elements.length() != 1 ||
    path_elements.length() == 0 ||
    group_elements[0] != path_elements[0] {
    raise seed_format_error("entity group does not match the root document")
  }
  let document : @firestore.Document = Default::default()
  document.name = "projects/" +
    project +
    "/databases/" +
    database +
    "/documents/" +
    path
  document.fields = decode_export_entity_properties(entity_fields)
  document
}

///|
fn encode_export_path(elements : Array[ExportPathElement]) -> Bytes {
  let buf = @buffer.Buffer()
  for element in elements {
    let element_buf = @buffer.Buffer()
    proto_write_string_field(element_buf, 2, element.collection)
    proto_write_string_field(element_buf, 4, element.name)
    proto_write_group_field(buf, 1, element_buf.to_bytes())
  }
  buf.to_bytes()
}

///|
fn export_elements_from_relative_path(
  path : String,
) -> Array[ExportPathElement] raise {
  let parts = split_resource_name(path)
  if parts.length() < 2 || parts.length() % 2 != 0 {
    raise seed_format_error("invalid Firestore document path: \{path}")
  }
  let elements : Array[ExportPathElement] = []
  let mut index = 0
  while index < parts.length() {
    if parts[index] == "" || parts[index + 1] == "" {
      raise seed_format_error("invalid Firestore document path: \{path}")
    }
    elements.push(ExportPathElement::{
      collection: parts[index],
      name: parts[index + 1],
    })
    index += 2
  }
  elements
}

///|
fn split_export_document_name(name : String) -> (String, String, String) raise {
  validate_document_name(name)
  let parts = split_resource_name(name)
  let mut relative = ""
  for i in 5..<parts.length() {
    if relative != "" {
      relative = relative + "/"
    }
    relative = relative + parts[i]
  }
  (parts[1], parts[3], relative)
}

///|
fn encode_export_reference(reference : String) -> Bytes raise {
  let (project, database, relative) = split_export_document_name(reference)
  let elements = export_elements_from_relative_path(relative)
  let buf = @buffer.Buffer()
  proto_write_string_field(buf, 13, "dev~" + project)
  for element in elements {
    let element_buf = @buffer.Buffer()
    proto_write_string_field(element_buf, 15, element.collection)
    proto_write_string_field(element_buf, 17, element.name)
    proto_write_group_field(buf, 14, element_buf.to_bytes())
  }
  if database != "(default)" {
    proto_write_string_field(buf, 23, database)
  }
  buf.to_bytes()
}

///|
fn sorted_value_field_keys(
  fields : Map[String, @firestore.Value],
) -> Array[String] {
  let keys = fields.keys().collect()
  keys.sort_by(compare_plain_strings)
  keys
}

///|
fn encode_export_property_value(
  value : @firestore.Value,
) -> (Int64, Bytes) raise {
  let buf = @buffer.Buffer()
  match value.value_type {
    @firestore.Value_ValueType::NullValue(_) => (0L, buf.to_bytes())
    @firestore.Value_ValueType::BooleanValue(boolean) => {
      proto_write_bool_field(buf, 2, boolean)
      (0L, buf.to_bytes())
    }
    @firestore.Value_ValueType::IntegerValue(integer) => {
      proto_write_int64_field(buf, 1, integer)
      (0L, buf.to_bytes())
    }
    @firestore.Value_ValueType::DoubleValue(double) => {
      proto_write_fixed64_field(buf, 4, double.reinterpret_as_uint64())
      (0L, buf.to_bytes())
    }
    @firestore.Value_ValueType::TimestampValue(timestamp) => {
      proto_write_int64_field(buf, 1, export_micros_from_timestamp(timestamp))
      (7L, buf.to_bytes())
    }
    @firestore.Value_ValueType::StringValue(text) => {
      proto_write_bytes_field(buf, 3, @utf8.encode(text))
      (0L, buf.to_bytes())
    }
    @firestore.Value_ValueType::BytesValue(bytes) => {
      proto_write_bytes_field(buf, 3, bytes)
      (14L, buf.to_bytes())
    }
    @firestore.Value_ValueType::ReferenceValue(reference) => {
      proto_write_group_field(buf, 12, encode_export_reference(reference))
      (0L, buf.to_bytes())
    }
    @firestore.Value_ValueType::GeoPointValue(point) => {
      let point_buf = @buffer.Buffer()
      proto_write_fixed64_field(
        point_buf,
        6,
        point.latitude.reinterpret_as_uint64(),
      )
      proto_write_fixed64_field(
        point_buf,
        7,
        point.longitude.reinterpret_as_uint64(),
      )
      proto_write_group_field(buf, 5, point_buf.to_bytes())
      (9L, buf.to_bytes())
    }
    @firestore.Value_ValueType::MapValue(map) => {
      proto_write_bytes_field(buf, 3, encode_embedded_export_entity(map.fields))
      (19L, buf.to_bytes())
    }
    @firestore.Value_ValueType::ArrayValue(_) =>
      raise seed_format_error(
        "nested arrays cannot be encoded as export properties",
      )
    _ => raise seed_format_error("unsupported Firestore value kind in export")
  }
}

///|
fn encode_export_property(
  name : String,
  value : @firestore.Value,
  multiple : Bool,
  empty_list_marker : Bool,
) -> Bytes raise {
  let (meaning, value_bytes) = if empty_list_marker {
    (24L, b"")
  } else {
    encode_export_property_value(value)
  }
  let buf = @buffer.Buffer()
  if meaning != 0L {
    proto_write_int64_field(buf, 1, meaning)
  }
  proto_write_string_field(buf, 3, name)
  proto_write_bool_field(buf, 4, multiple)
  proto_write_message_field(buf, 5, value_bytes)
  buf.to_bytes()
}

///|
fn encode_export_properties(
  entity_buf : @buffer.Buffer,
  fields : Map[String, @firestore.Value],
) -> Unit raise {
  let keys = sorted_value_field_keys(fields)
  for name in keys {
    let value = fields[name]
    match value.value_type {
      @firestore.Value_ValueType::ArrayValue(array) =>
        if array.values.length() == 0 {
          proto_write_message_field(
            entity_buf,
            14,
            encode_export_property(name, value, false, true),
          )
        } else {
          for item in array.values {
            proto_write_message_field(
              entity_buf,
              15,
              encode_export_property(name, item, true, false),
            )
          }
        }
      _ =>
        proto_write_message_field(
          entity_buf,
          15,
          encode_export_property(name, value, false, false),
        )
    }
  }
}

///|
fn encode_embedded_export_entity(
  fields : Map[String, @firestore.Value],
) -> Bytes raise {
  let buf = @buffer.Buffer()
  let key_buf = @buffer.Buffer()
  proto_write_string_field(key_buf, 13, "")
  proto_write_message_field(key_buf, 14, b"")
  proto_write_message_field(buf, 13, key_buf.to_bytes())
  encode_export_properties(buf, fields)
  proto_write_message_field(buf, 16, b"")
  buf.to_bytes()
}

///|
pub fn encode_export_entity(document : @firestore.Document) -> Bytes raise {
  let (project, database, relative) = split_export_document_name(document.name)
  let elements = export_elements_from_relative_path(relative)
  if elements.length() == 0 {
    raise seed_format_error("document path is empty")
  }
  let key_buf = @buffer.Buffer()
  proto_write_string_field(key_buf, 13, "dev~" + project)
  proto_write_message_field(key_buf, 14, encode_export_path(elements))
  if database != "(default)" {
    proto_write_string_field(key_buf, 23, database)
  }
  let buf = @buffer.Buffer()
  proto_write_message_field(buf, 13, key_buf.to_bytes())
  encode_export_properties(buf, document.fields)
  proto_write_message_field(buf, 16, encode_export_path([elements[0]]))
  buf.to_bytes()
}

///|
priv struct OfficialMetadataEntry {
  file : String
  entity_count : Int64
  byte_count : Int64
}

///|
priv struct OfficialKindMetadata {
  export_prefix : String
  start_time_micros : Int64
  end_time_micros : Int64
  files : Array[String]
}

///|
fn decode_export_version(data : Bytes) -> (Int64, Int64) raise {
  let fields = parse_wire_fields(data)
  let overall = wire_varint(
    export_required_field(fields, 1, "overall export version"),
  ).reinterpret_as_int64()
  let entity = wire_varint(
    export_required_field(fields, 3, "entity export version"),
  ).reinterpret_as_int64()
  (overall, entity)
}

///|
fn decode_overall_entry(data : Bytes) -> OfficialMetadataEntry raise {
  let fields = parse_wire_fields(data)
  let (overall, entity) = decode_export_version(
    export_bytes_field(fields, 1, "metadata entry version"),
  )
  if overall != 2L || entity != 3L {
    raise seed_format_error(
      "unsupported export metadata version \{overall}.\{entity}",
    )
  }
  OfficialMetadataEntry::{
    file: export_string_field(fields, 2, "kind metadata file"),
    entity_count: wire_varint(export_required_field(fields, 3, "entity count")).reinterpret_as_int64(),
    byte_count: wire_varint(export_required_field(fields, 4, "byte count")).reinterpret_as_int64(),
  }
}

///|
fn decode_overall_export_metadata(
  data : Bytes,
) -> Array[OfficialMetadataEntry] raise {
  let reader = LevelLogReader::new(data)
  let marker = match reader.next_record() {
    Some(record) => record
    None => raise seed_format_error("overall metadata is empty")
  }
  if marker != b"3" {
    raise seed_format_error("unsupported overall metadata marker")
  }
  let metadata_record = match reader.next_record() {
    Some(record) => record
    None => raise seed_format_error("overall metadata protobuf is missing")
  }
  if reader.next_record() is Some(_) {
    raise seed_format_error("overall metadata contains trailing records")
  }
  let fields = parse_wire_fields(metadata_record)
  let entries : Array[OfficialMetadataEntry] = []
  for value in wire_values(fields, 1) {
    entries.push(decode_overall_entry(wire_bytes(value)))
  }
  if entries.length() == 0 {
    raise seed_format_error("overall metadata has no kind metadata entries")
  }
  entries
}

///|
fn encode_overall_entry(entry : OfficialMetadataEntry) -> Bytes {
  let version_buf = @buffer.Buffer()
  proto_write_int64_field(version_buf, 1, 2L)
  proto_write_int64_field(version_buf, 3, 3L)
  let buf = @buffer.Buffer()
  proto_write_message_field(buf, 1, version_buf.to_bytes())
  proto_write_string_field(buf, 2, entry.file)
  proto_write_int64_field(buf, 3, entry.entity_count)
  proto_write_int64_field(buf, 4, entry.byte_count)
  buf.to_bytes()
}

///|
fn encode_overall_export_metadata(
  entries : Array[OfficialMetadataEntry],
) -> Bytes {
  let metadata_buf = @buffer.Buffer()
  for entry in entries {
    proto_write_message_field(metadata_buf, 1, encode_overall_entry(entry))
  }
  let writer = LevelLogWriter::new()
  writer.write_record(b"3")
  writer.write_record(metadata_buf.to_bytes())
  writer.bytes()
}

///|
fn decode_kind_export_metadata(data : Bytes) -> OfficialKindMetadata raise {
  let fields = parse_wire_fields(data)
  let header_fields = parse_wire_fields(
    export_bytes_field(fields, 1, "kind metadata header"),
  )
  let files : Array[String] = []
  for shard_value in wire_values(fields, 2) {
    let shard_fields = parse_wire_fields(wire_bytes(shard_value))
    let shard_namespace = export_string_field(
      shard_fields, 1, "shard namespace",
    )
    if shard_namespace != "" {
      raise seed_format_error(
        "Firestore export shard contains a Datastore namespace",
      )
    }
    for file_value in wire_values(shard_fields, 2) {
      files.push(wire_string(file_value))
    }
  }
  if files.length() == 0 {
    raise seed_format_error("kind metadata has no entity shard files")
  }
  OfficialKindMetadata::{
    export_prefix: export_string_field(header_fields, 1, "export prefix"),
    start_time_micros: wire_varint(
      export_required_field(header_fields, 2, "export start time"),
    ).reinterpret_as_int64(),
    end_time_micros: wire_varint(
      export_required_field(header_fields, 3, "export end time"),
    ).reinterpret_as_int64(),
    files,
  }
}

///|
fn encode_kind_export_metadata(metadata : OfficialKindMetadata) -> Bytes {
  let header = @buffer.Buffer()
  proto_write_string_field(header, 1, metadata.export_prefix)
  proto_write_int64_field(header, 2, metadata.start_time_micros)
  proto_write_int64_field(header, 3, metadata.end_time_micros)
  let shard = @buffer.Buffer()
  proto_write_string_field(shard, 1, "")
  for file in metadata.files {
    proto_write_string_field(shard, 2, file)
  }
  let buf = @buffer.Buffer()
  proto_write_message_field(buf, 1, header.to_bytes())
  proto_write_message_field(buf, 2, shard.to_bytes())
  buf.to_bytes()
}

///|
fn export_path_parent(path : String) -> String {
  let parts = path.split("/").map(part => part.to_owned()).collect()
  if parts.length() <= 1 {
    return "."
  }
  let mut parent = parts[0]
  for i in 1..<(parts.length() - 1) {
    parent = parent + "/" + parts[i]
  }
  if parent == "" && path.has_prefix("/") {
    "/"
  } else {
    parent
  }
}

///|
fn export_path_join(parent : String, child : String) -> String {
  if parent == "" || parent == "." {
    child
  } else if parent.has_suffix("/") {
    parent + child
  } else {
    parent + "/" + child
  }
}

///|
fn validate_export_relative_path(path : String) -> Unit raise {
  if path == "" || path.has_prefix("/") || path.contains_char('\\') {
    raise seed_format_error("unsafe export relative path: \{path}")
  }
  for part in path.split("/") {
    if part == "" || part == "." || part == ".." {
      raise seed_format_error("unsafe export relative path: \{path}")
    }
  }
}

///|
/// Read one official Firestore emulator export through its
/// `.overall_export_metadata` file and decode every entity record in metadata
/// order. Paths inside the export are constrained to the export tree.
pub async fn read_official_seed_export(
  overall_metadata_path : String,
) -> Array[@firestore.Document] {
  validate_export_relative_path(
    overall_metadata_path.split("/").last().unwrap_or("").to_owned(),
  )
  let overall_bytes = @fs.read_file(overall_metadata_path).binary()
  let entries = decode_overall_export_metadata(overall_bytes)
  let root = export_path_parent(overall_metadata_path)
  let documents : Array[@firestore.Document] = []
  for entry in entries {
    validate_export_relative_path(entry.file)
    if entry.entity_count < 0L || entry.byte_count < 0L {
      raise seed_format_error("negative counts in overall export metadata")
    }
    let metadata_path = export_path_join(root, entry.file)
    let metadata = decode_kind_export_metadata(
      @fs.read_file(metadata_path).binary(),
    )
    let metadata_parent = export_path_parent(metadata_path)
    let mut entity_count = 0L
    let mut byte_count = 0L
    for shard_file in metadata.files {
      validate_export_relative_path(shard_file)
      let shard_path = export_path_join(metadata_parent, shard_file)
      let shard_bytes = @fs.read_file(shard_path).binary()
      byte_count += shard_bytes.length().to_int64()
      let reader = LevelLogReader::new(shard_bytes)
      for ;; {
        match reader.next_record() {
          Some(record) => {
            documents.push(decode_export_entity(record))
            entity_count += 1L
          }
          None => break
        }
      }
    }
    if entity_count != entry.entity_count {
      raise seed_format_error("entity count mismatch in \{entry.file}")
    }
    if byte_count != entry.byte_count {
      raise seed_format_error("byte count mismatch in \{entry.file}")
    }
  }
  documents
}

///|
fn firebase_export_metadata_text() -> String {
  (
    #|{
    #|  "version": "15.28.1",
    #|  "firestore": {
    #|    "version": "1.22.0",
    #|    "path": "firestore_export",
    #|    "metadata_file": "firestore_export/firestore_export.overall_export_metadata"
    #|  }
    #|}
  ) +
  "\n"
}

///|
/// Write documents as a canonical official-emulator-shaped export directory.
/// The single shard is deterministic for the same ordered document input.
pub async fn write_official_seed_export(
  documents : Array[@firestore.Document],
  output_dir : String,
  export_time_micros : Int64,
) -> Int32 {
  if output_dir == "" {
    raise seed_format_error("export output directory must not be empty")
  }
  let export_dir = output_dir + "/firestore_export"
  let shard_dir = export_dir + "/all_namespaces/all_kinds"
  @fs.mkdir(shard_dir, recursive=true, allow_exist=true)
  let entity_writer = LevelLogWriter::new()
  for document in documents {
    entity_writer.write_record(encode_export_entity(document))
  }
  let entity_bytes = entity_writer.bytes()
  @fs.write_file(
    shard_dir + "/output-0",
    entity_bytes[:],
    create_mode=CreateOrTruncate,
  )
  let kind_metadata = OfficialKindMetadata::{
    export_prefix: "firestore_export",
    start_time_micros: export_time_micros,
    end_time_micros: export_time_micros,
    files: ["output-0"],
  }
  let kind_metadata_file = "all_namespaces/all_kinds/all_namespaces_all_kinds.export_metadata"
  @fs.write_file(
    export_dir + "/" + kind_metadata_file,
    encode_kind_export_metadata(kind_metadata)[:],
    create_mode=CreateOrTruncate,
  )
  let entry = OfficialMetadataEntry::{
    file: kind_metadata_file,
    entity_count: documents.length().to_int64(),
    byte_count: entity_bytes.length().to_int64(),
  }
  @fs.write_file(
    export_dir + "/firestore_export.overall_export_metadata",
    encode_overall_export_metadata([entry])[:],
    create_mode=CreateOrTruncate,
  )
  @fs.write_file(
    output_dir + "/firebase-export-metadata.json",
    firebase_export_metadata_text(),
    create_mode=CreateOrTruncate,
  )
  documents.length()
}
