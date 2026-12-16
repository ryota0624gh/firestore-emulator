///|
/// Production-strict profile policy: document limits, hot-write rates,
/// deterministic TTL cleanup, and explicit composite-index query planning.

///|
pub let strict_max_document_bytes : Int32 = 1048576

///|
pub let strict_hot_write_window_millis : Int64 = 1000L

///|
pub let strict_hot_write_burst : Int32 = 5

///|
pub let strict_max_document_name_bytes : Int32 = 6144

///|
pub let strict_max_field_name_bytes : Int32 = 1500

///|
pub let strict_max_value_depth : Int32 = 20

///|
pub fn utf8_byte_length(text : String) -> Int32 {
  @utf8.encode(text).length()
}

///|
pub fn validate_strict_field_name(name : String, path : String) -> Unit raise {
  if utf8_byte_length(name) > strict_max_field_name_bytes {
    raise invalid_argument("field name exceeds the production limit: " + path)
  }
  if name.length() >= 4 && name.has_prefix("__") && name.has_suffix("__") {
    raise invalid_argument(
      "field name uses the reserved __*__ production form: " + path,
    )
  }
}

///|
pub fn validate_strict_value_depth(
  value : @firestore.Value,
  depth : Int32,
  path : String,
) -> Unit raise {
  if depth > strict_max_value_depth {
    raise invalid_argument(
      "document field depth exceeds the production limit at " + path,
    )
  }
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) =>
      for item in array.values {
        validate_strict_value_depth(item, depth + 1, path + "[]")
      }
    @firestore.Value_ValueType::MapValue(map) =>
      for key, item in map.fields {
        let child_path = path + "." + key
        validate_strict_field_name(key, child_path)
        validate_strict_value_depth(item, depth + 1, child_path)
      }
    _ => ()
  }
}

///|
pub fn validate_strict_document_limits(
  strict : Bool,
  document : @firestore.Document,
) -> Unit raise {
  if !strict {
    return
  }
  if utf8_byte_length(document.name) > strict_max_document_name_bytes {
    raise invalid_argument(
      "document name exceeds the production limit: " + document.name,
    )
  }
  for field, value in document.fields {
    validate_strict_field_name(field, field)
    validate_strict_value_depth(value, 1, field)
  }
  let size = encode_document(document).length()
  if size > strict_max_document_bytes {
    raise resource_exhausted(
      "document size " +
      size.to_string() +
      " bytes exceeds the production limit of " +
      strict_max_document_bytes.to_string() +
      " bytes",
    )
  }
}

///|
pub fn recent_hot_write_times(
  values : Array[Int64],
  now_millis : Int64,
) -> Array[Int64] {
  let recent : Array[Int64] = []
  for value in values {
    if value + strict_hot_write_window_millis > now_millis {
      recent.push(value)
    }
  }
  recent
}

