///|
using @firestore_wire {invalid_argument, require_argument}

///|
using @fault {
  type FaultRule,
  fault_wildcard,
  parse_fault_action,
  validate_fault_rule,
}

///|
/// Branch-control service wire types. The canonical protobuf schema is in
/// proto/firestore/emulator/control/v1/branch_control.proto; these types are
/// hand-written because only the emulator binary and smoke client use them today.

///|
pub let create_branch_path : String = "/firestore.emulator.control.v1.BranchControl/CreateBranch"

///|
pub let delete_branch_path : String = "/firestore.emulator.control.v1.BranchControl/DeleteBranch"

///|
pub let reset_branch_path : String = "/firestore.emulator.control.v1.BranchControl/ResetBranch"

///|
pub let list_branches_path : String = "/firestore.emulator.control.v1.BranchControl/ListBranches"

///|
pub let set_strict_mode_path : String = "/firestore.emulator.control.v1.BranchControl/SetStrictMode"

///|
pub let get_strict_mode_path : String = "/firestore.emulator.control.v1.BranchControl/GetStrictMode"

///|
pub let set_production_profile_path : String = "/firestore.emulator.control.v1.BranchControl/SetProductionProfile"

///|
pub let get_production_profile_path : String = "/firestore.emulator.control.v1.BranchControl/GetProductionProfile"

///|
pub let set_pitr_config_path : String = "/firestore.emulator.control.v1.BranchControl/SetPitrConfig"

///|
pub let get_pitr_config_path : String = "/firestore.emulator.control.v1.BranchControl/GetPitrConfig"

///|
pub let create_index_path : String = "/firestore.emulator.control.v1.BranchControl/CreateIndex"

///|
pub let delete_index_path : String = "/firestore.emulator.control.v1.BranchControl/DeleteIndex"

///|
pub let list_indexes_path : String = "/firestore.emulator.control.v1.BranchControl/ListIndexes"

///|
pub let set_ttl_policy_path : String = "/firestore.emulator.control.v1.BranchControl/SetTtlPolicy"

///|
pub let delete_ttl_policy_path : String = "/firestore.emulator.control.v1.BranchControl/DeleteTtlPolicy"

///|
pub let get_ttl_policy_path : String = "/firestore.emulator.control.v1.BranchControl/GetTtlPolicy"

///|
pub let list_ttl_policies_path : String = "/firestore.emulator.control.v1.BranchControl/ListTtlPolicies"

///|
pub fn index_control_path(path : String) -> Bool {
  path == create_index_path ||
  path == delete_index_path ||
  path == list_indexes_path
}

///|
pub fn ttl_control_path(path : String) -> Bool {
  path == set_ttl_policy_path ||
  path == delete_ttl_policy_path ||
  path == get_ttl_policy_path ||
  path == list_ttl_policies_path
}

///|
pub fn branch_control_path(path : String) -> Bool {
  path == create_branch_path ||
  path == delete_branch_path ||
  path == reset_branch_path ||
  path == list_branches_path ||
  path == set_strict_mode_path ||
  path == get_strict_mode_path ||
  path == set_production_profile_path ||
  path == get_production_profile_path ||
  path == set_pitr_config_path ||
  path == get_pitr_config_path ||
  index_control_path(path) ||
  ttl_control_path(path)
}

///|
/// Branch lifecycle/profile RPCs are router-owned. Index administration is
/// branch-scoped worker state and is proxied like a Firestore RPC.
pub fn router_control_path(path : String) -> Bool {
  branch_control_path(path) &&
  !index_control_path(path) &&
  !ttl_control_path(path)
}

///|
/// Branch-scoped fault rule wire shape. Field names mirror the fault-injection JSON
/// object schema; probability is a wrapper so proto3 can distinguish an omitted
/// value (the JSON default, 1.0) from an explicit zero.
#derive(Eq, Debug)
pub(all) struct BranchFaultRule {
  mut branch : String
  mut rpc : String
  mut collection : String
  mut document_path : String
  mut first : Int32
  mut every : Int32
  mut probability : @wellknown.DoubleValue?
  mut action : String
  mut delay_millis : Int32
  mut message : String
}

///|
pub impl Default for BranchFaultRule with fn default() -> BranchFaultRule {
  BranchFaultRule::{
    branch: "",
    rpc: "",
    collection: "",
    document_path: "",
    first: 0,
    every: 0,
    probability: None,
    action: "",
    delay_millis: 0,
    message: "injected fault",
  }
}

