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
pub fn branch_control_path(path : String) -> Bool {
  path == create_branch_path ||
  path == delete_branch_path ||
  path == reset_branch_path ||
  path == list_branches_path ||
  path == set_strict_mode_path ||
  path == get_strict_mode_path ||
  path == set_production_profile_path ||
  path == get_production_profile_path
}

///|
/// Wire shape of both CreateBranchRequest and Branch. The response uses the
/// same first five fields plus server-populated lifecycle metadata.
#derive(Eq, Debug)
pub(all) struct BranchInfo {
  mut branch_id : String
  mut parent_branch : String
  mut seed : Int64
  mut fault_rules : Array[String]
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
fn copy_strings(values : Array[String]) -> Array[String] {
  let copied : Array[String] = []
  for value in values {
    copied.push(value)
  }
  copied
}

///|
pub fn clone_branch_info(info : BranchInfo) -> BranchInfo {
  BranchInfo::{
    branch_id: info.branch_id,
    parent_branch: info.parent_branch,
    seed: info.seed,
    fault_rules: copy_strings(info.fault_rules),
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
      (4, _) => msg.fault_rules.push(reader |> @protobuf.read_string())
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
    writer |> @protobuf.write_string(rule)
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
/// Worker-side execution for branch lifecycle and worker-local profile RPCs.
/// Router-only operations (list and branch strict-mode configuration) are
/// rejected here.
pub fn dispatch_branch_control_rpc(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
) -> Array[Bytes] raise {
  if path == create_branch_path {
    let request : BranchInfo = decode_control_message(payload)
    require_argument(
      request.branch_id == branch,
      "control RPC branch target does not match the request branch_id",
    )
    let parent = if request.parent_branch == "" {
      "main"
    } else {
      request.parent_branch
    }
    store.create_branch(branch, parent, request.seed)
    [b""]
  } else if path == delete_branch_path {
    let request : BranchKey = decode_control_message(payload)
    require_argument(
      request.branch_id == branch,
      "control RPC branch target does not match the request branch_id",
    )
    store.delete_branch(branch)
    [b""]
  } else if path == reset_branch_path {
    let request : BranchKey = decode_control_message(payload)
    require_argument(
      request.branch_id == branch,
      "control RPC branch target does not match the request branch_id",
    )
    // Internally the router sends reset as the BranchInfo wire shape so the
    // worker can re-fork from the recorded parent. Externally ResetBranchRequest
    // contains only branch_id; the router owns that registry metadata.
    let internal : BranchInfo = decode_control_message(payload)
    require_argument(
      internal.branch_id == branch,
      "control RPC branch target does not match the reset branch_id",
    )
    store.reset_branch(branch, internal.parent_branch, internal.seed)
    [b""]
  } else if path == set_production_profile_path {
    let request : ProductionProfile = decode_control_message(payload)
    store.set_production_strict(parse_production_profile(request.profile))
    let response = ProductionProfile::{
      profile: production_profile_name(store.is_production_strict()),
    }
    [encode_control_message(response)]
  } else if path == get_production_profile_path {
    let response = ProductionProfile::{
      profile: production_profile_name(store.is_production_strict()),
    }
    [encode_control_message(response)]
  } else {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "branch control RPC is implemented only on the router: " + path,
    )
  }
}
