pub(all) struct ExplainStats {
  mut data : @protobuf.Any?
} derive(Eq, Debug)
pub impl @lib.Sized for ExplainStats with fn size_of(self) {
  let mut size = 0U
  if self.data is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for ExplainStats with fn default() -> ExplainStats {
  ExplainStats::{
    data : None,
  }
}
#alias(new, deprecated)
pub fn ExplainStats::ExplainStats(data? : @protobuf.Any) -> ExplainStats {
  ExplainStats::{
    data,
  }
}
pub impl @lib.Read for ExplainStats with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExplainStats raise {
  let msg : ExplainStats = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.data = (reader |> @lib.read_message() : @protobuf.Any) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExplainStats with fn write(self: ExplainStats, writer : &@lib.Writer) -> Unit raise {
  if self.data is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ExplainStats with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.data {
      Some(v) => json["data"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ExplainStats with fn from_json(json: Json, path: @json.JsonPath) -> ExplainStats raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExplainStats"))
  }
  let message : ExplainStats = Default::default()
  for key, value in obj {
    match (key, value) {
      ("data", value) => message.data = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExplainStats with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExplainStats raise {
  let msg : ExplainStats = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.data = (reader |> @lib.async_read_message() : @protobuf.Any) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExplainStats with fn write(self: ExplainStats, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.data is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ExplainStats with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExplainStats with Eq::{not_equal}
pub extend ExplainStats with Debug::{to_repr}
pub extend ExplainStats with Default::{default}
pub extend ExplainStats with @lib.Sized::{size_of}
pub extend ExplainStats with @lib.Read::{read, read_with_limit}
pub extend ExplainStats with @lib.Write::{write}
pub extend ExplainStats with ToJson::{to_json}
pub extend ExplainStats with @json.FromJson::{from_json}