///|
pub impl @protobuf.Sized for BranchFaultRule with fn size_of(
  self : BranchFaultRule,
) {
  let mut size = 0U
  if self.branch != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(self.branch),
    )
  }
  if self.rpc != "" {
    size += @protobuf.size_of_length_delimited_field(
      2U,
      @protobuf.size_of(self.rpc),
    )
  }
  if self.collection != "" {
    size += @protobuf.size_of_length_delimited_field(
      3U,
      @protobuf.size_of(self.collection),
    )
  }
  if self.document_path != "" {
    size += @protobuf.size_of_length_delimited_field(
      4U,
      @protobuf.size_of(self.document_path),
    )
  }
  if self.first != 0 {
    size += @protobuf.size_of_field(5U, @protobuf.size_of(self.first))
  }
  if self.every != 0 {
    size += @protobuf.size_of_field(6U, @protobuf.size_of(self.every))
  }
  if self.probability is Some(value) {
    size += @protobuf.size_of_length_delimited_field(
      7U,
      @protobuf.size_of(value),
    )
  }
  if self.action != "" {
    size += @protobuf.size_of_length_delimited_field(
      8U,
      @protobuf.size_of(self.action),
    )
  }
  if self.delay_millis != 0 {
    size += @protobuf.size_of_field(9U, @protobuf.size_of(self.delay_millis))
  }
  if self.message != "" {
    size += @protobuf.size_of_length_delimited_field(
      10U,
      @protobuf.size_of(self.message),
    )
  }
  size
}

///|
pub impl @protobuf.Read for BranchFaultRule with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> BranchFaultRule raise {
  let msg : BranchFaultRule = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.branch = reader |> @protobuf.read_string()
      (2, _) => msg.rpc = reader |> @protobuf.read_string()
      (3, _) => msg.collection = reader |> @protobuf.read_string()
      (4, _) => msg.document_path = reader |> @protobuf.read_string()
      (5, _) => msg.first = reader |> @protobuf.read_int32()
      (6, _) => msg.every = reader |> @protobuf.read_int32()
      (7, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.probability = Some(
          (reader |> @protobuf.read_message() : @wellknown.DoubleValue),
        )
      (8, _) => msg.action = reader |> @protobuf.read_string()
      (9, _) => msg.delay_millis = reader |> @protobuf.read_int32()
      (10, _) => msg.message = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for BranchFaultRule with fn write(
  self : BranchFaultRule,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.branch != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.branch)
  }
  if self.rpc != "" {
    writer |> @protobuf.write_varint(18UL)
    writer |> @protobuf.write_string(self.rpc)
  }
  if self.collection != "" {
    writer |> @protobuf.write_varint(26UL)
    writer |> @protobuf.write_string(self.collection)
  }
  if self.document_path != "" {
    writer |> @protobuf.write_varint(34UL)
    writer |> @protobuf.write_string(self.document_path)
  }
  if self.first != 0 {
    writer |> @protobuf.write_varint(40UL)
    writer |> @protobuf.write_int32(self.first)
  }
  if self.every != 0 {
    writer |> @protobuf.write_varint(48UL)
    writer |> @protobuf.write_int32(self.every)
  }
  if self.probability is Some(value) {
    writer |> @protobuf.write_varint(58UL)
    writer |> @protobuf.write_message(value)
  }
  if self.action != "" {
    writer |> @protobuf.write_varint(66UL)
    writer |> @protobuf.write_string(self.action)
  }
  if self.delay_millis != 0 {
    writer |> @protobuf.write_varint(72UL)
    writer |> @protobuf.write_int32(self.delay_millis)
  }
  if self.message != "" {
    writer |> @protobuf.write_varint(82UL)
    writer |> @protobuf.write_string(self.message)
  }
}

///|
fn clone_branch_fault_rule(rule : BranchFaultRule) -> BranchFaultRule {
  let probability = match rule.probability {
    Some(value) => {
      let copied : @wellknown.DoubleValue = Default::default()
      copied.value = value.value
      Some(copied)
    }
    None => None
  }
  BranchFaultRule::{
    branch: rule.branch,
    rpc: rule.rpc,
    collection: rule.collection,
    document_path: rule.document_path,
    first: rule.first,
    every: rule.every,
    probability,
    action: rule.action,
    delay_millis: rule.delay_millis,
    message: rule.message,
  }
}

