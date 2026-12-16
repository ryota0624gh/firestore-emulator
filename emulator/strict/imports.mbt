///|
using @firestore_wire {
  compare_plain_strings,
  compare_resource_names,
  encode_document,
  failed_precondition,
  get_field,
  invalid_argument,
  resource_exhausted,
  split_resource_name,
  timestamp_unix_millis,
}

///|
using @control_wire {type CompositeIndexField, clone_index_fields}

///|
using @store_internal {
  type BranchDocuments,
  type CompositeIndexState,
  type QueryOrderSpec,
  composite_index_key,
  materialize_copy_on_write,
  record_document_revision,
}
