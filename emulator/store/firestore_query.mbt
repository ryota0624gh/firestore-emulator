///|
/// StructuredQuery evaluation for CORE-004 RunQuery.

///|
priv struct QueryOrderSpec {
  field_path : String
  descending : Bool
}

///|
priv struct QueryEntry {
  document : @firestore.Document
  keys : Array[@firestore.Value]
}

///|
priv struct QuerySnapshotEntry {
  name : String
  document : @firestore.Document
}

///|
let query_scan_chunk : Int32 = 128

///|
fn reference_value(name : String) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::ReferenceValue(name)
  value
}

///|
fn compare_bool(left : Bool, right : Bool) -> Int32 {
  if left == right {
    0
  } else if !left {
    -1
  } else {
    1
  }
}

///|
fn compare_int_double(left : Int64, right : Double) -> Int32 {
  if right.is_nan() {
    return 1
  }
  let exact_double_limit = 9007199254740992L
  if left >= -exact_double_limit && left <= exact_double_limit {
    return 0 - right.total_compare(left.to_double())
  }
  if left >= 0L {
    if right < exact_double_limit.to_double() {
      return 1
    }
    if right >= 9223372036854775808.0 {
      return -1
    }
    return compare_int64(left, right.to_int64())
  }
  if right > -exact_double_limit.to_double() {
    return -1
  }
  if right < -9223372036854775808.0 {
    return 1
  }
  compare_int64(left, right.to_int64())
}

///|
fn compare_numbers(left : @firestore.Value, right : @firestore.Value) -> Int32 {
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::IntegerValue(left_value),
      @firestore.Value_ValueType::IntegerValue(right_value),
    ) => compare_int64(left_value, right_value)
    (
      @firestore.Value_ValueType::IntegerValue(left_value),
      @firestore.Value_ValueType::DoubleValue(right_value),
    ) => compare_int_double(left_value, right_value)
    (
      @firestore.Value_ValueType::DoubleValue(left_value),
      @firestore.Value_ValueType::IntegerValue(right_value),
    ) => -compare_int_double(right_value, left_value)
    (
      @firestore.Value_ValueType::DoubleValue(left_value),
      @firestore.Value_ValueType::DoubleValue(right_value),
    ) => left_value.total_compare(right_value)
    _ => 0
  }
}

///|
fn compare_timestamps(
  left : @wellknown.Timestamp,
  right : @wellknown.Timestamp,
) -> Int32 {
  let seconds = compare_int64(left.seconds, right.seconds)
  if seconds != 0 {
    return seconds
  }
  compare_int32(left.nanos, right.nanos)
}

///|
fn compare_reference_names(left : String, right : String) -> Int32 {
  let left_parts = split_resource_name(left)
  let right_parts = split_resource_name(right)
  let shared = if left_parts.length() < right_parts.length() {
    left_parts.length()
  } else {
    right_parts.length()
  }
  for i in 0..<shared {
    let compared = compare_resource_names(left_parts[i], right_parts[i])
    if compared != 0 {
      return compared
    }
  }
  compare_int32(left_parts.length(), right_parts.length())
}

///|
fn value_type_rank(value : @firestore.Value) -> Int32 {
  match value.value_type {
    @firestore.Value_ValueType::NullValue(_) => 0
    @firestore.Value_ValueType::BooleanValue(_) => 1
    @firestore.Value_ValueType::IntegerValue(_) => 2
    @firestore.Value_ValueType::DoubleValue(_) => 2
    @firestore.Value_ValueType::TimestampValue(_) => 3
    @firestore.Value_ValueType::StringValue(_) => 4
    @firestore.Value_ValueType::BytesValue(_) => 5
    @firestore.Value_ValueType::ReferenceValue(_) => 6
    @firestore.Value_ValueType::GeoPointValue(_) => 7
    @firestore.Value_ValueType::ArrayValue(_) => 8
    @firestore.Value_ValueType::MapValue(_) => 9
    _ => 10
  }
}

///|
fn sorted_map_keys(fields : Map[String, @firestore.Value]) -> Array[String] {
  let keys : Array[String] = []
  for key, _value in fields {
    keys.push(key)
  }
  keys.sort_by(compare_resource_names)
  keys
}