///|
pub fn copy_branch_fault_rules(
  values : Array[BranchFaultRule],
) -> Array[BranchFaultRule] {
  let copied : Array[BranchFaultRule] = []
  for value in values {
    copied.push(clone_branch_fault_rule(value))
  }
  copied
}

///|
fn invalid_branch_fault_rule(message : String) -> @wire.StatusError {
  invalid_argument("invalid branch fault rule: " + message)
}

///|
/// Convert wire rules into fault-injection rules owned by one branch. The ownership
/// scope is authoritative: rules are evaluated only while executing that
/// branch. A branch selector inside the object must therefore be empty, `*`,
/// or the owning branch ID; contradictory selectors are rejected instead of
/// silently becoming inert.
pub fn parse_branch_fault_rules(
  branch : String,
  wire_rules : Array[BranchFaultRule],
) -> Array[FaultRule] raise {
  let rules : Array[FaultRule] = []
  for wire_rule in wire_rules {
    require_argument(
      fault_wildcard(wire_rule.branch) || wire_rule.branch == branch,
      "fault rule branch selector conflicts with the owning branch: " +
      wire_rule.branch,
    )
    let action = parse_fault_action(wire_rule.action) catch {
      Failure::Failure(message) => raise invalid_branch_fault_rule(message)
      error => raise error
    }
    let probability = match wire_rule.probability {
      Some(value) => value.value
      None => 1.0
    }
    let rule = FaultRule::{
      branch: wire_rule.branch,
      rpc: wire_rule.rpc,
      collection: wire_rule.collection,
      document_path: wire_rule.document_path,
      first: wire_rule.first,
      every: wire_rule.every,
      probability,
      action,
      delay_millis: wire_rule.delay_millis,
      message: wire_rule.message,
    }
    validate_fault_rule(rule) catch {
      Failure::Failure(message) => raise invalid_branch_fault_rule(message)
      error => raise error
    }
    rules.push(rule)
  }
  rules
}

///|
/// Wire shape of both CreateBranchRequest and Branch. The response uses the
/// same first five fields plus server-populated lifecycle metadata.
#derive(Eq, Debug)
pub(all) struct BranchInfo {
  mut branch_id : String
  mut parent_branch : String
  mut seed : Int64
  mut fault_rules : Array[BranchFaultRule]
  mut idle_ttl_seconds : Int64
  mut created_at_unix_ms : Int64
  mut last_accessed_at_unix_ms : Int64
  mut explicit : Bool
}

///|
pub impl Default for BranchInfo with fn default() -> BranchInfo {
  BranchInfo::{
    branch_id: "",
    parent_branch: "",
    seed: 0L,
    fault_rules: [],
    idle_ttl_seconds: 0L,
    created_at_unix_ms: 0L,
    last_accessed_at_unix_ms: 0L,
    explicit: false,
  }
}

///|
pub fn clone_branch_info(info : BranchInfo) -> BranchInfo {
  BranchInfo::{
    branch_id: info.branch_id,
    parent_branch: info.parent_branch,
    seed: info.seed,
    fault_rules: copy_branch_fault_rules(info.fault_rules),
    idle_ttl_seconds: info.idle_ttl_seconds,
    created_at_unix_ms: info.created_at_unix_ms,
    last_accessed_at_unix_ms: info.last_accessed_at_unix_ms,
    explicit: info.explicit,
  }
}

///|
pub impl @protobuf.Sized for BranchInfo with fn size_of(self : BranchInfo) {
  let mut size = 0U
  if self.branch_id != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(self.branch_id),
    )
  }
  if self.parent_branch != "" {
    size += @protobuf.size_of_length_delimited_field(
      2U,
      @protobuf.size_of(self.parent_branch),
    )
  }
  if self.seed != 0L {
    size += @protobuf.size_of_field(3U, @protobuf.size_of(self.seed))
  }
  for rule in self.fault_rules {
    size += @protobuf.size_of_length_delimited_field(
      4U,
      @protobuf.size_of(rule),
    )
  }
  if self.idle_ttl_seconds != 0L {
    size += @protobuf.size_of_field(
      5U,
      @protobuf.size_of(self.idle_ttl_seconds),
    )
  }
  if self.created_at_unix_ms != 0L {
    size += @protobuf.size_of_field(
      6U,
      @protobuf.size_of(self.created_at_unix_ms),
    )
  }
  if self.last_accessed_at_unix_ms != 0L {
    size += @protobuf.size_of_field(
      7U,
      @protobuf.size_of(self.last_accessed_at_unix_ms),
    )
  }
  if self.explicit {
    size += @protobuf.size_of_field(8U, @protobuf.size_of(self.explicit))
  }
  size
}

