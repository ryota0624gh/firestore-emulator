///|
/// Worker-local branch-control RPC dispatch.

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
    store.create_branch_with_fault_rules(
      branch,
      parent,
      request.seed,
      parse_branch_fault_rules(branch, request.fault_rules),
    )
    [b""]
  } else if path == delete_branch_path {
    let request : BranchKey = decode_control_message(payload)
    require_argument(
      request.branch_id == branch,
      "control RPC branch target does not match the request branch_id",
    )
    store.delete_branch_allow_missing(branch)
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
    store.reset_branch_with_fault_rules_allow_missing(
      branch,
      internal.parent_branch,
      internal.seed,
      parse_branch_fault_rules(branch, internal.fault_rules),
    )
    [b""]
  } else if path == create_index_path {
    let request : CreateIndexRequest = decode_control_message(payload)
    let response = store.create_index(branch, request)
    [encode_control_message(response)]
  } else if path == delete_index_path {
    let request : DeleteIndexRequest = decode_control_message(payload)
    store.delete_index(branch, request)
    [b""]
  } else if path == list_indexes_path {
    let response = store.list_indexes(branch)
    [encode_control_message(response)]
  } else if path == set_ttl_policy_path {
    let request : TtlPolicy = decode_control_message(payload)
    let response = store.set_ttl_policy(branch, request)
    [encode_control_message(response)]
  } else if path == delete_ttl_policy_path {
    let request : TtlPolicyKey = decode_control_message(payload)
    store.delete_ttl_policy(branch, request)
    [b""]
  } else if path == get_ttl_policy_path {
    let request : TtlPolicyKey = decode_control_message(payload)
    let response = store.get_ttl_policy(branch, request)
    [encode_control_message(response)]
  } else if path == list_ttl_policies_path {
    let response = store.list_ttl_policies(branch)
    [encode_control_message(response)]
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
  } else if path == set_pitr_config_path {
    let request : PitrConfig = decode_control_message(payload)
    store.set_pitr_enabled(request.enabled)
    let response = PitrConfig::{ enabled: store.is_pitr_enabled(), }
    [encode_control_message(response)]
  } else if path == get_pitr_config_path {
    let response = PitrConfig::{ enabled: store.is_pitr_enabled(), }
    [encode_control_message(response)]
  } else {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "branch control RPC is implemented only on the router: " + path,
    )
  }
}