///|
fn compare_values(left : @firestore.Value, right : @firestore.Value) -> Int32 {
  let left_rank = value_type_rank(left)
  let right_rank = value_type_rank(right)
  if left_rank != right_rank {
    return compare_int32(left_rank, right_rank)
  }
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::IntegerValue(_),
      @firestore.Value_ValueType::IntegerValue(_),
    ) => compare_numbers(left, right)
    (
      @firestore.Value_ValueType::IntegerValue(_),
      @firestore.Value_ValueType::DoubleValue(_),
    ) => compare_numbers(left, right)
    (
      @firestore.Value_ValueType::DoubleValue(_),
      @firestore.Value_ValueType::IntegerValue(_),
    ) => compare_numbers(left, right)
    (
      @firestore.Value_ValueType::DoubleValue(_),
      @firestore.Value_ValueType::DoubleValue(_),
    ) => compare_numbers(left, right)
    (
      @firestore.Value_ValueType::BooleanValue(left_value),
      @firestore.Value_ValueType::BooleanValue(right_value),
    ) => compare_bool(left_value, right_value)
    (
      @firestore.Value_ValueType::TimestampValue(left_value),
      @firestore.Value_ValueType::TimestampValue(right_value),
    ) => compare_timestamps(left_value, right_value)
    (
      @firestore.Value_ValueType::StringValue(left_value),
      @firestore.Value_ValueType::StringValue(right_value),
    ) => compare_resource_names(left_value, right_value)
    (
      @firestore.Value_ValueType::BytesValue(left_value),
      @firestore.Value_ValueType::BytesValue(right_value),
    ) => compare_bytes(left_value, right_value)
    (
      @firestore.Value_ValueType::ReferenceValue(left_value),
      @firestore.Value_ValueType::ReferenceValue(right_value),
    ) => compare_reference_names(left_value, right_value)
    (
      @firestore.Value_ValueType::GeoPointValue(left_value),
      @firestore.Value_ValueType::GeoPointValue(right_value),
    ) => {
      let latitude = if left_value.latitude < right_value.latitude {
        -1
      } else if left_value.latitude > right_value.latitude {
        1
      } else {
        0
      }
      if latitude != 0 {
        return latitude
      }
      if left_value.longitude < right_value.longitude {
        -1
      } else if left_value.longitude > right_value.longitude {
        1
      } else {
        0
      }
    }
    (
      @firestore.Value_ValueType::ArrayValue(left_value),
      @firestore.Value_ValueType::ArrayValue(right_value),
    ) => {
      let shared = if left_value.values.length() < right_value.values.length() {
        left_value.values.length()
      } else {
        right_value.values.length()
      }
      for i in 0..<shared {
        let compared = compare_values(
          left_value.values[i],
          right_value.values[i],
        )
        if compared != 0 {
          return compared
        }
      }
      compare_int32(left_value.values.length(), right_value.values.length())
    }
    (
      @firestore.Value_ValueType::MapValue(left_value),
      @firestore.Value_ValueType::MapValue(right_value),
    ) => {
      let left_keys = sorted_map_keys(left_value.fields)
      let right_keys = sorted_map_keys(right_value.fields)
      let shared = if left_keys.length() < right_keys.length() {
        left_keys.length()
      } else {
        right_keys.length()
      }
      for i in 0..<shared {
        let key_compare = compare_resource_names(left_keys[i], right_keys[i])
        if key_compare != 0 {
          return key_compare
        }
        let value_compare = compare_values(
          left_value.fields[left_keys[i]],
          right_value.fields[right_keys[i]],
        )
        if value_compare != 0 {
          return value_compare
        }
      }
      compare_int32(left_keys.length(), right_keys.length())
    }
    _ => 0
  }
}

///|
fn query_field_value(
  document : @firestore.Document,
  field_path : String,
) -> @firestore.Value? raise {
  if field_path == "__name__" {
    return Some(reference_value(document.name))
  }
  get_field(document, field_path)
}

///|
fn validate_query_field_path(path : String) -> Unit raise {
  if path == "__name__" {
    return
  }
  ignore(parse_field_path(path))
}

///|
fn validate_external_query_value(value : @firestore.Value) -> Unit raise {
  match value.value_type {
    @firestore.Value_ValueType::NullValue(_) => ()
    @firestore.Value_ValueType::BooleanValue(_) => ()
    @firestore.Value_ValueType::IntegerValue(_) => ()
    @firestore.Value_ValueType::DoubleValue(_) => ()
    @firestore.Value_ValueType::TimestampValue(_) => ()
    @firestore.Value_ValueType::StringValue(_) => ()
    @firestore.Value_ValueType::BytesValue(_) => ()
    @firestore.Value_ValueType::ReferenceValue(name) =>
      validate_document_name(name)
    @firestore.Value_ValueType::GeoPointValue(_) => ()
    @firestore.Value_ValueType::ArrayValue(array) =>
      for item in array.values {
        validate_external_query_value(item)
      }
    @firestore.Value_ValueType::MapValue(map) =>
      for _key, item in map.fields {
        validate_external_query_value(item)
      }
    _ =>
      raise invalid_argument(
        "query values must be concrete Firestore document values",
      )
  }
}

///|
fn array_operand(
  value : @firestore.Value,
  operator : String,
) -> @firestore.ArrayValue raise {
  match value.value_type {
    @firestore.Value_ValueType::ArrayValue(array) => {
      require_argument(
        array.values.length() > 0,
        operator + " requires a non-empty ArrayValue",
      )
      array
    }
    _ => raise invalid_argument(operator + " requires an ArrayValue operand")
  }
}

///|
fn same_comparison_type(
  left : @firestore.Value,
  right : @firestore.Value,
) -> Bool {
  let numeric = match left.value_type {
    @firestore.Value_ValueType::IntegerValue(_) => true
    @firestore.Value_ValueType::DoubleValue(_) => true
    _ => false
  }
  if numeric {
    return match right.value_type {
      @firestore.Value_ValueType::IntegerValue(_) => true
      @firestore.Value_ValueType::DoubleValue(_) => true
      _ => false
    }
  }
  value_type_rank(left) == value_type_rank(right)
}

