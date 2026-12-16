pub(all) struct Http {
  mut rules : Array[HttpRule]
  mut fully_decode_reserved_expansion : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for Http with fn size_of(self) {
  let mut size = 0U
  for s in self.rules {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.fully_decode_reserved_expansion != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.fully_decode_reserved_expansion))
  }
  size
}
pub impl Default for Http with fn default() -> Http {
  Http::{
    rules : [],
    fully_decode_reserved_expansion : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Http::Http(rules : Array[HttpRule], fully_decode_reserved_expansion : Bool) -> Http {
  Http::{
    rules,
    fully_decode_reserved_expansion,
  }
}
pub impl @lib.Read for Http with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Http raise {
  let msg : Http = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.rules.push((reader |> @lib.read_message() : HttpRule))
      (2, _) => msg.fully_decode_reserved_expansion = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Http with fn write(self: Http, writer : &@lib.Writer) -> Unit raise {
  for item in self.rules {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.fully_decode_reserved_expansion != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_bool(self.fully_decode_reserved_expansion)
  }
}
pub impl ToJson for Http with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.rules != Default::default() {
  json["rules"] = ToJson::to_json(self.rules)
  }
  if self.fully_decode_reserved_expansion != Default::default() {
  json["fullyDecodeReservedExpansion"] = ToJson::to_json(self.fully_decode_reserved_expansion)
  }
  Json::object(json)
}
pub impl @json.FromJson for Http with fn from_json(json: Json, path: @json.JsonPath) -> Http raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Http"))
  }
  let message : Http = Default::default()
  for key, value in obj {
    match (key, value) {
      ("rules", Array(value)) => message.rules = value.map(v => 
@json.from_json(v, path~))
      ("fullyDecodeReservedExpansion", value) => message.fully_decode_reserved_expansion = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Http with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Http raise {
  let msg : Http = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.rules.push((reader |> @lib.async_read_message() : HttpRule))
      (2, _) => msg.fully_decode_reserved_expansion = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Http with fn write(self: Http, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.rules {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.fully_decode_reserved_expansion != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_bool(self.fully_decode_reserved_expansion)
  }
}
#deprecated("Use `==` instead")
pub extend Http with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Http with Eq::{not_equal}
pub extend Http with Debug::{to_repr}
pub extend Http with Default::{default}
pub extend Http with @lib.Sized::{size_of}
pub extend Http with @lib.Read::{read, read_with_limit}
pub extend Http with @lib.Write::{write}
pub extend Http with ToJson::{to_json}
pub extend Http with @json.FromJson::{from_json}
pub(all) struct HttpRule {
  mut selector : String
  mut body : String
  mut response_body : String
  mut additional_bindings : Array[HttpRule]
  mut pattern : HttpRule_Pattern
} derive(Eq, Debug)
pub(all) enum HttpRule_Pattern {
  Get(String)
  Put(String)
  Post(String)
  Delete(String)
  Patch(String)
  Custom(CustomHttpPattern)
  NotSet
} derive(Eq, Debug)
pub impl Default for HttpRule_Pattern with fn default() -> HttpRule_Pattern {
  NotSet
}
pub impl @json.FromJson for HttpRule_Pattern with fn from_json(json: Json, path: @json.JsonPath) -> HttpRule_Pattern raise {
  try { HttpRule_Pattern::Get(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { HttpRule_Pattern::Put(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { HttpRule_Pattern::Post(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { HttpRule_Pattern::Delete(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { HttpRule_Pattern::Patch(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { HttpRule_Pattern::Custom(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
HttpRule_Pattern::NotSet
}
pub impl ToJson for HttpRule_Pattern with fn to_json(self : HttpRule_Pattern) -> Json {
  match self {
    HttpRule_Pattern::Get(v) => ToJson::to_json(v)
    HttpRule_Pattern::Put(v) => ToJson::to_json(v)
    HttpRule_Pattern::Post(v) => ToJson::to_json(v)
    HttpRule_Pattern::Delete(v) => ToJson::to_json(v)
    HttpRule_Pattern::Patch(v) => ToJson::to_json(v)
    HttpRule_Pattern::Custom(v) => ToJson::to_json(v)
    HttpRule_Pattern::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend HttpRule_Pattern with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend HttpRule_Pattern with Eq::{not_equal}
pub extend HttpRule_Pattern with Debug::{to_repr}
pub extend HttpRule_Pattern with Default::{default}
pub extend HttpRule_Pattern with ToJson::{to_json}
pub extend HttpRule_Pattern with @json.FromJson::{from_json}
pub impl @lib.Sized for HttpRule with fn size_of(self) {
  let mut size = 0U
  if self.selector != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.selector))
  }
  if self.body != Default::default() {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(self.body))
  }
  if self.response_body != Default::default() {
    size += @lib.size_of_length_delimited_field(12U, @lib.size_of(self.response_body))
  }
  for s in self.additional_bindings {
    size += @lib.size_of_length_delimited_field(11U, @lib.size_of(s))
  }
  match self.pattern {
    Get(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    Put(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    Post(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    Delete(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    Patch(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    Custom(v) => { size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for HttpRule with fn default() -> HttpRule {
  HttpRule::{
    selector : Default::default(),
    body : Default::default(),
    response_body : Default::default(),
    additional_bindings : [],
    pattern : HttpRule_Pattern::NotSet,
  }
}
#alias(new, deprecated)
pub fn HttpRule::HttpRule(selector : String, body : String, response_body : String, additional_bindings : Array[HttpRule], pattern?: HttpRule_Pattern = HttpRule_Pattern::NotSet) -> HttpRule {
  HttpRule::{
    selector,
    body,
    response_body,
    additional_bindings,
    pattern,
  }
}
pub impl @lib.Read for HttpRule with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> HttpRule raise {
  let msg : HttpRule = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.selector = reader |> @lib.read_string()
      (7, _) => msg.body = reader |> @lib.read_string()
      (12, _) => msg.response_body = reader |> @lib.read_string()
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.additional_bindings.push((reader |> @lib.read_message() : HttpRule))
      (2, _) => msg.pattern = reader |> @lib.read_string() |> HttpRule_Pattern::Get
      (3, _) => msg.pattern = reader |> @lib.read_string() |> HttpRule_Pattern::Put
      (4, _) => msg.pattern = reader |> @lib.read_string() |> HttpRule_Pattern::Post
      (5, _) => msg.pattern = reader |> @lib.read_string() |> HttpRule_Pattern::Delete
      (6, _) => msg.pattern = reader |> @lib.read_string() |> HttpRule_Pattern::Patch
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pattern = (reader |> @lib.read_message() : CustomHttpPattern) |> HttpRule_Pattern::Custom
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for HttpRule with fn write(self: HttpRule, writer : &@lib.Writer) -> Unit raise {
  if self.selector != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.selector)
  }
  if self.body != Default::default() {
  writer |> @lib.write_varint(58UL);
  writer |> @lib.write_string(self.body)
  }
  if self.response_body != Default::default() {
  writer |> @lib.write_varint(98UL);
  writer |> @lib.write_string(self.response_body)
  }
  for item in self.additional_bindings {
    writer |> @lib.write_varint(90UL)
    writer |> @lib.write_message(item)
  }
  match self.pattern {
    HttpRule_Pattern::Get(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_string(v)
     }
    HttpRule_Pattern::Put(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_string(v)
     }
    HttpRule_Pattern::Post(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_string(v)
     }
    HttpRule_Pattern::Delete(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_string(v)
     }
    HttpRule_Pattern::Patch(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_string(v)
     }
    HttpRule_Pattern::Custom(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_message(v)
     }
    HttpRule_Pattern::NotSet => ()
  }
}
pub impl ToJson for HttpRule with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.selector != Default::default() {
  json["selector"] = ToJson::to_json(self.selector)
  }
  if self.body != Default::default() {
  json["body"] = ToJson::to_json(self.body)
  }
  if self.response_body != Default::default() {
  json["responseBody"] = ToJson::to_json(self.response_body)
  }
  if self.additional_bindings != Default::default() {
  json["additionalBindings"] = ToJson::to_json(self.additional_bindings)
  }
  match self.pattern {
    NotSet => ()
    Get(v) => json["get"] = ToJson::to_json(v)
    Put(v) => json["put"] = ToJson::to_json(v)
    Post(v) => json["post"] = ToJson::to_json(v)
    Delete(v) => json["delete"] = ToJson::to_json(v)
    Patch(v) => json["patch"] = ToJson::to_json(v)
    Custom(v) => json["custom"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for HttpRule with fn from_json(json: Json, path: @json.JsonPath) -> HttpRule raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for HttpRule"))
  }
  let message : HttpRule = Default::default()
  for key, value in obj {
    match (key, value) {
      ("selector", value) => message.selector = @json.from_json(value, path~)
      ("body", value) => message.body = @json.from_json(value, path~)
      ("responseBody", value) => message.response_body = @json.from_json(value, path~)
      ("additionalBindings", Array(value)) => message.additional_bindings = value.map(v => 
@json.from_json(v, path~))
      ("get", value) => message.pattern = @json.from_json(value, path~)
      ("put", value) => message.pattern = @json.from_json(value, path~)
      ("post", value) => message.pattern = @json.from_json(value, path~)
      ("delete", value) => message.pattern = @json.from_json(value, path~)
      ("patch", value) => message.pattern = @json.from_json(value, path~)
      ("custom", value) => message.pattern = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for HttpRule with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> HttpRule raise {
  let msg : HttpRule = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.selector = reader |> @lib.async_read_string()
      (7, _) => msg.body = reader |> @lib.async_read_string()
      (12, _) => msg.response_body = reader |> @lib.async_read_string()
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.additional_bindings.push((reader |> @lib.async_read_message() : HttpRule))
      (2, _) => msg.pattern = reader |> @lib.async_read_string() |> HttpRule_Pattern::Get
      (3, _) => msg.pattern = reader |> @lib.async_read_string() |> HttpRule_Pattern::Put
      (4, _) => msg.pattern = reader |> @lib.async_read_string() |> HttpRule_Pattern::Post
      (5, _) => msg.pattern = reader |> @lib.async_read_string() |> HttpRule_Pattern::Delete
      (6, _) => msg.pattern = reader |> @lib.async_read_string() |> HttpRule_Pattern::Patch
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pattern = (reader |> @lib.async_read_message() : CustomHttpPattern) |> HttpRule_Pattern::Custom
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for HttpRule with fn write(self: HttpRule, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.selector != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.selector)
  }
  if self.body != Default::default() {
  writer |> @lib.async_write_varint(58UL);
  writer |> @lib.async_write_string(self.body)
  }
  if self.response_body != Default::default() {
  writer |> @lib.async_write_varint(98UL);
  writer |> @lib.async_write_string(self.response_body)
  }
  for item in self.additional_bindings {
    writer |> @lib.async_write_varint(90UL)
    writer |> @lib.async_write_message(item)
  }
  match self.pattern {
    HttpRule_Pattern::Get(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_string(v)
     }
    HttpRule_Pattern::Put(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_string(v)
     }
    HttpRule_Pattern::Post(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_string(v)
     }
    HttpRule_Pattern::Delete(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_string(v)
     }
    HttpRule_Pattern::Patch(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_string(v)
     }
    HttpRule_Pattern::Custom(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_message(v)
     }
    HttpRule_Pattern::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend HttpRule with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend HttpRule with Eq::{not_equal}
pub extend HttpRule with Debug::{to_repr}
pub extend HttpRule with Default::{default}
pub extend HttpRule with @lib.Sized::{size_of}
pub extend HttpRule with @lib.Read::{read, read_with_limit}
pub extend HttpRule with @lib.Write::{write}
pub extend HttpRule with ToJson::{to_json}
pub extend HttpRule with @json.FromJson::{from_json}
pub(all) struct CustomHttpPattern {
  mut kind : String
  mut path : String
} derive(Eq, Debug)
pub impl @lib.Sized for CustomHttpPattern with fn size_of(self) {
  let mut size = 0U
  if self.kind != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.kind))
  }
  if self.path != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.path))
  }
  size
}
pub impl Default for CustomHttpPattern with fn default() -> CustomHttpPattern {
  CustomHttpPattern::{
    kind : Default::default(),
    path : Default::default(),
  }
}
#alias(new, deprecated)
pub fn CustomHttpPattern::CustomHttpPattern(kind : String, path : String) -> CustomHttpPattern {
  CustomHttpPattern::{
    kind,
    path,
  }
}
pub impl @lib.Read for CustomHttpPattern with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CustomHttpPattern raise {
  let msg : CustomHttpPattern = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.kind = reader |> @lib.read_string()
      (2, _) => msg.path = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CustomHttpPattern with fn write(self: CustomHttpPattern, writer : &@lib.Writer) -> Unit raise {
  if self.kind != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.kind)
  }
  if self.path != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.path)
  }
}
pub impl ToJson for CustomHttpPattern with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.kind != Default::default() {
  json["kind"] = ToJson::to_json(self.kind)
  }
  if self.path != Default::default() {
  json["path"] = ToJson::to_json(self.path)
  }
  Json::object(json)
}
pub impl @json.FromJson for CustomHttpPattern with fn from_json(json: Json, path: @json.JsonPath) -> CustomHttpPattern raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CustomHttpPattern"))
  }
  let message : CustomHttpPattern = Default::default()
  for key, value in obj {
    match (key, value) {
      ("kind", value) => message.kind = @json.from_json(value, path~)
      ("path", value) => message.path = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CustomHttpPattern with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CustomHttpPattern raise {
  let msg : CustomHttpPattern = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.kind = reader |> @lib.async_read_string()
      (2, _) => msg.path = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CustomHttpPattern with fn write(self: CustomHttpPattern, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.kind != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.kind)
  }
  if self.path != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.path)
  }
}
#deprecated("Use `==` instead")
pub extend CustomHttpPattern with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CustomHttpPattern with Eq::{not_equal}
pub extend CustomHttpPattern with Debug::{to_repr}
pub extend CustomHttpPattern with Default::{default}
pub extend CustomHttpPattern with @lib.Sized::{size_of}
pub extend CustomHttpPattern with @lib.Read::{read, read_with_limit}
pub extend CustomHttpPattern with @lib.Write::{write}
pub extend CustomHttpPattern with ToJson::{to_json}
pub extend CustomHttpPattern with @json.FromJson::{from_json}
