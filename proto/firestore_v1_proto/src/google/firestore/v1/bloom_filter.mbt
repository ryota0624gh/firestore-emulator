pub(all) struct BitSequence {
  mut bitmap : Bytes
  mut padding : Int
} derive(Eq, Debug)
pub impl @lib.Sized for BitSequence with fn size_of(self) {
  let mut size = 0U
  if self.bitmap != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.bitmap))
  }
  if self.padding != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.padding))
  }
  size
}
pub impl Default for BitSequence with fn default() -> BitSequence {
  BitSequence::{
    bitmap : Default::default(),
    padding : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BitSequence::BitSequence(bitmap : Bytes, padding : Int) -> BitSequence {
  BitSequence::{
    bitmap,
    padding,
  }
}
pub impl @lib.Read for BitSequence with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BitSequence raise {
  let msg : BitSequence = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.bitmap = reader |> @lib.read_bytes()
      (2, _) => msg.padding = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BitSequence with fn write(self: BitSequence, writer : &@lib.Writer) -> Unit raise {
  if self.bitmap != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_bytes(self.bitmap)
  }
  if self.padding != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_int32(self.padding)
  }
}
pub impl ToJson for BitSequence with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.bitmap != Default::default() {
  json["bitmap"] = Json(@lib.base64_encode(self.bitmap))
  }
  if self.padding != Default::default() {
  json["padding"] = ToJson::to_json(self.padding)
  }
  Json::object(json)
}
pub impl @json.FromJson for BitSequence with fn from_json(json: Json, path: @json.JsonPath) -> BitSequence raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BitSequence"))
  }
  let message : BitSequence = Default::default()
  for key, value in obj {
    match (key, value) {
      ("bitmap", String(value)) => message.bitmap = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("padding", value) => message.padding = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BitSequence with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BitSequence raise {
  let msg : BitSequence = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.bitmap = reader |> @lib.async_read_bytes()
      (2, _) => msg.padding = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BitSequence with fn write(self: BitSequence, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.bitmap != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_bytes(self.bitmap)
  }
  if self.padding != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_int32(self.padding)
  }
}
#deprecated("Use `==` instead")
pub extend BitSequence with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BitSequence with Eq::{not_equal}
pub extend BitSequence with Debug::{to_repr}
pub extend BitSequence with Default::{default}
pub extend BitSequence with @lib.Sized::{size_of}
pub extend BitSequence with @lib.Read::{read, read_with_limit}
pub extend BitSequence with @lib.Write::{write}
pub extend BitSequence with ToJson::{to_json}
pub extend BitSequence with @json.FromJson::{from_json}
pub(all) struct BloomFilter {
  mut bits : BitSequence?
  mut hash_count : Int
} derive(Eq, Debug)
pub impl @lib.Sized for BloomFilter with fn size_of(self) {
  let mut size = 0U
  if self.bits is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.hash_count != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.hash_count))
  }
  size
}
pub impl Default for BloomFilter with fn default() -> BloomFilter {
  BloomFilter::{
    bits : None,
    hash_count : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BloomFilter::BloomFilter(bits? : BitSequence, hash_count : Int) -> BloomFilter {
  BloomFilter::{
    bits,
    hash_count,
  }
}
pub impl @lib.Read for BloomFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BloomFilter raise {
  let msg : BloomFilter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.bits = (reader |> @lib.read_message() : BitSequence) |> Some
      (2, _) => msg.hash_count = reader |> @lib.read_int32()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BloomFilter with fn write(self: BloomFilter, writer : &@lib.Writer) -> Unit raise {
  if self.bits is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.hash_count != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_int32(self.hash_count)
  }
}
pub impl ToJson for BloomFilter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.bits {
      Some(v) => json["bits"] = ToJson::to_json(v)
      _ => ()
    }
  if self.hash_count != Default::default() {
  json["hashCount"] = ToJson::to_json(self.hash_count)
  }
  Json::object(json)
}
pub impl @json.FromJson for BloomFilter with fn from_json(json: Json, path: @json.JsonPath) -> BloomFilter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BloomFilter"))
  }
  let message : BloomFilter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("bits", value) => message.bits = Some(@json.from_json(value, path~))
      ("hashCount", value) => message.hash_count = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BloomFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BloomFilter raise {
  let msg : BloomFilter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.bits = (reader |> @lib.async_read_message() : BitSequence) |> Some
      (2, _) => msg.hash_count = reader |> @lib.async_read_int32()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BloomFilter with fn write(self: BloomFilter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.bits is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.hash_count != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_int32(self.hash_count)
  }
}
#deprecated("Use `==` instead")
pub extend BloomFilter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BloomFilter with Eq::{not_equal}
pub extend BloomFilter with Debug::{to_repr}
pub extend BloomFilter with Default::{default}
pub extend BloomFilter with @lib.Sized::{size_of}
pub extend BloomFilter with @lib.Read::{read, read_with_limit}
pub extend BloomFilter with @lib.Write::{write}
pub extend BloomFilter with ToJson::{to_json}
pub extend BloomFilter with @json.FromJson::{from_json}