///|
fn is_nan_value(value : @firestore.Value) -> Bool {
  match value.value_type {
    @firestore.Value_ValueType::DoubleValue(double) => double.is_nan()
    _ => false
  }
}

///|
/// Equality used by query operators. Scalar NaN and Null equality never
/// matches; arrays and maps compare structurally, including their elements.
fn query_value_equal(left : @firestore.Value, right : @firestore.Value) -> Bool {
  match (left.value_type, right.value_type) {
    (
      @firestore.Value_ValueType::ArrayValue(_),
      @firestore.Value_ValueType::ArrayValue(_),
    ) => value_equal(left, right)
    (
      @firestore.Value_ValueType::MapValue(_),
      @firestore.Value_ValueType::MapValue(_),
    ) => value_equal(left, right)
    (@firestore.Value_ValueType::NullValue(_), _) => false
    (_, @firestore.Value_ValueType::NullValue(_)) => false
    (
      @firestore.Value_ValueType::IntegerValue(_),
      @firestore.Value_ValueType::IntegerValue(_),
    ) => compare_numbers(left, right) == 0
    (
      @firestore.Value_ValueType::IntegerValue(_),
      @firestore.Value_ValueType::DoubleValue(_),
    ) => !is_nan_value(right) && compare_numbers(left, right) == 0
    (
      @firestore.Value_ValueType::DoubleValue(_),
      @firestore.Value_ValueType::IntegerValue(_),
    ) => !is_nan_value(left) && compare_numbers(left, right) == 0
    (
      @firestore.Value_ValueType::DoubleValue(_),
      @firestore.Value_ValueType::DoubleValue(_),
    ) =>
      !is_nan_value(left) &&
      !is_nan_value(right) &&
      compare_numbers(left, right) == 0
    (left_type, right_type) => left_type == right_type
  }
}

///|
fn query_array_contains(
  values : Array[@firestore.Value],
  needle : @firestore.Value,
) -> Bool {
  for value in values {
    if query_value_equal(value, needle) {
      return true
    }
  }
  false
}

///|
fn comparison_is_unmatchable(
  left : @firestore.Value,
  right : @firestore.Value,
) -> Bool {
  is_nan_value(left) ||
  is_nan_value(right) ||
  left.value_type is @firestore.Value_ValueType::NullValue(_) ||
  right.value_type is @firestore.Value_ValueType::NullValue(_)
}

///|
fn eval_field_filter(
  document : @firestore.Document,
  filter : @firestore.StructuredQuery_FieldFilter,
) -> Bool raise {
  let field = match filter.field {
    Some(value) => value
    None => raise invalid_argument("field filter field is required")
  }
  let operand = match filter.value {
    Some(value) => value
    None => raise invalid_argument("field filter value is required")
  }
  let actual = match query_field_value(document, field.field_path) {
    Some(value) => value
    None => return false
  }
  match filter.op {
    @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN =>
      same_comparison_type(actual, operand) &&
      !comparison_is_unmatchable(actual, operand) &&
      compare_values(actual, operand) < 0
    @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL =>
      same_comparison_type(actual, operand) &&
      !comparison_is_unmatchable(actual, operand) &&
      compare_values(actual, operand) <= 0
    @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN =>
      same_comparison_type(actual, operand) &&
      !comparison_is_unmatchable(actual, operand) &&
      compare_values(actual, operand) > 0
    @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL =>
      same_comparison_type(actual, operand) &&
      !comparison_is_unmatchable(actual, operand) &&
      compare_values(actual, operand) >= 0
    @firestore.StructuredQuery_FieldFilter_Operator::EQUAL =>
      same_comparison_type(actual, operand) &&
      query_value_equal(actual, operand)
    @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL =>
      !(actual.value_type is @firestore.Value_ValueType::NullValue(_)) &&
      !(operand.value_type is @firestore.Value_ValueType::NullValue(_)) &&
      !query_value_equal(actual, operand)
    @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS =>
      match actual.value_type {
        @firestore.Value_ValueType::ArrayValue(array) =>
          query_array_contains(array.values, operand)
        _ => false
      }
    @firestore.StructuredQuery_FieldFilter_Operator::IN => {
      let choices = array_operand(operand, "IN")
      let mut matched = false
      for choice in choices.values {
        if query_value_equal(actual, choice) {
          matched = true
          break
        }
      }
      matched
    }
    @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY => {
      let choices = array_operand(operand, "ARRAY_CONTAINS_ANY")
      match actual.value_type {
        @firestore.Value_ValueType::ArrayValue(array) => {
          let mut matched = false
          for choice in choices.values {
            if query_array_contains(array.values, choice) {
              matched = true
              break
            }
          }
          matched
        }
        _ => false
      }
    }
    @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN => {
      let choices = array_operand(operand, "NOT_IN")
      if actual.value_type is @firestore.Value_ValueType::NullValue(_) {
        return false
      }
      let mut excluded = false
      for choice in choices.values {
        if choice.value_type is @firestore.Value_ValueType::NullValue(_) {
          return false
        }
        if query_value_equal(actual, choice) {
          excluded = true
          break
        }
      }
      !excluded
    }
    _ => raise invalid_argument("field filter operator is required")
  }
}

