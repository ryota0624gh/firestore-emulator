pub(all) struct LatLng {
  mut latitude : Double
  mut longitude : Double
} derive(Eq, Debug)
pub impl @lib.Sized for LatLng with fn size_of(self) {
  let mut size = 0U
  if self.latitude != Default::default() {
    size += @lib.size_of_field(1U, 8U)
  }
  if self.longitude != Default::default() {
    size += @lib.size_of_field(2U, 8U)
  }
  size
}
pub impl Default for LatLng with fn default() -> LatLng {
  LatLng::{
    latitude : Default::default(),
    longitude : Default::default(),
  }
}
#alias(new, deprecated)
pub fn LatLng::LatLng(latitude : Double, longitude : Double) -> LatLng {
  LatLng::{
    latitude,
    longitude,
  }
}
pub impl @lib.Read for LatLng with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> LatLng raise {
  let msg : LatLng = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.latitude = reader |> @lib.read_double()
      (2, _) => msg.longitude = reader |> @lib.read_double()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for LatLng with fn write(self: LatLng, writer : &@lib.Writer) -> Unit raise {
  if self.latitude != Default::default() {
  writer |> @lib.write_varint(9UL);
  writer |> @lib.write_double(self.latitude)
  }
  if self.longitude != Default::default() {
  writer |> @lib.write_varint(17UL);
  writer |> @lib.write_double(self.longitude)
  }
}
pub impl ToJson for LatLng with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.latitude != Default::default() {
  json["latitude"] = ToJson::to_json(self.latitude)
  }
  if self.longitude != Default::default() {
  json["longitude"] = ToJson::to_json(self.longitude)
  }
  Json::object(json)
}
pub impl @json.FromJson for LatLng with fn from_json(json: Json, path: @json.JsonPath) -> LatLng raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for LatLng"))
  }
  let message : LatLng = Default::default()
  for key, value in obj {
    match (key, value) {
      ("latitude", value) => message.latitude = @json.from_json(value, path~)
      ("longitude", value) => message.longitude = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for LatLng with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> LatLng raise {
  let msg : LatLng = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.latitude = reader |> @lib.async_read_double()
      (2, _) => msg.longitude = reader |> @lib.async_read_double()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for LatLng with fn write(self: LatLng, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.latitude != Default::default() {
  writer |> @lib.async_write_varint(9UL);
  writer |> @lib.async_write_double(self.latitude)
  }
  if self.longitude != Default::default() {
  writer |> @lib.async_write_varint(17UL);
  writer |> @lib.async_write_double(self.longitude)
  }
}
#deprecated("Use `==` instead")
pub extend LatLng with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend LatLng with Eq::{not_equal}
pub extend LatLng with Debug::{to_repr}
pub extend LatLng with Default::{default}
pub extend LatLng with @lib.Sized::{size_of}
pub extend LatLng with @lib.Read::{read, read_with_limit}
pub extend LatLng with @lib.Write::{write}
pub extend LatLng with ToJson::{to_json}
pub extend LatLng with @json.FromJson::{from_json}
