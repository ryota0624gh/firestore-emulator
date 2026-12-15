pub(all) struct DocumentMask {
  mut field_paths : Array[String]
} derive(Eq, Debug)
pub impl @lib.Sized for DocumentMask with fn size_of(self) {
  let mut size = 0U
  for s in self.field_paths {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}
pub impl Default for DocumentMask with fn default() -> DocumentMask {
  DocumentMask::{
    field_paths : [],
  }
}
#alias(new, deprecated)
pub fn DocumentMask::DocumentMask(field_paths : Array[String]) -> DocumentMask {
  DocumentMask::{
    field_paths,
  }
}
pub impl @lib.Read for DocumentMask with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentMask raise {
  let msg : DocumentMask = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field_paths.push(reader |> @lib.read_string())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentMask with fn write(self: DocumentMask, writer : &@lib.Writer) -> Unit raise {
  for item in self.field_paths {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(item)
  }
}
pub impl ToJson for DocumentMask with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.field_paths != Default::default() {
  json["fieldPaths"] = ToJson::to_json(self.field_paths)
  }
  Json::object(json)
}
pub impl @json.FromJson for DocumentMask with fn from_json(json: Json, path: @json.JsonPath) -> DocumentMask raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentMask"))
  }
  let message : DocumentMask = Default::default()
  for key, value in obj {
    match (key, value) {
      ("fieldPaths", Array(value)) => message.field_paths = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentMask with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentMask raise {
  let msg : DocumentMask = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field_paths.push(reader |> @lib.async_read_string())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentMask with fn write(self: DocumentMask, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.field_paths {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(item)
  }
}
#deprecated("Use `==` instead")
pub extend DocumentMask with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentMask with Eq::{not_equal}
pub extend DocumentMask with Debug::{to_repr}
pub extend DocumentMask with Default::{default}
pub extend DocumentMask with @lib.Sized::{size_of}
pub extend DocumentMask with @lib.Read::{read, read_with_limit}
pub extend DocumentMask with @lib.Write::{write}
pub extend DocumentMask with ToJson::{to_json}
pub extend DocumentMask with @json.FromJson::{from_json}
pub(all) struct Precondition {
  mut condition_type : Precondition_ConditionType
} derive(Eq, Debug)
pub(all) enum Precondition_ConditionType {
  Exists(Bool)
  UpdateTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for Precondition_ConditionType with fn default() -> Precondition_ConditionType {
  NotSet
}
pub impl @json.FromJson for Precondition_ConditionType with fn from_json(json: Json, path: @json.JsonPath) -> Precondition_ConditionType raise {
  try { Precondition_ConditionType::Exists(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Precondition_ConditionType::UpdateTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Precondition_ConditionType::NotSet
}
pub impl ToJson for Precondition_ConditionType with fn to_json(self : Precondition_ConditionType) -> Json {
  match self {
    Precondition_ConditionType::Exists(v) => ToJson::to_json(v)
    Precondition_ConditionType::UpdateTime(v) => ToJson::to_json(v)
    Precondition_ConditionType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Precondition_ConditionType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Precondition_ConditionType with Eq::{not_equal}
pub extend Precondition_ConditionType with Debug::{to_repr}
pub extend Precondition_ConditionType with Default::{default}
pub extend Precondition_ConditionType with ToJson::{to_json}
pub extend Precondition_ConditionType with @json.FromJson::{from_json}
pub impl @lib.Sized for Precondition with fn size_of(self) {
  let mut size = 0U
  match self.condition_type {
    Exists(v) => { size += @lib.size_of_field(1U, @lib.size_of(v)) }
    UpdateTime(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for Precondition with fn default() -> Precondition {
  Precondition::{
    condition_type : Precondition_ConditionType::NotSet,
  }
}
#alias(new, deprecated)
pub fn Precondition::Precondition(condition_type?: Precondition_ConditionType = Precondition_ConditionType::NotSet) -> Precondition {
  Precondition::{
    condition_type,
  }
}
pub impl @lib.Read for Precondition with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Precondition raise {
  let msg : Precondition = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.condition_type = reader |> @lib.read_bool() |> Precondition_ConditionType::Exists
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.condition_type = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Precondition_ConditionType::UpdateTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Precondition with fn write(self: Precondition, writer : &@lib.Writer) -> Unit raise {
  match self.condition_type {
    Precondition_ConditionType::Exists(v) => {
      writer |> @lib.write_varint(8UL)
      writer |> @lib.write_bool(v)
     }
    Precondition_ConditionType::UpdateTime(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    Precondition_ConditionType::NotSet => ()
  }
}
pub impl ToJson for Precondition with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.condition_type {
    NotSet => ()
    Exists(v) => json["exists"] = ToJson::to_json(v)
    UpdateTime(v) => json["updateTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for Precondition with fn from_json(json: Json, path: @json.JsonPath) -> Precondition raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Precondition"))
  }
  let message : Precondition = Default::default()
  for key, value in obj {
    match (key, value) {
      ("exists", value) => message.condition_type = @json.from_json(value, path~)
      ("updateTime", value) => message.condition_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Precondition with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Precondition raise {
  let msg : Precondition = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.condition_type = reader |> @lib.async_read_bool() |> Precondition_ConditionType::Exists
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.condition_type = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Precondition_ConditionType::UpdateTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Precondition with fn write(self: Precondition, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.condition_type {
    Precondition_ConditionType::Exists(v) => {
      writer |> @lib.async_write_varint(8UL)
      writer |> @lib.async_write_bool(v)
     }
    Precondition_ConditionType::UpdateTime(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    Precondition_ConditionType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend Precondition with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Precondition with Eq::{not_equal}
pub extend Precondition with Debug::{to_repr}
pub extend Precondition with Default::{default}
pub extend Precondition with @lib.Sized::{size_of}
pub extend Precondition with @lib.Read::{read, read_with_limit}
pub extend Precondition with @lib.Write::{write}
pub extend Precondition with ToJson::{to_json}
pub extend Precondition with @json.FromJson::{from_json}
pub(all) enum TransactionOptions_ConcurrencyMode {
  CONCURRENCY_MODE_UNSPECIFIED
  OPTIMISTIC
  PESSIMISTIC
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn TransactionOptions_ConcurrencyMode::to_enum(self : TransactionOptions_ConcurrencyMode) -> @lib.Enum {
  match self {
    TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED => 0
    TransactionOptions_ConcurrencyMode::OPTIMISTIC => 1
    TransactionOptions_ConcurrencyMode::PESSIMISTIC => 2
    TransactionOptions_ConcurrencyMode::Unknown(value) => value
  }
}
pub fn TransactionOptions_ConcurrencyMode::from_enum(i : @lib.Enum) -> TransactionOptions_ConcurrencyMode {
  match i.0 {
    0 => TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED
    1 => TransactionOptions_ConcurrencyMode::OPTIMISTIC
    2 => TransactionOptions_ConcurrencyMode::PESSIMISTIC
    _ => TransactionOptions_ConcurrencyMode::Unknown(i)
  }
}
pub impl Default for TransactionOptions_ConcurrencyMode with fn default() -> TransactionOptions_ConcurrencyMode {
  TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED
}
pub impl @lib.Sized for TransactionOptions_ConcurrencyMode with fn size_of(self : TransactionOptions_ConcurrencyMode) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for TransactionOptions_ConcurrencyMode with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions_ConcurrencyMode raise {
  match json {
    String("CONCURRENCY_MODE_UNSPECIFIED") => TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED
    String("OPTIMISTIC") => TransactionOptions_ConcurrencyMode::OPTIMISTIC
    String("PESSIMISTIC") => TransactionOptions_ConcurrencyMode::PESSIMISTIC
    Number(0, ..) => TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED
    Number(1, ..) => TransactionOptions_ConcurrencyMode::OPTIMISTIC
    Number(2, ..) => TransactionOptions_ConcurrencyMode::PESSIMISTIC
    Number(value, ..) =>
      if value.trunc() == value {
        TransactionOptions_ConcurrencyMode::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for TransactionOptions_ConcurrencyMode with fn to_json(self : TransactionOptions_ConcurrencyMode) -> Json {
  match self {
    TransactionOptions_ConcurrencyMode::CONCURRENCY_MODE_UNSPECIFIED => "CONCURRENCY_MODE_UNSPECIFIED"
    TransactionOptions_ConcurrencyMode::OPTIMISTIC => "OPTIMISTIC"
    TransactionOptions_ConcurrencyMode::PESSIMISTIC => "PESSIMISTIC"
    TransactionOptions_ConcurrencyMode::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions_ConcurrencyMode with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions_ConcurrencyMode with Eq::{not_equal}
pub extend TransactionOptions_ConcurrencyMode with Debug::{to_repr}
pub extend TransactionOptions_ConcurrencyMode with Default::{default}
pub extend TransactionOptions_ConcurrencyMode with @lib.Sized::{size_of}
pub extend TransactionOptions_ConcurrencyMode with ToJson::{to_json}
pub extend TransactionOptions_ConcurrencyMode with @json.FromJson::{from_json}
pub(all) struct TransactionOptions_ReadWrite {
  mut retry_transaction : Bytes
  mut concurrency_mode : TransactionOptions_ConcurrencyMode 
} derive(Eq, Debug)
pub impl @lib.Sized for TransactionOptions_ReadWrite with fn size_of(self) {
  let mut size = 0U
  if self.retry_transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.retry_transaction))
  }
  if self.concurrency_mode != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.concurrency_mode))
  }
  size
}
pub impl Default for TransactionOptions_ReadWrite with fn default() -> TransactionOptions_ReadWrite {
  TransactionOptions_ReadWrite::{
    retry_transaction : Default::default(),
    concurrency_mode : Default::default(),
  }
}
#alias(new, deprecated)
pub fn TransactionOptions_ReadWrite::TransactionOptions_ReadWrite(retry_transaction : Bytes, concurrency_mode : TransactionOptions_ConcurrencyMode) -> TransactionOptions_ReadWrite {
  TransactionOptions_ReadWrite::{
    retry_transaction,
    concurrency_mode,
  }
}
pub impl @lib.Read for TransactionOptions_ReadWrite with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> TransactionOptions_ReadWrite raise {
  let msg : TransactionOptions_ReadWrite = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.retry_transaction = reader |> @lib.read_bytes()
      (2, _) => msg.concurrency_mode = reader |> @lib.read_enum() |> TransactionOptions_ConcurrencyMode::from_enum
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for TransactionOptions_ReadWrite with fn write(self: TransactionOptions_ReadWrite, writer : &@lib.Writer) -> Unit raise {
  if self.retry_transaction != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_bytes(self.retry_transaction)
  }
  if self.concurrency_mode != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_enum(self.concurrency_mode.to_enum())
  }
}
pub impl ToJson for TransactionOptions_ReadWrite with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.retry_transaction != Default::default() {
  json["retryTransaction"] = Json(@lib.base64_encode(self.retry_transaction))
  }
  if self.concurrency_mode != Default::default() {
  json["concurrencyMode"] = ToJson::to_json(self.concurrency_mode)
  }
  Json::object(json)
}
pub impl @json.FromJson for TransactionOptions_ReadWrite with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions_ReadWrite raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TransactionOptions_ReadWrite"))
  }
  let message : TransactionOptions_ReadWrite = Default::default()
  for key, value in obj {
    match (key, value) {
      ("retryTransaction", String(value)) => message.retry_transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("concurrencyMode", value) => message.concurrency_mode = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for TransactionOptions_ReadWrite with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> TransactionOptions_ReadWrite raise {
  let msg : TransactionOptions_ReadWrite = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.retry_transaction = reader |> @lib.async_read_bytes()
      (2, _) => msg.concurrency_mode = reader |> @lib.async_read_enum() |> TransactionOptions_ConcurrencyMode::from_enum
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for TransactionOptions_ReadWrite with fn write(self: TransactionOptions_ReadWrite, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.retry_transaction != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_bytes(self.retry_transaction)
  }
  if self.concurrency_mode != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_enum(self.concurrency_mode.to_enum())
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions_ReadWrite with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions_ReadWrite with Eq::{not_equal}
pub extend TransactionOptions_ReadWrite with Debug::{to_repr}
pub extend TransactionOptions_ReadWrite with Default::{default}
pub extend TransactionOptions_ReadWrite with @lib.Sized::{size_of}
pub extend TransactionOptions_ReadWrite with @lib.Read::{read, read_with_limit}
pub extend TransactionOptions_ReadWrite with @lib.Write::{write}
pub extend TransactionOptions_ReadWrite with ToJson::{to_json}
pub extend TransactionOptions_ReadWrite with @json.FromJson::{from_json}
pub(all) struct TransactionOptions_ReadOnly {
  mut consistency_selector : TransactionOptions_ReadOnly_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum TransactionOptions_ReadOnly_ConsistencySelector {
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for TransactionOptions_ReadOnly_ConsistencySelector with fn default() -> TransactionOptions_ReadOnly_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for TransactionOptions_ReadOnly_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions_ReadOnly_ConsistencySelector raise {
  try { TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
TransactionOptions_ReadOnly_ConsistencySelector::NotSet
}
pub impl ToJson for TransactionOptions_ReadOnly_ConsistencySelector with fn to_json(self : TransactionOptions_ReadOnly_ConsistencySelector) -> Json {
  match self {
    TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    TransactionOptions_ReadOnly_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions_ReadOnly_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions_ReadOnly_ConsistencySelector with Eq::{not_equal}
pub extend TransactionOptions_ReadOnly_ConsistencySelector with Debug::{to_repr}
pub extend TransactionOptions_ReadOnly_ConsistencySelector with Default::{default}
pub extend TransactionOptions_ReadOnly_ConsistencySelector with ToJson::{to_json}
pub extend TransactionOptions_ReadOnly_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for TransactionOptions_ReadOnly with fn size_of(self) {
  let mut size = 0U
  match self.consistency_selector {
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for TransactionOptions_ReadOnly with fn default() -> TransactionOptions_ReadOnly {
  TransactionOptions_ReadOnly::{
    consistency_selector : TransactionOptions_ReadOnly_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn TransactionOptions_ReadOnly::TransactionOptions_ReadOnly(consistency_selector?: TransactionOptions_ReadOnly_ConsistencySelector = TransactionOptions_ReadOnly_ConsistencySelector::NotSet) -> TransactionOptions_ReadOnly {
  TransactionOptions_ReadOnly::{
    consistency_selector,
  }
}
pub impl @lib.Read for TransactionOptions_ReadOnly with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> TransactionOptions_ReadOnly raise {
  let msg : TransactionOptions_ReadOnly = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> TransactionOptions_ReadOnly_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for TransactionOptions_ReadOnly with fn write(self: TransactionOptions_ReadOnly, writer : &@lib.Writer) -> Unit raise {
  match self.consistency_selector {
    TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    TransactionOptions_ReadOnly_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for TransactionOptions_ReadOnly with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.consistency_selector {
    NotSet => ()
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for TransactionOptions_ReadOnly with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions_ReadOnly raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TransactionOptions_ReadOnly"))
  }
  let message : TransactionOptions_ReadOnly = Default::default()
  for key, value in obj {
    match (key, value) {
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for TransactionOptions_ReadOnly with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> TransactionOptions_ReadOnly raise {
  let msg : TransactionOptions_ReadOnly = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> TransactionOptions_ReadOnly_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for TransactionOptions_ReadOnly with fn write(self: TransactionOptions_ReadOnly, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.consistency_selector {
    TransactionOptions_ReadOnly_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    TransactionOptions_ReadOnly_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions_ReadOnly with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions_ReadOnly with Eq::{not_equal}
pub extend TransactionOptions_ReadOnly with Debug::{to_repr}
pub extend TransactionOptions_ReadOnly with Default::{default}
pub extend TransactionOptions_ReadOnly with @lib.Sized::{size_of}
pub extend TransactionOptions_ReadOnly with @lib.Read::{read, read_with_limit}
pub extend TransactionOptions_ReadOnly with @lib.Write::{write}
pub extend TransactionOptions_ReadOnly with ToJson::{to_json}
pub extend TransactionOptions_ReadOnly with @json.FromJson::{from_json}
pub(all) struct TransactionOptions {
  mut mode : TransactionOptions_Mode
} derive(Eq, Debug)
pub(all) enum TransactionOptions_Mode {
  ReadOnly(TransactionOptions_ReadOnly)
  ReadWrite(TransactionOptions_ReadWrite)
  NotSet
} derive(Eq, Debug)
pub impl Default for TransactionOptions_Mode with fn default() -> TransactionOptions_Mode {
  NotSet
}
pub impl @json.FromJson for TransactionOptions_Mode with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions_Mode raise {
  try { TransactionOptions_Mode::ReadOnly(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { TransactionOptions_Mode::ReadWrite(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
TransactionOptions_Mode::NotSet
}
pub impl ToJson for TransactionOptions_Mode with fn to_json(self : TransactionOptions_Mode) -> Json {
  match self {
    TransactionOptions_Mode::ReadOnly(v) => ToJson::to_json(v)
    TransactionOptions_Mode::ReadWrite(v) => ToJson::to_json(v)
    TransactionOptions_Mode::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions_Mode with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions_Mode with Eq::{not_equal}
pub extend TransactionOptions_Mode with Debug::{to_repr}
pub extend TransactionOptions_Mode with Default::{default}
pub extend TransactionOptions_Mode with ToJson::{to_json}
pub extend TransactionOptions_Mode with @json.FromJson::{from_json}
pub impl @lib.Sized for TransactionOptions with fn size_of(self) {
  let mut size = 0U
  match self.mode {
    ReadOnly(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    ReadWrite(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for TransactionOptions with fn default() -> TransactionOptions {
  TransactionOptions::{
    mode : TransactionOptions_Mode::NotSet,
  }
}
#alias(new, deprecated)
pub fn TransactionOptions::TransactionOptions(mode?: TransactionOptions_Mode = TransactionOptions_Mode::NotSet) -> TransactionOptions {
  TransactionOptions::{
    mode,
  }
}
pub impl @lib.Read for TransactionOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> TransactionOptions raise {
  let msg : TransactionOptions = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mode = (reader |> @lib.read_message() : TransactionOptions_ReadOnly) |> TransactionOptions_Mode::ReadOnly
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mode = (reader |> @lib.read_message() : TransactionOptions_ReadWrite) |> TransactionOptions_Mode::ReadWrite
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for TransactionOptions with fn write(self: TransactionOptions, writer : &@lib.Writer) -> Unit raise {
  match self.mode {
    TransactionOptions_Mode::ReadOnly(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    TransactionOptions_Mode::ReadWrite(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    TransactionOptions_Mode::NotSet => ()
  }
}
pub impl ToJson for TransactionOptions with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.mode {
    NotSet => ()
    ReadOnly(v) => json["readOnly"] = ToJson::to_json(v)
    ReadWrite(v) => json["readWrite"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for TransactionOptions with fn from_json(json: Json, path: @json.JsonPath) -> TransactionOptions raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TransactionOptions"))
  }
  let message : TransactionOptions = Default::default()
  for key, value in obj {
    match (key, value) {
      ("readOnly", value) => message.mode = @json.from_json(value, path~)
      ("readWrite", value) => message.mode = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for TransactionOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> TransactionOptions raise {
  let msg : TransactionOptions = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mode = (reader |> @lib.async_read_message() : TransactionOptions_ReadOnly) |> TransactionOptions_Mode::ReadOnly
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mode = (reader |> @lib.async_read_message() : TransactionOptions_ReadWrite) |> TransactionOptions_Mode::ReadWrite
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for TransactionOptions with fn write(self: TransactionOptions, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.mode {
    TransactionOptions_Mode::ReadOnly(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    TransactionOptions_Mode::ReadWrite(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    TransactionOptions_Mode::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend TransactionOptions with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TransactionOptions with Eq::{not_equal}
pub extend TransactionOptions with Debug::{to_repr}
pub extend TransactionOptions with Default::{default}
pub extend TransactionOptions with @lib.Sized::{size_of}
pub extend TransactionOptions with @lib.Read::{read, read_with_limit}
pub extend TransactionOptions with @lib.Write::{write}
pub extend TransactionOptions with ToJson::{to_json}
pub extend TransactionOptions with @json.FromJson::{from_json}
pub(all) struct RequestOptions {
  mut request_tags : Array[String]
} derive(Eq, Debug)
pub impl @lib.Sized for RequestOptions with fn size_of(self) {
  let mut size = 0U
  for s in self.request_tags {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}
pub impl Default for RequestOptions with fn default() -> RequestOptions {
  RequestOptions::{
    request_tags : [],
  }
}
#alias(new, deprecated)
pub fn RequestOptions::RequestOptions(request_tags : Array[String]) -> RequestOptions {
  RequestOptions::{
    request_tags,
  }
}
pub impl @lib.Read for RequestOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RequestOptions raise {
  let msg : RequestOptions = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.request_tags.push(reader |> @lib.read_string())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RequestOptions with fn write(self: RequestOptions, writer : &@lib.Writer) -> Unit raise {
  for item in self.request_tags {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(item)
  }
}
pub impl ToJson for RequestOptions with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.request_tags != Default::default() {
  json["requestTags"] = ToJson::to_json(self.request_tags)
  }
  Json::object(json)
}
pub impl @json.FromJson for RequestOptions with fn from_json(json: Json, path: @json.JsonPath) -> RequestOptions raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RequestOptions"))
  }
  let message : RequestOptions = Default::default()
  for key, value in obj {
    match (key, value) {
      ("requestTags", Array(value)) => message.request_tags = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RequestOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RequestOptions raise {
  let msg : RequestOptions = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.request_tags.push(reader |> @lib.async_read_string())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RequestOptions with fn write(self: RequestOptions, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.request_tags {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(item)
  }
}
#deprecated("Use `==` instead")
pub extend RequestOptions with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RequestOptions with Eq::{not_equal}
pub extend RequestOptions with Debug::{to_repr}
pub extend RequestOptions with Default::{default}
pub extend RequestOptions with @lib.Sized::{size_of}
pub extend RequestOptions with @lib.Read::{read, read_with_limit}
pub extend RequestOptions with @lib.Write::{write}
pub extend RequestOptions with ToJson::{to_json}
pub extend RequestOptions with @json.FromJson::{from_json}
