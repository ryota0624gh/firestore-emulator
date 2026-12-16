pub(all) struct StructuredPipeline_OptionsEntry {
  mut key : String
  mut value : Value 
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredPipeline_OptionsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  size
}
pub impl Default for StructuredPipeline_OptionsEntry with fn default() -> StructuredPipeline_OptionsEntry {
  StructuredPipeline_OptionsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn StructuredPipeline_OptionsEntry::StructuredPipeline_OptionsEntry(key : String, value : Value) -> StructuredPipeline_OptionsEntry {
  StructuredPipeline_OptionsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for StructuredPipeline_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredPipeline_OptionsEntry raise {
  let msg : StructuredPipeline_OptionsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredPipeline_OptionsEntry with fn write(self: StructuredPipeline_OptionsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_message(self.value)
}
pub impl ToJson for StructuredPipeline_OptionsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredPipeline_OptionsEntry with fn from_json(json: Json, path: @json.JsonPath) -> StructuredPipeline_OptionsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredPipeline_OptionsEntry"))
  }
  let message : StructuredPipeline_OptionsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredPipeline_OptionsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredPipeline_OptionsEntry raise {
  let msg : StructuredPipeline_OptionsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredPipeline_OptionsEntry with fn write(self: StructuredPipeline_OptionsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_message(self.value)
}
#deprecated("Use `==` instead")
pub extend StructuredPipeline_OptionsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredPipeline_OptionsEntry with Eq::{not_equal}
pub extend StructuredPipeline_OptionsEntry with Debug::{to_repr}
pub extend StructuredPipeline_OptionsEntry with Default::{default}
pub extend StructuredPipeline_OptionsEntry with @lib.Sized::{size_of}
pub extend StructuredPipeline_OptionsEntry with @lib.Read::{read, read_with_limit}
pub extend StructuredPipeline_OptionsEntry with @lib.Write::{write}
pub extend StructuredPipeline_OptionsEntry with ToJson::{to_json}
pub extend StructuredPipeline_OptionsEntry with @json.FromJson::{from_json}
pub(all) struct StructuredPipeline {
  mut pipeline : Pipeline?
  mut options : Map[String, Value]
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredPipeline with fn size_of(self) {
  let mut size = 0U
  if self.pipeline is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  for k, v in self.options {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  size
}
pub impl Default for StructuredPipeline with fn default() -> StructuredPipeline {
  StructuredPipeline::{
    pipeline : None,
    options : {},
  }
}
#alias(new, deprecated)
pub fn StructuredPipeline::StructuredPipeline(pipeline? : Pipeline, options : Map[String, Value]) -> StructuredPipeline {
  StructuredPipeline::{
    pipeline,
    options,
  }
}
pub impl @lib.Read for StructuredPipeline with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredPipeline raise {
  let msg : StructuredPipeline = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pipeline = (reader |> @lib.read_message() : Pipeline) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : StructuredPipeline_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredPipeline with fn write(self: StructuredPipeline, writer : &@lib.Writer) -> Unit raise {
  if self.pipeline is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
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
pub impl ToJson for StructuredPipeline with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.pipeline {
      Some(v) => json["pipeline"] = ToJson::to_json(v)
      _ => ()
    }
  if self.options != Default::default() {
  json["options"] = ToJson::to_json(self.options)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredPipeline with fn from_json(json: Json, path: @json.JsonPath) -> StructuredPipeline raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredPipeline"))
  }
  let message : StructuredPipeline = Default::default()
  for key, value in obj {
    match (key, value) {
      ("pipeline", value) => message.pipeline = Some(@json.from_json(value, path~))
      ("options", _) => message.options = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredPipeline with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredPipeline raise {
  let msg : StructuredPipeline = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pipeline = (reader |> @lib.async_read_message() : Pipeline) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : StructuredPipeline_OptionsEntry); msg.options[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredPipeline with fn write(self: StructuredPipeline, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.pipeline is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  let keys = self.options.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.options.get(k).unwrap()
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
pub extend StructuredPipeline with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredPipeline with Eq::{not_equal}
pub extend StructuredPipeline with Debug::{to_repr}
pub extend StructuredPipeline with Default::{default}
pub extend StructuredPipeline with @lib.Sized::{size_of}
pub extend StructuredPipeline with @lib.Read::{read, read_with_limit}
pub extend StructuredPipeline with @lib.Write::{write}
pub extend StructuredPipeline with ToJson::{to_json}
pub extend StructuredPipeline with @json.FromJson::{from_json}