///|
pub impl @protobuf.Read for BranchInfo with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> BranchInfo raise {
  let msg : BranchInfo = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.branch_id = reader |> @protobuf.read_string()
      (2, _) => msg.parent_branch = reader |> @protobuf.read_string()
      (3, _) => msg.seed = reader |> @protobuf.read_int64()
      (4, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.fault_rules.push(
          (reader |> @protobuf.read_message() : BranchFaultRule),
        )
      (5, _) => msg.idle_ttl_seconds = reader |> @protobuf.read_int64()
      (6, _) => msg.created_at_unix_ms = reader |> @protobuf.read_int64()
      (7, _) => msg.last_accessed_at_unix_ms = reader |> @protobuf.read_int64()
      (8, _) => msg.explicit = reader |> @protobuf.read_bool()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for BranchInfo with fn write(
  self : BranchInfo,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.branch_id != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.branch_id)
  }
  if self.parent_branch != "" {
    writer |> @protobuf.write_varint(18UL)
    writer |> @protobuf.write_string(self.parent_branch)
  }
  if self.seed != 0L {
    writer |> @protobuf.write_varint(24UL)
    writer |> @protobuf.write_int64(self.seed)
  }
  for rule in self.fault_rules {
    writer |> @protobuf.write_varint(34UL)
    writer |> @protobuf.write_message(rule)
  }
  if self.idle_ttl_seconds != 0L {
    writer |> @protobuf.write_varint(40UL)
    writer |> @protobuf.write_int64(self.idle_ttl_seconds)
  }
  if self.created_at_unix_ms != 0L {
    writer |> @protobuf.write_varint(48UL)
    writer |> @protobuf.write_int64(self.created_at_unix_ms)
  }
  if self.last_accessed_at_unix_ms != 0L {
    writer |> @protobuf.write_varint(56UL)
    writer |> @protobuf.write_int64(self.last_accessed_at_unix_ms)
  }
  if self.explicit {
    writer |> @protobuf.write_varint(64UL)
    writer |> @protobuf.write_bool(self.explicit)
  }
}

///|
/// Wire shape of DeleteBranchRequest and ResetBranchRequest.
#derive(Eq, Debug)
pub(all) struct BranchKey {
  mut branch_id : String
}

///|
pub impl Default for BranchKey with fn default() -> BranchKey {
  BranchKey::{ branch_id: "", }
}

