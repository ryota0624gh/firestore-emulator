pub(all) struct AggregationResult_AggregateFieldsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for AggregationResult_AggregateFieldsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for AggregationResult_AggregateFieldsEntry with fn default() -> AggregationResult_AggregateFieldsEntry {
  AggregationResult_AggregateFieldsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn AggregationResult_AggregateFieldsEntry::AggregationResult_AggregateFieldsEntry(key : String, value : Value) -> AggregationResult_AggregateFieldsEntry {
  AggregationResult_AggregateFieldsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for AggregationResult_AggregateFieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> AggregationResult_AggregateFieldsEntry raise {
  let msg : AggregationResult_AggregateFieldsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for AggregationResult_AggregateFieldsEntry with fn write(self: AggregationResult_AggregateFieldsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for AggregationResult_AggregateFieldsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for AggregationResult_AggregateFieldsEntry with fn from_json(json: Json, path: @json.JsonPath) -> AggregationResult_AggregateFieldsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for AggregationResult_AggregateFieldsEntry"))
  }
  let message : AggregationResult_AggregateFieldsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for AggregationResult_AggregateFieldsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> AggregationResult_AggregateFieldsEntry raise {
  let msg : AggregationResult_AggregateFieldsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for AggregationResult_AggregateFieldsEntry with fn write(self: AggregationResult_AggregateFieldsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend AggregationResult_AggregateFieldsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend AggregationResult_AggregateFieldsEntry with Eq::{not_equal}
pub extend AggregationResult_AggregateFieldsEntry with Debug::{to_repr}
pub extend AggregationResult_AggregateFieldsEntry with Default::{default}
pub extend AggregationResult_AggregateFieldsEntry with @lib.Sized::{size_of}
pub extend AggregationResult_AggregateFieldsEntry with @lib.Read::{read, read_with_limit}
pub extend AggregationResult_AggregateFieldsEntry with @lib.Write::{write}
pub extend AggregationResult_AggregateFieldsEntry with ToJson::{to_json}
pub extend AggregationResult_AggregateFieldsEntry with @json.FromJson::{from_json}
pub(all) struct AggregationResult {
  mut aggregate_fields : Map[String, Value]
} derive(Eq, Debug)
pub impl @lib.Sized for AggregationResult with fn size_of(self) {
  let mut size = 0U
  for k, v in self.aggregate_fields {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  size
}
pub impl Default for AggregationResult with fn default() -> AggregationResult {
  AggregationResult::{
    aggregate_fields : {},
  }
}
#alias(new, deprecated)
pub fn AggregationResult::AggregationResult(aggregate_fields : Map[String, Value]) -> AggregationResult {
  AggregationResult::{
    aggregate_fields,
  }
}
pub impl @lib.Read for AggregationResult with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> AggregationResult raise {
  let msg : AggregationResult = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : AggregationResult_AggregateFieldsEntry); msg.aggregate_fields[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for AggregationResult with fn write(self: AggregationResult, writer : &@lib.Writer) -> Unit raise {
  let keys = self.aggregate_fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.aggregate_fields.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for AggregationResult with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.aggregate_fields != Default::default() {
  json["aggregateFields"] = ToJson::to_json(self.aggregate_fields)
  }
  Json::object(json)
}
pub impl @json.FromJson for AggregationResult with fn from_json(json: Json, path: @json.JsonPath) -> AggregationResult raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for AggregationResult"))
  }
  let message : AggregationResult = Default::default()
  for key, value in obj {
    match (key, value) {
      ("aggregateFields", _) => message.aggregate_fields = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for AggregationResult with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> AggregationResult raise {
  let msg : AggregationResult = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : AggregationResult_AggregateFieldsEntry); msg.aggregate_fields[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for AggregationResult with fn write(self: AggregationResult, writer : &@lib.AsyncWriter) -> Unit raise {
  let keys = self.aggregate_fields.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.aggregate_fields.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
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
pub extend AggregationResult with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend AggregationResult with Eq::{not_equal}
pub extend AggregationResult with Debug::{to_repr}
pub extend AggregationResult with Default::{default}
pub extend AggregationResult with @lib.Sized::{size_of}
pub extend AggregationResult with @lib.Read::{read, read_with_limit}
pub extend AggregationResult with @lib.Write::{write}
pub extend AggregationResult with ToJson::{to_json}
pub extend AggregationResult with @json.FromJson::{from_json}
