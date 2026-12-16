///|
using @store {
  type CompositeIndexState,
  type DocumentStore,
  clone_document,
  clone_index_fields,
  composite_index_key,
  sorted_string_keys,
  timestamp_from_unix_millis,
  validate_composite_index_definition,
  validate_ttl_policy_definition,
  split_resource_name,
  normalize_document_fields,
  validate_document_name,
  string_value,
  record_document_revision,
  map_value,
  integer_value,
  frozen_main_error,
  double_value,
  compare_plain_strings,
  array_value,
}

///|
using @control_wire {type CompositeIndexField}