///|
fn eval_unary_filter(
  document : @firestore.Document,
  filter : @firestore.StructuredQuery_UnaryFilter,
) -> Bool raise {
  let field = match filter.operand_type {
    @firestore.StructuredQuery_UnaryFilter_OperandType::Field(value) => value
    @firestore.StructuredQuery_UnaryFilter_OperandType::NotSet =>
      raise invalid_argument("unary filter field is required")
  }
  let actual = match query_field_value(document, field.field_path) {
    Some(value) => value
    None => return false
  }
  match filter.op {
    @firestore.StructuredQuery_UnaryFilter_Operator::IS_NAN =>
      match actual.value_type {
        @firestore.Value_ValueType::DoubleValue(value) => value.is_nan()
        _ => false
      }
    @firestore.StructuredQuery_UnaryFilter_Operator::IS_NULL =>
      actual.value_type is @firestore.Value_ValueType::NullValue(_)
    @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN =>
      match actual.value_type {
        @firestore.Value_ValueType::DoubleValue(value) => !value.is_nan()
        @firestore.Value_ValueType::NullValue(_) => false
        _ => true
      }
    @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL =>
      !(actual.value_type is @firestore.Value_ValueType::NullValue(_))
    _ => raise invalid_argument("unary filter operator is required")
  }
}

///|
fn eval_query_filter(
  document : @firestore.Document,
  filter : @firestore.StructuredQuery_Filter,
) -> Bool raise {
  match filter.filter_type {
    @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(composite) => {
      require_argument(
        composite.filters.length() > 0,
        "composite filter must contain at least one filter",
      )
      match composite.op {
        @firestore.StructuredQuery_CompositeFilter_Operator::AND => {
          for child in composite.filters {
            if !eval_query_filter(document, child) {
              return false
            }
          }
          true
        }
        @firestore.StructuredQuery_CompositeFilter_Operator::OR => {
          for child in composite.filters {
            if eval_query_filter(document, child) {
              return true
            }
          }
          false
        }
        _ => raise invalid_argument("composite filter operator is required")
      }
    }
    @firestore.StructuredQuery_Filter_FilterType::FieldFilter(field_filter) =>
      eval_field_filter(document, field_filter)
    @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(unary_filter) =>
      eval_unary_filter(document, unary_filter)
    @firestore.StructuredQuery_Filter_FilterType::NotSet =>
      raise invalid_argument("query filter type is required")
  }
}

///|
fn push_unique_string(values : Array[String], value : String) -> Unit {
  for existing in values {
    if existing == value {
      return
    }
  }
  values.push(value)
}

///|
priv struct QueryCombinationTotals {
  mut not_like_count : Int32
  mut has_not_in : Bool
  mut has_in : Bool
  mut has_array_contains_any : Bool
  mut has_or : Bool
}

///|
fn collect_query_combination_constraints(
  filter : @firestore.StructuredQuery_Filter,
  totals : QueryCombinationTotals,
) -> Int32 raise {
  match filter.filter_type {
    @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(composite) =>
      match composite.op {
        @firestore.StructuredQuery_CompositeFilter_Operator::AND => {
          let mut array_contains = 0
          for child in composite.filters {
            array_contains += collect_query_combination_constraints(
              child, totals,
            )
          }
          array_contains
        }
        @firestore.StructuredQuery_CompositeFilter_Operator::OR => {
          totals.has_or = true
          let mut array_contains = 0
          for child in composite.filters {
            let child_array_contains = collect_query_combination_constraints(
              child, totals,
            )
            if child_array_contains > array_contains {
              array_contains = child_array_contains
            }
          }
          array_contains
        }
        _ => raise invalid_argument("composite filter operator is required")
      }
    @firestore.StructuredQuery_Filter_FilterType::FieldFilter(field_filter) =>
      match field_filter.op {
        @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS => 1
        @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY => {
          totals.has_array_contains_any = true
          1
        }
        @firestore.StructuredQuery_FieldFilter_Operator::IN => {
          totals.has_in = true
          0
        }
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN => {
          totals.has_not_in = true
          totals.not_like_count += 1
          0
        }
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL => {
          totals.not_like_count += 1
          0
        }
        _ => 0
      }
    @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(unary_filter) => {
      match unary_filter.op {
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN =>
          totals.not_like_count += 1
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL =>
          totals.not_like_count += 1
        _ => ()
      }
      0
    }
    @firestore.StructuredQuery_Filter_FilterType::NotSet =>
      raise invalid_argument("query filter type is required")
  }
}

///|
fn validate_query_combination_constraints(
  filter : @firestore.StructuredQuery_Filter,
) -> Unit raise {
  let totals = QueryCombinationTotals::{
    not_like_count: 0,
    has_not_in: false,
    has_in: false,
    has_array_contains_any: false,
    has_or: false,
  }
  let max_array_contains = collect_query_combination_constraints(filter, totals)
  if totals.not_like_count > 1 {
    raise invalid_argument(
      "Only a single 'NOT_EQUAL', 'NOT_IN', 'IS_NOT_NAN', or 'IS_NOT_NULL' filter allowed per query.",
    )
  }
  if totals.has_not_in &&
    (totals.has_in || totals.has_array_contains_any || totals.has_or) {
    raise invalid_argument(
      "'NOT_IN' cannot be used in the same query with 'IN', 'ARRAY_CONTAINS_ANY' or 'OR'.",
    )
  }
  if max_array_contains > 1 {
    raise failed_precondition(
      "Only a single array-contains clause is allowed in a query",
    )
  }
}

