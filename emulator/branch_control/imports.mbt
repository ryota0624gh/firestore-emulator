///|
using @store {type DocumentStore, require_argument}

///|
using @control_wire {
  type BranchInfo,
  type BranchKey,
  type CreateIndexRequest,
  type DeleteIndexRequest,
  type PitrConfig,
  type ProductionProfile,
  create_branch_path,
  create_index_path,
  decode_control_message,
  delete_branch_path,
  delete_index_path,
  encode_control_message,
  get_pitr_config_path,
  get_production_profile_path,
  list_indexes_path,
  parse_branch_fault_rules,
  parse_production_profile,
  production_profile_name,
  reset_branch_path,
  set_pitr_config_path,
  set_production_profile_path,
}