///|
pub fn hot_write_times_in_window(
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Array[Int64] {
  match state.hot_write_times.get(name) {
    Some(values) => recent_hot_write_times(values, now_millis)
    None => []
  }
}

///|
pub fn check_hot_document_write(
  strict : Bool,
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Unit raise {
  if !strict {
    return
  }
  if hot_write_times_in_window(state, name, now_millis).length() >=
    strict_hot_write_burst {
    raise resource_exhausted(
      "write rate for hot document exceeds the strict profile burst limit: " +
      name,
    )
  }
}

///|
pub fn record_hot_document_write(
  strict : Bool,
  state : BranchDocuments,
  name : String,
  now_millis : Int64,
) -> Unit {
  if !strict {
    return
  }
  let recent = hot_write_times_in_window(state, name, now_millis)
  recent.push(now_millis)
  state.hot_write_times[name] = recent
}

///|
pub let strict_ttl_delete_delay_millis : Int64 = 86400000L

///|
fn ttl_document_collection_id(name : String) -> String? {
  let parts = split_resource_name(name)
  if parts.length() < 2 {
    None
  } else {
    Some(parts[parts.length() - 2])
  }
}

///|
pub fn strict_ttl_expiration_millis(
  document : @firestore.Document,
  field_path : String,
) -> Int64? raise {
  match get_field(document, field_path) {
    Some(value) =>
      match value.value_type {
        @firestore.Value_ValueType::TimestampValue(timestamp) =>
          Some(timestamp_unix_millis(timestamp))
        _ => None
      }
    None => None
  }
}

///|
fn sorted_ttl_document_names(state : BranchDocuments) -> Array[String] {
  let names = state.documents.keys().collect()
  names.sort_by(compare_plain_strings)
  names
}

///|
/// Firestore TTL deletion is asynchronous in production. Documents are eligible
/// only when their terminal collection ID has an explicit emulator-local TTL
/// policy and the configured timestamp field is present. The deterministic
/// cleanup scan uses canonical document-name order and deletes after the
/// documented 24 hour production upper bound on the branch virtual clock.
pub fn cleanup_strict_ttl_documents(
  strict : Bool,
  state : BranchDocuments,
  now_millis : Int64,
) -> Unit raise {
  if !strict {
    return
  }
  let expired : Array[String] = []
  for name in sorted_ttl_document_names(state) {
    let document = state.documents[name]
    match ttl_document_collection_id(name) {
      Some(collection_id) =>
        match state.ttl_policies.get(collection_id) {
          Some(field_path) =>
            match strict_ttl_expiration_millis(document, field_path) {
              Some(expiration) => {
                let delete_at = if expiration >
                  @int64.MAX_VALUE - strict_ttl_delete_delay_millis {
                  @int64.MAX_VALUE
                } else {
                  expiration + strict_ttl_delete_delay_millis
                }
                if delete_at <= now_millis {
                  expired.push(name)
                }
              }
              None => ()
            }
          None => ()
        }
      None => ()
    }
  }
  if expired.length() == 0 {
    return
  }
  materialize_copy_on_write(state)
  for name in expired {
    if state.documents.get(name) is Some(_) {
      state.documents.remove(name)
      record_document_revision(state, name, None, now_millis)
    }
  }
}

///|
pub let strict_composite_index_build_millis : Int64 = 5000L

///|
/// Copy index definitions into a newly created branch and start their
/// deterministic build anew on that branch clock. Branch inheritance is an
/// emulator-local copy operation rather than a production Firestore concept;
/// rebuilding avoids depending on the parent branch clock, which is not part of
/// the immutable document baseline and would make replay sensitive to unrelated
/// parent virtual-time advances.
pub fn inherit_composite_indexes(
  indexes : Map[String, CompositeIndexState],
  child_clock_millis : Int64,
) -> Map[String, CompositeIndexState] {
  let inherited : Map[String, CompositeIndexState] = Map([])
  for name, index in indexes {
    inherited[name] = CompositeIndexState::{
      collection_id: index.collection_id,
      all_descendants: index.all_descendants,
      fields: clone_index_fields(index.fields),
      ready_millis: child_clock_millis + strict_composite_index_build_millis,
    }
  }
  inherited
}

///|
pub fn push_unique_string(values : Array[String], value : String) -> Unit {
  for existing in values {
    if existing == value {
      return
    }
  }
  values.push(value)
}

///|
pub(all) struct QueryIndexTerms {
  equality_fields : Array[String]
  array_contains_fields : Array[String]
}

///|
pub fn collect_query_index_terms(
  filter : @firestore.StructuredQuery_Filter,
  terms : QueryIndexTerms,
) -> Unit {
  match filter.filter_type {
    @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(composite) =>
      for child in composite.filters {
        collect_query_index_terms(child, terms)
      }
    @firestore.StructuredQuery_Filter_FilterType::FieldFilter(field_filter) =>
      match field_filter.field {
        Some(field) =>
          if field.field_path != "__name__" {
            match field_filter.op {
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL =>
                push_unique_string(terms.equality_fields, field.field_path)
              @firestore.StructuredQuery_FieldFilter_Operator::IN =>
                push_unique_string(terms.equality_fields, field.field_path)
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS =>
                push_unique_string(
                  terms.array_contains_fields,
                  field.field_path,
                )
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY =>
                push_unique_string(
                  terms.array_contains_fields,
                  field.field_path,
                )
              _ => ()
            }
          }
        None => ()
      }
    @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(unary_filter) =>
      match unary_filter.operand_type {
        @firestore.StructuredQuery_UnaryFilter_OperandType::Field(field) =>
          if field.field_path != "__name__" {
            match unary_filter.op {
              @firestore.StructuredQuery_UnaryFilter_Operator::IS_NAN =>
                push_unique_string(terms.equality_fields, field.field_path)
              @firestore.StructuredQuery_UnaryFilter_Operator::IS_NULL =>
                push_unique_string(terms.equality_fields, field.field_path)
              _ => ()
            }
          }
        @firestore.StructuredQuery_UnaryFilter_OperandType::NotSet => ()
      }
    @firestore.StructuredQuery_Filter_FilterType::NotSet => ()
  }
}

///|
pub(all) struct StrictQueryIndexShape {
  fields : Array[CompositeIndexField]
  array_contains_count : Int32
  ordered_count : Int32
}

///|
pub fn strict_query_index_field_present(
  fields : Array[CompositeIndexField],
  field_path : String,
) -> Bool {
  for field in fields {
    if field.field_path == field_path {
      return true
    }
  }
  false
}

///|
pub fn push_strict_query_index_field(
  fields : Array[CompositeIndexField],
  field_path : String,
  descending : Bool,
  array_contains : Bool,
) -> Bool {
  if strict_query_index_field_present(fields, field_path) {
    return false
  }
  fields.push(CompositeIndexField::{ field_path, descending, array_contains, })
  true
}

///|
pub fn strict_query_terms_contain(
  fields : Array[String],
  field_path : String,
) -> Bool {
  for field in fields {
    if field == field_path {
      return true
    }
  }
  false
}

///|
/// Build the deterministic normalized index shape for a query. Equality-like
/// fields come first in lexical order, then the array-contains field, then the
/// effective non-name ordering (including implicit inequality ordering). The
/// exact production index-planning algorithm is intentionally out of scope;
/// this shape is the emulator-local contract accepted by CreateIndex.
pub fn strict_query_index_shape(
  query : @firestore.StructuredQuery,
  orders : Array[QueryOrderSpec],
) -> StrictQueryIndexShape {
  let terms = QueryIndexTerms::{
    equality_fields: [],
    array_contains_fields: [],
  }
  match query.where_ {
    Some(filter) => collect_query_index_terms(filter, terms)
    None => ()
  }
  terms.equality_fields.sort_by(compare_resource_names)
  terms.array_contains_fields.sort_by(compare_resource_names)
  let fields : Array[CompositeIndexField] = []
  for field_path in terms.equality_fields {
    ignore(push_strict_query_index_field(fields, field_path, false, false))
  }
  let mut array_contains_count = 0
  for field_path in terms.array_contains_fields {
    if push_strict_query_index_field(fields, field_path, false, true) {
      array_contains_count += 1
    }
  }
  let mut ordered_count = 0
  for order in orders {
    if order.field_path == "__name__" ||
      strict_query_terms_contain(terms.equality_fields, order.field_path) ||
      strict_query_terms_contain(terms.array_contains_fields, order.field_path) {
      continue
    }
    if push_strict_query_index_field(
        fields,
        order.field_path,
        order.descending,
        false,
      ) {
      ordered_count += 1
    }
  }
  StrictQueryIndexShape::{ fields, array_contains_count, ordered_count, }
}

///|
pub fn strict_query_requires_explicit_index(
  selector : @firestore.StructuredQuery_CollectionSelector,
  shape : StrictQueryIndexShape,
) -> Bool {
  if shape.fields.length() == 0 {
    return false
  }
  // Automatic single-field indexes are collection-scoped. A collection-group
  // query with any field constraint or ordering therefore needs an explicit
  // index even when that index has only one field.
  if selector.all_descendants {
    return true
  }
  if shape.fields.length() <= 1 {
    return false
  }
  // Equality-only conjunctions can be served by single-field index merging in
  // this emulator-local model. Any array-contains or ordered/range component
  // combined with another indexed component requires an explicit index.
  shape.array_contains_count > 0 || shape.ordered_count > 0
}

///|
/// The strict profile uses explicit index definitions instead of the original
/// on-demand approximation. A strict query that needs an index never creates
/// one implicitly: it fails until CreateIndex has registered the exact
/// emulator-local shape and the deterministic virtual-time build has finished.
pub fn enforce_strict_composite_index(
  production_strict : Bool,
  composite_indexes : Map[String, CompositeIndexState],
  selector : @firestore.StructuredQuery_CollectionSelector,
  query : @firestore.StructuredQuery,
  orders : Array[QueryOrderSpec],
  now_millis : Int64,
) -> Unit raise {
  if !production_strict {
    return
  }
  let shape = strict_query_index_shape(query, orders)
  if !strict_query_requires_explicit_index(selector, shape) {
    return
  }
  let key = composite_index_key(
    selector.collection_id,
    selector.all_descendants,
    shape.fields,
  )
  match composite_indexes.get(key) {
    Some(index) =>
      if index.ready_millis > now_millis {
        raise failed_precondition(
          "the required composite index is still building in the strict profile",
        )
      }
    None =>
      raise failed_precondition(
        "the query requires an explicit composite index in the strict profile: " +
        key,
      )
  }
}