///|
fn validate_query_filter_and_collect_inequalities(
  filter : @firestore.StructuredQuery_Filter,
  inequality_fields : Array[String],
  database_name : String,
) -> Unit raise {
  match filter.filter_type {
    @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(composite) => {
      require_argument(
        composite.filters.length() > 0,
        "composite filter must contain at least one filter",
      )
      match composite.op {
        @firestore.StructuredQuery_CompositeFilter_Operator::AND => ()
        @firestore.StructuredQuery_CompositeFilter_Operator::OR => ()
        _ => raise invalid_argument("composite filter operator is required")
      }
      for child in composite.filters {
        validate_query_filter_and_collect_inequalities(
          child, inequality_fields, database_name,
        )
      }
    }
    @firestore.StructuredQuery_Filter_FilterType::FieldFilter(field_filter) => {
      let field = match field_filter.field {
        Some(value) => value
        None => raise invalid_argument("field filter field is required")
      }
      validate_query_field_path(field.field_path)
      let operand = match field_filter.value {
        Some(value) => value
        None => raise invalid_argument("field filter value is required")
      }
      validate_external_query_value(operand)
      match field_filter.op {
        @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN => ()
        @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL =>
          ()
        @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN => ()
        @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL =>
          ()
        @firestore.StructuredQuery_FieldFilter_Operator::EQUAL => ()
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL => ()
        @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS => ()
        @firestore.StructuredQuery_FieldFilter_Operator::IN => {
          let choices = array_operand(operand, "IN")
          require_argument(
            choices.values.length() <= 30,
            "IN supports at most 30 comparison values",
          )
        }
        @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY => {
          let choices = array_operand(operand, "ARRAY_CONTAINS_ANY")
          require_argument(
            choices.values.length() <= 30,
            "ARRAY_CONTAINS_ANY supports at most 30 comparison values",
          )
        }
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN => {
          let choices = array_operand(operand, "NOT_IN")
          require_argument(
            choices.values.length() <= 10,
            "NOT_IN supports at most 10 comparison values",
          )
        }
        _ => raise invalid_argument("field filter operator is required")
      }
      if field.field_path == "__name__" {
        match field_filter.op {
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS =>
            raise invalid_argument("__name__ does not support ARRAY_CONTAINS")
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY =>
            raise invalid_argument(
              "__name__ does not support ARRAY_CONTAINS_ANY",
            )
          @firestore.StructuredQuery_FieldFilter_Operator::IN => {
            let choices = array_operand(operand, "IN")
            for choice in choices.values {
              match choice.value_type {
                @firestore.Value_ValueType::ReferenceValue(name) =>
                  require_argument(
                    database_name_of_document(name) == database_name,
                    "__name__ operands must reference the queried database",
                  )
                _ =>
                  raise invalid_argument("__name__ operands must be references")
              }
            }
          }
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN => {
            let choices = array_operand(operand, "NOT_IN")
            for choice in choices.values {
              match choice.value_type {
                @firestore.Value_ValueType::ReferenceValue(name) =>
                  require_argument(
                    database_name_of_document(name) == database_name,
                    "__name__ operands must reference the queried database",
                  )
                _ =>
                  raise invalid_argument("__name__ operands must be references")
              }
            }
          }
          _ =>
            match operand.value_type {
              @firestore.Value_ValueType::ReferenceValue(name) =>
                require_argument(
                  database_name_of_document(name) == database_name,
                  "__name__ operands must reference the queried database",
                )
              _ =>
                raise invalid_argument("__name__ operands must be references")
            }
        }
      }
      match field_filter.op {
        @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN =>
          push_unique_string(inequality_fields, field.field_path)
        _ => ()
      }
    }
    @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(unary_filter) => {
      let field = match unary_filter.operand_type {
        @firestore.StructuredQuery_UnaryFilter_OperandType::Field(value) =>
          value
        @firestore.StructuredQuery_UnaryFilter_OperandType::NotSet =>
          raise invalid_argument("unary filter field is required")
      }
      validate_query_field_path(field.field_path)
      if field.field_path == "__name__" {
        raise invalid_argument("__name__ does not support unary filters")
      }
      match unary_filter.op {
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NAN => ()
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NULL => ()
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN =>
          push_unique_string(inequality_fields, field.field_path)
        @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL =>
          push_unique_string(inequality_fields, field.field_path)
        _ => raise invalid_argument("unary filter operator is required")
      }
    }
    @firestore.StructuredQuery_Filter_FilterType::NotSet =>
      raise invalid_argument("query filter type is required")
  }
}

///|
priv struct QueryIndexTerms {
  equality_fields : Array[String]
  array_contains_fields : Array[String]
}