///|
pub impl @protobuf.Read for BranchKey with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> BranchKey raise {
  let msg : BranchKey = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.branch_id = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for BranchKey with fn write(
  self : BranchKey,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.branch_id != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.branch_id)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct BranchList {
  mut branches : Array[BranchInfo]
}

///|
pub impl Default for BranchList with fn default() -> BranchList {
  BranchList::{ branches: [], }
}

///|
pub impl @protobuf.Read for BranchList with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> BranchList raise {
  let msg : BranchList = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.branches.push((reader |> @protobuf.read_message() : BranchInfo))
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for BranchList with fn write(
  self : BranchList,
  writer : &@protobuf.Writer,
) -> Unit raise {
  for branch in self.branches {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_message(branch)
  }
}

///|
/// Wire shape of SetStrictModeRequest and StrictMode.
#derive(Eq, Debug)
pub(all) struct StrictMode {
  mut enabled : Bool
}

///|
pub impl Default for StrictMode with fn default() -> StrictMode {
  StrictMode::{ enabled: false, }
}

///|
pub impl @protobuf.Read for StrictMode with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> StrictMode raise {
  let msg : StrictMode = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.enabled = reader |> @protobuf.read_bool()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for StrictMode with fn write(
  self : StrictMode,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.enabled {
    writer |> @protobuf.write_varint(8UL)
    writer |> @protobuf.write_bool(self.enabled)
  }
}

///|
/// Wire shape of SetProductionProfileRequest and ProductionProfile.
#derive(Eq, Debug)
pub(all) struct ProductionProfile {
  mut profile : String
}

///|
pub impl Default for ProductionProfile with fn default() -> ProductionProfile {
  ProductionProfile::{ profile: "", }
}

///|
pub impl @protobuf.Read for ProductionProfile with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> ProductionProfile raise {
  let msg : ProductionProfile = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.profile = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for ProductionProfile with fn write(
  self : ProductionProfile,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.profile != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.profile)
  }
}

///|
/// Wire shape of SetPitrConfigRequest and PitrConfig.
#derive(Eq, Debug)
pub(all) struct PitrConfig {
  mut enabled : Bool
}

///|
pub impl Default for PitrConfig with fn default() -> PitrConfig {
  PitrConfig::{ enabled: false, }
}

///|
pub impl @protobuf.Read for PitrConfig with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> PitrConfig raise {
  let msg : PitrConfig = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.enabled = reader |> @protobuf.read_bool()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for PitrConfig with fn write(
  self : PitrConfig,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.enabled {
    writer |> @protobuf.write_varint(8UL)
    writer |> @protobuf.write_bool(self.enabled)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct CompositeIndexField {
  mut field_path : String
  mut descending : Bool
  mut array_contains : Bool
}

///|
pub impl Default for CompositeIndexField with fn default() -> CompositeIndexField {
  CompositeIndexField::{
    field_path: "",
    descending: false,
    array_contains: false,
  }
}

///|
fn clone_index_field(field : CompositeIndexField) -> CompositeIndexField {
  CompositeIndexField::{
    field_path: field.field_path,
    descending: field.descending,
    array_contains: field.array_contains,
  }
}

///|
pub fn clone_index_fields(
  fields : Array[CompositeIndexField],
) -> Array[CompositeIndexField] {
  let cloned : Array[CompositeIndexField] = []
  for field in fields {
    cloned.push(clone_index_field(field))
  }
  cloned
}

///|
fn composite_index_field_size(field : CompositeIndexField) -> UInt32 {
  let mut size = 0U
  if field.field_path != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(field.field_path),
    )
  }
  if field.descending {
    size += @protobuf.size_of_field(2U, @protobuf.size_of(field.descending))
  }
  if field.array_contains {
    size += @protobuf.size_of_field(3U, @protobuf.size_of(field.array_contains))
  }
  size
}

///|
pub impl @protobuf.Sized for CompositeIndexField with fn size_of(
  self : CompositeIndexField,
) {
  composite_index_field_size(self)
}

///|
pub impl @protobuf.Read for CompositeIndexField with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> CompositeIndexField raise {
  let msg : CompositeIndexField = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field_path = reader |> @protobuf.read_string()
      (2, _) => msg.descending = reader |> @protobuf.read_bool()
      (3, _) => msg.array_contains = reader |> @protobuf.read_bool()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for CompositeIndexField with fn write(
  self : CompositeIndexField,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.field_path != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.field_path)
  }
  if self.descending {
    writer |> @protobuf.write_varint(16UL)
    writer |> @protobuf.write_bool(self.descending)
  }
  if self.array_contains {
    writer |> @protobuf.write_varint(24UL)
    writer |> @protobuf.write_bool(self.array_contains)
  }
}

///|
fn composite_index_fields_size(fields : Array[CompositeIndexField]) -> UInt32 {
  let mut size = 0U
  for field in fields {
    size += @protobuf.size_of_length_delimited_field(
      3U,
      @protobuf.size_of(field),
    )
  }
  size
}

///|
fn write_composite_index_fields(
  fields : Array[CompositeIndexField],
  field_number_tag : UInt64,
  writer : &@protobuf.Writer,
) -> Unit raise {
  for field in fields {
    writer |> @protobuf.write_varint(field_number_tag)
    writer |> @protobuf.write_message(field)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct CreateIndexRequest {
  mut collection_id : String
  mut all_descendants : Bool
  mut fields : Array[CompositeIndexField]
}

///|
pub impl Default for CreateIndexRequest with fn default() -> CreateIndexRequest {
  CreateIndexRequest::{ collection_id: "", all_descendants: false, fields: [], }
}

///|
pub impl @protobuf.Sized for CreateIndexRequest with fn size_of(
  self : CreateIndexRequest,
) {
  let mut size = 0U
  if self.collection_id != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(self.collection_id),
    )
  }
  if self.all_descendants {
    size += @protobuf.size_of_field(2U, @protobuf.size_of(self.all_descendants))
  }
  size + composite_index_fields_size(self.fields)
}

///|
pub impl @protobuf.Read for CreateIndexRequest with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> CreateIndexRequest raise {
  let msg : CreateIndexRequest = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.collection_id = reader |> @protobuf.read_string()
      (2, _) => msg.all_descendants = reader |> @protobuf.read_bool()
      (3, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.fields.push(
          (reader |> @protobuf.read_message() : CompositeIndexField),
        )
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for CreateIndexRequest with fn write(
  self : CreateIndexRequest,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.collection_id != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.collection_id)
  }
  if self.all_descendants {
    writer |> @protobuf.write_varint(16UL)
    writer |> @protobuf.write_bool(self.all_descendants)
  }
  write_composite_index_fields(self.fields, 26UL, writer)
}

///|
#derive(Eq, Debug)
pub(all) struct CompositeIndex {
  mut name : String
  mut collection_id : String
  mut all_descendants : Bool
  mut fields : Array[CompositeIndexField]
  mut state : String
  mut ready_at_virtual_millis : Int64
}

///|
pub impl Default for CompositeIndex with fn default() -> CompositeIndex {
  CompositeIndex::{
    name: "",
    collection_id: "",
    all_descendants: false,
    fields: [],
    state: "",
    ready_at_virtual_millis: 0L,
  }
}

///|
fn composite_index_size(index : CompositeIndex) -> UInt32 {
  let mut size = 0U
  if index.name != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(index.name),
    )
  }
  if index.collection_id != "" {
    size += @protobuf.size_of_length_delimited_field(
      2U,
      @protobuf.size_of(index.collection_id),
    )
  }
  if index.all_descendants {
    size += @protobuf.size_of_field(
      3U,
      @protobuf.size_of(index.all_descendants),
    )
  }
  for field in index.fields {
    size += @protobuf.size_of_length_delimited_field(
      4U,
      @protobuf.size_of(field),
    )
  }
  if index.state != "" {
    size += @protobuf.size_of_length_delimited_field(
      5U,
      @protobuf.size_of(index.state),
    )
  }
  if index.ready_at_virtual_millis != 0L {
    size += @protobuf.size_of_field(
      6U,
      @protobuf.size_of(index.ready_at_virtual_millis),
    )
  }
  size
}

