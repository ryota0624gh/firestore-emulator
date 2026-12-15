pub(all) struct ExplainOptions {
  mut analyze : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for ExplainOptions with fn size_of(self) {
  let mut size = 0U
  if self.analyze != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.analyze))
  }
  size
}
pub impl Default for ExplainOptions with fn default() -> ExplainOptions {
  ExplainOptions::{
    analyze : Default::default(),
  }
}
#alias(new, deprecated)
pub fn ExplainOptions::ExplainOptions(analyze : Bool) -> ExplainOptions {
  ExplainOptions::{
    analyze,
  }
}
pub impl @lib.Read for ExplainOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExplainOptions raise {
  let msg : ExplainOptions = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.analyze = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExplainOptions with fn write(self: ExplainOptions, writer : &@lib.Writer) -> Unit raise {
  if self.analyze != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_bool(self.analyze)
  }
}
pub impl ToJson for ExplainOptions with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.analyze != Default::default() {
  json["analyze"] = ToJson::to_json(self.analyze)
  }
  Json::object(json)
}
pub impl @json.FromJson for ExplainOptions with fn from_json(json: Json, path: @json.JsonPath) -> ExplainOptions raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExplainOptions"))
  }
  let message : ExplainOptions = Default::default()
  for key, value in obj {
    match (key, value) {
      ("analyze", value) => message.analyze = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExplainOptions with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExplainOptions raise {
  let msg : ExplainOptions = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.analyze = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExplainOptions with fn write(self: ExplainOptions, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.analyze != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_bool(self.analyze)
  }
}
#deprecated("Use `==` instead")
pub extend ExplainOptions with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExplainOptions with Eq::{not_equal}
pub extend ExplainOptions with Debug::{to_repr}
pub extend ExplainOptions with Default::{default}
pub extend ExplainOptions with @lib.Sized::{size_of}
pub extend ExplainOptions with @lib.Read::{read, read_with_limit}
pub extend ExplainOptions with @lib.Write::{write}
pub extend ExplainOptions with ToJson::{to_json}
pub extend ExplainOptions with @json.FromJson::{from_json}
pub(all) struct ExplainMetrics {
  mut plan_summary : PlanSummary?
  mut execution_stats : ExecutionStats?
} derive(Eq, Debug)
pub impl @lib.Sized for ExplainMetrics with fn size_of(self) {
  let mut size = 0U
  if self.plan_summary is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.execution_stats is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  size
}
pub impl Default for ExplainMetrics with fn default() -> ExplainMetrics {
  ExplainMetrics::{
    plan_summary : None,
    execution_stats : None,
  }
}
#alias(new, deprecated)
pub fn ExplainMetrics::ExplainMetrics(plan_summary? : PlanSummary, execution_stats? : ExecutionStats) -> ExplainMetrics {
  ExplainMetrics::{
    plan_summary,
    execution_stats,
  }
}
pub impl @lib.Read for ExplainMetrics with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExplainMetrics raise {
  let msg : ExplainMetrics = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.plan_summary = (reader |> @lib.read_message() : PlanSummary) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_stats = (reader |> @lib.read_message() : ExecutionStats) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExplainMetrics with fn write(self: ExplainMetrics, writer : &@lib.Writer) -> Unit raise {
  if self.plan_summary is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.execution_stats is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ExplainMetrics with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.plan_summary {
      Some(v) => json["planSummary"] = ToJson::to_json(v)
      _ => ()
    }
  match self.execution_stats {
      Some(v) => json["executionStats"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ExplainMetrics with fn from_json(json: Json, path: @json.JsonPath) -> ExplainMetrics raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExplainMetrics"))
  }
  let message : ExplainMetrics = Default::default()
  for key, value in obj {
    match (key, value) {
      ("planSummary", value) => message.plan_summary = Some(@json.from_json(value, path~))
      ("executionStats", value) => message.execution_stats = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExplainMetrics with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExplainMetrics raise {
  let msg : ExplainMetrics = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.plan_summary = (reader |> @lib.async_read_message() : PlanSummary) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_stats = (reader |> @lib.async_read_message() : ExecutionStats) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExplainMetrics with fn write(self: ExplainMetrics, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.plan_summary is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.execution_stats is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ExplainMetrics with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExplainMetrics with Eq::{not_equal}
pub extend ExplainMetrics with Debug::{to_repr}
pub extend ExplainMetrics with Default::{default}
pub extend ExplainMetrics with @lib.Sized::{size_of}
pub extend ExplainMetrics with @lib.Read::{read, read_with_limit}
pub extend ExplainMetrics with @lib.Write::{write}
pub extend ExplainMetrics with ToJson::{to_json}
pub extend ExplainMetrics with @json.FromJson::{from_json}
pub(all) struct PlanSummary {
  mut indexes_used : Array[@protobuf.Struct]
} derive(Eq, Debug)
pub impl @lib.Sized for PlanSummary with fn size_of(self) {
  let mut size = 0U
  for s in self.indexes_used {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  size
}
pub impl Default for PlanSummary with fn default() -> PlanSummary {
  PlanSummary::{
    indexes_used : [],
  }
}
#alias(new, deprecated)
pub fn PlanSummary::PlanSummary(indexes_used : Array[@protobuf.Struct]) -> PlanSummary {
  PlanSummary::{
    indexes_used,
  }
}
pub impl @lib.Read for PlanSummary with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PlanSummary raise {
  let msg : PlanSummary = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.indexes_used.push((reader |> @lib.read_message() : @protobuf.Struct))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PlanSummary with fn write(self: PlanSummary, writer : &@lib.Writer) -> Unit raise {
  for item in self.indexes_used {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for PlanSummary with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.indexes_used != Default::default() {
  json["indexesUsed"] = ToJson::to_json(self.indexes_used)
  }
  Json::object(json)
}
pub impl @json.FromJson for PlanSummary with fn from_json(json: Json, path: @json.JsonPath) -> PlanSummary raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PlanSummary"))
  }
  let message : PlanSummary = Default::default()
  for key, value in obj {
    match (key, value) {
      ("indexesUsed", Array(value)) => message.indexes_used = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PlanSummary with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PlanSummary raise {
  let msg : PlanSummary = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.indexes_used.push((reader |> @lib.async_read_message() : @protobuf.Struct))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PlanSummary with fn write(self: PlanSummary, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.indexes_used {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend PlanSummary with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PlanSummary with Eq::{not_equal}
pub extend PlanSummary with Debug::{to_repr}
pub extend PlanSummary with Default::{default}
pub extend PlanSummary with @lib.Sized::{size_of}
pub extend PlanSummary with @lib.Read::{read, read_with_limit}
pub extend PlanSummary with @lib.Write::{write}
pub extend PlanSummary with ToJson::{to_json}
pub extend PlanSummary with @json.FromJson::{from_json}
pub(all) struct ExecutionStats {
  mut results_returned : Int64
  mut execution_duration : @protobuf.Duration?
  mut read_operations : Int64
  mut debug_stats : @protobuf.Struct?
} derive(Eq, Debug)
pub impl @lib.Sized for ExecutionStats with fn size_of(self) {
  let mut size = 0U
  if self.results_returned != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.results_returned))
  }
  if self.execution_duration is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.read_operations != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.read_operations))
  }
  if self.debug_stats is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  size
}
pub impl Default for ExecutionStats with fn default() -> ExecutionStats {
  ExecutionStats::{
    results_returned : Default::default(),
    execution_duration : None,
    read_operations : Default::default(),
    debug_stats : None,
  }
}
#alias(new, deprecated)
pub fn ExecutionStats::ExecutionStats(results_returned : Int64, execution_duration? : @protobuf.Duration, read_operations : Int64, debug_stats? : @protobuf.Struct) -> ExecutionStats {
  ExecutionStats::{
    results_returned,
    execution_duration,
    read_operations,
    debug_stats,
  }
}
pub impl @lib.Read for ExecutionStats with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExecutionStats raise {
  let msg : ExecutionStats = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.results_returned = reader |> @lib.read_int64()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_duration = (reader |> @lib.read_message() : @protobuf.Duration) |> Some
      (4, _) => msg.read_operations = reader |> @lib.read_int64()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.debug_stats = (reader |> @lib.read_message() : @protobuf.Struct) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExecutionStats with fn write(self: ExecutionStats, writer : &@lib.Writer) -> Unit raise {
  if self.results_returned != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_int64(self.results_returned)
  }
  if self.execution_duration is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.read_operations != Default::default() {
  writer |> @lib.write_varint(32UL);
  writer |> @lib.write_int64(self.read_operations)
  }
  if self.debug_stats is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ExecutionStats with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.results_returned != Default::default() {
  json["resultsReturned"] = ToJson::to_json(self.results_returned)
  }
  match self.execution_duration {
      Some(v) => json["executionDuration"] = ToJson::to_json(v)
      _ => ()
    }
  if self.read_operations != Default::default() {
  json["readOperations"] = ToJson::to_json(self.read_operations)
  }
  match self.debug_stats {
      Some(v) => json["debugStats"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ExecutionStats with fn from_json(json: Json, path: @json.JsonPath) -> ExecutionStats raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExecutionStats"))
  }
  let message : ExecutionStats = Default::default()
  for key, value in obj {
    match (key, value) {
      ("resultsReturned", value) => message.results_returned = @json.from_json(value, path~)
      ("executionDuration", value) => message.execution_duration = Some(@json.from_json(value, path~))
      ("readOperations", value) => message.read_operations = @json.from_json(value, path~)
      ("debugStats", value) => message.debug_stats = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExecutionStats with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExecutionStats raise {
  let msg : ExecutionStats = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.results_returned = reader |> @lib.async_read_int64()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_duration = (reader |> @lib.async_read_message() : @protobuf.Duration) |> Some
      (4, _) => msg.read_operations = reader |> @lib.async_read_int64()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.debug_stats = (reader |> @lib.async_read_message() : @protobuf.Struct) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExecutionStats with fn write(self: ExecutionStats, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.results_returned != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_int64(self.results_returned)
  }
  if self.execution_duration is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.read_operations != Default::default() {
  writer |> @lib.async_write_varint(32UL);
  writer |> @lib.async_write_int64(self.read_operations)
  }
  if self.debug_stats is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ExecutionStats with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExecutionStats with Eq::{not_equal}
pub extend ExecutionStats with Debug::{to_repr}
pub extend ExecutionStats with Default::{default}
pub extend ExecutionStats with @lib.Sized::{size_of}
pub extend ExecutionStats with @lib.Read::{read, read_with_limit}
pub extend ExecutionStats with @lib.Write::{write}
pub extend ExecutionStats with ToJson::{to_json}
pub extend ExecutionStats with @json.FromJson::{from_json}
