///|
using @store {
  type BranchInfo,
  type BranchKey,
  type BranchList,
  type CompositeIndex,
  type CompositeIndexField,
  type CompositeIndexList,
  type CreateIndexRequest,
  type DeleteIndexRequest,
  type OperationLog,
  type PitrConfig,
  type ProductionProfile,
  type StrictMode,
  type TtlPolicy,
  type TtlPolicyKey,
  type TtlPolicyList,
  batch_get_documents_path,
  begin_transaction_path,
  commit_path,
  create_branch_path,
  create_document_path,
  create_index_path,
  decode_control_message,
  delete_branch_path,
  delete_document_path,
  delete_index_path,
  encode_control_message,
  double_value,
  get_document_path,
  get_pitr_config_path,
  get_production_profile_path,
  get_strict_mode_path,
  get_ttl_policy_path,
  integer_value,
  list_branches_path,
  list_documents_path,
  list_indexes_path,
  list_ttl_policies_path,
  listen_stream_path,
  reset_branch_path,
  rollback_path,
  run_query_path,
  set_pitr_config_path,
  set_production_profile_path,
  set_strict_mode_path,
  set_ttl_policy_path,
  string_value,
  timestamp_from_unix_millis,
  update_document_path,
  write_stream_path,
  array_value,
  map_value,
}

///|
using @simulation {
  advance_virtual_clock_path,
  debug_echo_path,
  get_branch_state_path,
  get_main_replication_state_path,
  get_operation_log_path,
  replay_operation_log_path,
}

///|
using @seed {
  export_main_path,
  read_official_seed_export,
  bool_firestore_value,
  bytes_firestore_value,
  geo_firestore_value,
  null_firestore_value,
  reference_firestore_value,
  timestamp_firestore_value,
}

///|
using @simulation_types {simulation_initial_clock_millis}

///|
using @simulation_state {decode_operation_log, encode_operation_log}

///|
using @strict {
  strict_composite_index_build_millis,
  strict_max_document_bytes,
  strict_ttl_delete_delay_millis,
}

///|
using @control_wire {type BranchFaultRule}