///|
pub impl @protobuf.Sized for CompositeIndex with fn size_of(
  self : CompositeIndex,
) {
  composite_index_size(self)
}

///|
pub impl @protobuf.Read for CompositeIndex with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> CompositeIndex raise {
  let msg : CompositeIndex = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @protobuf.read_string()
      (2, _) => msg.collection_id = reader |> @protobuf.read_string()
      (3, _) => msg.all_descendants = reader |> @protobuf.read_bool()
      (4, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.fields.push(
          (reader |> @protobuf.read_message() : CompositeIndexField),
        )
      (5, _) => msg.state = reader |> @protobuf.read_string()
      (6, _) => msg.ready_at_virtual_millis = reader |> @protobuf.read_int64()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for CompositeIndex with fn write(
  self : CompositeIndex,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.name != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.name)
  }
  if self.collection_id != "" {
    writer |> @protobuf.write_varint(18UL)
    writer |> @protobuf.write_string(self.collection_id)
  }
  if self.all_descendants {
    writer |> @protobuf.write_varint(24UL)
    writer |> @protobuf.write_bool(self.all_descendants)
  }
  write_composite_index_fields(self.fields, 34UL, writer)
  if self.state != "" {
    writer |> @protobuf.write_varint(42UL)
    writer |> @protobuf.write_string(self.state)
  }
  if self.ready_at_virtual_millis != 0L {
    writer |> @protobuf.write_varint(48UL)
    writer |> @protobuf.write_int64(self.ready_at_virtual_millis)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct DeleteIndexRequest {
  mut name : String
}

///|
pub impl Default for DeleteIndexRequest with fn default() -> DeleteIndexRequest {
  DeleteIndexRequest::{ name: "", }
}

///|
pub impl @protobuf.Read for DeleteIndexRequest with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> DeleteIndexRequest raise {
  let msg : DeleteIndexRequest = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for DeleteIndexRequest with fn write(
  self : DeleteIndexRequest,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.name != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.name)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct CompositeIndexList {
  mut indexes : Array[CompositeIndex]
}

///|
pub impl Default for CompositeIndexList with fn default() -> CompositeIndexList {
  CompositeIndexList::{ indexes: [], }
}

///|
pub impl @protobuf.Read for CompositeIndexList with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> CompositeIndexList raise {
  let msg : CompositeIndexList = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.indexes.push((reader |> @protobuf.read_message() : CompositeIndex))
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for CompositeIndexList with fn write(
  self : CompositeIndexList,
  writer : &@protobuf.Writer,
) -> Unit raise {
  for index in self.indexes {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_message(index)
  }
}

///|
/// Wire shape of TtlPolicy and SetTtlPolicyRequest. One policy is active per
/// terminal collection ID; field_path uses Firestore field-path syntax and may
/// name a nested timestamp field.
#derive(Eq, Debug)
pub(all) struct TtlPolicy {
  mut collection_id : String
  mut field_path : String
}

///|
pub impl Default for TtlPolicy with fn default() -> TtlPolicy {
  TtlPolicy::{ collection_id: "", field_path: "", }
}

///|
pub impl @protobuf.Sized for TtlPolicy with fn size_of(self : TtlPolicy) {
  let mut size = 0U
  if self.collection_id != "" {
    size += @protobuf.size_of_length_delimited_field(
      1U,
      @protobuf.size_of(self.collection_id),
    )
  }
  if self.field_path != "" {
    size += @protobuf.size_of_length_delimited_field(
      2U,
      @protobuf.size_of(self.field_path),
    )
  }
  size
}

///|
pub impl @protobuf.Read for TtlPolicy with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> TtlPolicy raise {
  let msg : TtlPolicy = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.collection_id = reader |> @protobuf.read_string()
      (2, _) => msg.field_path = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for TtlPolicy with fn write(
  self : TtlPolicy,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.collection_id != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.collection_id)
  }
  if self.field_path != "" {
    writer |> @protobuf.write_varint(18UL)
    writer |> @protobuf.write_string(self.field_path)
  }
}

///|
/// Wire shape of DeleteTtlPolicyRequest and GetTtlPolicyRequest.
#derive(Eq, Debug)
pub(all) struct TtlPolicyKey {
  mut collection_id : String
}

///|
pub impl Default for TtlPolicyKey with fn default() -> TtlPolicyKey {
  TtlPolicyKey::{ collection_id: "", }
}

///|
pub impl @protobuf.Read for TtlPolicyKey with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> TtlPolicyKey raise {
  let msg : TtlPolicyKey = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.collection_id = reader |> @protobuf.read_string()
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for TtlPolicyKey with fn write(
  self : TtlPolicyKey,
  writer : &@protobuf.Writer,
) -> Unit raise {
  if self.collection_id != "" {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_string(self.collection_id)
  }
}

///|
#derive(Eq, Debug)
pub(all) struct TtlPolicyList {
  mut policies : Array[TtlPolicy]
}

///|
pub impl Default for TtlPolicyList with fn default() -> TtlPolicyList {
  TtlPolicyList::{ policies: [], }
}

///|
pub impl @protobuf.Read for TtlPolicyList with fn read_with_limit(
  reader : @protobuf.LimitedReader[&@protobuf.Reader],
) -> TtlPolicyList raise {
  let msg : TtlPolicyList = Default::default()
  while (reader |> @protobuf.read_next_message_field())
        is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @protobuf.WIRE_TYPE_LENGTH_DELIMITED) =>
        msg.policies.push((reader |> @protobuf.read_message() : TtlPolicy))
      _ => reader |> @protobuf.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}

///|
pub impl @protobuf.Write for TtlPolicyList with fn write(
  self : TtlPolicyList,
  writer : &@protobuf.Writer,
) -> Unit raise {
  for policy in self.policies {
    writer |> @protobuf.write_varint(10UL)
    writer |> @protobuf.write_message(policy)
  }
}

///|
pub fn[T : @protobuf.Write] encode_control_message(message : T) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(message, writer)
  writer.to_bytes()
}

///|
pub fn[T : @protobuf.Read] decode_control_message(payload : Bytes) -> T raise {
  @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read
}

///|
pub fn production_profile_name(strict : Bool) -> String {
  if strict {
    "strict"
  } else {
    "compat"
  }
}

///|
pub fn parse_production_profile(profile : String) -> Bool raise {
  if profile == "strict" {
    true
  } else if profile == "compat" {
    false
  } else {
    raise invalid_argument("production profile must be 'compat' or 'strict'")
  }
}