///|
fn collect_query_index_terms(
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
priv struct StrictQueryIndexShape {
  fields : Array[CompositeIndexField]
  array_contains_count : Int32
  ordered_count : Int32
}

///|
fn strict_query_index_field_present(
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
fn push_strict_query_index_field(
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
fn strict_query_terms_contain(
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
fn strict_query_index_shape(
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
fn strict_query_requires_explicit_index(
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
let strict_composite_index_build_millis : Int64 = 5000L

///|
/// STRICT-001-followup uses explicit index definitions instead of the original
/// on-demand approximation. A strict query that needs an index never creates
/// one implicitly: it fails until CreateIndex has registered the exact
/// emulator-local shape and the deterministic virtual-time build has finished.
fn DocumentStore::enforce_strict_composite_index(
  self : DocumentStore,
  branch : String,
  selector : @firestore.StructuredQuery_CollectionSelector,
  query : @firestore.StructuredQuery,
  orders : Array[QueryOrderSpec],
  now_millis : Int64,
) -> Unit raise {
  if !self.production_strict {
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
  let state = self.branch(branch)
  match state.composite_indexes.get(key) {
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

///|
fn database_name_of_parent(parent : String) -> String {
  let parts = split_resource_name(parent)
  if parts.length() < 4 {
    return ""
  }
  parts[0] + "/" + parts[1] + "/" + parts[2] + "/" + parts[3]
}

///|
fn validate_cursor(
  cursor : @firestore.Cursor?,
  orders : Array[QueryOrderSpec],
  name : String,
  database_name : String,
) -> Unit raise {
  match cursor {
    Some(value) => {
      require_argument(
        value.values.length() <= orders.length(),
        name + " cursor has more values than the query ordering",
      )
      for i in 0..<value.values.length() {
        let item = value.values[i]
        validate_external_query_value(item)
        if orders[i].field_path == "__name__" {
          match item.value_type {
            @firestore.Value_ValueType::ReferenceValue(reference_name) =>
              require_argument(
                database_name_of_document(reference_name) == database_name,
                name +
                " cursor for __name__ must reference the queried database",
              )
            _ =>
              raise invalid_argument(
                name + " cursor for __name__ must use references",
              )
          }
        }
      }
    }
    None => ()
  }
}

///|
fn explicit_order_field(
  order : @firestore.StructuredQuery_Order,
) -> String raise {
  let field = match order.field {
    Some(value) => value
    None => raise invalid_argument("orderBy field is required")
  }
  validate_query_field_path(field.field_path)
  field.field_path
}

///|
fn build_query_orders(
  query : @firestore.StructuredQuery,
  inequality_fields : Array[String],
) -> Array[QueryOrderSpec] raise {
  let orders : Array[QueryOrderSpec] = []
  let explicit_fields : Array[String] = []
  for order in query.order_by {
    match order.direction {
      @firestore.StructuredQuery_Direction::ASCENDING => ()
      @firestore.StructuredQuery_Direction::DESCENDING => ()
      @firestore.StructuredQuery_Direction::DIRECTION_UNSPECIFIED => ()
      @firestore.StructuredQuery_Direction::Unknown(_) =>
        raise invalid_argument("orderBy direction is not supported")
    }
    let field_path = explicit_order_field(order)
    for existing in explicit_fields {
      if existing == field_path {
        raise invalid_argument(
          "orderBy contains a duplicate field: " + field_path,
        )
      }
    }
    explicit_fields.push(field_path)
    orders.push(QueryOrderSpec::{
      field_path,
      descending: order.direction ==
      @firestore.StructuredQuery_Direction::DESCENDING,
    })
  }
  inequality_fields.sort_by(compare_resource_names)
  let fallback_direction_descending = if orders.length() == 0 {
    false
  } else {
    orders[orders.length() - 1].descending
  }
  for field_path in inequality_fields {
    let mut present = false
    for existing in explicit_fields {
      if existing == field_path {
        present = true
        break
      }
    }
    if !present {
      explicit_fields.push(field_path)
      orders.push(QueryOrderSpec::{
        field_path,
        descending: fallback_direction_descending,
      })
    }
  }
  let mut has_name = false
  for order in orders {
    if order.field_path == "__name__" {
      has_name = true
      break
    }
  }
  if !has_name {
    let descending = if orders.length() == 0 {
      false
    } else {
      orders[orders.length() - 1].descending
    }
    orders.push(QueryOrderSpec::{ field_path: "__name__", descending, })
  }
  orders
}

///|
fn compare_query_entries(
  left : QueryEntry,
  right : QueryEntry,
  orders : Array[QueryOrderSpec],
) -> Int32 {
  for i in 0..<orders.length() {
    let mut compared = compare_values(left.keys[i], right.keys[i])
    if orders[i].descending {
      compared = -compared
    }
    if compared != 0 {
      return compared
    }
  }
  0
}

///|
fn compare_entry_cursor_prefix(
  entry : QueryEntry,
  cursor : @firestore.Cursor,
  orders : Array[QueryOrderSpec],
) -> Int32 {
  for i in 0..<cursor.values.length() {
    let mut compared = compare_values(entry.keys[i], cursor.values[i])
    if orders[i].descending {
      compared = -compared
    }
    if compared != 0 {
      return compared
    }
  }
  0
}

///|
fn entry_after_start_cursor(
  entry : QueryEntry,
  cursor : @firestore.Cursor?,
  orders : Array[QueryOrderSpec],
) -> Bool {
  match cursor {
    None => true
    Some(value) => {
      let compared = compare_entry_cursor_prefix(entry, value, orders)
      if value.before {
        compared >= 0
      } else {
        compared > 0
      }
    }
  }
}

///|
fn entry_before_end_cursor(
  entry : QueryEntry,
  cursor : @firestore.Cursor?,
  orders : Array[QueryOrderSpec],
) -> Bool {
  match cursor {
    None => true
    Some(value) => {
      let compared = compare_entry_cursor_prefix(entry, value, orders)
      if value.before {
        compared < 0
      } else {
        compared <= 0
      }
    }
  }
}

///|
fn parts_have_prefix(parts : Array[String], prefix : Array[String]) -> Bool {
  if parts.length() < prefix.length() {
    return false
  }
  for i in 0..<prefix.length() {
    if parts[i] != prefix[i] {
      return false
    }
  }
  true
}

///|
fn document_matches_collection(
  name : String,
  parent_parts : Array[String],
  selector : @firestore.StructuredQuery_CollectionSelector,
) -> Bool {
  let parts = split_resource_name(name)
  if parts.length() < parent_parts.length() + 2 ||
    !parts_have_prefix(parts, parent_parts) {
    return false
  }
  if parts[parts.length() - 2] != selector.collection_id {
    return false
  }
  if selector.all_descendants {
    true
  } else {
    parts.length() == parent_parts.length() + 2
  }
}

///|
fn make_query_entry(
  document : @firestore.Document,
  orders : Array[QueryOrderSpec],
) -> QueryEntry? raise {
  let keys : Array[@firestore.Value] = []
  for order in orders {
    match query_field_value(document, order.field_path) {
      Some(value) => keys.push(value)
      None =>
        if order.field_path == "__name__" {
          keys.push(reference_value(document.name))
        } else {
          return None
        }
    }
  }
  Some(QueryEntry::{ document, keys, })
}

///|
fn projection_mask(
  projection : @firestore.StructuredQuery_Projection?,
) -> @firestore.DocumentMask? raise {
  match projection {
    None => None
    Some(select) => {
      if select.fields.length() == 0 {
        return None
      }
      let mask : @firestore.DocumentMask = Default::default()
      for field in select.fields {
        validate_query_field_path(field.field_path)
        if field.field_path != "__name__" {
          mask.field_paths.push(field.field_path)
        }
      }
      Some(mask)
    }
  }
}

///|
fn clone_structured_query(
  query : @firestore.StructuredQuery,
) -> @firestore.StructuredQuery raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(query, writer)
  let decoded : @firestore.StructuredQuery = @protobuf.BytesReader::from_bytes(
      writer.to_bytes(),
    )
    |> @protobuf.Read::read
  decoded
}

///|
fn make_transaction_query_read(
  parent : String,
  selector : @firestore.StructuredQuery_CollectionSelector,
  query : @firestore.StructuredQuery,
  orders : Array[QueryOrderSpec],
) -> TransactionQueryRead raise {
  let selector_copy : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector_copy.collection_id = selector.collection_id
  selector_copy.all_descendants = selector.all_descendants
  TransactionQueryRead::{
    parent_parts: split_resource_name(parent),
    selector: selector_copy,
    query: clone_structured_query(query),
    orders: orders.copy(),
  }
}

///|
fn run_query_new_transaction_options(
  options : @firestore.TransactionOptions,
) -> @firestore.TransactionOptions {
  match options.mode {
    @firestore.TransactionOptions_Mode::NotSet => {
      // RunQuery.new_transaction defaults to read-only, unlike
      // BeginTransaction which defaults to read-write.
      let read_only : @firestore.TransactionOptions_ReadOnly = Default::default()
      let defaulted : @firestore.TransactionOptions = Default::default()
      defaulted.mode = @firestore.TransactionOptions_Mode::ReadOnly(read_only)
      defaulted
    }
    _ => options
  }
}

///|
pub async fn DocumentStore::run_query(
  self : DocumentStore,
  branch : String,
  request : @firestore.RunQueryRequest,
  now_millis : Int64,
) -> Array[@firestore.RunQueryResponse] {
  validate_parent_name(request.parent)
  let database_name = database_name_of_parent(request.parent)
  if request.explain_options is Some(_) {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "RunQuery explain options are outside CORE-004 scope",
    )
  }
  let query = match request.query_type {
    @firestore.RunQueryRequest_QueryType::StructuredQuery(value) => value
    @firestore.RunQueryRequest_QueryType::NotSet =>
      raise invalid_argument("RunQueryRequest.structured_query is required")
  }
  require_argument(
    query.from.length() == 1,
    "StructuredQuery.from must contain exactly one collection selector",
  )
  if query.find_nearest is Some(_) {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "find_nearest vector queries are outside CORE-004 scope",
    )
  }
  require_argument(
    query.offset >= 0,
    "StructuredQuery.offset must not be negative",
  )
  let limit = match query.limit {
    Some(value) => {
      require_argument(
        value.value >= 0,
        "StructuredQuery.limit must not be negative",
      )
      Some(value.value.to_int())
    }
    None => None
  }
  let selector = query.from[0]
  validate_collection_id(selector.collection_id)
  let inequality_fields : Array[String] = []
  match query.where_ {
    Some(filter) => {
      validate_query_filter_and_collect_inequalities(
        filter, inequality_fields, database_name,
      )
      validate_query_combination_constraints(filter)
    }
    None => ()
  }
  let orders = build_query_orders(query, inequality_fields)
  match query.start_at {
    Some(cursor) => {
      require_argument(
        cursor.values.length() == 0 || query.order_by.length() > 0,
        "start_at requires an explicit orderBy",
      )
      require_argument(
        cursor.values.length() <= query.order_by.length(),
        "start_at cursor has more values than the explicit orderBy",
      )
    }
    None => ()
  }
  match query.end_at {
    Some(cursor) => {
      require_argument(
        cursor.values.length() == 0 || query.order_by.length() > 0,
        "end_at requires an explicit orderBy",
      )
      require_argument(
        cursor.values.length() <= query.order_by.length(),
        "end_at cursor has more values than the explicit orderBy",
      )
    }
    None => ()
  }
  validate_cursor(query.start_at, orders, "start_at", database_name)
  validate_cursor(query.end_at, orders, "end_at", database_name)
  self.enforce_strict_composite_index(
    branch, selector, query, orders, now_millis,
  )
  let mask = projection_mask(query.select)
  let state = self.branch(branch)
  let mut transaction : TransactionState? = None
  let mut response_transaction = b""
  let mut read_time = timestamp_from_unix_millis(now_millis)
  let documents = match request.consistency_selector {
    @firestore.RunQueryRequest_ConsistencySelector::NotSet => state.documents
    @firestore.RunQueryRequest_ConsistencySelector::ReadTime(requested) => {
      validate_read_time(state, requested)
      read_time = requested
      snapshot_at_read_time(state, requested)
    }
    @firestore.RunQueryRequest_ConsistencySelector::Transaction(token) => {
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        token,
        Some(now_millis),
      )
      require_transaction_database(active_transaction, database_name)
      transaction = Some(active_transaction)
      read_time = active_transaction.snapshot_time
      snapshot
    }
    @firestore.RunQueryRequest_ConsistencySelector::NewTransaction(options) => {
      let begin_request : @firestore.BeginTransactionRequest = Default::default()
      begin_request.database = database_name
      begin_request.options = Some(run_query_new_transaction_options(options))
      let begun = self.begin_transaction(branch, begin_request, now_millis)
      let (snapshot, active_transaction) = self.transaction_snapshot(
        branch,
        begun.transaction,
        Some(now_millis),
      )
      transaction = Some(active_transaction)
      response_transaction = begun.transaction
      read_time = active_transaction.snapshot_time
      snapshot
    }
  }
  let parent_parts = split_resource_name(request.parent)
  let snapshot : Array[QuerySnapshotEntry] = []
  for name, document in documents {
    snapshot.push(QuerySnapshotEntry::{ name, document, })
  }
  let entries : Array[QueryEntry] = []
  let mut scanned = 0
  for item in snapshot {
    scanned += 1
    if scanned % query_scan_chunk == 0 {
      @async.sleep(0)
    }
    if !document_matches_collection(item.name, parent_parts, selector) {
      continue
    }
    let document = clone_document(item.document)
    let matches = match query.where_ {
      Some(filter) => eval_query_filter(document, filter)
      None => true
    }
    if !matches {
      continue
    }
    match make_query_entry(document, orders) {
      Some(entry) => entries.push(entry)
      None => ()
    }
  }
  match transaction {
    Some(active_transaction) =>
      active_transaction.query_reads.push(
        make_transaction_query_read(request.parent, selector, query, orders),
      )
    None => ()
  }
  entries.sort_by((left, right) => compare_query_entries(left, right, orders))
  let responses : Array[@firestore.RunQueryResponse] = []
  if response_transaction.length() > 0 {
    let first : @firestore.RunQueryResponse = Default::default()
    first.transaction = response_transaction
    responses.push(first)
  }
  let mut skipped = 0
  let mut emitted = 0
  for entry in entries {
    if !entry_after_start_cursor(entry, query.start_at, orders) ||
      !entry_before_end_cursor(entry, query.end_at, orders) {
      continue
    }
    if skipped < query.offset {
      skipped += 1
      continue
    }
    match limit {
      Some(maximum) => if emitted >= maximum { break }
      None => ()
    }
    match transaction {
      Some(active_transaction) =>
        active_transaction.read_names[entry.document.name] = true
      None => ()
    }
    let response : @firestore.RunQueryResponse = Default::default()
    response.document = Some(apply_read_mask(entry.document, mask))
    response.read_time = Some(read_time)
    if emitted == 0 && skipped > 0 {
      response.skipped_results = skipped
    }
    responses.push(response)
    emitted += 1
    if emitted % query_scan_chunk == 0 {
      @async.sleep(0)
    }
  }
  if emitted == 0 {
    let response : @firestore.RunQueryResponse = Default::default()
    response.read_time = Some(read_time)
    responses.push(response)
  }
  responses[responses.length() - 1].continuation_selector = @firestore.RunQueryResponse_ContinuationSelector::Done(
    true,
  )
  responses
}
