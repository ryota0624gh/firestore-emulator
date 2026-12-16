pub(all) enum ResourceDescriptor_History {
  HISTORY_UNSPECIFIED
  ORIGINALLY_SINGLE_PATTERN
  FUTURE_MULTI_PATTERN
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn ResourceDescriptor_History::to_enum(self : ResourceDescriptor_History) -> @lib.Enum {
  match self {
    ResourceDescriptor_History::HISTORY_UNSPECIFIED => 0
    ResourceDescriptor_History::ORIGINALLY_SINGLE_PATTERN => 1
    ResourceDescriptor_History::FUTURE_MULTI_PATTERN => 2
    ResourceDescriptor_History::Unknown(value) => value
  }
}
pub fn ResourceDescriptor_History::from_enum(i : @lib.Enum) -> ResourceDescriptor_History {
  match i.0 {
    0 => ResourceDescriptor_History::HISTORY_UNSPECIFIED
    1 => ResourceDescriptor_History::ORIGINALLY_SINGLE_PATTERN
    2 => ResourceDescriptor_History::FUTURE_MULTI_PATTERN
    _ => ResourceDescriptor_History::Unknown(i)
  }
}
pub impl Default for ResourceDescriptor_History with fn default() -> ResourceDescriptor_History {
  ResourceDescriptor_History::HISTORY_UNSPECIFIED
}
pub impl @lib.Sized for ResourceDescriptor_History with fn size_of(self : ResourceDescriptor_History) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for ResourceDescriptor_History with fn from_json(json: Json, path: @json.JsonPath) -> ResourceDescriptor_History raise {
  match json {
    String("HISTORY_UNSPECIFIED") => ResourceDescriptor_History::HISTORY_UNSPECIFIED
    String("ORIGINALLY_SINGLE_PATTERN") => ResourceDescriptor_History::ORIGINALLY_SINGLE_PATTERN
    String("FUTURE_MULTI_PATTERN") => ResourceDescriptor_History::FUTURE_MULTI_PATTERN
    Number(0, ..) => ResourceDescriptor_History::HISTORY_UNSPECIFIED
    Number(1, ..) => ResourceDescriptor_History::ORIGINALLY_SINGLE_PATTERN
    Number(2, ..) => ResourceDescriptor_History::FUTURE_MULTI_PATTERN
    Number(value, ..) =>
      if value.trunc() == value {
        ResourceDescriptor_History::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for ResourceDescriptor_History with fn to_json(self : ResourceDescriptor_History) -> Json {
  match self {
    ResourceDescriptor_History::HISTORY_UNSPECIFIED => "HISTORY_UNSPECIFIED"
    ResourceDescriptor_History::ORIGINALLY_SINGLE_PATTERN => "ORIGINALLY_SINGLE_PATTERN"
    ResourceDescriptor_History::FUTURE_MULTI_PATTERN => "FUTURE_MULTI_PATTERN"
    ResourceDescriptor_History::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend ResourceDescriptor_History with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ResourceDescriptor_History with Eq::{not_equal}
pub extend ResourceDescriptor_History with Debug::{to_repr}
pub extend ResourceDescriptor_History with Default::{default}
pub extend ResourceDescriptor_History with @lib.Sized::{size_of}
pub extend ResourceDescriptor_History with ToJson::{to_json}
pub extend ResourceDescriptor_History with @json.FromJson::{from_json}
pub(all) enum ResourceDescriptor_Style {
  STYLE_UNSPECIFIED
  DECLARATIVE_FRIENDLY
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn ResourceDescriptor_Style::to_enum(self : ResourceDescriptor_Style) -> @lib.Enum {
  match self {
    ResourceDescriptor_Style::STYLE_UNSPECIFIED => 0
    ResourceDescriptor_Style::DECLARATIVE_FRIENDLY => 1
    ResourceDescriptor_Style::Unknown(value) => value
  }
}
pub fn ResourceDescriptor_Style::from_enum(i : @lib.Enum) -> ResourceDescriptor_Style {
  match i.0 {
    0 => ResourceDescriptor_Style::STYLE_UNSPECIFIED
    1 => ResourceDescriptor_Style::DECLARATIVE_FRIENDLY
    _ => ResourceDescriptor_Style::Unknown(i)
  }
}
pub impl Default for ResourceDescriptor_Style with fn default() -> ResourceDescriptor_Style {
  ResourceDescriptor_Style::STYLE_UNSPECIFIED
}
pub impl @lib.Sized for ResourceDescriptor_Style with fn size_of(self : ResourceDescriptor_Style) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for ResourceDescriptor_Style with fn from_json(json: Json, path: @json.JsonPath) -> ResourceDescriptor_Style raise {
  match json {
    String("STYLE_UNSPECIFIED") => ResourceDescriptor_Style::STYLE_UNSPECIFIED
    String("DECLARATIVE_FRIENDLY") => ResourceDescriptor_Style::DECLARATIVE_FRIENDLY
    Number(0, ..) => ResourceDescriptor_Style::STYLE_UNSPECIFIED
    Number(1, ..) => ResourceDescriptor_Style::DECLARATIVE_FRIENDLY
    Number(value, ..) =>
      if value.trunc() == value {
        ResourceDescriptor_Style::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for ResourceDescriptor_Style with fn to_json(self : ResourceDescriptor_Style) -> Json {
  match self {
    ResourceDescriptor_Style::STYLE_UNSPECIFIED => "STYLE_UNSPECIFIED"
    ResourceDescriptor_Style::DECLARATIVE_FRIENDLY => "DECLARATIVE_FRIENDLY"
    ResourceDescriptor_Style::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend ResourceDescriptor_Style with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ResourceDescriptor_Style with Eq::{not_equal}
pub extend ResourceDescriptor_Style with Debug::{to_repr}
pub extend ResourceDescriptor_Style with Default::{default}
pub extend ResourceDescriptor_Style with @lib.Sized::{size_of}
pub extend ResourceDescriptor_Style with ToJson::{to_json}
pub extend ResourceDescriptor_Style with @json.FromJson::{from_json}
pub(all) struct ResourceDescriptor {
  mut type_ : String
  mut pattern : Array[String]
  mut name_field : String
  mut history : ResourceDescriptor_History 
  mut plural : String
  mut singular : String
  mut style : Array[ResourceDescriptor_Style]
} derive(Eq, Debug)
pub impl @lib.Sized for ResourceDescriptor with fn size_of(self) {
  let mut size = 0U
  if self.type_ != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.type_))
  }
  for s in self.pattern {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.name_field != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.name_field))
  }
  if self.history != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.history))
  }
  if self.plural != Default::default() {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(self.plural))
  }
  if self.singular != Default::default() {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(self.singular))
  }
  if !self.style.is_empty() {
    size += @lib.size_of_length_delimited_field(10U, self.style.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  size
}
pub impl Default for ResourceDescriptor with fn default() -> ResourceDescriptor {
  ResourceDescriptor::{
    type_ : Default::default(),
    pattern : [],
    name_field : Default::default(),
    history : Default::default(),
    plural : Default::default(),
    singular : Default::default(),
    style : [],
  }
}
#alias(new, deprecated)
pub fn ResourceDescriptor::ResourceDescriptor(type_ : String, pattern : Array[String], name_field : String, history : ResourceDescriptor_History, plural : String, singular : String, style : Array[ResourceDescriptor_Style]) -> ResourceDescriptor {
  ResourceDescriptor::{
    type_,
    pattern,
    name_field,
    history,
    plural,
    singular,
    style,
  }
}
pub impl @lib.Read for ResourceDescriptor with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ResourceDescriptor raise {
  let msg : ResourceDescriptor = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_ = reader |> @lib.read_string()
      (2, _) => msg.pattern.push(reader |> @lib.read_string())
      (3, _) => msg.name_field = reader |> @lib.read_string()
      (4, _) => msg.history = reader |> @lib.read_enum() |> ResourceDescriptor_History::from_enum
      (5, _) => msg.plural = reader |> @lib.read_string()
      (6, _) => msg.singular = reader |> @lib.read_string()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let packed = reader |> @lib.read_packed(@lib.read_enum, None); for item in packed { msg.style.push(ResourceDescriptor_Style::from_enum(item)) } }
      (10, @lib.WIRE_TYPE_VARINT) => msg.style.push(reader |> @lib.read_enum() |> ResourceDescriptor_Style::from_enum)
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ResourceDescriptor with fn write(self: ResourceDescriptor, writer : &@lib.Writer) -> Unit raise {
  if self.type_ != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.type_)
  }
  for item in self.pattern {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(item)
  }
  if self.name_field != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_string(self.name_field)
  }
  if self.history != Default::default() {
  writer |> @lib.write_varint(32UL);
  writer |> @lib.write_enum(self.history.to_enum())
  }
  if self.plural != Default::default() {
  writer |> @lib.write_varint(42UL);
  writer |> @lib.write_string(self.plural)
  }
  if self.singular != Default::default() {
  writer |> @lib.write_varint(50UL);
  writer |> @lib.write_string(self.singular)
  }
  if !self.style.is_empty() {
    writer |> @lib.write_varint(82UL)
    let size = self.style.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.style {
        writer |> @lib.write_enum(item.to_enum())
    }
  }
}
pub impl ToJson for ResourceDescriptor with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.type_ != Default::default() {
  json["type"] = ToJson::to_json(self.type_)
  }
  if self.pattern != Default::default() {
  json["pattern"] = ToJson::to_json(self.pattern)
  }
  if self.name_field != Default::default() {
  json["nameField"] = ToJson::to_json(self.name_field)
  }
  if self.history != Default::default() {
  json["history"] = ToJson::to_json(self.history)
  }
  if self.plural != Default::default() {
  json["plural"] = ToJson::to_json(self.plural)
  }
  if self.singular != Default::default() {
  json["singular"] = ToJson::to_json(self.singular)
  }
  if self.style != Default::default() {
  json["style"] = ToJson::to_json(self.style)
  }
  Json::object(json)
}
pub impl @json.FromJson for ResourceDescriptor with fn from_json(json: Json, path: @json.JsonPath) -> ResourceDescriptor raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ResourceDescriptor"))
  }
  let message : ResourceDescriptor = Default::default()
  for key, value in obj {
    match (key, value) {
      ("type", value) => message.type_ = @json.from_json(value, path~)
      ("pattern", Array(value)) => message.pattern = value.map(v => 
@json.from_json(v, path~))
      ("nameField", value) => message.name_field = @json.from_json(value, path~)
      ("history", value) => message.history = @json.from_json(value, path~)
      ("plural", value) => message.plural = @json.from_json(value, path~)
      ("singular", value) => message.singular = @json.from_json(value, path~)
      ("style", Array(value)) => message.style = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ResourceDescriptor with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ResourceDescriptor raise {
  let msg : ResourceDescriptor = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_ = reader |> @lib.async_read_string()
      (2, _) => msg.pattern.push(reader |> @lib.async_read_string())
      (3, _) => msg.name_field = reader |> @lib.async_read_string()
      (4, _) => msg.history = reader |> @lib.async_read_enum() |> ResourceDescriptor_History::from_enum
      (5, _) => msg.plural = reader |> @lib.async_read_string()
      (6, _) => msg.singular = reader |> @lib.async_read_string()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let packed = reader |> @lib.async_read_packed(@lib.async_read_enum, None); for item in packed { msg.style.push(ResourceDescriptor_Style::from_enum(item)) } }
      (10, @lib.WIRE_TYPE_VARINT) => msg.style.push(reader |> @lib.async_read_enum() |> ResourceDescriptor_Style::from_enum)
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ResourceDescriptor with fn write(self: ResourceDescriptor, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.type_ != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.type_)
  }
  for item in self.pattern {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(item)
  }
  if self.name_field != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_string(self.name_field)
  }
  if self.history != Default::default() {
  writer |> @lib.async_write_varint(32UL);
  writer |> @lib.async_write_enum(self.history.to_enum())
  }
  if self.plural != Default::default() {
  writer |> @lib.async_write_varint(42UL);
  writer |> @lib.async_write_string(self.plural)
  }
  if self.singular != Default::default() {
  writer |> @lib.async_write_varint(50UL);
  writer |> @lib.async_write_string(self.singular)
  }
  if !self.style.is_empty() {
    writer |> @lib.async_write_varint(82UL)
    let size = self.style.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.style {
        writer |> @lib.async_write_enum(item.to_enum())
    }
  }
}
#deprecated("Use `==` instead")
pub extend ResourceDescriptor with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ResourceDescriptor with Eq::{not_equal}
pub extend ResourceDescriptor with Debug::{to_repr}
pub extend ResourceDescriptor with Default::{default}
pub extend ResourceDescriptor with @lib.Sized::{size_of}
pub extend ResourceDescriptor with @lib.Read::{read, read_with_limit}
pub extend ResourceDescriptor with @lib.Write::{write}
pub extend ResourceDescriptor with ToJson::{to_json}
pub extend ResourceDescriptor with @json.FromJson::{from_json}
pub(all) struct ResourceReference {
  mut type_ : String
  mut child_type : String
} derive(Eq, Debug)
pub impl @lib.Sized for ResourceReference with fn size_of(self) {
  let mut size = 0U
  if self.type_ != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.type_))
  }
  if self.child_type != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.child_type))
  }
  size
}
pub impl Default for ResourceReference with fn default() -> ResourceReference {
  ResourceReference::{
    type_ : Default::default(),
    child_type : Default::default(),
  }
}
#alias(new, deprecated)
pub fn ResourceReference::ResourceReference(type_ : String, child_type : String) -> ResourceReference {
  ResourceReference::{
    type_,
    child_type,
  }
}
pub impl @lib.Read for ResourceReference with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ResourceReference raise {
  let msg : ResourceReference = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_ = reader |> @lib.read_string()
      (2, _) => msg.child_type = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ResourceReference with fn write(self: ResourceReference, writer : &@lib.Writer) -> Unit raise {
  if self.type_ != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.type_)
  }
  if self.child_type != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.child_type)
  }
}
pub impl ToJson for ResourceReference with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.type_ != Default::default() {
  json["type"] = ToJson::to_json(self.type_)
  }
  if self.child_type != Default::default() {
  json["childType"] = ToJson::to_json(self.child_type)
  }
  Json::object(json)
}
pub impl @json.FromJson for ResourceReference with fn from_json(json: Json, path: @json.JsonPath) -> ResourceReference raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ResourceReference"))
  }
  let message : ResourceReference = Default::default()
  for key, value in obj {
    match (key, value) {
      ("type", value) => message.type_ = @json.from_json(value, path~)
      ("childType", value) => message.child_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ResourceReference with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ResourceReference raise {
  let msg : ResourceReference = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.type_ = reader |> @lib.async_read_string()
      (2, _) => msg.child_type = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ResourceReference with fn write(self: ResourceReference, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.type_ != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.type_)
  }
  if self.child_type != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.child_type)
  }
}
#deprecated("Use `==` instead")
pub extend ResourceReference with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ResourceReference with Eq::{not_equal}
pub extend ResourceReference with Debug::{to_repr}
pub extend ResourceReference with Default::{default}
pub extend ResourceReference with @lib.Sized::{size_of}
pub extend ResourceReference with @lib.Read::{read, read_with_limit}
pub extend ResourceReference with @lib.Write::{write}
pub extend ResourceReference with ToJson::{to_json}
pub extend ResourceReference with @json.FromJson::{from_json}
