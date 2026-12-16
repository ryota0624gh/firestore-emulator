pub(all) struct RoutingRule {
  mut routing_parameters : Array[RoutingParameter]
} derive(Eq, Debug)
pub impl @lib.Sized for RoutingRule with fn size_of(self) {
  let mut size = 0U
  for s in self.routing_parameters {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for RoutingRule with fn default() -> RoutingRule {
  RoutingRule::{
    routing_parameters : [],
  }
}
#alias(new, deprecated)
pub fn RoutingRule::RoutingRule(routing_parameters : Array[RoutingParameter]) -> RoutingRule {
  RoutingRule::{
    routing_parameters,
  }
}
pub impl @lib.Read for RoutingRule with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RoutingRule raise {
  let msg : RoutingRule = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.routing_parameters.push((reader |> @lib.read_message() : RoutingParameter))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RoutingRule with fn write(self: RoutingRule, writer : &@lib.Writer) -> Unit raise {
  for item in self.routing_parameters {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for RoutingRule with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.routing_parameters != Default::default() {
  json["routingParameters"] = ToJson::to_json(self.routing_parameters)
  }
  Json::object(json)
}
pub impl @json.FromJson for RoutingRule with fn from_json(json: Json, path: @json.JsonPath) -> RoutingRule raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RoutingRule"))
  }
  let message : RoutingRule = Default::default()
  for key, value in obj {
    match (key, value) {
      ("routingParameters", Array(value)) => message.routing_parameters = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RoutingRule with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RoutingRule raise {
  let msg : RoutingRule = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.routing_parameters.push((reader |> @lib.async_read_message() : RoutingParameter))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RoutingRule with fn write(self: RoutingRule, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.routing_parameters {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend RoutingRule with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RoutingRule with Eq::{not_equal}
pub extend RoutingRule with Debug::{to_repr}
pub extend RoutingRule with Default::{default}
pub extend RoutingRule with @lib.Sized::{size_of}
pub extend RoutingRule with @lib.Read::{read, read_with_limit}
pub extend RoutingRule with @lib.Write::{write}
pub extend RoutingRule with ToJson::{to_json}
pub extend RoutingRule with @json.FromJson::{from_json}
pub(all) struct RoutingParameter {
  mut field : String
  mut path_template : String
} derive(Eq, Debug)
pub impl @lib.Sized for RoutingParameter with fn size_of(self) {
  let mut size = 0U
  if self.field != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.field))
  }
  if self.path_template != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.path_template))
  }
  size
}
pub impl Default for RoutingParameter with fn default() -> RoutingParameter {
  RoutingParameter::{
    field : Default::default(),
    path_template : Default::default(),
  }
}
#alias(new, deprecated)
pub fn RoutingParameter::RoutingParameter(field : String, path_template : String) -> RoutingParameter {
  RoutingParameter::{
    field,
    path_template,
  }
}
pub impl @lib.Read for RoutingParameter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RoutingParameter raise {
  let msg : RoutingParameter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field = reader |> @lib.read_string()
      (2, _) => msg.path_template = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RoutingParameter with fn write(self: RoutingParameter, writer : &@lib.Writer) -> Unit raise {
  if self.field != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.field)
  }
  if self.path_template != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.path_template)
  }
}
pub impl ToJson for RoutingParameter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.field != Default::default() {
  json["field"] = ToJson::to_json(self.field)
  }
  if self.path_template != Default::default() {
  json["pathTemplate"] = ToJson::to_json(self.path_template)
  }
  Json::object(json)
}
pub impl @json.FromJson for RoutingParameter with fn from_json(json: Json, path: @json.JsonPath) -> RoutingParameter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RoutingParameter"))
  }
  let message : RoutingParameter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("field", value) => message.field = @json.from_json(value, path~)
      ("pathTemplate", value) => message.path_template = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RoutingParameter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RoutingParameter raise {
  let msg : RoutingParameter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field = reader |> @lib.async_read_string()
      (2, _) => msg.path_template = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RoutingParameter with fn write(self: RoutingParameter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.field)
  }
  if self.path_template != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.path_template)
  }
}
#deprecated("Use `==` instead")
pub extend RoutingParameter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RoutingParameter with Eq::{not_equal}
pub extend RoutingParameter with Debug::{to_repr}
pub extend RoutingParameter with Default::{default}
pub extend RoutingParameter with @lib.Sized::{size_of}
pub extend RoutingParameter with @lib.Read::{read, read_with_limit}
pub extend RoutingParameter with @lib.Write::{write}
pub extend RoutingParameter with ToJson::{to_json}
pub extend RoutingParameter with @json.FromJson::{from_json}
