pub(all) enum ClientLibraryOrganization {
  CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED
  CLOUD
  ADS
  PHOTOS
  STREET_VIEW
  SHOPPING
  GEO
  GENERATIVE_AI
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn ClientLibraryOrganization::to_enum(self : ClientLibraryOrganization) -> @lib.Enum {
  match self {
    ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED => 0
    ClientLibraryOrganization::CLOUD => 1
    ClientLibraryOrganization::ADS => 2
    ClientLibraryOrganization::PHOTOS => 3
    ClientLibraryOrganization::STREET_VIEW => 4
    ClientLibraryOrganization::SHOPPING => 5
    ClientLibraryOrganization::GEO => 6
    ClientLibraryOrganization::GENERATIVE_AI => 7
    ClientLibraryOrganization::Unknown(value) => value
  }
}
pub fn ClientLibraryOrganization::from_enum(i : @lib.Enum) -> ClientLibraryOrganization {
  match i.0 {
    0 => ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED
    1 => ClientLibraryOrganization::CLOUD
    2 => ClientLibraryOrganization::ADS
    3 => ClientLibraryOrganization::PHOTOS
    4 => ClientLibraryOrganization::STREET_VIEW
    5 => ClientLibraryOrganization::SHOPPING
    6 => ClientLibraryOrganization::GEO
    7 => ClientLibraryOrganization::GENERATIVE_AI
    _ => ClientLibraryOrganization::Unknown(i)
  }
}
pub impl Default for ClientLibraryOrganization with fn default() -> ClientLibraryOrganization {
  ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED
}
pub impl @lib.Sized for ClientLibraryOrganization with fn size_of(self : ClientLibraryOrganization) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for ClientLibraryOrganization with fn from_json(json: Json, path: @json.JsonPath) -> ClientLibraryOrganization raise {
  match json {
    String("CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED") => ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED
    String("CLOUD") => ClientLibraryOrganization::CLOUD
    String("ADS") => ClientLibraryOrganization::ADS
    String("PHOTOS") => ClientLibraryOrganization::PHOTOS
    String("STREET_VIEW") => ClientLibraryOrganization::STREET_VIEW
    String("SHOPPING") => ClientLibraryOrganization::SHOPPING
    String("GEO") => ClientLibraryOrganization::GEO
    String("GENERATIVE_AI") => ClientLibraryOrganization::GENERATIVE_AI
    Number(0, ..) => ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED
    Number(1, ..) => ClientLibraryOrganization::CLOUD
    Number(2, ..) => ClientLibraryOrganization::ADS
    Number(3, ..) => ClientLibraryOrganization::PHOTOS
    Number(4, ..) => ClientLibraryOrganization::STREET_VIEW
    Number(5, ..) => ClientLibraryOrganization::SHOPPING
    Number(6, ..) => ClientLibraryOrganization::GEO
    Number(7, ..) => ClientLibraryOrganization::GENERATIVE_AI
    Number(value, ..) =>
      if value.trunc() == value {
        ClientLibraryOrganization::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for ClientLibraryOrganization with fn to_json(self : ClientLibraryOrganization) -> Json {
  match self {
    ClientLibraryOrganization::CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED => "CLIENT_LIBRARY_ORGANIZATION_UNSPECIFIED"
    ClientLibraryOrganization::CLOUD => "CLOUD"
    ClientLibraryOrganization::ADS => "ADS"
    ClientLibraryOrganization::PHOTOS => "PHOTOS"
    ClientLibraryOrganization::STREET_VIEW => "STREET_VIEW"
    ClientLibraryOrganization::SHOPPING => "SHOPPING"
    ClientLibraryOrganization::GEO => "GEO"
    ClientLibraryOrganization::GENERATIVE_AI => "GENERATIVE_AI"
    ClientLibraryOrganization::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend ClientLibraryOrganization with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ClientLibraryOrganization with Eq::{not_equal}
pub extend ClientLibraryOrganization with Debug::{to_repr}
pub extend ClientLibraryOrganization with Default::{default}
pub extend ClientLibraryOrganization with @lib.Sized::{size_of}
pub extend ClientLibraryOrganization with ToJson::{to_json}
pub extend ClientLibraryOrganization with @json.FromJson::{from_json}
pub(all) enum ClientLibraryDestination {
  CLIENT_LIBRARY_DESTINATION_UNSPECIFIED
  GITHUB
  PACKAGE_MANAGER
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn ClientLibraryDestination::to_enum(self : ClientLibraryDestination) -> @lib.Enum {
  match self {
    ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED => 0
    ClientLibraryDestination::GITHUB => 10
    ClientLibraryDestination::PACKAGE_MANAGER => 20
    ClientLibraryDestination::Unknown(value) => value
  }
}
pub fn ClientLibraryDestination::from_enum(i : @lib.Enum) -> ClientLibraryDestination {
  match i.0 {
    0 => ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED
    10 => ClientLibraryDestination::GITHUB
    20 => ClientLibraryDestination::PACKAGE_MANAGER
    _ => ClientLibraryDestination::Unknown(i)
  }
}
pub impl Default for ClientLibraryDestination with fn default() -> ClientLibraryDestination {
  ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED
}
pub impl @lib.Sized for ClientLibraryDestination with fn size_of(self : ClientLibraryDestination) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for ClientLibraryDestination with fn from_json(json: Json, path: @json.JsonPath) -> ClientLibraryDestination raise {
  match json {
    String("CLIENT_LIBRARY_DESTINATION_UNSPECIFIED") => ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED
    String("GITHUB") => ClientLibraryDestination::GITHUB
    String("PACKAGE_MANAGER") => ClientLibraryDestination::PACKAGE_MANAGER
    Number(0, ..) => ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED
    Number(10, ..) => ClientLibraryDestination::GITHUB
    Number(20, ..) => ClientLibraryDestination::PACKAGE_MANAGER
    Number(value, ..) =>
      if value.trunc() == value {
        ClientLibraryDestination::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for ClientLibraryDestination with fn to_json(self : ClientLibraryDestination) -> Json {
  match self {
    ClientLibraryDestination::CLIENT_LIBRARY_DESTINATION_UNSPECIFIED => "CLIENT_LIBRARY_DESTINATION_UNSPECIFIED"
    ClientLibraryDestination::GITHUB => "GITHUB"
    ClientLibraryDestination::PACKAGE_MANAGER => "PACKAGE_MANAGER"
    ClientLibraryDestination::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend ClientLibraryDestination with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ClientLibraryDestination with Eq::{not_equal}
pub extend ClientLibraryDestination with Debug::{to_repr}
pub extend ClientLibraryDestination with Default::{default}
pub extend ClientLibraryDestination with @lib.Sized::{size_of}
pub extend ClientLibraryDestination with ToJson::{to_json}
pub extend ClientLibraryDestination with @json.FromJson::{from_json}
pub(all) enum FlowControlLimitExceededBehaviorProto {
  UNSET_BEHAVIOR
  THROW_EXCEPTION
  BLOCK
  IGNORE
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn FlowControlLimitExceededBehaviorProto::to_enum(self : FlowControlLimitExceededBehaviorProto) -> @lib.Enum {
  match self {
    FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR => 0
    FlowControlLimitExceededBehaviorProto::THROW_EXCEPTION => 1
    FlowControlLimitExceededBehaviorProto::BLOCK => 2
    FlowControlLimitExceededBehaviorProto::IGNORE => 3
    FlowControlLimitExceededBehaviorProto::Unknown(value) => value
  }
}
pub fn FlowControlLimitExceededBehaviorProto::from_enum(i : @lib.Enum) -> FlowControlLimitExceededBehaviorProto {
  match i.0 {
    0 => FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR
    1 => FlowControlLimitExceededBehaviorProto::THROW_EXCEPTION
    2 => FlowControlLimitExceededBehaviorProto::BLOCK
    3 => FlowControlLimitExceededBehaviorProto::IGNORE
    _ => FlowControlLimitExceededBehaviorProto::Unknown(i)
  }
}
pub impl Default for FlowControlLimitExceededBehaviorProto with fn default() -> FlowControlLimitExceededBehaviorProto {
  FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR
}
pub impl @lib.Sized for FlowControlLimitExceededBehaviorProto with fn size_of(self : FlowControlLimitExceededBehaviorProto) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for FlowControlLimitExceededBehaviorProto with fn from_json(json: Json, path: @json.JsonPath) -> FlowControlLimitExceededBehaviorProto raise {
  match json {
    String("UNSET_BEHAVIOR") => FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR
    String("THROW_EXCEPTION") => FlowControlLimitExceededBehaviorProto::THROW_EXCEPTION
    String("BLOCK") => FlowControlLimitExceededBehaviorProto::BLOCK
    String("IGNORE") => FlowControlLimitExceededBehaviorProto::IGNORE
    Number(0, ..) => FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR
    Number(1, ..) => FlowControlLimitExceededBehaviorProto::THROW_EXCEPTION
    Number(2, ..) => FlowControlLimitExceededBehaviorProto::BLOCK
    Number(3, ..) => FlowControlLimitExceededBehaviorProto::IGNORE
    Number(value, ..) =>
      if value.trunc() == value {
        FlowControlLimitExceededBehaviorProto::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for FlowControlLimitExceededBehaviorProto with fn to_json(self : FlowControlLimitExceededBehaviorProto) -> Json {
  match self {
    FlowControlLimitExceededBehaviorProto::UNSET_BEHAVIOR => "UNSET_BEHAVIOR"
    FlowControlLimitExceededBehaviorProto::THROW_EXCEPTION => "THROW_EXCEPTION"
    FlowControlLimitExceededBehaviorProto::BLOCK => "BLOCK"
    FlowControlLimitExceededBehaviorProto::IGNORE => "IGNORE"
    FlowControlLimitExceededBehaviorProto::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend FlowControlLimitExceededBehaviorProto with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend FlowControlLimitExceededBehaviorProto with Eq::{not_equal}
pub extend FlowControlLimitExceededBehaviorProto with Debug::{to_repr}
pub extend FlowControlLimitExceededBehaviorProto with Default::{default}
pub extend FlowControlLimitExceededBehaviorProto with @lib.Sized::{size_of}
pub extend FlowControlLimitExceededBehaviorProto with ToJson::{to_json}
pub extend FlowControlLimitExceededBehaviorProto with @json.FromJson::{from_json}
pub(all) struct CommonLanguageSettings {
  mut reference_docs_uri : String
  mut destinations : Array[ClientLibraryDestination]
  mut selective_gapic_generation : SelectiveGapicGeneration?
} derive(Eq, Debug)
pub impl @lib.Sized for CommonLanguageSettings with fn size_of(self) {
  let mut size = 0U
  if self.reference_docs_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.reference_docs_uri))
  }
  if !self.destinations.is_empty() {
    size += @lib.size_of_length_delimited_field(2U, self.destinations.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  if self.selective_gapic_generation is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for CommonLanguageSettings with fn default() -> CommonLanguageSettings {
  CommonLanguageSettings::{
    reference_docs_uri : Default::default(),
    destinations : [],
    selective_gapic_generation : None,
  }
}
#alias(new, deprecated)
pub fn CommonLanguageSettings::CommonLanguageSettings(reference_docs_uri : String, destinations : Array[ClientLibraryDestination], selective_gapic_generation? : SelectiveGapicGeneration) -> CommonLanguageSettings {
  CommonLanguageSettings::{
    reference_docs_uri,
    destinations,
    selective_gapic_generation,
  }
}
pub impl @lib.Read for CommonLanguageSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CommonLanguageSettings raise {
  let msg : CommonLanguageSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.reference_docs_uri = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let packed = reader |> @lib.read_packed(@lib.read_enum, None); for item in packed { msg.destinations.push(ClientLibraryDestination::from_enum(item)) } }
      (2, @lib.WIRE_TYPE_VARINT) => msg.destinations.push(reader |> @lib.read_enum() |> ClientLibraryDestination::from_enum)
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.selective_gapic_generation = (reader |> @lib.read_message() : SelectiveGapicGeneration) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CommonLanguageSettings with fn write(self: CommonLanguageSettings, writer : &@lib.Writer) -> Unit raise {
  if self.reference_docs_uri != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.reference_docs_uri)
  }
  if !self.destinations.is_empty() {
    writer |> @lib.write_varint(18UL)
    let size = self.destinations.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.destinations {
        writer |> @lib.write_enum(item.to_enum())
    }
  }
  if self.selective_gapic_generation is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for CommonLanguageSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.reference_docs_uri != Default::default() {
  json["referenceDocsUri"] = ToJson::to_json(self.reference_docs_uri)
  }
  if self.destinations != Default::default() {
  json["destinations"] = ToJson::to_json(self.destinations)
  }
  match self.selective_gapic_generation {
      Some(v) => json["selectiveGapicGeneration"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for CommonLanguageSettings with fn from_json(json: Json, path: @json.JsonPath) -> CommonLanguageSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CommonLanguageSettings"))
  }
  let message : CommonLanguageSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("referenceDocsUri", value) => message.reference_docs_uri = @json.from_json(value, path~)
      ("destinations", Array(value)) => message.destinations = value.map(v => 
@json.from_json(v, path~))
      ("selectiveGapicGeneration", value) => message.selective_gapic_generation = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CommonLanguageSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CommonLanguageSettings raise {
  let msg : CommonLanguageSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.reference_docs_uri = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let packed = reader |> @lib.async_read_packed(@lib.async_read_enum, None); for item in packed { msg.destinations.push(ClientLibraryDestination::from_enum(item)) } }
      (2, @lib.WIRE_TYPE_VARINT) => msg.destinations.push(reader |> @lib.async_read_enum() |> ClientLibraryDestination::from_enum)
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.selective_gapic_generation = (reader |> @lib.async_read_message() : SelectiveGapicGeneration) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CommonLanguageSettings with fn write(self: CommonLanguageSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.reference_docs_uri != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.reference_docs_uri)
  }
  if !self.destinations.is_empty() {
    writer |> @lib.async_write_varint(18UL)
    let size = self.destinations.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.destinations {
        writer |> @lib.async_write_enum(item.to_enum())
    }
  }
  if self.selective_gapic_generation is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend CommonLanguageSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CommonLanguageSettings with Eq::{not_equal}
pub extend CommonLanguageSettings with Debug::{to_repr}
pub extend CommonLanguageSettings with Default::{default}
pub extend CommonLanguageSettings with @lib.Sized::{size_of}
pub extend CommonLanguageSettings with @lib.Read::{read, read_with_limit}
pub extend CommonLanguageSettings with @lib.Write::{write}
pub extend CommonLanguageSettings with ToJson::{to_json}
pub extend CommonLanguageSettings with @json.FromJson::{from_json}
pub(all) struct ClientLibrarySettings {
  mut version : String
  mut launch_stage : LaunchStage 
  mut rest_numeric_enums : Bool
  mut java_settings : JavaSettings?
  mut cpp_settings : CppSettings?
  mut php_settings : PhpSettings?
  mut python_settings : PythonSettings?
  mut node_settings : NodeSettings?
  mut dotnet_settings : DotnetSettings?
  mut ruby_settings : RubySettings?
  mut go_settings : GoSettings?
} derive(Eq, Debug)
pub impl @lib.Sized for ClientLibrarySettings with fn size_of(self) {
  let mut size = 0U
  if self.version != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.version))
  }
  if self.launch_stage != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.launch_stage))
  }
  if self.rest_numeric_enums != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.rest_numeric_enums))
  }
  if self.java_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(21U, @lib.size_of(v))
  }
  if self.cpp_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(22U, @lib.size_of(v))
  }
  if self.php_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(23U, @lib.size_of(v))
  }
  if self.python_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(24U, @lib.size_of(v))
  }
  if self.node_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(25U, @lib.size_of(v))
  }
  if self.dotnet_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(26U, @lib.size_of(v))
  }
  if self.ruby_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(27U, @lib.size_of(v))
  }
  if self.go_settings is Some(v) {
    size += @lib.size_of_length_delimited_field(28U, @lib.size_of(v))
  }
  size
}
pub impl Default for ClientLibrarySettings with fn default() -> ClientLibrarySettings {
  ClientLibrarySettings::{
    version : Default::default(),
    launch_stage : Default::default(),
    rest_numeric_enums : Default::default(),
    java_settings : None,
    cpp_settings : None,
    php_settings : None,
    python_settings : None,
    node_settings : None,
    dotnet_settings : None,
    ruby_settings : None,
    go_settings : None,
  }
}
#alias(new, deprecated)
pub fn ClientLibrarySettings::ClientLibrarySettings(version : String, launch_stage : LaunchStage, rest_numeric_enums : Bool, java_settings? : JavaSettings, cpp_settings? : CppSettings, php_settings? : PhpSettings, python_settings? : PythonSettings, node_settings? : NodeSettings, dotnet_settings? : DotnetSettings, ruby_settings? : RubySettings, go_settings? : GoSettings) -> ClientLibrarySettings {
  ClientLibrarySettings::{
    version,
    launch_stage,
    rest_numeric_enums,
    java_settings,
    cpp_settings,
    php_settings,
    python_settings,
    node_settings,
    dotnet_settings,
    ruby_settings,
    go_settings,
  }
}
pub impl @lib.Read for ClientLibrarySettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ClientLibrarySettings raise {
  let msg : ClientLibrarySettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.read_string()
      (2, _) => msg.launch_stage = reader |> @lib.read_enum() |> LaunchStage::from_enum
      (3, _) => msg.rest_numeric_enums = reader |> @lib.read_bool()
      (21, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.java_settings = (reader |> @lib.read_message() : JavaSettings) |> Some
      (22, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.cpp_settings = (reader |> @lib.read_message() : CppSettings) |> Some
      (23, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.php_settings = (reader |> @lib.read_message() : PhpSettings) |> Some
      (24, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.python_settings = (reader |> @lib.read_message() : PythonSettings) |> Some
      (25, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.node_settings = (reader |> @lib.read_message() : NodeSettings) |> Some
      (26, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.dotnet_settings = (reader |> @lib.read_message() : DotnetSettings) |> Some
      (27, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.ruby_settings = (reader |> @lib.read_message() : RubySettings) |> Some
      (28, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.go_settings = (reader |> @lib.read_message() : GoSettings) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ClientLibrarySettings with fn write(self: ClientLibrarySettings, writer : &@lib.Writer) -> Unit raise {
  if self.version != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.version)
  }
  if self.launch_stage != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_enum(self.launch_stage.to_enum())
  }
  if self.rest_numeric_enums != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_bool(self.rest_numeric_enums)
  }
  if self.java_settings is Some(v) {
    writer |> @lib.write_varint(170UL);
    writer |> @lib.write_message(v)
  }
  if self.cpp_settings is Some(v) {
    writer |> @lib.write_varint(178UL);
    writer |> @lib.write_message(v)
  }
  if self.php_settings is Some(v) {
    writer |> @lib.write_varint(186UL);
    writer |> @lib.write_message(v)
  }
  if self.python_settings is Some(v) {
    writer |> @lib.write_varint(194UL);
    writer |> @lib.write_message(v)
  }
  if self.node_settings is Some(v) {
    writer |> @lib.write_varint(202UL);
    writer |> @lib.write_message(v)
  }
  if self.dotnet_settings is Some(v) {
    writer |> @lib.write_varint(210UL);
    writer |> @lib.write_message(v)
  }
  if self.ruby_settings is Some(v) {
    writer |> @lib.write_varint(218UL);
    writer |> @lib.write_message(v)
  }
  if self.go_settings is Some(v) {
    writer |> @lib.write_varint(226UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ClientLibrarySettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.version != Default::default() {
  json["version"] = ToJson::to_json(self.version)
  }
  if self.launch_stage != Default::default() {
  json["launchStage"] = ToJson::to_json(self.launch_stage)
  }
  if self.rest_numeric_enums != Default::default() {
  json["restNumericEnums"] = ToJson::to_json(self.rest_numeric_enums)
  }
  match self.java_settings {
      Some(v) => json["javaSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.cpp_settings {
      Some(v) => json["cppSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.php_settings {
      Some(v) => json["phpSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.python_settings {
      Some(v) => json["pythonSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.node_settings {
      Some(v) => json["nodeSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.dotnet_settings {
      Some(v) => json["dotnetSettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.ruby_settings {
      Some(v) => json["rubySettings"] = ToJson::to_json(v)
      _ => ()
    }
  match self.go_settings {
      Some(v) => json["goSettings"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ClientLibrarySettings with fn from_json(json: Json, path: @json.JsonPath) -> ClientLibrarySettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ClientLibrarySettings"))
  }
  let message : ClientLibrarySettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("version", value) => message.version = @json.from_json(value, path~)
      ("launchStage", value) => message.launch_stage = @json.from_json(value, path~)
      ("restNumericEnums", value) => message.rest_numeric_enums = @json.from_json(value, path~)
      ("javaSettings", value) => message.java_settings = Some(@json.from_json(value, path~))
      ("cppSettings", value) => message.cpp_settings = Some(@json.from_json(value, path~))
      ("phpSettings", value) => message.php_settings = Some(@json.from_json(value, path~))
      ("pythonSettings", value) => message.python_settings = Some(@json.from_json(value, path~))
      ("nodeSettings", value) => message.node_settings = Some(@json.from_json(value, path~))
      ("dotnetSettings", value) => message.dotnet_settings = Some(@json.from_json(value, path~))
      ("rubySettings", value) => message.ruby_settings = Some(@json.from_json(value, path~))
      ("goSettings", value) => message.go_settings = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ClientLibrarySettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ClientLibrarySettings raise {
  let msg : ClientLibrarySettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.version = reader |> @lib.async_read_string()
      (2, _) => msg.launch_stage = reader |> @lib.async_read_enum() |> LaunchStage::from_enum
      (3, _) => msg.rest_numeric_enums = reader |> @lib.async_read_bool()
      (21, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.java_settings = (reader |> @lib.async_read_message() : JavaSettings) |> Some
      (22, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.cpp_settings = (reader |> @lib.async_read_message() : CppSettings) |> Some
      (23, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.php_settings = (reader |> @lib.async_read_message() : PhpSettings) |> Some
      (24, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.python_settings = (reader |> @lib.async_read_message() : PythonSettings) |> Some
      (25, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.node_settings = (reader |> @lib.async_read_message() : NodeSettings) |> Some
      (26, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.dotnet_settings = (reader |> @lib.async_read_message() : DotnetSettings) |> Some
      (27, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.ruby_settings = (reader |> @lib.async_read_message() : RubySettings) |> Some
      (28, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.go_settings = (reader |> @lib.async_read_message() : GoSettings) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ClientLibrarySettings with fn write(self: ClientLibrarySettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.version != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.version)
  }
  if self.launch_stage != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_enum(self.launch_stage.to_enum())
  }
  if self.rest_numeric_enums != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_bool(self.rest_numeric_enums)
  }
  if self.java_settings is Some(v) {
    writer |> @lib.async_write_varint(170UL);
    writer |> @lib.async_write_message(v)
  }
  if self.cpp_settings is Some(v) {
    writer |> @lib.async_write_varint(178UL);
    writer |> @lib.async_write_message(v)
  }
  if self.php_settings is Some(v) {
    writer |> @lib.async_write_varint(186UL);
    writer |> @lib.async_write_message(v)
  }
  if self.python_settings is Some(v) {
    writer |> @lib.async_write_varint(194UL);
    writer |> @lib.async_write_message(v)
  }
  if self.node_settings is Some(v) {
    writer |> @lib.async_write_varint(202UL);
    writer |> @lib.async_write_message(v)
  }
  if self.dotnet_settings is Some(v) {
    writer |> @lib.async_write_varint(210UL);
    writer |> @lib.async_write_message(v)
  }
  if self.ruby_settings is Some(v) {
    writer |> @lib.async_write_varint(218UL);
    writer |> @lib.async_write_message(v)
  }
  if self.go_settings is Some(v) {
    writer |> @lib.async_write_varint(226UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ClientLibrarySettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ClientLibrarySettings with Eq::{not_equal}
pub extend ClientLibrarySettings with Debug::{to_repr}
pub extend ClientLibrarySettings with Default::{default}
pub extend ClientLibrarySettings with @lib.Sized::{size_of}
pub extend ClientLibrarySettings with @lib.Read::{read, read_with_limit}
pub extend ClientLibrarySettings with @lib.Write::{write}
pub extend ClientLibrarySettings with ToJson::{to_json}
pub extend ClientLibrarySettings with @json.FromJson::{from_json}
pub(all) struct Publishing {
  mut method_settings : Array[MethodSettings]
  mut new_issue_uri : String
  mut documentation_uri : String
  mut api_short_name : String
  mut github_label : String
  mut codeowner_github_teams : Array[String]
  mut doc_tag_prefix : String
  mut organization : ClientLibraryOrganization 
  mut library_settings : Array[ClientLibrarySettings]
  mut proto_reference_documentation_uri : String
  mut rest_reference_documentation_uri : String
} derive(Eq, Debug)
pub impl @lib.Sized for Publishing with fn size_of(self) {
  let mut size = 0U
  for s in self.method_settings {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.new_issue_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(101U, @lib.size_of(self.new_issue_uri))
  }
  if self.documentation_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(102U, @lib.size_of(self.documentation_uri))
  }
  if self.api_short_name != Default::default() {
    size += @lib.size_of_length_delimited_field(103U, @lib.size_of(self.api_short_name))
  }
  if self.github_label != Default::default() {
    size += @lib.size_of_length_delimited_field(104U, @lib.size_of(self.github_label))
  }
  for s in self.codeowner_github_teams {
    size += @lib.size_of_length_delimited_field(105U, @lib.size_of(s))
  }
  if self.doc_tag_prefix != Default::default() {
    size += @lib.size_of_length_delimited_field(106U, @lib.size_of(self.doc_tag_prefix))
  }
  if self.organization != Default::default() {
    size += @lib.size_of_field(107U, @lib.size_of(self.organization))
  }
  for s in self.library_settings {
    size += @lib.size_of_length_delimited_field(109U, @lib.size_of(s))
  }
  if self.proto_reference_documentation_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(110U, @lib.size_of(self.proto_reference_documentation_uri))
  }
  if self.rest_reference_documentation_uri != Default::default() {
    size += @lib.size_of_length_delimited_field(111U, @lib.size_of(self.rest_reference_documentation_uri))
  }
  size
}
pub impl Default for Publishing with fn default() -> Publishing {
  Publishing::{
    method_settings : [],
    new_issue_uri : Default::default(),
    documentation_uri : Default::default(),
    api_short_name : Default::default(),
    github_label : Default::default(),
    codeowner_github_teams : [],
    doc_tag_prefix : Default::default(),
    organization : Default::default(),
    library_settings : [],
    proto_reference_documentation_uri : Default::default(),
    rest_reference_documentation_uri : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Publishing::Publishing(method_settings : Array[MethodSettings], new_issue_uri : String, documentation_uri : String, api_short_name : String, github_label : String, codeowner_github_teams : Array[String], doc_tag_prefix : String, organization : ClientLibraryOrganization, library_settings : Array[ClientLibrarySettings], proto_reference_documentation_uri : String, rest_reference_documentation_uri : String) -> Publishing {
  Publishing::{
    method_settings,
    new_issue_uri,
    documentation_uri,
    api_short_name,
    github_label,
    codeowner_github_teams,
    doc_tag_prefix,
    organization,
    library_settings,
    proto_reference_documentation_uri,
    rest_reference_documentation_uri,
  }
}
pub impl @lib.Read for Publishing with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Publishing raise {
  let msg : Publishing = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.method_settings.push((reader |> @lib.read_message() : MethodSettings))
      (101, _) => msg.new_issue_uri = reader |> @lib.read_string()
      (102, _) => msg.documentation_uri = reader |> @lib.read_string()
      (103, _) => msg.api_short_name = reader |> @lib.read_string()
      (104, _) => msg.github_label = reader |> @lib.read_string()
      (105, _) => msg.codeowner_github_teams.push(reader |> @lib.read_string())
      (106, _) => msg.doc_tag_prefix = reader |> @lib.read_string()
      (107, _) => msg.organization = reader |> @lib.read_enum() |> ClientLibraryOrganization::from_enum
      (109, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.library_settings.push((reader |> @lib.read_message() : ClientLibrarySettings))
      (110, _) => msg.proto_reference_documentation_uri = reader |> @lib.read_string()
      (111, _) => msg.rest_reference_documentation_uri = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Publishing with fn write(self: Publishing, writer : &@lib.Writer) -> Unit raise {
  for item in self.method_settings {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.new_issue_uri != Default::default() {
  writer |> @lib.write_varint(810UL);
  writer |> @lib.write_string(self.new_issue_uri)
  }
  if self.documentation_uri != Default::default() {
  writer |> @lib.write_varint(818UL);
  writer |> @lib.write_string(self.documentation_uri)
  }
  if self.api_short_name != Default::default() {
  writer |> @lib.write_varint(826UL);
  writer |> @lib.write_string(self.api_short_name)
  }
  if self.github_label != Default::default() {
  writer |> @lib.write_varint(834UL);
  writer |> @lib.write_string(self.github_label)
  }
  for item in self.codeowner_github_teams {
    writer |> @lib.write_varint(842UL)
    writer |> @lib.write_string(item)
  }
  if self.doc_tag_prefix != Default::default() {
  writer |> @lib.write_varint(850UL);
  writer |> @lib.write_string(self.doc_tag_prefix)
  }
  if self.organization != Default::default() {
  writer |> @lib.write_varint(856UL);
  writer |> @lib.write_enum(self.organization.to_enum())
  }
  for item in self.library_settings {
    writer |> @lib.write_varint(874UL)
    writer |> @lib.write_message(item)
  }
  if self.proto_reference_documentation_uri != Default::default() {
  writer |> @lib.write_varint(882UL);
  writer |> @lib.write_string(self.proto_reference_documentation_uri)
  }
  if self.rest_reference_documentation_uri != Default::default() {
  writer |> @lib.write_varint(890UL);
  writer |> @lib.write_string(self.rest_reference_documentation_uri)
  }
}
pub impl ToJson for Publishing with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.method_settings != Default::default() {
  json["methodSettings"] = ToJson::to_json(self.method_settings)
  }
  if self.new_issue_uri != Default::default() {
  json["newIssueUri"] = ToJson::to_json(self.new_issue_uri)
  }
  if self.documentation_uri != Default::default() {
  json["documentationUri"] = ToJson::to_json(self.documentation_uri)
  }
  if self.api_short_name != Default::default() {
  json["apiShortName"] = ToJson::to_json(self.api_short_name)
  }
  if self.github_label != Default::default() {
  json["githubLabel"] = ToJson::to_json(self.github_label)
  }
  if self.codeowner_github_teams != Default::default() {
  json["codeownerGithubTeams"] = ToJson::to_json(self.codeowner_github_teams)
  }
  if self.doc_tag_prefix != Default::default() {
  json["docTagPrefix"] = ToJson::to_json(self.doc_tag_prefix)
  }
  if self.organization != Default::default() {
  json["organization"] = ToJson::to_json(self.organization)
  }
  if self.library_settings != Default::default() {
  json["librarySettings"] = ToJson::to_json(self.library_settings)
  }
  if self.proto_reference_documentation_uri != Default::default() {
  json["protoReferenceDocumentationUri"] = ToJson::to_json(self.proto_reference_documentation_uri)
  }
  if self.rest_reference_documentation_uri != Default::default() {
  json["restReferenceDocumentationUri"] = ToJson::to_json(self.rest_reference_documentation_uri)
  }
  Json::object(json)
}
pub impl @json.FromJson for Publishing with fn from_json(json: Json, path: @json.JsonPath) -> Publishing raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Publishing"))
  }
  let message : Publishing = Default::default()
  for key, value in obj {
    match (key, value) {
      ("methodSettings", Array(value)) => message.method_settings = value.map(v => 
@json.from_json(v, path~))
      ("newIssueUri", value) => message.new_issue_uri = @json.from_json(value, path~)
      ("documentationUri", value) => message.documentation_uri = @json.from_json(value, path~)
      ("apiShortName", value) => message.api_short_name = @json.from_json(value, path~)
      ("githubLabel", value) => message.github_label = @json.from_json(value, path~)
      ("codeownerGithubTeams", Array(value)) => message.codeowner_github_teams = value.map(v => 
@json.from_json(v, path~))
      ("docTagPrefix", value) => message.doc_tag_prefix = @json.from_json(value, path~)
      ("organization", value) => message.organization = @json.from_json(value, path~)
      ("librarySettings", Array(value)) => message.library_settings = value.map(v => 
@json.from_json(v, path~))
      ("protoReferenceDocumentationUri", value) => message.proto_reference_documentation_uri = @json.from_json(value, path~)
      ("restReferenceDocumentationUri", value) => message.rest_reference_documentation_uri = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Publishing with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Publishing raise {
  let msg : Publishing = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.method_settings.push((reader |> @lib.async_read_message() : MethodSettings))
      (101, _) => msg.new_issue_uri = reader |> @lib.async_read_string()
      (102, _) => msg.documentation_uri = reader |> @lib.async_read_string()
      (103, _) => msg.api_short_name = reader |> @lib.async_read_string()
      (104, _) => msg.github_label = reader |> @lib.async_read_string()
      (105, _) => msg.codeowner_github_teams.push(reader |> @lib.async_read_string())
      (106, _) => msg.doc_tag_prefix = reader |> @lib.async_read_string()
      (107, _) => msg.organization = reader |> @lib.async_read_enum() |> ClientLibraryOrganization::from_enum
      (109, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.library_settings.push((reader |> @lib.async_read_message() : ClientLibrarySettings))
      (110, _) => msg.proto_reference_documentation_uri = reader |> @lib.async_read_string()
      (111, _) => msg.rest_reference_documentation_uri = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Publishing with fn write(self: Publishing, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.method_settings {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.new_issue_uri != Default::default() {
  writer |> @lib.async_write_varint(810UL);
  writer |> @lib.async_write_string(self.new_issue_uri)
  }
  if self.documentation_uri != Default::default() {
  writer |> @lib.async_write_varint(818UL);
  writer |> @lib.async_write_string(self.documentation_uri)
  }
  if self.api_short_name != Default::default() {
  writer |> @lib.async_write_varint(826UL);
  writer |> @lib.async_write_string(self.api_short_name)
  }
  if self.github_label != Default::default() {
  writer |> @lib.async_write_varint(834UL);
  writer |> @lib.async_write_string(self.github_label)
  }
  for item in self.codeowner_github_teams {
    writer |> @lib.async_write_varint(842UL)
    writer |> @lib.async_write_string(item)
  }
  if self.doc_tag_prefix != Default::default() {
  writer |> @lib.async_write_varint(850UL);
  writer |> @lib.async_write_string(self.doc_tag_prefix)
  }
  if self.organization != Default::default() {
  writer |> @lib.async_write_varint(856UL);
  writer |> @lib.async_write_enum(self.organization.to_enum())
  }
  for item in self.library_settings {
    writer |> @lib.async_write_varint(874UL)
    writer |> @lib.async_write_message(item)
  }
  if self.proto_reference_documentation_uri != Default::default() {
  writer |> @lib.async_write_varint(882UL);
  writer |> @lib.async_write_string(self.proto_reference_documentation_uri)
  }
  if self.rest_reference_documentation_uri != Default::default() {
  writer |> @lib.async_write_varint(890UL);
  writer |> @lib.async_write_string(self.rest_reference_documentation_uri)
  }
}
#deprecated("Use `==` instead")
pub extend Publishing with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Publishing with Eq::{not_equal}
pub extend Publishing with Debug::{to_repr}
pub extend Publishing with Default::{default}
pub extend Publishing with @lib.Sized::{size_of}
pub extend Publishing with @lib.Read::{read, read_with_limit}
pub extend Publishing with @lib.Write::{write}
pub extend Publishing with ToJson::{to_json}
pub extend Publishing with @json.FromJson::{from_json}
pub(all) struct JavaSettings_ServiceClassNamesEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for JavaSettings_ServiceClassNamesEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for JavaSettings_ServiceClassNamesEntry with fn default() -> JavaSettings_ServiceClassNamesEntry {
  JavaSettings_ServiceClassNamesEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn JavaSettings_ServiceClassNamesEntry::JavaSettings_ServiceClassNamesEntry(key : String, value : String) -> JavaSettings_ServiceClassNamesEntry {
  JavaSettings_ServiceClassNamesEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for JavaSettings_ServiceClassNamesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> JavaSettings_ServiceClassNamesEntry raise {
  let msg : JavaSettings_ServiceClassNamesEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for JavaSettings_ServiceClassNamesEntry with fn write(self: JavaSettings_ServiceClassNamesEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for JavaSettings_ServiceClassNamesEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for JavaSettings_ServiceClassNamesEntry with fn from_json(json: Json, path: @json.JsonPath) -> JavaSettings_ServiceClassNamesEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for JavaSettings_ServiceClassNamesEntry"))
  }
  let message : JavaSettings_ServiceClassNamesEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for JavaSettings_ServiceClassNamesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> JavaSettings_ServiceClassNamesEntry raise {
  let msg : JavaSettings_ServiceClassNamesEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for JavaSettings_ServiceClassNamesEntry with fn write(self: JavaSettings_ServiceClassNamesEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend JavaSettings_ServiceClassNamesEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend JavaSettings_ServiceClassNamesEntry with Eq::{not_equal}
pub extend JavaSettings_ServiceClassNamesEntry with Debug::{to_repr}
pub extend JavaSettings_ServiceClassNamesEntry with Default::{default}
pub extend JavaSettings_ServiceClassNamesEntry with @lib.Sized::{size_of}
pub extend JavaSettings_ServiceClassNamesEntry with @lib.Read::{read, read_with_limit}
pub extend JavaSettings_ServiceClassNamesEntry with @lib.Write::{write}
pub extend JavaSettings_ServiceClassNamesEntry with ToJson::{to_json}
pub extend JavaSettings_ServiceClassNamesEntry with @json.FromJson::{from_json}
pub(all) struct JavaSettings {
  mut library_package : String
  mut service_class_names : Map[String, String]
  mut common : CommonLanguageSettings?
} derive(Eq, Debug)
pub impl @lib.Sized for JavaSettings with fn size_of(self) {
  let mut size = 0U
  if self.library_package != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.library_package))
  }
  for k, v in self.service_class_names {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for JavaSettings with fn default() -> JavaSettings {
  JavaSettings::{
    library_package : Default::default(),
    service_class_names : {},
    common : None,
  }
}
#alias(new, deprecated)
pub fn JavaSettings::JavaSettings(library_package : String, service_class_names : Map[String, String], common? : CommonLanguageSettings) -> JavaSettings {
  JavaSettings::{
    library_package,
    service_class_names,
    common,
  }
}
pub impl @lib.Read for JavaSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> JavaSettings raise {
  let msg : JavaSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.library_package = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : JavaSettings_ServiceClassNamesEntry); msg.service_class_names[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for JavaSettings with fn write(self: JavaSettings, writer : &@lib.Writer) -> Unit raise {
  if self.library_package != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.library_package)
  }
  let keys = self.service_class_names.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.service_class_names.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  if self.common is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for JavaSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.library_package != Default::default() {
  json["libraryPackage"] = ToJson::to_json(self.library_package)
  }
  if self.service_class_names != Default::default() {
  json["serviceClassNames"] = ToJson::to_json(self.service_class_names)
  }
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for JavaSettings with fn from_json(json: Json, path: @json.JsonPath) -> JavaSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for JavaSettings"))
  }
  let message : JavaSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("libraryPackage", value) => message.library_package = @json.from_json(value, path~)
      ("serviceClassNames", _) => message.service_class_names = @json.from_json(value, path~)
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for JavaSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> JavaSettings raise {
  let msg : JavaSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.library_package = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : JavaSettings_ServiceClassNamesEntry); msg.service_class_names[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for JavaSettings with fn write(self: JavaSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.library_package != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.library_package)
  }
  let keys = self.service_class_names.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.service_class_names.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend JavaSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend JavaSettings with Eq::{not_equal}
pub extend JavaSettings with Debug::{to_repr}
pub extend JavaSettings with Default::{default}
pub extend JavaSettings with @lib.Sized::{size_of}
pub extend JavaSettings with @lib.Read::{read, read_with_limit}
pub extend JavaSettings with @lib.Write::{write}
pub extend JavaSettings with ToJson::{to_json}
pub extend JavaSettings with @json.FromJson::{from_json}
pub(all) struct CppSettings {
  mut common : CommonLanguageSettings?
} derive(Eq, Debug)
pub impl @lib.Sized for CppSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for CppSettings with fn default() -> CppSettings {
  CppSettings::{
    common : None,
  }
}
#alias(new, deprecated)
pub fn CppSettings::CppSettings(common? : CommonLanguageSettings) -> CppSettings {
  CppSettings::{
    common,
  }
}
pub impl @lib.Read for CppSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CppSettings raise {
  let msg : CppSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CppSettings with fn write(self: CppSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for CppSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for CppSettings with fn from_json(json: Json, path: @json.JsonPath) -> CppSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CppSettings"))
  }
  let message : CppSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CppSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CppSettings raise {
  let msg : CppSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CppSettings with fn write(self: CppSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend CppSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CppSettings with Eq::{not_equal}
pub extend CppSettings with Debug::{to_repr}
pub extend CppSettings with Default::{default}
pub extend CppSettings with @lib.Sized::{size_of}
pub extend CppSettings with @lib.Read::{read, read_with_limit}
pub extend CppSettings with @lib.Write::{write}
pub extend CppSettings with ToJson::{to_json}
pub extend CppSettings with @json.FromJson::{from_json}
pub(all) struct PhpSettings {
  mut common : CommonLanguageSettings?
  mut library_package : String
} derive(Eq, Debug)
pub impl @lib.Sized for PhpSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.library_package != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.library_package))
  }
  size
}
pub impl Default for PhpSettings with fn default() -> PhpSettings {
  PhpSettings::{
    common : None,
    library_package : Default::default(),
  }
}
#alias(new, deprecated)
pub fn PhpSettings::PhpSettings(common? : CommonLanguageSettings, library_package : String) -> PhpSettings {
  PhpSettings::{
    common,
    library_package,
  }
}
pub impl @lib.Read for PhpSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PhpSettings raise {
  let msg : PhpSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      (2, _) => msg.library_package = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PhpSettings with fn write(self: PhpSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.library_package != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.library_package)
  }
}
pub impl ToJson for PhpSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  if self.library_package != Default::default() {
  json["libraryPackage"] = ToJson::to_json(self.library_package)
  }
  Json::object(json)
}
pub impl @json.FromJson for PhpSettings with fn from_json(json: Json, path: @json.JsonPath) -> PhpSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PhpSettings"))
  }
  let message : PhpSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      ("libraryPackage", value) => message.library_package = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PhpSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PhpSettings raise {
  let msg : PhpSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      (2, _) => msg.library_package = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PhpSettings with fn write(self: PhpSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.library_package != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.library_package)
  }
}
#deprecated("Use `==` instead")
pub extend PhpSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PhpSettings with Eq::{not_equal}
pub extend PhpSettings with Debug::{to_repr}
pub extend PhpSettings with Default::{default}
pub extend PhpSettings with @lib.Sized::{size_of}
pub extend PhpSettings with @lib.Read::{read, read_with_limit}
pub extend PhpSettings with @lib.Write::{write}
pub extend PhpSettings with ToJson::{to_json}
pub extend PhpSettings with @json.FromJson::{from_json}
pub(all) struct PythonSettings_ExperimentalFeatures {
  mut rest_async_io_enabled : Bool
  mut protobuf_pythonic_types_enabled : Bool
  mut unversioned_package_disabled : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for PythonSettings_ExperimentalFeatures with fn size_of(self) {
  let mut size = 0U
  if self.rest_async_io_enabled != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.rest_async_io_enabled))
  }
  if self.protobuf_pythonic_types_enabled != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.protobuf_pythonic_types_enabled))
  }
  if self.unversioned_package_disabled != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.unversioned_package_disabled))
  }
  size
}
pub impl Default for PythonSettings_ExperimentalFeatures with fn default() -> PythonSettings_ExperimentalFeatures {
  PythonSettings_ExperimentalFeatures::{
    rest_async_io_enabled : Default::default(),
    protobuf_pythonic_types_enabled : Default::default(),
    unversioned_package_disabled : Default::default(),
  }
}
#alias(new, deprecated)
pub fn PythonSettings_ExperimentalFeatures::PythonSettings_ExperimentalFeatures(rest_async_io_enabled : Bool, protobuf_pythonic_types_enabled : Bool, unversioned_package_disabled : Bool) -> PythonSettings_ExperimentalFeatures {
  PythonSettings_ExperimentalFeatures::{
    rest_async_io_enabled,
    protobuf_pythonic_types_enabled,
    unversioned_package_disabled,
  }
}
pub impl @lib.Read for PythonSettings_ExperimentalFeatures with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PythonSettings_ExperimentalFeatures raise {
  let msg : PythonSettings_ExperimentalFeatures = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.rest_async_io_enabled = reader |> @lib.read_bool()
      (2, _) => msg.protobuf_pythonic_types_enabled = reader |> @lib.read_bool()
      (3, _) => msg.unversioned_package_disabled = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PythonSettings_ExperimentalFeatures with fn write(self: PythonSettings_ExperimentalFeatures, writer : &@lib.Writer) -> Unit raise {
  if self.rest_async_io_enabled != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_bool(self.rest_async_io_enabled)
  }
  if self.protobuf_pythonic_types_enabled != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_bool(self.protobuf_pythonic_types_enabled)
  }
  if self.unversioned_package_disabled != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_bool(self.unversioned_package_disabled)
  }
}
pub impl ToJson for PythonSettings_ExperimentalFeatures with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.rest_async_io_enabled != Default::default() {
  json["restAsyncIoEnabled"] = ToJson::to_json(self.rest_async_io_enabled)
  }
  if self.protobuf_pythonic_types_enabled != Default::default() {
  json["protobufPythonicTypesEnabled"] = ToJson::to_json(self.protobuf_pythonic_types_enabled)
  }
  if self.unversioned_package_disabled != Default::default() {
  json["unversionedPackageDisabled"] = ToJson::to_json(self.unversioned_package_disabled)
  }
  Json::object(json)
}
pub impl @json.FromJson for PythonSettings_ExperimentalFeatures with fn from_json(json: Json, path: @json.JsonPath) -> PythonSettings_ExperimentalFeatures raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PythonSettings_ExperimentalFeatures"))
  }
  let message : PythonSettings_ExperimentalFeatures = Default::default()
  for key, value in obj {
    match (key, value) {
      ("restAsyncIoEnabled", value) => message.rest_async_io_enabled = @json.from_json(value, path~)
      ("protobufPythonicTypesEnabled", value) => message.protobuf_pythonic_types_enabled = @json.from_json(value, path~)
      ("unversionedPackageDisabled", value) => message.unversioned_package_disabled = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PythonSettings_ExperimentalFeatures with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PythonSettings_ExperimentalFeatures raise {
  let msg : PythonSettings_ExperimentalFeatures = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.rest_async_io_enabled = reader |> @lib.async_read_bool()
      (2, _) => msg.protobuf_pythonic_types_enabled = reader |> @lib.async_read_bool()
      (3, _) => msg.unversioned_package_disabled = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PythonSettings_ExperimentalFeatures with fn write(self: PythonSettings_ExperimentalFeatures, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.rest_async_io_enabled != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_bool(self.rest_async_io_enabled)
  }
  if self.protobuf_pythonic_types_enabled != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_bool(self.protobuf_pythonic_types_enabled)
  }
  if self.unversioned_package_disabled != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_bool(self.unversioned_package_disabled)
  }
}
#deprecated("Use `==` instead")
pub extend PythonSettings_ExperimentalFeatures with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PythonSettings_ExperimentalFeatures with Eq::{not_equal}
pub extend PythonSettings_ExperimentalFeatures with Debug::{to_repr}
pub extend PythonSettings_ExperimentalFeatures with Default::{default}
pub extend PythonSettings_ExperimentalFeatures with @lib.Sized::{size_of}
pub extend PythonSettings_ExperimentalFeatures with @lib.Read::{read, read_with_limit}
pub extend PythonSettings_ExperimentalFeatures with @lib.Write::{write}
pub extend PythonSettings_ExperimentalFeatures with ToJson::{to_json}
pub extend PythonSettings_ExperimentalFeatures with @json.FromJson::{from_json}
pub(all) struct PythonSettings {
  mut common : CommonLanguageSettings?
  mut experimental_features : PythonSettings_ExperimentalFeatures?
} derive(Eq, Debug)
pub impl @lib.Sized for PythonSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.experimental_features is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  size
}
pub impl Default for PythonSettings with fn default() -> PythonSettings {
  PythonSettings::{
    common : None,
    experimental_features : None,
  }
}
#alias(new, deprecated)
pub fn PythonSettings::PythonSettings(common? : CommonLanguageSettings, experimental_features? : PythonSettings_ExperimentalFeatures) -> PythonSettings {
  PythonSettings::{
    common,
    experimental_features,
  }
}
pub impl @lib.Read for PythonSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PythonSettings raise {
  let msg : PythonSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.experimental_features = (reader |> @lib.read_message() : PythonSettings_ExperimentalFeatures) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PythonSettings with fn write(self: PythonSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.experimental_features is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for PythonSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  match self.experimental_features {
      Some(v) => json["experimentalFeatures"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for PythonSettings with fn from_json(json: Json, path: @json.JsonPath) -> PythonSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PythonSettings"))
  }
  let message : PythonSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      ("experimentalFeatures", value) => message.experimental_features = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PythonSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PythonSettings raise {
  let msg : PythonSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.experimental_features = (reader |> @lib.async_read_message() : PythonSettings_ExperimentalFeatures) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PythonSettings with fn write(self: PythonSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.experimental_features is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend PythonSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PythonSettings with Eq::{not_equal}
pub extend PythonSettings with Debug::{to_repr}
pub extend PythonSettings with Default::{default}
pub extend PythonSettings with @lib.Sized::{size_of}
pub extend PythonSettings with @lib.Read::{read, read_with_limit}
pub extend PythonSettings with @lib.Write::{write}
pub extend PythonSettings with ToJson::{to_json}
pub extend PythonSettings with @json.FromJson::{from_json}
pub(all) struct NodeSettings {
  mut common : CommonLanguageSettings?
} derive(Eq, Debug)
pub impl @lib.Sized for NodeSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for NodeSettings with fn default() -> NodeSettings {
  NodeSettings::{
    common : None,
  }
}
#alias(new, deprecated)
pub fn NodeSettings::NodeSettings(common? : CommonLanguageSettings) -> NodeSettings {
  NodeSettings::{
    common,
  }
}
pub impl @lib.Read for NodeSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> NodeSettings raise {
  let msg : NodeSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for NodeSettings with fn write(self: NodeSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for NodeSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for NodeSettings with fn from_json(json: Json, path: @json.JsonPath) -> NodeSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for NodeSettings"))
  }
  let message : NodeSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for NodeSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> NodeSettings raise {
  let msg : NodeSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for NodeSettings with fn write(self: NodeSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend NodeSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend NodeSettings with Eq::{not_equal}
pub extend NodeSettings with Debug::{to_repr}
pub extend NodeSettings with Default::{default}
pub extend NodeSettings with @lib.Sized::{size_of}
pub extend NodeSettings with @lib.Read::{read, read_with_limit}
pub extend NodeSettings with @lib.Write::{write}
pub extend NodeSettings with ToJson::{to_json}
pub extend NodeSettings with @json.FromJson::{from_json}
pub(all) struct DotnetSettings_RenamedServicesEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for DotnetSettings_RenamedServicesEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for DotnetSettings_RenamedServicesEntry with fn default() -> DotnetSettings_RenamedServicesEntry {
  DotnetSettings_RenamedServicesEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn DotnetSettings_RenamedServicesEntry::DotnetSettings_RenamedServicesEntry(key : String, value : String) -> DotnetSettings_RenamedServicesEntry {
  DotnetSettings_RenamedServicesEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for DotnetSettings_RenamedServicesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DotnetSettings_RenamedServicesEntry raise {
  let msg : DotnetSettings_RenamedServicesEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DotnetSettings_RenamedServicesEntry with fn write(self: DotnetSettings_RenamedServicesEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for DotnetSettings_RenamedServicesEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for DotnetSettings_RenamedServicesEntry with fn from_json(json: Json, path: @json.JsonPath) -> DotnetSettings_RenamedServicesEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DotnetSettings_RenamedServicesEntry"))
  }
  let message : DotnetSettings_RenamedServicesEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DotnetSettings_RenamedServicesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DotnetSettings_RenamedServicesEntry raise {
  let msg : DotnetSettings_RenamedServicesEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DotnetSettings_RenamedServicesEntry with fn write(self: DotnetSettings_RenamedServicesEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend DotnetSettings_RenamedServicesEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DotnetSettings_RenamedServicesEntry with Eq::{not_equal}
pub extend DotnetSettings_RenamedServicesEntry with Debug::{to_repr}
pub extend DotnetSettings_RenamedServicesEntry with Default::{default}
pub extend DotnetSettings_RenamedServicesEntry with @lib.Sized::{size_of}
pub extend DotnetSettings_RenamedServicesEntry with @lib.Read::{read, read_with_limit}
pub extend DotnetSettings_RenamedServicesEntry with @lib.Write::{write}
pub extend DotnetSettings_RenamedServicesEntry with ToJson::{to_json}
pub extend DotnetSettings_RenamedServicesEntry with @json.FromJson::{from_json}
pub(all) struct DotnetSettings_RenamedResourcesEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for DotnetSettings_RenamedResourcesEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for DotnetSettings_RenamedResourcesEntry with fn default() -> DotnetSettings_RenamedResourcesEntry {
  DotnetSettings_RenamedResourcesEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn DotnetSettings_RenamedResourcesEntry::DotnetSettings_RenamedResourcesEntry(key : String, value : String) -> DotnetSettings_RenamedResourcesEntry {
  DotnetSettings_RenamedResourcesEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for DotnetSettings_RenamedResourcesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DotnetSettings_RenamedResourcesEntry raise {
  let msg : DotnetSettings_RenamedResourcesEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DotnetSettings_RenamedResourcesEntry with fn write(self: DotnetSettings_RenamedResourcesEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for DotnetSettings_RenamedResourcesEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for DotnetSettings_RenamedResourcesEntry with fn from_json(json: Json, path: @json.JsonPath) -> DotnetSettings_RenamedResourcesEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DotnetSettings_RenamedResourcesEntry"))
  }
  let message : DotnetSettings_RenamedResourcesEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DotnetSettings_RenamedResourcesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DotnetSettings_RenamedResourcesEntry raise {
  let msg : DotnetSettings_RenamedResourcesEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DotnetSettings_RenamedResourcesEntry with fn write(self: DotnetSettings_RenamedResourcesEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend DotnetSettings_RenamedResourcesEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DotnetSettings_RenamedResourcesEntry with Eq::{not_equal}
pub extend DotnetSettings_RenamedResourcesEntry with Debug::{to_repr}
pub extend DotnetSettings_RenamedResourcesEntry with Default::{default}
pub extend DotnetSettings_RenamedResourcesEntry with @lib.Sized::{size_of}
pub extend DotnetSettings_RenamedResourcesEntry with @lib.Read::{read, read_with_limit}
pub extend DotnetSettings_RenamedResourcesEntry with @lib.Write::{write}
pub extend DotnetSettings_RenamedResourcesEntry with ToJson::{to_json}
pub extend DotnetSettings_RenamedResourcesEntry with @json.FromJson::{from_json}
pub(all) struct DotnetSettings {
  mut common : CommonLanguageSettings?
  mut renamed_services : Map[String, String]
  mut renamed_resources : Map[String, String]
  mut ignored_resources : Array[String]
  mut forced_namespace_aliases : Array[String]
  mut handwritten_signatures : Array[String]
} derive(Eq, Debug)
pub impl @lib.Sized for DotnetSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  for k, v in self.renamed_services {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  for k, v in self.renamed_resources {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(3U, key_size + value_size)
  }
  for s in self.ignored_resources {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(s))
  }
  for s in self.forced_namespace_aliases {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(s))
  }
  for s in self.handwritten_signatures {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(s))
  }
  size
}
pub impl Default for DotnetSettings with fn default() -> DotnetSettings {
  DotnetSettings::{
    common : None,
    renamed_services : {},
    renamed_resources : {},
    ignored_resources : [],
    forced_namespace_aliases : [],
    handwritten_signatures : [],
  }
}
#alias(new, deprecated)
pub fn DotnetSettings::DotnetSettings(common? : CommonLanguageSettings, renamed_services : Map[String, String], renamed_resources : Map[String, String], ignored_resources : Array[String], forced_namespace_aliases : Array[String], handwritten_signatures : Array[String]) -> DotnetSettings {
  DotnetSettings::{
    common,
    renamed_services,
    renamed_resources,
    ignored_resources,
    forced_namespace_aliases,
    handwritten_signatures,
  }
}
pub impl @lib.Read for DotnetSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DotnetSettings raise {
  let msg : DotnetSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : DotnetSettings_RenamedServicesEntry); msg.renamed_services[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : DotnetSettings_RenamedResourcesEntry); msg.renamed_resources[key] = value }
      (4, _) => msg.ignored_resources.push(reader |> @lib.read_string())
      (5, _) => msg.forced_namespace_aliases.push(reader |> @lib.read_string())
      (6, _) => msg.handwritten_signatures.push(reader |> @lib.read_string())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DotnetSettings with fn write(self: DotnetSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  let keys = self.renamed_services.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_services.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  let keys = self.renamed_resources.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_resources.get(k).unwrap()
    writer |> @lib.write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  for item in self.ignored_resources {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_string(item)
  }
  for item in self.forced_namespace_aliases {
    writer |> @lib.write_varint(42UL)
    writer |> @lib.write_string(item)
  }
  for item in self.handwritten_signatures {
    writer |> @lib.write_varint(50UL)
    writer |> @lib.write_string(item)
  }
}
pub impl ToJson for DotnetSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  if self.renamed_services != Default::default() {
  json["renamedServices"] = ToJson::to_json(self.renamed_services)
  }
  if self.renamed_resources != Default::default() {
  json["renamedResources"] = ToJson::to_json(self.renamed_resources)
  }
  if self.ignored_resources != Default::default() {
  json["ignoredResources"] = ToJson::to_json(self.ignored_resources)
  }
  if self.forced_namespace_aliases != Default::default() {
  json["forcedNamespaceAliases"] = ToJson::to_json(self.forced_namespace_aliases)
  }
  if self.handwritten_signatures != Default::default() {
  json["handwrittenSignatures"] = ToJson::to_json(self.handwritten_signatures)
  }
  Json::object(json)
}
pub impl @json.FromJson for DotnetSettings with fn from_json(json: Json, path: @json.JsonPath) -> DotnetSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DotnetSettings"))
  }
  let message : DotnetSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      ("renamedServices", _) => message.renamed_services = @json.from_json(value, path~)
      ("renamedResources", _) => message.renamed_resources = @json.from_json(value, path~)
      ("ignoredResources", Array(value)) => message.ignored_resources = value.map(v => 
@json.from_json(v, path~))
      ("forcedNamespaceAliases", Array(value)) => message.forced_namespace_aliases = value.map(v => 
@json.from_json(v, path~))
      ("handwrittenSignatures", Array(value)) => message.handwritten_signatures = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DotnetSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DotnetSettings raise {
  let msg : DotnetSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : DotnetSettings_RenamedServicesEntry); msg.renamed_services[key] = value }
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : DotnetSettings_RenamedResourcesEntry); msg.renamed_resources[key] = value }
      (4, _) => msg.ignored_resources.push(reader |> @lib.async_read_string())
      (5, _) => msg.forced_namespace_aliases.push(reader |> @lib.async_read_string())
      (6, _) => msg.handwritten_signatures.push(reader |> @lib.async_read_string())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DotnetSettings with fn write(self: DotnetSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  let keys = self.renamed_services.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_services.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  let keys = self.renamed_resources.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_resources.get(k).unwrap()
    writer |> @lib.async_write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  for item in self.ignored_resources {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_string(item)
  }
  for item in self.forced_namespace_aliases {
    writer |> @lib.async_write_varint(42UL)
    writer |> @lib.async_write_string(item)
  }
  for item in self.handwritten_signatures {
    writer |> @lib.async_write_varint(50UL)
    writer |> @lib.async_write_string(item)
  }
}
#deprecated("Use `==` instead")
pub extend DotnetSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DotnetSettings with Eq::{not_equal}
pub extend DotnetSettings with Debug::{to_repr}
pub extend DotnetSettings with Default::{default}
pub extend DotnetSettings with @lib.Sized::{size_of}
pub extend DotnetSettings with @lib.Read::{read, read_with_limit}
pub extend DotnetSettings with @lib.Write::{write}
pub extend DotnetSettings with ToJson::{to_json}
pub extend DotnetSettings with @json.FromJson::{from_json}
pub(all) struct RubySettings {
  mut common : CommonLanguageSettings?
} derive(Eq, Debug)
pub impl @lib.Sized for RubySettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for RubySettings with fn default() -> RubySettings {
  RubySettings::{
    common : None,
  }
}
#alias(new, deprecated)
pub fn RubySettings::RubySettings(common? : CommonLanguageSettings) -> RubySettings {
  RubySettings::{
    common,
  }
}
pub impl @lib.Read for RubySettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RubySettings raise {
  let msg : RubySettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RubySettings with fn write(self: RubySettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for RubySettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for RubySettings with fn from_json(json: Json, path: @json.JsonPath) -> RubySettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RubySettings"))
  }
  let message : RubySettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RubySettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RubySettings raise {
  let msg : RubySettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RubySettings with fn write(self: RubySettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend RubySettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RubySettings with Eq::{not_equal}
pub extend RubySettings with Debug::{to_repr}
pub extend RubySettings with Default::{default}
pub extend RubySettings with @lib.Sized::{size_of}
pub extend RubySettings with @lib.Read::{read, read_with_limit}
pub extend RubySettings with @lib.Write::{write}
pub extend RubySettings with ToJson::{to_json}
pub extend RubySettings with @json.FromJson::{from_json}
pub(all) struct GoSettings_RenamedServicesEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for GoSettings_RenamedServicesEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for GoSettings_RenamedServicesEntry with fn default() -> GoSettings_RenamedServicesEntry {
  GoSettings_RenamedServicesEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn GoSettings_RenamedServicesEntry::GoSettings_RenamedServicesEntry(key : String, value : String) -> GoSettings_RenamedServicesEntry {
  GoSettings_RenamedServicesEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for GoSettings_RenamedServicesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> GoSettings_RenamedServicesEntry raise {
  let msg : GoSettings_RenamedServicesEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for GoSettings_RenamedServicesEntry with fn write(self: GoSettings_RenamedServicesEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for GoSettings_RenamedServicesEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for GoSettings_RenamedServicesEntry with fn from_json(json: Json, path: @json.JsonPath) -> GoSettings_RenamedServicesEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for GoSettings_RenamedServicesEntry"))
  }
  let message : GoSettings_RenamedServicesEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for GoSettings_RenamedServicesEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> GoSettings_RenamedServicesEntry raise {
  let msg : GoSettings_RenamedServicesEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for GoSettings_RenamedServicesEntry with fn write(self: GoSettings_RenamedServicesEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend GoSettings_RenamedServicesEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend GoSettings_RenamedServicesEntry with Eq::{not_equal}
pub extend GoSettings_RenamedServicesEntry with Debug::{to_repr}
pub extend GoSettings_RenamedServicesEntry with Default::{default}
pub extend GoSettings_RenamedServicesEntry with @lib.Sized::{size_of}
pub extend GoSettings_RenamedServicesEntry with @lib.Read::{read, read_with_limit}
pub extend GoSettings_RenamedServicesEntry with @lib.Write::{write}
pub extend GoSettings_RenamedServicesEntry with ToJson::{to_json}
pub extend GoSettings_RenamedServicesEntry with @json.FromJson::{from_json}
pub(all) struct GoSettings {
  mut common : CommonLanguageSettings?
  mut renamed_services : Map[String, String]
} derive(Eq, Debug)
pub impl @lib.Sized for GoSettings with fn size_of(self) {
  let mut size = 0U
  if self.common is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  for k, v in self.renamed_services {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(2U, key_size + value_size)
  }
  size
}
pub impl Default for GoSettings with fn default() -> GoSettings {
  GoSettings::{
    common : None,
    renamed_services : {},
  }
}
#alias(new, deprecated)
pub fn GoSettings::GoSettings(common? : CommonLanguageSettings, renamed_services : Map[String, String]) -> GoSettings {
  GoSettings::{
    common,
    renamed_services,
  }
}
pub impl @lib.Read for GoSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> GoSettings raise {
  let msg : GoSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : GoSettings_RenamedServicesEntry); msg.renamed_services[key] = value }
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for GoSettings with fn write(self: GoSettings, writer : &@lib.Writer) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  let keys = self.renamed_services.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_services.get(k).unwrap()
    writer |> @lib.write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
}
pub impl ToJson for GoSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.common {
      Some(v) => json["common"] = ToJson::to_json(v)
      _ => ()
    }
  if self.renamed_services != Default::default() {
  json["renamedServices"] = ToJson::to_json(self.renamed_services)
  }
  Json::object(json)
}
pub impl @json.FromJson for GoSettings with fn from_json(json: Json, path: @json.JsonPath) -> GoSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for GoSettings"))
  }
  let message : GoSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("common", value) => message.common = Some(@json.from_json(value, path~))
      ("renamedServices", _) => message.renamed_services = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for GoSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> GoSettings raise {
  let msg : GoSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.common = (reader |> @lib.async_read_message() : CommonLanguageSettings) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : GoSettings_RenamedServicesEntry); msg.renamed_services[key] = value }
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for GoSettings with fn write(self: GoSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.common is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  let keys = self.renamed_services.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.renamed_services.get(k).unwrap()
    writer |> @lib.async_write_varint(18UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
}
#deprecated("Use `==` instead")
pub extend GoSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend GoSettings with Eq::{not_equal}
pub extend GoSettings with Debug::{to_repr}
pub extend GoSettings with Default::{default}
pub extend GoSettings with @lib.Sized::{size_of}
pub extend GoSettings with @lib.Read::{read, read_with_limit}
pub extend GoSettings with @lib.Write::{write}
pub extend GoSettings with ToJson::{to_json}
pub extend GoSettings with @json.FromJson::{from_json}
pub(all) struct MethodSettings_LongRunning {
  mut initial_poll_delay : @protobuf.Duration?
  mut poll_delay_multiplier : Float
  mut max_poll_delay : @protobuf.Duration?
  mut total_poll_timeout : @protobuf.Duration?
} derive(Eq, Debug)
pub impl @lib.Sized for MethodSettings_LongRunning with fn size_of(self) {
  let mut size = 0U
  if self.initial_poll_delay is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.poll_delay_multiplier != Default::default() {
    size += @lib.size_of_field(2U, 4U)
  }
  if self.max_poll_delay is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.total_poll_timeout is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for MethodSettings_LongRunning with fn default() -> MethodSettings_LongRunning {
  MethodSettings_LongRunning::{
    initial_poll_delay : None,
    poll_delay_multiplier : Default::default(),
    max_poll_delay : None,
    total_poll_timeout : None,
  }
}
#alias(new, deprecated)
pub fn MethodSettings_LongRunning::MethodSettings_LongRunning(initial_poll_delay? : @protobuf.Duration, poll_delay_multiplier : Float, max_poll_delay? : @protobuf.Duration, total_poll_timeout? : @protobuf.Duration) -> MethodSettings_LongRunning {
  MethodSettings_LongRunning::{
    initial_poll_delay,
    poll_delay_multiplier,
    max_poll_delay,
    total_poll_timeout,
  }
}
pub impl @lib.Read for MethodSettings_LongRunning with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> MethodSettings_LongRunning raise {
  let msg : MethodSettings_LongRunning = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.initial_poll_delay = (reader |> @lib.read_message() : @protobuf.Duration) |> Some
      (2, _) => msg.poll_delay_multiplier = reader |> @lib.read_float()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.max_poll_delay = (reader |> @lib.read_message() : @protobuf.Duration) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.total_poll_timeout = (reader |> @lib.read_message() : @protobuf.Duration) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for MethodSettings_LongRunning with fn write(self: MethodSettings_LongRunning, writer : &@lib.Writer) -> Unit raise {
  if self.initial_poll_delay is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.poll_delay_multiplier != Default::default() {
  writer |> @lib.write_varint(21UL);
  writer |> @lib.write_float(self.poll_delay_multiplier)
  }
  if self.max_poll_delay is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.total_poll_timeout is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for MethodSettings_LongRunning with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.initial_poll_delay {
      Some(v) => json["initialPollDelay"] = ToJson::to_json(v)
      _ => ()
    }
  if self.poll_delay_multiplier != Default::default() {
  json["pollDelayMultiplier"] = ToJson::to_json(self.poll_delay_multiplier)
  }
  match self.max_poll_delay {
      Some(v) => json["maxPollDelay"] = ToJson::to_json(v)
      _ => ()
    }
  match self.total_poll_timeout {
      Some(v) => json["totalPollTimeout"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for MethodSettings_LongRunning with fn from_json(json: Json, path: @json.JsonPath) -> MethodSettings_LongRunning raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MethodSettings_LongRunning"))
  }
  let message : MethodSettings_LongRunning = Default::default()
  for key, value in obj {
    match (key, value) {
      ("initialPollDelay", value) => message.initial_poll_delay = Some(@json.from_json(value, path~))
      ("pollDelayMultiplier", Number(value, ..)) => message.poll_delay_multiplier = Float::from_double(value)
      ("maxPollDelay", value) => message.max_poll_delay = Some(@json.from_json(value, path~))
      ("totalPollTimeout", value) => message.total_poll_timeout = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for MethodSettings_LongRunning with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> MethodSettings_LongRunning raise {
  let msg : MethodSettings_LongRunning = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.initial_poll_delay = (reader |> @lib.async_read_message() : @protobuf.Duration) |> Some
      (2, _) => msg.poll_delay_multiplier = reader |> @lib.async_read_float()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.max_poll_delay = (reader |> @lib.async_read_message() : @protobuf.Duration) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.total_poll_timeout = (reader |> @lib.async_read_message() : @protobuf.Duration) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for MethodSettings_LongRunning with fn write(self: MethodSettings_LongRunning, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.initial_poll_delay is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.poll_delay_multiplier != Default::default() {
  writer |> @lib.async_write_varint(21UL);
  writer |> @lib.async_write_float(self.poll_delay_multiplier)
  }
  if self.max_poll_delay is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.total_poll_timeout is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend MethodSettings_LongRunning with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend MethodSettings_LongRunning with Eq::{not_equal}
pub extend MethodSettings_LongRunning with Debug::{to_repr}
pub extend MethodSettings_LongRunning with Default::{default}
pub extend MethodSettings_LongRunning with @lib.Sized::{size_of}
pub extend MethodSettings_LongRunning with @lib.Read::{read, read_with_limit}
pub extend MethodSettings_LongRunning with @lib.Write::{write}
pub extend MethodSettings_LongRunning with ToJson::{to_json}
pub extend MethodSettings_LongRunning with @json.FromJson::{from_json}
pub(all) struct MethodSettings {
  mut selector : String
  mut long_running : MethodSettings_LongRunning?
  mut auto_populated_fields : Array[String]
  mut batching : BatchingConfigProto?
} derive(Eq, Debug)
pub impl @lib.Sized for MethodSettings with fn size_of(self) {
  let mut size = 0U
  if self.selector != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.selector))
  }
  if self.long_running is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  for s in self.auto_populated_fields {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  if self.batching is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for MethodSettings with fn default() -> MethodSettings {
  MethodSettings::{
    selector : Default::default(),
    long_running : None,
    auto_populated_fields : [],
    batching : None,
  }
}
#alias(new, deprecated)
pub fn MethodSettings::MethodSettings(selector : String, long_running? : MethodSettings_LongRunning, auto_populated_fields : Array[String], batching? : BatchingConfigProto) -> MethodSettings {
  MethodSettings::{
    selector,
    long_running,
    auto_populated_fields,
    batching,
  }
}
pub impl @lib.Read for MethodSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> MethodSettings raise {
  let msg : MethodSettings = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.selector = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.long_running = (reader |> @lib.read_message() : MethodSettings_LongRunning) |> Some
      (3, _) => msg.auto_populated_fields.push(reader |> @lib.read_string())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.batching = (reader |> @lib.read_message() : BatchingConfigProto) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for MethodSettings with fn write(self: MethodSettings, writer : &@lib.Writer) -> Unit raise {
  if self.selector != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.selector)
  }
  if self.long_running is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  for item in self.auto_populated_fields {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_string(item)
  }
  if self.batching is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for MethodSettings with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.selector != Default::default() {
  json["selector"] = ToJson::to_json(self.selector)
  }
  match self.long_running {
      Some(v) => json["longRunning"] = ToJson::to_json(v)
      _ => ()
    }
  if self.auto_populated_fields != Default::default() {
  json["autoPopulatedFields"] = ToJson::to_json(self.auto_populated_fields)
  }
  match self.batching {
      Some(v) => json["batching"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for MethodSettings with fn from_json(json: Json, path: @json.JsonPath) -> MethodSettings raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for MethodSettings"))
  }
  let message : MethodSettings = Default::default()
  for key, value in obj {
    match (key, value) {
      ("selector", value) => message.selector = @json.from_json(value, path~)
      ("longRunning", value) => message.long_running = Some(@json.from_json(value, path~))
      ("autoPopulatedFields", Array(value)) => message.auto_populated_fields = value.map(v => 
@json.from_json(v, path~))
      ("batching", value) => message.batching = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for MethodSettings with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> MethodSettings raise {
  let msg : MethodSettings = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.selector = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.long_running = (reader |> @lib.async_read_message() : MethodSettings_LongRunning) |> Some
      (3, _) => msg.auto_populated_fields.push(reader |> @lib.async_read_string())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.batching = (reader |> @lib.async_read_message() : BatchingConfigProto) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for MethodSettings with fn write(self: MethodSettings, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.selector != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.selector)
  }
  if self.long_running is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  for item in self.auto_populated_fields {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_string(item)
  }
  if self.batching is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend MethodSettings with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend MethodSettings with Eq::{not_equal}
pub extend MethodSettings with Debug::{to_repr}
pub extend MethodSettings with Default::{default}
pub extend MethodSettings with @lib.Sized::{size_of}
pub extend MethodSettings with @lib.Read::{read, read_with_limit}
pub extend MethodSettings with @lib.Write::{write}
pub extend MethodSettings with ToJson::{to_json}
pub extend MethodSettings with @json.FromJson::{from_json}
pub(all) struct SelectiveGapicGeneration {
  mut methods : Array[String]
  mut generate_omitted_as_internal : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for SelectiveGapicGeneration with fn size_of(self) {
  let mut size = 0U
  for s in self.methods {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.generate_omitted_as_internal != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.generate_omitted_as_internal))
  }
  size
}
pub impl Default for SelectiveGapicGeneration with fn default() -> SelectiveGapicGeneration {
  SelectiveGapicGeneration::{
    methods : [],
    generate_omitted_as_internal : Default::default(),
  }
}
#alias(new, deprecated)
pub fn SelectiveGapicGeneration::SelectiveGapicGeneration(methods : Array[String], generate_omitted_as_internal : Bool) -> SelectiveGapicGeneration {
  SelectiveGapicGeneration::{
    methods,
    generate_omitted_as_internal,
  }
}
pub impl @lib.Read for SelectiveGapicGeneration with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> SelectiveGapicGeneration raise {
  let msg : SelectiveGapicGeneration = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.methods.push(reader |> @lib.read_string())
      (2, _) => msg.generate_omitted_as_internal = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for SelectiveGapicGeneration with fn write(self: SelectiveGapicGeneration, writer : &@lib.Writer) -> Unit raise {
  for item in self.methods {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(item)
  }
  if self.generate_omitted_as_internal != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_bool(self.generate_omitted_as_internal)
  }
}
pub impl ToJson for SelectiveGapicGeneration with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.methods != Default::default() {
  json["methods"] = ToJson::to_json(self.methods)
  }
  if self.generate_omitted_as_internal != Default::default() {
  json["generateOmittedAsInternal"] = ToJson::to_json(self.generate_omitted_as_internal)
  }
  Json::object(json)
}
pub impl @json.FromJson for SelectiveGapicGeneration with fn from_json(json: Json, path: @json.JsonPath) -> SelectiveGapicGeneration raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for SelectiveGapicGeneration"))
  }
  let message : SelectiveGapicGeneration = Default::default()
  for key, value in obj {
    match (key, value) {
      ("methods", Array(value)) => message.methods = value.map(v => 
@json.from_json(v, path~))
      ("generateOmittedAsInternal", value) => message.generate_omitted_as_internal = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for SelectiveGapicGeneration with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> SelectiveGapicGeneration raise {
  let msg : SelectiveGapicGeneration = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.methods.push(reader |> @lib.async_read_string())
      (2, _) => msg.generate_omitted_as_internal = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for SelectiveGapicGeneration with fn write(self: SelectiveGapicGeneration, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.methods {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(item)
  }
  if self.generate_omitted_as_internal != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_bool(self.generate_omitted_as_internal)
  }
}
#deprecated("Use `==` instead")
pub extend SelectiveGapicGeneration with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend SelectiveGapicGeneration with Eq::{not_equal}
pub extend SelectiveGapicGeneration with Debug::{to_repr}
pub extend SelectiveGapicGeneration with Default::{default}
pub extend SelectiveGapicGeneration with @lib.Sized::{size_of}
pub extend SelectiveGapicGeneration with @lib.Read::{read, read_with_limit}
pub extend SelectiveGapicGeneration with @lib.Write::{write}
pub extend SelectiveGapicGeneration with ToJson::{to_json}
pub extend SelectiveGapicGeneration with @json.FromJson::{from_json}
pub(all) struct BatchingConfigProto {
  mut thresholds : BatchingSettingsProto?
  mut batch_descriptor : BatchingDescriptorProto?
} derive(Eq, Debug)
pub impl @lib.Sized for BatchingConfigProto with fn size_of(self) {
  let mut size = 0U
  if self.thresholds is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.batch_descriptor is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  size
}
pub impl Default for BatchingConfigProto with fn default() -> BatchingConfigProto {
  BatchingConfigProto::{
    thresholds : None,
    batch_descriptor : None,
  }
}
#alias(new, deprecated)
pub fn BatchingConfigProto::BatchingConfigProto(thresholds? : BatchingSettingsProto, batch_descriptor? : BatchingDescriptorProto) -> BatchingConfigProto {
  BatchingConfigProto::{
    thresholds,
    batch_descriptor,
  }
}
pub impl @lib.Read for BatchingConfigProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchingConfigProto raise {
  let msg : BatchingConfigProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.thresholds = (reader |> @lib.read_message() : BatchingSettingsProto) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.batch_descriptor = (reader |> @lib.read_message() : BatchingDescriptorProto) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchingConfigProto with fn write(self: BatchingConfigProto, writer : &@lib.Writer) -> Unit raise {
  if self.thresholds is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.batch_descriptor is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for BatchingConfigProto with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.thresholds {
      Some(v) => json["thresholds"] = ToJson::to_json(v)
      _ => ()
    }
  match self.batch_descriptor {
      Some(v) => json["batchDescriptor"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for BatchingConfigProto with fn from_json(json: Json, path: @json.JsonPath) -> BatchingConfigProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchingConfigProto"))
  }
  let message : BatchingConfigProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("thresholds", value) => message.thresholds = Some(@json.from_json(value, path~))
      ("batchDescriptor", value) => message.batch_descriptor = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchingConfigProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchingConfigProto raise {
  let msg : BatchingConfigProto = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.thresholds = (reader |> @lib.async_read_message() : BatchingSettingsProto) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.batch_descriptor = (reader |> @lib.async_read_message() : BatchingDescriptorProto) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchingConfigProto with fn write(self: BatchingConfigProto, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.thresholds is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.batch_descriptor is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend BatchingConfigProto with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchingConfigProto with Eq::{not_equal}
pub extend BatchingConfigProto with Debug::{to_repr}
pub extend BatchingConfigProto with Default::{default}
pub extend BatchingConfigProto with @lib.Sized::{size_of}
pub extend BatchingConfigProto with @lib.Read::{read, read_with_limit}
pub extend BatchingConfigProto with @lib.Write::{write}
pub extend BatchingConfigProto with ToJson::{to_json}
pub extend BatchingConfigProto with @json.FromJson::{from_json}
pub(all) struct BatchingSettingsProto {
  mut element_count_threshold : Int
  mut request_byte_threshold : Int64
  mut delay_threshold : @protobuf.Duration?
  mut element_count_limit : Int
  mut request_byte_limit : Int
  mut flow_control_element_limit : Int
  mut flow_control_byte_limit : Int
  mut flow_control_limit_exceeded_behavior : FlowControlLimitExceededBehaviorProto 
} derive(Eq, Debug)
pub impl @lib.Sized for BatchingSettingsProto with fn size_of(self) {
  let mut size = 0U
  if self.element_count_threshold != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.element_count_threshold))
  }
  if self.request_byte_threshold != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.request_byte_threshold))
  }
  if self.delay_threshold is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.element_count_limit != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.element_count_limit))
  }
  if self.request_byte_limit != Default::default() {
    size += @lib.size_of_field(5U, @lib.size_of(self.request_byte_limit))
  }
  if self.flow_control_element_limit != Default::default() {
    size += @lib.size_of_field(6U, @lib.size_of(self.flow_control_element_limit))
  }
  if self.flow_control_byte_limit != Default::default() {
    size += @lib.size_of_field(7U, @lib.size_of(self.flow_control_byte_limit))
  }
  if self.flow_control_limit_exceeded_behavior != Default::default() {
    size += @lib.size_of_field(8U, @lib.size_of(self.flow_control_limit_exceeded_behavior))
  }
  size
}
pub impl Default for BatchingSettingsProto with fn default() -> BatchingSettingsProto {
  BatchingSettingsProto::{
    element_count_threshold : Default::default(),
    request_byte_threshold : Default::default(),
    delay_threshold : None,
    element_count_limit : Default::default(),
    request_byte_limit : Default::default(),
    flow_control_element_limit : Default::default(),
    flow_control_byte_limit : Default::default(),
    flow_control_limit_exceeded_behavior : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BatchingSettingsProto::BatchingSettingsProto(element_count_threshold : Int, request_byte_threshold : Int64, delay_threshold? : @protobuf.Duration, element_count_limit : Int, request_byte_limit : Int, flow_control_element_limit : Int, flow_control_byte_limit : Int, flow_control_limit_exceeded_behavior : FlowControlLimitExceededBehaviorProto) -> BatchingSettingsProto {
  BatchingSettingsProto::{
    element_count_threshold,
    request_byte_threshold,
    delay_threshold,
    element_count_limit,
    request_byte_limit,
    flow_control_element_limit,
    flow_control_byte_limit,
    flow_control_limit_exceeded_behavior,
  }
}
pub impl @lib.Read for BatchingSettingsProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchingSettingsProto raise {
  let msg : BatchingSettingsProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.element_count_threshold = reader |> @lib.read_int32()
      (2, _) => msg.request_byte_threshold = reader |> @lib.read_int64()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.delay_threshold = (reader |> @lib.read_message() : @protobuf.Duration) |> Some
      (4, _) => msg.element_count_limit = reader |> @lib.read_int32()
      (5, _) => msg.request_byte_limit = reader |> @lib.read_int32()
      (6, _) => msg.flow_control_element_limit = reader |> @lib.read_int32()
      (7, _) => msg.flow_control_byte_limit = reader |> @lib.read_int32()
      (8, _) => msg.flow_control_limit_exceeded_behavior = reader |> @lib.read_enum() |> FlowControlLimitExceededBehaviorProto::from_enum
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchingSettingsProto with fn write(self: BatchingSettingsProto, writer : &@lib.Writer) -> Unit raise {
  if self.element_count_threshold != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_int32(self.element_count_threshold)
  }
  if self.request_byte_threshold != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_int64(self.request_byte_threshold)
  }
  if self.delay_threshold is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.element_count_limit != Default::default() {
  writer |> @lib.write_varint(32UL);
  writer |> @lib.write_int32(self.element_count_limit)
  }
  if self.request_byte_limit != Default::default() {
  writer |> @lib.write_varint(40UL);
  writer |> @lib.write_int32(self.request_byte_limit)
  }
  if self.flow_control_element_limit != Default::default() {
  writer |> @lib.write_varint(48UL);
  writer |> @lib.write_int32(self.flow_control_element_limit)
  }
  if self.flow_control_byte_limit != Default::default() {
  writer |> @lib.write_varint(56UL);
  writer |> @lib.write_int32(self.flow_control_byte_limit)
  }
  if self.flow_control_limit_exceeded_behavior != Default::default() {
  writer |> @lib.write_varint(64UL);
  writer |> @lib.write_enum(self.flow_control_limit_exceeded_behavior.to_enum())
  }
}
pub impl ToJson for BatchingSettingsProto with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.element_count_threshold != Default::default() {
  json["elementCountThreshold"] = ToJson::to_json(self.element_count_threshold)
  }
  if self.request_byte_threshold != Default::default() {
  json["requestByteThreshold"] = ToJson::to_json(self.request_byte_threshold)
  }
  match self.delay_threshold {
      Some(v) => json["delayThreshold"] = ToJson::to_json(v)
      _ => ()
    }
  if self.element_count_limit != Default::default() {
  json["elementCountLimit"] = ToJson::to_json(self.element_count_limit)
  }
  if self.request_byte_limit != Default::default() {
  json["requestByteLimit"] = ToJson::to_json(self.request_byte_limit)
  }
  if self.flow_control_element_limit != Default::default() {
  json["flowControlElementLimit"] = ToJson::to_json(self.flow_control_element_limit)
  }
  if self.flow_control_byte_limit != Default::default() {
  json["flowControlByteLimit"] = ToJson::to_json(self.flow_control_byte_limit)
  }
  if self.flow_control_limit_exceeded_behavior != Default::default() {
  json["flowControlLimitExceededBehavior"] = ToJson::to_json(self.flow_control_limit_exceeded_behavior)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchingSettingsProto with fn from_json(json: Json, path: @json.JsonPath) -> BatchingSettingsProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchingSettingsProto"))
  }
  let message : BatchingSettingsProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("elementCountThreshold", value) => message.element_count_threshold = @json.from_json(value, path~)
      ("requestByteThreshold", value) => message.request_byte_threshold = @json.from_json(value, path~)
      ("delayThreshold", value) => message.delay_threshold = Some(@json.from_json(value, path~))
      ("elementCountLimit", value) => message.element_count_limit = @json.from_json(value, path~)
      ("requestByteLimit", value) => message.request_byte_limit = @json.from_json(value, path~)
      ("flowControlElementLimit", value) => message.flow_control_element_limit = @json.from_json(value, path~)
      ("flowControlByteLimit", value) => message.flow_control_byte_limit = @json.from_json(value, path~)
      ("flowControlLimitExceededBehavior", value) => message.flow_control_limit_exceeded_behavior = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchingSettingsProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchingSettingsProto raise {
  let msg : BatchingSettingsProto = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.element_count_threshold = reader |> @lib.async_read_int32()
      (2, _) => msg.request_byte_threshold = reader |> @lib.async_read_int64()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.delay_threshold = (reader |> @lib.async_read_message() : @protobuf.Duration) |> Some
      (4, _) => msg.element_count_limit = reader |> @lib.async_read_int32()
      (5, _) => msg.request_byte_limit = reader |> @lib.async_read_int32()
      (6, _) => msg.flow_control_element_limit = reader |> @lib.async_read_int32()
      (7, _) => msg.flow_control_byte_limit = reader |> @lib.async_read_int32()
      (8, _) => msg.flow_control_limit_exceeded_behavior = reader |> @lib.async_read_enum() |> FlowControlLimitExceededBehaviorProto::from_enum
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchingSettingsProto with fn write(self: BatchingSettingsProto, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.element_count_threshold != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_int32(self.element_count_threshold)
  }
  if self.request_byte_threshold != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_int64(self.request_byte_threshold)
  }
  if self.delay_threshold is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.element_count_limit != Default::default() {
  writer |> @lib.async_write_varint(32UL);
  writer |> @lib.async_write_int32(self.element_count_limit)
  }
  if self.request_byte_limit != Default::default() {
  writer |> @lib.async_write_varint(40UL);
  writer |> @lib.async_write_int32(self.request_byte_limit)
  }
  if self.flow_control_element_limit != Default::default() {
  writer |> @lib.async_write_varint(48UL);
  writer |> @lib.async_write_int32(self.flow_control_element_limit)
  }
  if self.flow_control_byte_limit != Default::default() {
  writer |> @lib.async_write_varint(56UL);
  writer |> @lib.async_write_int32(self.flow_control_byte_limit)
  }
  if self.flow_control_limit_exceeded_behavior != Default::default() {
  writer |> @lib.async_write_varint(64UL);
  writer |> @lib.async_write_enum(self.flow_control_limit_exceeded_behavior.to_enum())
  }
}
#deprecated("Use `==` instead")
pub extend BatchingSettingsProto with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchingSettingsProto with Eq::{not_equal}
pub extend BatchingSettingsProto with Debug::{to_repr}
pub extend BatchingSettingsProto with Default::{default}
pub extend BatchingSettingsProto with @lib.Sized::{size_of}
pub extend BatchingSettingsProto with @lib.Read::{read, read_with_limit}
pub extend BatchingSettingsProto with @lib.Write::{write}
pub extend BatchingSettingsProto with ToJson::{to_json}
pub extend BatchingSettingsProto with @json.FromJson::{from_json}
pub(all) struct BatchingDescriptorProto {
  mut batched_field : String
  mut discriminator_fields : Array[String]
  mut subresponse_field : String
} derive(Eq, Debug)
pub impl @lib.Sized for BatchingDescriptorProto with fn size_of(self) {
  let mut size = 0U
  if self.batched_field != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.batched_field))
  }
  for s in self.discriminator_fields {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.subresponse_field != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.subresponse_field))
  }
  size
}
pub impl Default for BatchingDescriptorProto with fn default() -> BatchingDescriptorProto {
  BatchingDescriptorProto::{
    batched_field : Default::default(),
    discriminator_fields : [],
    subresponse_field : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BatchingDescriptorProto::BatchingDescriptorProto(batched_field : String, discriminator_fields : Array[String], subresponse_field : String) -> BatchingDescriptorProto {
  BatchingDescriptorProto::{
    batched_field,
    discriminator_fields,
    subresponse_field,
  }
}
pub impl @lib.Read for BatchingDescriptorProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchingDescriptorProto raise {
  let msg : BatchingDescriptorProto = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.batched_field = reader |> @lib.read_string()
      (2, _) => msg.discriminator_fields.push(reader |> @lib.read_string())
      (3, _) => msg.subresponse_field = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchingDescriptorProto with fn write(self: BatchingDescriptorProto, writer : &@lib.Writer) -> Unit raise {
  if self.batched_field != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.batched_field)
  }
  for item in self.discriminator_fields {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(item)
  }
  if self.subresponse_field != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_string(self.subresponse_field)
  }
}
pub impl ToJson for BatchingDescriptorProto with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.batched_field != Default::default() {
  json["batchedField"] = ToJson::to_json(self.batched_field)
  }
  if self.discriminator_fields != Default::default() {
  json["discriminatorFields"] = ToJson::to_json(self.discriminator_fields)
  }
  if self.subresponse_field != Default::default() {
  json["subresponseField"] = ToJson::to_json(self.subresponse_field)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchingDescriptorProto with fn from_json(json: Json, path: @json.JsonPath) -> BatchingDescriptorProto raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchingDescriptorProto"))
  }
  let message : BatchingDescriptorProto = Default::default()
  for key, value in obj {
    match (key, value) {
      ("batchedField", value) => message.batched_field = @json.from_json(value, path~)
      ("discriminatorFields", Array(value)) => message.discriminator_fields = value.map(v => 
@json.from_json(v, path~))
      ("subresponseField", value) => message.subresponse_field = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchingDescriptorProto with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchingDescriptorProto raise {
  let msg : BatchingDescriptorProto = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.batched_field = reader |> @lib.async_read_string()
      (2, _) => msg.discriminator_fields.push(reader |> @lib.async_read_string())
      (3, _) => msg.subresponse_field = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchingDescriptorProto with fn write(self: BatchingDescriptorProto, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.batched_field != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.batched_field)
  }
  for item in self.discriminator_fields {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(item)
  }
  if self.subresponse_field != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_string(self.subresponse_field)
  }
}
#deprecated("Use `==` instead")
pub extend BatchingDescriptorProto with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchingDescriptorProto with Eq::{not_equal}
pub extend BatchingDescriptorProto with Debug::{to_repr}
pub extend BatchingDescriptorProto with Default::{default}
pub extend BatchingDescriptorProto with @lib.Sized::{size_of}
pub extend BatchingDescriptorProto with @lib.Read::{read, read_with_limit}
pub extend BatchingDescriptorProto with @lib.Write::{write}
pub extend BatchingDescriptorProto with ToJson::{to_json}
pub extend BatchingDescriptorProto with @json.FromJson::{from_json}
