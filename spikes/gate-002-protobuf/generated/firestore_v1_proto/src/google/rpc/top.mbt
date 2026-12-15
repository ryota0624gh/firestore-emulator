pub(all) struct Status {
  mut code : Int
  mut message : String
  mut details : Array[@protobuf.Any]
} derive(Eq, Debug)
pub impl @lib.Sized for Status with fn size_of(self) {
  let mut size = 0U
  if self.code != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.code))
  }
  if self.message != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.message))
  }
  for s in self.details {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  size
}
pub impl Default for Status with fn default() -> Status {
  Status::{
    code : Default::default(),
    message : Default::default(),
    details : [],
  }
}
#alias(new, deprecated)
pub fn Status::Status(code : Int, message : String, details : Array[@protobuf.Any]) -> Status {
  Status::{
    code,
    message,
    details,
  }
}
pub impl @lib.Read for Status with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Status raise {
  let msg : Status = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.code = reader |> @lib.read_int32()
      (2, _) => msg.message = reader |> @lib.read_string()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.details.push((reader |> @lib.read_message() : @protobuf.Any))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Status with fn write(self: Status, writer : &@lib.Writer) -> Unit raise {
  if self.code != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_int32(self.code)
  }
  if self.message != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.message)
  }
  for item in self.details {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for Status with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.code != Default::default() {
  json["code"] = ToJson::to_json(self.code)
  }
  if self.message != Default::default() {
  json["message"] = ToJson::to_json(self.message)
  }
  if self.details != Default::default() {
  json["details"] = ToJson::to_json(self.details)
  }
  Json::object(json)
}
pub impl @json.FromJson for Status with fn from_json(json: Json, path: @json.JsonPath) -> Status raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Status"))
  }
  let message : Status = Default::default()
  for key, value in obj {
    match (key, value) {
      ("code", value) => message.code = @json.from_json(value, path~)
      ("message", value) => message.message = @json.from_json(value, path~)
      ("details", Array(value)) => message.details = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Status with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Status raise {
  let msg : Status = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.code = reader |> @lib.async_read_int32()
      (2, _) => msg.message = reader |> @lib.async_read_string()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.details.push((reader |> @lib.async_read_message() : @protobuf.Any))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Status with fn write(self: Status, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.code != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_int32(self.code)
  }
  if self.message != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.message)
  }
  for item in self.details {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend Status with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Status with Eq::{not_equal}
pub extend Status with Debug::{to_repr}
pub extend Status with Default::{default}
pub extend Status with @lib.Sized::{size_of}
pub extend Status with @lib.Read::{read, read_with_limit}
pub extend Status with @lib.Write::{write}
pub extend Status with ToJson::{to_json}
pub extend Status with @json.FromJson::{from_json}
