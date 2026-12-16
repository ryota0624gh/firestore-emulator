pub(all) struct Document_FieldsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for Document_FieldsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for Document_FieldsEntry with fn default() -> Document_FieldsEntry {
  Document_FieldsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Document_FieldsEntry::Document_FieldsEntry(key : String, value : Value) -> Document_FieldsEntry {
  Document_FieldsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for Document_FieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Document_FieldsEntry raise {
  let msg : Document_FieldsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Document_FieldsEntry with fn write(self: Document_FieldsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for Document_FieldsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for Document_FieldsEntry with fn from_json(json: Json, path: @json.JsonPath) -> Document_FieldsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Document_FieldsEntry"))
  }
  let message : Document_FieldsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Document_FieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Document_FieldsEntry raise {
  let msg : Document_FieldsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Document_FieldsEntry with fn write(self: Document_FieldsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend Document_FieldsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Document_FieldsEntry with Eq::{not_equal}
pub extend Document_FieldsEntry with Debug::{to_repr}
pub extend Document_FieldsEntry with Default::{default}
pub extend Document_FieldsEntry with @lib.Sized::{size_of}
pub extend Document_FieldsEntry with @lib.Read::{read, read_with_limit}
pub extend Document_FieldsEntry with @lib.Write::{write}
pub extend Document_FieldsEntry with ToJson::{to_json}
pub extend Document_FieldsEntry with @json.FromJson::{from_json}
pub(all) struct Document {
  mut name : String
  mut fields : Map[String, Value]
  mut create_time : @protobuf.Timestamp?
  mut update_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for Document with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  for k, v in self.fields {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  if self.create_time is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.update_time is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for Document with fn default() -> Document {
  Document::{
    name : Default::default(),
    fields : {},
    create_time : None,
    update_time : None,
  }
}
#alias(new, deprecated)
pub fn Document::Document(name : String, fields : Map[String, Value], create_time? : @protobuf.Timestamp, update_time? : @protobuf.Timestamp) -> Document {
  Document::{
    name,
    fields,
    create_time,
    update_time,
  }
}
pub impl @lib.Read for Document with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Document raise {
  let msg : Document = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : Document_FieldsEntry); msg.fields[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.create_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Document with fn write(self: Document, writer : &@lib.Writer) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.name)
  }
  let keys = self.fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.fields.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.create_time is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.update_time is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for Document with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.name != Default::default() {
  json["name"] = ToJson::to_json(self.name)
  }
  if self.fields != Default::default() {
  json["fields"] = ToJson::to_json(self.fields)
  }
  match self.create_time {
      Some(v) => json["createTime"] = ToJson::to_json(v)
      _ => ()
    }
  match self.update_time {
      Some(v) => json["updateTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for Document with fn from_json(json: Json, path: @json.JsonPath) -> Document raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Document"))
  }
  let message : Document = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("fields", _) => message.fields = @json.from_json(value, path~)
      ("createTime", value) => message.create_time = Some(@json.from_json(value, path~))
      ("updateTime", value) => message.update_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Document with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Document raise {
  let msg : Document = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : Document_FieldsEntry); msg.fields[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.create_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Document with fn write(self: Document, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.name)
  }
  let keys = self.fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.fields.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.create_time is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.update_time is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend Document with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Document with Eq::{not_equal}
pub extend Document with Debug::{to_repr}
pub extend Document with Default::{default}
pub extend Document with @lib.Sized::{size_of}
pub extend Document with @lib.Read::{read, read_with_limit}
pub extend Document with @lib.Write::{write}
pub extend Document with ToJson::{to_json}
pub extend Document with @json.FromJson::{from_json}
pub(all) struct Value {
  mut value_type : Value_ValueType
} derive(Eq, Debug)
pub(all) enum Value_ValueType {
  NullValue(@protobuf.NullValue)
  BooleanValue(Bool)
  IntegerValue(Int64)
  DoubleValue(Double)
  TimestampValue(@protobuf.Timestamp)
  StringValue(String)
  BytesValue(Bytes)
  ReferenceValue(String)
  GeoPointValue(@type.LatLng)
  ArrayValue(ArrayValue)
  MapValue(MapValue)
  FieldReferenceValue(String)
  VariableReferenceValue(String)
  FunctionValue(Function)
  PipelineValue(Pipeline)
  NotSet
} derive(Eq, Debug)
pub impl Default for Value_ValueType with fn default() -> Value_ValueType {
  NotSet
}
pub impl @json.FromJson for Value_ValueType with fn from_json(json: Json, path: @json.JsonPath) -> Value_ValueType raise {
  try { Value_ValueType::NullValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::BooleanValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::IntegerValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::DoubleValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::TimestampValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::StringValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::BytesValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::ReferenceValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::GeoPointValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::ArrayValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::MapValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::FieldReferenceValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::VariableReferenceValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::FunctionValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Value_ValueType::PipelineValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Value_ValueType::NotSet
}
pub impl ToJson for Value_ValueType with fn to_json(self : Value_ValueType) -> Json {
  match self {
    Value_ValueType::NullValue(v) => ToJson::to_json(v)
    Value_ValueType::BooleanValue(v) => ToJson::to_json(v)
    Value_ValueType::IntegerValue(v) => ToJson::to_json(v)
    Value_ValueType::DoubleValue(v) => ToJson::to_json(v)
    Value_ValueType::TimestampValue(v) => ToJson::to_json(v)
    Value_ValueType::StringValue(v) => ToJson::to_json(v)
    Value_ValueType::BytesValue(v) => ToJson::to_json(v)
    Value_ValueType::ReferenceValue(v) => ToJson::to_json(v)
    Value_ValueType::GeoPointValue(v) => ToJson::to_json(v)
    Value_ValueType::ArrayValue(v) => ToJson::to_json(v)
    Value_ValueType::MapValue(v) => ToJson::to_json(v)
    Value_ValueType::FieldReferenceValue(v) => ToJson::to_json(v)
    Value_ValueType::VariableReferenceValue(v) => ToJson::to_json(v)
    Value_ValueType::FunctionValue(v) => ToJson::to_json(v)
    Value_ValueType::PipelineValue(v) => ToJson::to_json(v)
    Value_ValueType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Value_ValueType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Value_ValueType with Eq::{not_equal}
pub extend Value_ValueType with Debug::{to_repr}
pub extend Value_ValueType with Default::{default}
pub extend Value_ValueType with ToJson::{to_json}
pub extend Value_ValueType with @json.FromJson::{from_json}
pub impl @lib.Sized for Value with fn size_of(self) {
  let mut size = 0U
  match self.value_type {
    NullValue(v) => { size += @lib.size_of_field(11U, @lib.size_of(v)) }
    BooleanValue(v) => { size += @lib.size_of_field(1U, @lib.size_of(v)) }
    IntegerValue(v) => { size += @lib.size_of_field(2U, @lib.size_of(v)) }
    DoubleValue(_) => { size += @lib.size_of_field(3U, 8U) }
    TimestampValue(v) => { size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v)) }
    StringValue(v) => { size += @lib.size_of_length_delimited_field(17U, @lib.size_of(v)) }
    BytesValue(v) => { size += @lib.size_of_length_delimited_field(18U, @lib.size_of(v)) }
    ReferenceValue(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    GeoPointValue(v) => { size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v)) }
    ArrayValue(v) => { size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v)) }
    MapValue(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    FieldReferenceValue(v) => { size += @lib.size_of_length_delimited_field(19U, @lib.size_of(v)) }
    VariableReferenceValue(v) => { size += @lib.size_of_length_delimited_field(22U, @lib.size_of(v)) }
    FunctionValue(v) => { size += @lib.size_of_length_delimited_field(20U, @lib.size_of(v)) }
    PipelineValue(v) => { size += @lib.size_of_length_delimited_field(21U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for Value with fn default() -> Value {
  Value::{
    value_type : Value_ValueType::NotSet,
  }
}
#alias(new, deprecated)
pub fn Value::Value(value_type?: Value_ValueType = Value_ValueType::NotSet) -> Value {
  Value::{
    value_type,
  }
}
pub impl @lib.Read for Value with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Value raise {
  let msg : Value = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (11, _) => msg.value_type = reader |> @lib.read_enum() |> @protobuf.NullValue::from_enum |> Value_ValueType::NullValue
      (1, _) => msg.value_type = reader |> @lib.read_bool() |> Value_ValueType::BooleanValue
      (2, _) => msg.value_type = reader |> @lib.read_int64() |> Value_ValueType::IntegerValue
      (3, _) => msg.value_type = reader |> @lib.read_double() |> Value_ValueType::DoubleValue
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Value_ValueType::TimestampValue
      (17, _) => msg.value_type = reader |> @lib.read_string() |> Value_ValueType::StringValue
      (18, _) => msg.value_type = reader |> @lib.read_bytes() |> Value_ValueType::BytesValue
      (5, _) => msg.value_type = reader |> @lib.read_string() |> Value_ValueType::ReferenceValue
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : @type.LatLng) |> Value_ValueType::GeoPointValue
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : ArrayValue) |> Value_ValueType::ArrayValue
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : MapValue) |> Value_ValueType::MapValue
      (19, _) => msg.value_type = reader |> @lib.read_string() |> Value_ValueType::FieldReferenceValue
      (22, _) => msg.value_type = reader |> @lib.read_string() |> Value_ValueType::VariableReferenceValue
      (20, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : Function) |> Value_ValueType::FunctionValue
      (21, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.read_message() : Pipeline) |> Value_ValueType::PipelineValue
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Value with fn write(self: Value, writer : &@lib.Writer) -> Unit raise {
  match self.value_type {
    Value_ValueType::NullValue(v) => {
      writer |> @lib.write_varint(88UL)
      writer |> @lib.write_enum(v.to_enum())
     }
    Value_ValueType::BooleanValue(v) => {
      writer |> @lib.write_varint(8UL)
      writer |> @lib.write_bool(v)
     }
    Value_ValueType::IntegerValue(v) => {
      writer |> @lib.write_varint(16UL)
      writer |> @lib.write_int64(v)
     }
    Value_ValueType::DoubleValue(v) => {
      writer |> @lib.write_varint(25UL)
      writer |> @lib.write_double(v)
     }
    Value_ValueType::TimestampValue(v) => {
      writer |> @lib.write_varint(82UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::StringValue(v) => {
      writer |> @lib.write_varint(138UL)
      writer |> @lib.write_string(v)
     }
    Value_ValueType::BytesValue(v) => {
      writer |> @lib.write_varint(146UL)
      writer |> @lib.write_bytes(v)
     }
    Value_ValueType::ReferenceValue(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_string(v)
     }
    Value_ValueType::GeoPointValue(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::ArrayValue(v) => {
      writer |> @lib.write_varint(74UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::MapValue(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::FieldReferenceValue(v) => {
      writer |> @lib.write_varint(154UL)
      writer |> @lib.write_string(v)
     }
    Value_ValueType::VariableReferenceValue(v) => {
      writer |> @lib.write_varint(178UL)
      writer |> @lib.write_string(v)
     }
    Value_ValueType::FunctionValue(v) => {
      writer |> @lib.write_varint(162UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::PipelineValue(v) => {
      writer |> @lib.write_varint(170UL)
      writer |> @lib.write_message(v)
     }
    Value_ValueType::NotSet => ()
  }
}
pub impl ToJson for Value with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.value_type {
    NotSet => ()
    NullValue(v) => json["nullValue"] = ToJson::to_json(v)
    BooleanValue(v) => json["booleanValue"] = ToJson::to_json(v)
    IntegerValue(v) => json["integerValue"] = ToJson::to_json(v)
    DoubleValue(v) => json["doubleValue"] = ToJson::to_json(v)
    TimestampValue(v) => json["timestampValue"] = ToJson::to_json(v)
    StringValue(v) => json["stringValue"] = ToJson::to_json(v)
    BytesValue(v) => json["bytesValue"] = ToJson::to_json(v)
    ReferenceValue(v) => json["referenceValue"] = ToJson::to_json(v)
    GeoPointValue(v) => json["geoPointValue"] = ToJson::to_json(v)
    ArrayValue(v) => json["arrayValue"] = ToJson::to_json(v)
    MapValue(v) => json["mapValue"] = ToJson::to_json(v)
    FieldReferenceValue(v) => json["fieldReferenceValue"] = ToJson::to_json(v)
    VariableReferenceValue(v) => json["variableReferenceValue"] = ToJson::to_json(v)
    FunctionValue(v) => json["functionValue"] = ToJson::to_json(v)
    PipelineValue(v) => json["pipelineValue"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for Value with fn from_json(json: Json, path: @json.JsonPath) -> Value raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Value"))
  }
  let message : Value = Default::default()
  for key, value in obj {
    match (key, value) {
      ("nullValue", value) => message.value_type = @json.from_json(value, path~)
      ("booleanValue", value) => message.value_type = @json.from_json(value, path~)
      ("integerValue", value) => message.value_type = @json.from_json(value, path~)
      ("doubleValue", value) => message.value_type = @json.from_json(value, path~)
      ("timestampValue", value) => message.value_type = @json.from_json(value, path~)
      ("stringValue", value) => message.value_type = @json.from_json(value, path~)
      ("bytesValue", value) => message.value_type = @json.from_json(value, path~)
      ("referenceValue", value) => message.value_type = @json.from_json(value, path~)
      ("geoPointValue", value) => message.value_type = @json.from_json(value, path~)
      ("arrayValue", value) => message.value_type = @json.from_json(value, path~)
      ("mapValue", value) => message.value_type = @json.from_json(value, path~)
      ("fieldReferenceValue", value) => message.value_type = @json.from_json(value, path~)
      ("variableReferenceValue", value) => message.value_type = @json.from_json(value, path~)
      ("functionValue", value) => message.value_type = @json.from_json(value, path~)
      ("pipelineValue", value) => message.value_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Value with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Value raise {
  let msg : Value = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (11, _) => msg.value_type = reader |> @lib.async_read_enum() |> @protobuf.NullValue::from_enum |> Value_ValueType::NullValue
      (1, _) => msg.value_type = reader |> @lib.async_read_bool() |> Value_ValueType::BooleanValue
      (2, _) => msg.value_type = reader |> @lib.async_read_int64() |> Value_ValueType::IntegerValue
      (3, _) => msg.value_type = reader |> @lib.async_read_double() |> Value_ValueType::DoubleValue
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Value_ValueType::TimestampValue
      (17, _) => msg.value_type = reader |> @lib.async_read_string() |> Value_ValueType::StringValue
      (18, _) => msg.value_type = reader |> @lib.async_read_bytes() |> Value_ValueType::BytesValue
      (5, _) => msg.value_type = reader |> @lib.async_read_string() |> Value_ValueType::ReferenceValue
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : @type.LatLng) |> Value_ValueType::GeoPointValue
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : ArrayValue) |> Value_ValueType::ArrayValue
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : MapValue) |> Value_ValueType::MapValue
      (19, _) => msg.value_type = reader |> @lib.async_read_string() |> Value_ValueType::FieldReferenceValue
      (22, _) => msg.value_type = reader |> @lib.async_read_string() |> Value_ValueType::VariableReferenceValue
      (20, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : Function) |> Value_ValueType::FunctionValue
      (21, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value_type = (reader |> @lib.async_read_message() : Pipeline) |> Value_ValueType::PipelineValue
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Value with fn write(self: Value, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.value_type {
    Value_ValueType::NullValue(v) => {
      writer |> @lib.async_write_varint(88UL)
      writer |> @lib.async_write_enum(v.to_enum())
     }
    Value_ValueType::BooleanValue(v) => {
      writer |> @lib.async_write_varint(8UL)
      writer |> @lib.async_write_bool(v)
     }
    Value_ValueType::IntegerValue(v) => {
      writer |> @lib.async_write_varint(16UL)
      writer |> @lib.async_write_int64(v)
     }
    Value_ValueType::DoubleValue(v) => {
      writer |> @lib.async_write_varint(25UL)
      writer |> @lib.async_write_double(v)
     }
    Value_ValueType::TimestampValue(v) => {
      writer |> @lib.async_write_varint(82UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::StringValue(v) => {
      writer |> @lib.async_write_varint(138UL)
      writer |> @lib.async_write_string(v)
     }
    Value_ValueType::BytesValue(v) => {
      writer |> @lib.async_write_varint(146UL)
      writer |> @lib.async_write_bytes(v)
     }
    Value_ValueType::ReferenceValue(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_string(v)
     }
    Value_ValueType::GeoPointValue(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::ArrayValue(v) => {
      writer |> @lib.async_write_varint(74UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::MapValue(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::FieldReferenceValue(v) => {
      writer |> @lib.async_write_varint(154UL)
      writer |> @lib.async_write_string(v)
     }
    Value_ValueType::VariableReferenceValue(v) => {
      writer |> @lib.async_write_varint(178UL)
      writer |> @lib.async_write_string(v)
     }
    Value_ValueType::FunctionValue(v) => {
      writer |> @lib.async_write_varint(162UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::PipelineValue(v) => {
      writer |> @lib.async_write_varint(170UL)
      writer |> @lib.async_write_message(v)
     }
    Value_ValueType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend Value with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Value with Eq::{not_equal}
pub extend Value with Debug::{to_repr}
pub extend Value with Default::{default}
pub extend Value with @lib.Sized::{size_of}
pub extend Value with @lib.Read::{read, read_with_limit}
pub extend Value with @lib.Write::{write}
pub extend Value with ToJson::{to_json}
pub extend Value with @json.FromJson::{from_json}
pub(all) struct ArrayValue {
  mut values : Array[Value]
} derive(Eq, Debug)
pub impl @lib.Sized for ArrayValue with fn size_of(self) {
  let mut size = 0U
  for s in self.values {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}
pub impl Default for ArrayValue with fn default() -> ArrayValue {
  ArrayValue::{
    values : [],
  }
}
#alias(new, deprecated)
pub fn ArrayValue::ArrayValue(values : Array[Value]) -> ArrayValue {
  ArrayValue::{
    values,
  }
}
pub impl @lib.Read for ArrayValue with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ArrayValue raise {
  let msg : ArrayValue = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.values.push((reader |> @lib.read_message() : Value))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ArrayValue with fn write(self: ArrayValue, writer : &@lib.Writer) -> Unit raise {
  for item in self.values {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for ArrayValue with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.values != Default::default() {
  json["values"] = ToJson::to_json(self.values)
  }
  Json::object(json)
}
pub impl @json.FromJson for ArrayValue with fn from_json(json: Json, path: @json.JsonPath) -> ArrayValue raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ArrayValue"))
  }
  let message : ArrayValue = Default::default()
  for key, value in obj {
    match (key, value) {
      ("values", Array(value)) => message.values = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ArrayValue with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ArrayValue raise {
  let msg : ArrayValue = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.values.push((reader |> @lib.async_read_message() : Value))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ArrayValue with fn write(self: ArrayValue, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.values {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend ArrayValue with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ArrayValue with Eq::{not_equal}
pub extend ArrayValue with Debug::{to_repr}
pub extend ArrayValue with Default::{default}
pub extend ArrayValue with @lib.Sized::{size_of}
pub extend ArrayValue with @lib.Read::{read, read_with_limit}
pub extend ArrayValue with @lib.Write::{write}
pub extend ArrayValue with ToJson::{to_json}
pub extend ArrayValue with @json.FromJson::{from_json}
pub(all) struct MapValue_FieldsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for MapValue_FieldsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for MapValue_FieldsEntry with fn default() -> MapValue_FieldsEntry {
  MapValue_FieldsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn MapValue_FieldsEntry::MapValue_FieldsEntry(key : String, value : Value) -> MapValue_FieldsEntry {
  MapValue_FieldsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for MapValue_FieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> MapValue_FieldsEntry raise {
  let msg : MapValue_FieldsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for MapValue_FieldsEntry with fn write(self: MapValue_FieldsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for MapValue_FieldsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for MapValue_FieldsEntry with fn from_json(json: Json, path: @json.JsonPath) -> MapValue_FieldsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MapValue_FieldsEntry"))
  }
  let message : MapValue_FieldsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for MapValue_FieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> MapValue_FieldsEntry raise {
  let msg : MapValue_FieldsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for MapValue_FieldsEntry with fn write(self: MapValue_FieldsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend MapValue_FieldsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend MapValue_FieldsEntry with Eq::{not_equal}
pub extend MapValue_FieldsEntry with Debug::{to_repr}
pub extend MapValue_FieldsEntry with Default::{default}
pub extend MapValue_FieldsEntry with @lib.Sized::{size_of}
pub extend MapValue_FieldsEntry with @lib.Read::{read, read_with_limit}
pub extend MapValue_FieldsEntry with @lib.Write::{write}
pub extend MapValue_FieldsEntry with ToJson::{to_json}
pub extend MapValue_FieldsEntry with @json.FromJson::{from_json}
pub(all) struct MapValue {
  mut fields : Map[String, Value]
} derive(Eq, Debug)
pub impl @lib.Sized for MapValue with fn size_of(self) {
  let mut size = 0U
  for k, v in self.fields {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(1U, key_size + value_size)
  }
  size
}
pub impl Default for MapValue with fn default() -> MapValue {
  MapValue::{
    fields : {},
  }
}
#alias(new, deprecated)
pub fn MapValue::MapValue(fields : Map[String, Value]) -> MapValue {
  MapValue::{
    fields,
  }
}
pub impl @lib.Read for MapValue with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> MapValue raise {
  let msg : MapValue = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : MapValue_FieldsEntry); msg.fields[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for MapValue with fn write(self: MapValue, writer : &@lib.Writer) -> Unit raise {
  let keys = self.fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.fields.get(k).unwrap()
    writer |> @lib.write_varint(10UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for MapValue with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.fields != Default::default() {
  json["fields"] = ToJson::to_json(self.fields)
  }
  Json::object(json)
}
pub impl @json.FromJson for MapValue with fn from_json(json: Json, path: @json.JsonPath) -> MapValue raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MapValue"))
  }
  let message : MapValue = Default::default()
  for key, value in obj {
    match (key, value) {
      ("fields", _) => message.fields = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for MapValue with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> MapValue raise {
  let msg : MapValue = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : MapValue_FieldsEntry); msg.fields[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for MapValue with fn write(self: MapValue, writer : &@lib.AsyncWriter) -> Unit raise {
  let keys = self.fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.fields.get(k).unwrap()
    writer |> @lib.async_write_varint(10UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend MapValue with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend MapValue with Eq::{not_equal}
pub extend MapValue with Debug::{to_repr}
pub extend MapValue with Default::{default}
pub extend MapValue with @lib.Sized::{size_of}
pub extend MapValue with @lib.Read::{read, read_with_limit}
pub extend MapValue with @lib.Write::{write}
pub extend MapValue with ToJson::{to_json}
pub extend MapValue with @json.FromJson::{from_json}
pub(all) struct Function_OptionsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for Function_OptionsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for Function_OptionsEntry with fn default() -> Function_OptionsEntry {
  Function_OptionsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Function_OptionsEntry::Function_OptionsEntry(key : String, value : Value) -> Function_OptionsEntry {
  Function_OptionsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for Function_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Function_OptionsEntry raise {
  let msg : Function_OptionsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Function_OptionsEntry with fn write(self: Function_OptionsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for Function_OptionsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for Function_OptionsEntry with fn from_json(json: Json, path: @json.JsonPath) -> Function_OptionsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Function_OptionsEntry"))
  }
  let message : Function_OptionsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Function_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Function_OptionsEntry raise {
  let msg : Function_OptionsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Function_OptionsEntry with fn write(self: Function_OptionsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend Function_OptionsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Function_OptionsEntry with Eq::{not_equal}
pub extend Function_OptionsEntry with Debug::{to_repr}
pub extend Function_OptionsEntry with Default::{default}
pub extend Function_OptionsEntry with @lib.Sized::{size_of}
pub extend Function_OptionsEntry with @lib.Read::{read, read_with_limit}
pub extend Function_OptionsEntry with @lib.Write::{write}
pub extend Function_OptionsEntry with ToJson::{to_json}
pub extend Function_OptionsEntry with @json.FromJson::{from_json}
pub(all) struct Function {
  mut name : String
  mut args : Array[Value]
  mut options : Map[String, Value]
} derive(Eq, Debug)
pub impl @lib.Sized for Function with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  for s in self.args {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  for k, v in self.options {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(3U, key_size + value_size)
  }
  size
}
pub impl Default for Function with fn default() -> Function {
  Function::{
    name : Default::default(),
    args : [],
    options : {},
  }
}
#alias(new, deprecated)
pub fn Function::Function(name : String, args : Array[Value], options : Map[String, Value]) -> Function {
  Function::{
    name,
    args,
    options,
  }
}
pub impl @lib.Read for Function with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Function raise {
  let msg : Function = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.args.push((reader |> @lib.read_message() : Value))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : Function_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Function with fn write(self: Function, writer : &@lib.Writer) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.name)
  }
  for item in self.args {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
    writer |> @lib.write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for Function with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.name != Default::default() {
  json["name"] = ToJson::to_json(self.name)
  }
  if self.args != Default::default() {
  json["args"] = ToJson::to_json(self.args)
  }
  if self.options != Default::default() {
  json["options"] = ToJson::to_json(self.options)
  }
  Json::object(json)
}
pub impl @json.FromJson for Function with fn from_json(json: Json, path: @json.JsonPath) -> Function raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Function"))
  }
  let message : Function = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("args", Array(value)) => message.args = value.map(v => 
@json.from_json(v, path~))
      ("options", _) => message.options = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Function with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Function raise {
  let msg : Function = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.args.push((reader |> @lib.async_read_message() : Value))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : Function_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Function with fn write(self: Function, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.name)
  }
  for item in self.args {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
    writer |> @lib.async_write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend Function with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Function with Eq::{not_equal}
pub extend Function with Debug::{to_repr}
pub extend Function with Default::{default}
pub extend Function with @lib.Sized::{size_of}
pub extend Function with @lib.Read::{read, read_with_limit}
pub extend Function with @lib.Write::{write}
pub extend Function with ToJson::{to_json}
pub extend Function with @json.FromJson::{from_json}
pub(all) struct Pipeline_Stage_OptionsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for Pipeline_Stage_OptionsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for Pipeline_Stage_OptionsEntry with fn default() -> Pipeline_Stage_OptionsEntry {
  Pipeline_Stage_OptionsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Pipeline_Stage_OptionsEntry::Pipeline_Stage_OptionsEntry(key : String, value : Value) -> Pipeline_Stage_OptionsEntry {
  Pipeline_Stage_OptionsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for Pipeline_Stage_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Pipeline_Stage_OptionsEntry raise {
  let msg : Pipeline_Stage_OptionsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Pipeline_Stage_OptionsEntry with fn write(self: Pipeline_Stage_OptionsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for Pipeline_Stage_OptionsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for Pipeline_Stage_OptionsEntry with fn from_json(json: Json, path: @json.JsonPath) -> Pipeline_Stage_OptionsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Pipeline_Stage_OptionsEntry"))
  }
  let message : Pipeline_Stage_OptionsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Pipeline_Stage_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Pipeline_Stage_OptionsEntry raise {
  let msg : Pipeline_Stage_OptionsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Pipeline_Stage_OptionsEntry with fn write(self: Pipeline_Stage_OptionsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend Pipeline_Stage_OptionsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Pipeline_Stage_OptionsEntry with Eq::{not_equal}
pub extend Pipeline_Stage_OptionsEntry with Debug::{to_repr}
pub extend Pipeline_Stage_OptionsEntry with Default::{default}
pub extend Pipeline_Stage_OptionsEntry with @lib.Sized::{size_of}
pub extend Pipeline_Stage_OptionsEntry with @lib.Read::{read, read_with_limit}
pub extend Pipeline_Stage_OptionsEntry with @lib.Write::{write}
pub extend Pipeline_Stage_OptionsEntry with ToJson::{to_json}
pub extend Pipeline_Stage_OptionsEntry with @json.FromJson::{from_json}
pub(all) struct Pipeline_Stage {
  mut name : String
  mut args : Array[Value]
  mut options : Map[String, Value]
} derive(Eq, Debug)
pub impl @lib.Sized for Pipeline_Stage with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  for s in self.args {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  for k, v in self.options {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(3U, key_size + value_size)
  }
  size
}
pub impl Default for Pipeline_Stage with fn default() -> Pipeline_Stage {
  Pipeline_Stage::{
    name : Default::default(),
    args : [],
    options : {},
  }
}
#alias(new, deprecated)
pub fn Pipeline_Stage::Pipeline_Stage(name : String, args : Array[Value], options : Map[String, Value]) -> Pipeline_Stage {
  Pipeline_Stage::{
    name,
    args,
    options,
  }
}
pub impl @lib.Read for Pipeline_Stage with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Pipeline_Stage raise {
  let msg : Pipeline_Stage = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.args.push((reader |> @lib.read_message() : Value))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : Pipeline_Stage_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Pipeline_Stage with fn write(self: Pipeline_Stage, writer : &@lib.Writer) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.name)
  }
  for item in self.args {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
    writer |> @lib.write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for Pipeline_Stage with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.name != Default::default() {
  json["name"] = ToJson::to_json(self.name)
  }
  if self.args != Default::default() {
  json["args"] = ToJson::to_json(self.args)
  }
  if self.options != Default::default() {
  json["options"] = ToJson::to_json(self.options)
  }
  Json::object(json)
}
pub impl @json.FromJson for Pipeline_Stage with fn from_json(json: Json, path: @json.JsonPath) -> Pipeline_Stage raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Pipeline_Stage"))
  }
  let message : Pipeline_Stage = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("args", Array(value)) => message.args = value.map(v => 
@json.from_json(v, path~))
      ("options", _) => message.options = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Pipeline_Stage with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Pipeline_Stage raise {
  let msg : Pipeline_Stage = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.args.push((reader |> @lib.async_read_message() : Value))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : Pipeline_Stage_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Pipeline_Stage with fn write(self: Pipeline_Stage, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.name)
  }
  for item in self.args {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
    writer |> @lib.async_write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend Pipeline_Stage with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Pipeline_Stage with Eq::{not_equal}
pub extend Pipeline_Stage with Debug::{to_repr}
pub extend Pipeline_Stage with Default::{default}
pub extend Pipeline_Stage with @lib.Sized::{size_of}
pub extend Pipeline_Stage with @lib.Read::{read, read_with_limit}
pub extend Pipeline_Stage with @lib.Write::{write}
pub extend Pipeline_Stage with ToJson::{to_json}
pub extend Pipeline_Stage with @json.FromJson::{from_json}
pub(all) struct Pipeline {
  mut stages : Array[Pipeline_Stage]
} derive(Eq, Debug)
pub impl @lib.Sized for Pipeline with fn size_of(self) {
  let mut size = 0U
  for s in self.stages {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}
pub impl Default for Pipeline with fn default() -> Pipeline {
  Pipeline::{
    stages : [],
  }
}
#alias(new, deprecated)
pub fn Pipeline::Pipeline(stages : Array[Pipeline_Stage]) -> Pipeline {
  Pipeline::{
    stages,
  }
}
pub impl @lib.Read for Pipeline with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Pipeline raise {
  let msg : Pipeline = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.stages.push((reader |> @lib.read_message() : Pipeline_Stage))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Pipeline with fn write(self: Pipeline, writer : &@lib.Writer) -> Unit raise {
  for item in self.stages {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for Pipeline with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.stages != Default::default() {
  json["stages"] = ToJson::to_json(self.stages)
  }
  Json::object(json)
}
pub impl @json.FromJson for Pipeline with fn from_json(json: Json, path: @json.JsonPath) -> Pipeline raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Pipeline"))
  }
  let message : Pipeline = Default::default()
  for key, value in obj {
    match (key, value) {
      ("stages", Array(value)) => message.stages = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Pipeline with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Pipeline raise {
  let msg : Pipeline = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.stages.push((reader |> @lib.async_read_message() : Pipeline_Stage))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Pipeline with fn write(self: Pipeline, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.stages {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend Pipeline with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Pipeline with Eq::{not_equal}
pub extend Pipeline with Debug::{to_repr}
pub extend Pipeline with Default::{default}
pub extend Pipeline with @lib.Sized::{size_of}
pub extend Pipeline with @lib.Read::{read, read_with_limit}
pub extend Pipeline with @lib.Write::{write}
pub extend Pipeline with ToJson::{to_json}
pub extend Pipeline with @json.FromJson::{from_json}
