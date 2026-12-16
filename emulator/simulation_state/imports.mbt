///|
using @store_internal {
  type BranchDocuments,
  type CompositeIndexState,
  type DocumentRevision,
}

///|
using @simulation_types {
  type OperationLog,
  type OperationLogBaselineKind,
  type OperationLogEntry,
  simulation_initial_clock_millis,
}

///|
using @firestore_wire {
  array_value,
  clone_value,
  compare_bytes,
  encode_document,
  invalid_argument,
  map_value,
  parse_field_path,
  require_argument,
  validate_collection_id,
}

///|
using @control_wire {type CompositeIndexField}

///|
using @fault {type FaultRule, fault_initial_hits, fault_rng_state_from_seed}

///|
using @strict {inherit_composite_indexes}
