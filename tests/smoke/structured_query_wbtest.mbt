///|
fn structured_query_parent() -> String {
  "projects/demo/databases/(default)/documents"
}

///|
fn structured_query_boolean(value : Bool) -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::BooleanValue(value)
  result
}

///|
fn structured_query_null() -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::NullValue(
    @wellknown.NullValue::NULL_VALUE,
  )
  result
}

///|
fn structured_query_array_value(
  values : Array[@firestore.Value],
) -> @firestore.Value {
  let array : @firestore.ArrayValue = Default::default()
  array.values = values
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::ArrayValue(array)
  result
}

///|
fn structured_query_strings(values : Array[String]) -> Array[@firestore.Value] {
  let result : Array[@firestore.Value] = []
  for value in values {
    result.push(string_value(value))
  }
  result
}

///|
fn structured_query_write_document(
  store : DocumentStore,
  branch : String,
  document : @firestore.Document,
) -> Unit raise {
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(document)
  ignore(store.update_document(branch, update, 1000L))
}

///|
fn structured_query_put_user(
  store : DocumentStore,
  branch : String,
  id : String,
  age : Int64,
  tags : Array[String],
  active : Bool,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_parent() + "/users/" + id
  document.fields["displayName"] = string_value(id)
  document.fields["age"] = integer_value(age)
  document.fields["tags"] = structured_query_array_value(
    structured_query_strings(tags),
  )
  document.fields["active"] = structured_query_boolean(active)
  if id == "alice" || id == "carol" {
    document.fields["state"] = structured_query_null()
  }
  structured_query_write_document(store, branch, document)
}

///|
fn structured_query_seed_users(
  store : DocumentStore,
  branch : String,
) -> Unit raise {
  structured_query_put_user(store, branch, "alice", 30L, ["x", "y"], true)
  structured_query_put_user(store, branch, "bob", 20L, ["x"], false)
  structured_query_put_user(store, branch, "carol", 30L, ["z"], true)
  structured_query_put_user(store, branch, "dave", 40L, [], false)
  let missing_age : @firestore.Document = Default::default()
  missing_age.name = structured_query_parent() + "/users/noage"
  missing_age.fields["displayName"] = string_value("noage")
  structured_query_write_document(store, branch, missing_age)
}

///|
fn structured_query_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn structured_query_field_filter(
  path : String,
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  value : @firestore.Value,
) -> @firestore.StructuredQuery_Filter {
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(structured_query_field_reference(path))
  field_filter.op = op
  field_filter.value = Some(value)
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  filter
}

///|
fn structured_query_unary_filter(
  path : String,
  op : @firestore.StructuredQuery_UnaryFilter_Operator,
) -> @firestore.StructuredQuery_Filter {
  let unary : @firestore.StructuredQuery_UnaryFilter = Default::default()
  unary.op = op
  unary.operand_type = @firestore.StructuredQuery_UnaryFilter_OperandType::Field(
    structured_query_field_reference(path),
  )
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(
    unary,
  )
  filter
}

///|
fn structured_query_composite_filter(
  op : @firestore.StructuredQuery_CompositeFilter_Operator,
  filters : Array[@firestore.StructuredQuery_Filter],
) -> @firestore.StructuredQuery_Filter {
  let composite : @firestore.StructuredQuery_CompositeFilter = Default::default()
  composite.op = op
  composite.filters = filters
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(
    composite,
  )
  filter
}

///|
fn structured_query_query(collection_id : String) -> @firestore.StructuredQuery {
  let query : @firestore.StructuredQuery = Default::default()
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = collection_id
  query.from.push(selector)
  query
}

///|
fn structured_query_run_request(
  query : @firestore.StructuredQuery,
) -> @firestore.RunQueryRequest {
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = structured_query_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn structured_query_order(
  path : String,
  direction : @firestore.StructuredQuery_Direction,
) -> @firestore.StructuredQuery_Order {
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(structured_query_field_reference(path))
  order.direction = direction
  order
}

///|
fn structured_query_cursor(
  before : Bool,
  values : Array[@firestore.Value],
) -> @firestore.Cursor {
  let cursor : @firestore.Cursor = Default::default()
  cursor.before = before
  cursor.values = values
  cursor
}

///|
fn structured_query_names(
  responses : Array[@firestore.RunQueryResponse],
) -> Array[String] {
  let names : Array[String] = []
  for response in responses {
    match response.document {
      Some(document) => names.push(document.name)
      None => ()
    }
  }
  names
}

///|
fn structured_query_user_name(id : String) -> String {
  structured_query_parent() + "/users/" + id
}

///|
async test "run query filters orders offsets limits and projects documents" {
  let store = DocumentStore::new()
  structured_query_seed_users(store, "branch-a")
  let query = structured_query_query("users")
  query.where_ = Some(
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  )
  query.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::DESCENDING,
    ),
  )
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let projection : @firestore.StructuredQuery_Projection = Default::default()
  projection.fields.push(structured_query_field_reference("displayName"))
  query.select = Some(projection)

  let responses = store.run_query(
    "branch-a",
    structured_query_run_request(query),
    5000L,
  )
  assert_eq(structured_query_names(responses), [
    structured_query_user_name("carol"),
    structured_query_user_name("alice"),
  ])
  assert_eq(responses[0].skipped_results, 1)
  assert_eq(responses[1].skipped_results, 0)
  assert_eq(responses[0].read_time, Some(timestamp_from_unix_millis(5000L)))
  match responses[0].document {
    Some(document) => {
      assert_eq(document.fields.length(), 1)
      assert_eq(document.fields["displayName"], string_value("carol"))
    }
    None => fail("first query response did not contain a document")
  }
}

///|
async test "run query composite in array contains and not-in operators" {
  let store = DocumentStore::new()
  structured_query_seed_users(store, "branch-a")

  let and_query = structured_query_query("users")
  and_query.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_field_filter(
          "age",
          @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
          integer_value(20L),
        ),
        structured_query_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
      ],
    ),
  )
  let and_responses = store.run_query(
    "branch-a",
    structured_query_run_request(and_query),
    5000L,
  )
  assert_eq(structured_query_names(and_responses), [
    structured_query_user_name("bob"),
    structured_query_user_name("alice"),
  ])

  let in_query = structured_query_query("users")
  in_query.where_ = Some(
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::IN,
      structured_query_array_value([integer_value(20L), integer_value(30L)]),
    ),
  )
  let in_responses = store.run_query(
    "branch-a",
    structured_query_run_request(in_query),
    5000L,
  )
  assert_eq(structured_query_names(in_responses), [
    structured_query_user_name("alice"),
    structured_query_user_name("bob"),
    structured_query_user_name("carol"),
  ])

  let any_query = structured_query_query("users")
  any_query.where_ = Some(
    structured_query_field_filter(
      "tags",
      @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
      structured_query_array_value([string_value("x"), string_value("z")]),
    ),
  )
  let any_responses = store.run_query(
    "branch-a",
    structured_query_run_request(any_query),
    5000L,
  )
  assert_eq(structured_query_names(any_responses), [
    structured_query_user_name("alice"),
    structured_query_user_name("bob"),
    structured_query_user_name("carol"),
  ])

  let not_in_query = structured_query_query("users")
  not_in_query.where_ = Some(
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
      structured_query_array_value([integer_value(20L)]),
    ),
  )
  let not_in_responses = store.run_query(
    "branch-a",
    structured_query_run_request(not_in_query),
    5000L,
  )
  assert_eq(structured_query_names(not_in_responses), [
    structured_query_user_name("alice"),
    structured_query_user_name("carol"),
    structured_query_user_name("dave"),
  ])
}

///|
async test "run query unary null filters and empty result response" {
  let store = DocumentStore::new()
  structured_query_seed_users(store, "branch-a")
  let null_query = structured_query_query("users")
  null_query.where_ = Some(
    structured_query_unary_filter(
      "state",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NULL,
    ),
  )
  let null_responses = store.run_query(
    "branch-a",
    structured_query_run_request(null_query),
    5000L,
  )
  assert_eq(structured_query_names(null_responses), [
    structured_query_user_name("alice"),
    structured_query_user_name("carol"),
  ])

  let not_null_query = structured_query_query("users")
  not_null_query.where_ = Some(
    structured_query_unary_filter(
      "active",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL,
    ),
  )
  let not_null_responses = store.run_query(
    "branch-a",
    structured_query_run_request(not_null_query),
    5000L,
  )
  assert_eq(structured_query_names(not_null_responses).length(), 4)

  let empty_query = structured_query_query("missing_collection")
  let empty_responses = store.run_query(
    "branch-a",
    structured_query_run_request(empty_query),
    6000L,
  )
  assert_eq(empty_responses.length(), 1)
  assert_true(empty_responses[0].document is None)
  assert_eq(
    empty_responses[0].read_time,
    Some(timestamp_from_unix_millis(6000L)),
  )
}

///|
async test "run query start and end cursors use ordering prefixes" {
  let store = DocumentStore::new()
  structured_query_seed_users(store, "branch-a")
  let base_query = structured_query_query("users")
  base_query.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )

  let start_at = base_query
  start_at.start_at = Some(structured_query_cursor(true, [integer_value(30L)]))
  let start_at_responses = store.run_query(
    "branch-a",
    structured_query_run_request(start_at),
    5000L,
  )
  assert_eq(structured_query_names(start_at_responses), [
    structured_query_user_name("alice"),
    structured_query_user_name("carol"),
    structured_query_user_name("dave"),
  ])

  let start_after = structured_query_query("users")
  start_after.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  start_after.start_at = Some(
    structured_query_cursor(false, [integer_value(30L)]),
  )
  let start_after_responses = store.run_query(
    "branch-a",
    structured_query_run_request(start_after),
    5000L,
  )
  assert_eq(structured_query_names(start_after_responses), [
    structured_query_user_name("dave"),
  ])

  let end_at = structured_query_query("users")
  end_at.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  end_at.end_at = Some(structured_query_cursor(false, [integer_value(30L)]))
  let end_at_responses = store.run_query(
    "branch-a",
    structured_query_run_request(end_at),
    5000L,
  )
  assert_eq(structured_query_names(end_at_responses), [
    structured_query_user_name("bob"),
    structured_query_user_name("alice"),
    structured_query_user_name("carol"),
  ])

  let end_before = structured_query_query("users")
  end_before.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  end_before.end_at = Some(structured_query_cursor(true, [integer_value(30L)]))
  let end_before_responses = store.run_query(
    "branch-a",
    structured_query_run_request(end_before),
    5000L,
  )
  assert_eq(structured_query_names(end_before_responses), [
    structured_query_user_name("bob"),
  ])
}

///|
fn structured_query_put_post(
  store : DocumentStore,
  branch : String,
  user_id : String,
  post_id : String,
  title : String,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_user_name(user_id) + "/posts/" + post_id
  document.fields["title"] = string_value(title)
  structured_query_write_document(store, branch, document)
}

///|
async test "run query supports direct collections and collection groups" {
  let store = DocumentStore::new()
  structured_query_put_post(store, "branch-a", "alice", "p1", "a1")
  structured_query_put_post(store, "branch-a", "alice", "p2", "a2")
  structured_query_put_post(store, "branch-a", "bob", "p1", "b1")
  structured_query_put_post(store, "branch-a", "u-a", "p1", "ua")
  structured_query_put_post(store, "branch-a", "u-a!", "p1", "uabang")

  let direct_query = structured_query_query("posts")
  let direct_request = structured_query_run_request(direct_query)
  direct_request.parent = structured_query_user_name("alice")
  let direct_responses = store.run_query("branch-a", direct_request, 5000L)
  assert_eq(structured_query_names(direct_responses).length(), 2)

  let group_query = structured_query_query("posts")
  group_query.from[0].all_descendants = true
  let group_responses = store.run_query(
    "branch-a",
    structured_query_run_request(group_query),
    5000L,
  )
  assert_eq(structured_query_names(group_responses), [
    structured_query_user_name("alice") + "/posts/p1",
    structured_query_user_name("alice") + "/posts/p2",
    structured_query_user_name("bob") + "/posts/p1",
    structured_query_user_name("u-a") + "/posts/p1",
    structured_query_user_name("u-a!") + "/posts/p1",
  ])
}

///|
async test "run query scans large collections in chunks" {
  let store = DocumentStore::new()
  for i in 0..<300 {
    structured_query_put_user(
      store,
      "branch-a",
      "user-" + i.to_string(),
      i.to_int64(),
      [],
      true,
    )
  }
  let query = structured_query_query("users")
  query.where_ = Some(
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(290L),
    ),
  )
  let responses = store.run_query(
    "branch-a",
    structured_query_run_request(query),
    5000L,
  )
  assert_eq(responses.length(), 10)
}

///|
fn structured_query_put_value(
  store : DocumentStore,
  branch : String,
  collection : String,
  id : String,
  field : String,
  value : @firestore.Value,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = structured_query_parent() + "/" + collection + "/" + id
  document.fields[field] = value
  structured_query_write_document(store, branch, document)
}

///|
async test "run query uses Firestore scalar comparison semantics" {
  let store = DocumentStore::new()
  let nan = double_value(0.0 / 0.0)
  structured_query_put_value(
    store,
    "branch-a",
    "values",
    "null",
    "val",
    structured_query_null(),
  )
  structured_query_put_value(store, "branch-a", "values", "nan", "val", nan)
  structured_query_put_value(
    store,
    "branch-a",
    "values",
    "bool",
    "val",
    structured_query_boolean(false),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "values",
    "negone",
    "val",
    integer_value(-1L),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "values",
    "zero",
    "val",
    double_value(0.0),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "values",
    "bignum",
    "val",
    integer_value(9007199254740993L),
  )

  let less_than_zero = structured_query_query("values")
  less_than_zero.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      integer_value(0L),
    ),
  )
  let negative_responses = store.run_query(
    "branch-a",
    structured_query_run_request(less_than_zero),
    5000L,
  )
  assert_eq(structured_query_names(negative_responses), [
    structured_query_parent() + "/values/negone",
  ])

  let cross_type = structured_query_query("values")
  cross_type.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      string_value("zz"),
    ),
  )
  let cross_type_responses = store.run_query(
    "branch-a",
    structured_query_run_request(cross_type),
    5000L,
  )
  assert_eq(structured_query_names(cross_type_responses), [])

  let equal_nan = structured_query_query("values")
  equal_nan.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      nan,
    ),
  )
  let equal_nan_responses = store.run_query(
    "branch-a",
    structured_query_run_request(equal_nan),
    5000L,
  )
  assert_eq(structured_query_names(equal_nan_responses), [])

  let not_equal_nan = structured_query_query("values")
  not_equal_nan.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL,
      nan,
    ),
  )
  let not_equal_nan_responses = store.run_query(
    "branch-a",
    structured_query_run_request(not_equal_nan),
    5000L,
  )
  assert_eq(structured_query_names(not_equal_nan_responses), [
    structured_query_parent() + "/values/bool",
    structured_query_parent() + "/values/nan",
    structured_query_parent() + "/values/negone",
    structured_query_parent() + "/values/zero",
    structured_query_parent() + "/values/bignum",
  ])

  let equal_null = structured_query_query("values")
  equal_null.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      structured_query_null(),
    ),
  )
  let equal_null_responses = store.run_query(
    "branch-a",
    structured_query_run_request(equal_null),
    5000L,
  )
  assert_eq(structured_query_names(equal_null_responses), [])

  let not_nan = structured_query_query("values")
  not_nan.where_ = Some(
    structured_query_unary_filter(
      "val",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN,
    ),
  )
  let not_nan_responses = store.run_query(
    "branch-a",
    structured_query_run_request(not_nan),
    5000L,
  )
  assert_eq(structured_query_names(not_nan_responses), [
    structured_query_parent() + "/values/bool",
    structured_query_parent() + "/values/negone",
    structured_query_parent() + "/values/zero",
    structured_query_parent() + "/values/bignum",
  ])

  let precise_boundary = structured_query_query("values")
  precise_boundary.where_ = Some(
    structured_query_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN,
      double_value(9007199254740992.0),
    ),
  )
  let precise_responses = store.run_query(
    "branch-a",
    structured_query_run_request(precise_boundary),
    5000L,
  )
  assert_eq(structured_query_names(precise_responses), [
    structured_query_parent() + "/values/bignum",
  ])
}

///|
async test "run query orders unicode strings and scopes collections by database" {
  let store = DocumentStore::new()
  structured_query_put_value(
    store,
    "branch-a",
    "unicode",
    "zascii",
    "val",
    string_value("z"),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "unicode",
    "cjk",
    "val",
    string_value("中"),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "unicode",
    "bmpmax",
    "val",
    string_value("\u{ffff}"),
  )
  structured_query_put_value(
    store,
    "branch-a",
    "unicode",
    "emoji",
    "val",
    string_value("😀"),
  )
  let unicode_query = structured_query_query("unicode")
  unicode_query.order_by.push(
    structured_query_order(
      "val",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  let unicode_responses = store.run_query(
    "branch-a",
    structured_query_run_request(unicode_query),
    5000L,
  )
  assert_eq(structured_query_names(unicode_responses), [
    structured_query_parent() + "/unicode/zascii",
    structured_query_parent() + "/unicode/cjk",
    structured_query_parent() + "/unicode/bmpmax",
    structured_query_parent() + "/unicode/emoji",
  ])

  let other_project : @firestore.Document = Default::default()
  other_project.name = "projects/other/databases/(default)/documents/users/shared"
  other_project.fields["displayName"] = string_value("other")
  structured_query_write_document(store, "branch-a", other_project)
  let demo_user : @firestore.Document = Default::default()
  demo_user.name = structured_query_parent() + "/users/shared"
  demo_user.fields["displayName"] = string_value("demo")
  structured_query_write_document(store, "branch-a", demo_user)
  let user_responses = store.run_query(
    "branch-a",
    structured_query_run_request(structured_query_query("users")),
    5000L,
  )
  assert_eq(structured_query_names(user_responses), [
    structured_query_parent() + "/users/shared",
  ])

  let dotted : @firestore.Document = Default::default()
  dotted.name = structured_query_parent() + "/nested/n1"
  dotted.fields["weird.name"] = string_value("n1")
  structured_query_write_document(store, "branch-a", dotted)
  let dotted_query = structured_query_query("nested")
  dotted_query.where_ = Some(
    structured_query_field_filter(
      "`weird.name`",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("n1"),
    ),
  )
  let dotted_responses = store.run_query(
    "branch-a",
    structured_query_run_request(dotted_query),
    5000L,
  )
  assert_eq(structured_query_names(dotted_responses), [
    structured_query_parent() + "/nested/n1",
  ])
}

///|
async test "run query validates name cursors and marks the final response done" {
  let store = DocumentStore::new()
  structured_query_seed_users(store, "branch-a")
  let bob_reference = reference_value(structured_query_user_name("bob"))

  let no_order = structured_query_query("users")
  no_order.start_at = Some(structured_query_cursor(true, [bob_reference]))
  let no_order_failed = try {
    ignore(
      store.run_query("branch-a", structured_query_run_request(no_order), 5000L),
    )
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(no_order_failed)

  let implicit_name_cursor = structured_query_query("users")
  implicit_name_cursor.order_by.push(
    structured_query_order(
      "age",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  implicit_name_cursor.start_at = Some(
    structured_query_cursor(true, [integer_value(20L), bob_reference]),
  )
  let implicit_name_failed = try {
    ignore(
      store.run_query(
        "branch-a",
        structured_query_run_request(implicit_name_cursor),
        5000L,
      ),
    )
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(implicit_name_failed)

  let string_name_cursor = structured_query_query("users")
  string_name_cursor.order_by.push(
    structured_query_order(
      "__name__",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  string_name_cursor.start_at = Some(
    structured_query_cursor(true, [
      string_value(structured_query_user_name("bob")),
    ]),
  )
  let string_name_failed = try {
    ignore(
      store.run_query(
        "branch-a",
        structured_query_run_request(string_name_cursor),
        5000L,
      ),
    )
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(string_name_failed)

  let valid_name_cursor = structured_query_query("users")
  valid_name_cursor.order_by.push(
    structured_query_order(
      "__name__",
      @firestore.StructuredQuery_Direction::ASCENDING,
    ),
  )
  valid_name_cursor.start_at = Some(
    structured_query_cursor(true, [bob_reference]),
  )
  let valid_responses = store.run_query(
    "branch-a",
    structured_query_run_request(valid_name_cursor),
    5000L,
  )
  assert_eq(
    structured_query_names(valid_responses)[0],
    structured_query_user_name("bob"),
  )
  match valid_responses[valid_responses.length() - 1].continuation_selector {
    @firestore.RunQueryResponse_ContinuationSelector::Done(value) =>
      assert_true(value)
    _ => fail("final RunQuery response did not set done")
  }
}

///|
async fn structured_query_error_status_and_message(
  store : DocumentStore,
  query : @firestore.StructuredQuery,
) -> String {
  try {
    ignore(
      store.run_query("branch-a", structured_query_run_request(query), 5000L),
    )
    "OK"
  } catch {
    @wire.StatusError(status, message) =>
      status.code().to_string() + ":" + message
    error => "unexpected error type: \{error}"
  }
}

///|
fn structured_query_array_filter(
  path : String,
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  values : Array[String],
) -> @firestore.StructuredQuery_Filter {
  structured_query_field_filter(
    path,
    op,
    structured_query_array_value(structured_query_strings(values)),
  )
}

///|
async test "run query validates official array-contains combination constraints" {
  let store = DocumentStore::new()
  let array_error = @moonrpc.Status::FailedPrecondition.code().to_string() +
    ":Only a single array-contains clause is allowed in a query"

  let and_two_contains = structured_query_query("users")
  and_two_contains.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        structured_query_field_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("y"),
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, and_two_contains),
    array_error,
  )

  let and_contains_any = structured_query_query("users")
  and_contains_any.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        structured_query_array_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["y"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, and_contains_any),
    array_error,
  )

  let nested_crossed_or = structured_query_query("users")
  nested_crossed_or.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            structured_query_field_filter(
              "tags",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("x"),
            ),
            structured_query_field_filter(
              "other",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("z"),
            ),
          ],
        ),
        structured_query_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            structured_query_array_filter(
              "tags2",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
              ["y"],
            ),
            structured_query_field_filter(
              "other2",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("w"),
            ),
          ],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, nested_crossed_or),
    array_error,
  )

  let valid_or_contains = structured_query_query("users")
  valid_or_contains.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::OR,
      [
        structured_query_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        structured_query_array_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["y"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, valid_or_contains),
    "OK",
  )

  let valid_uncrossed_or = structured_query_query("users")
  valid_uncrossed_or.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            structured_query_field_filter(
              "tags",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("x"),
            ),
            structured_query_field_filter(
              "tags2",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("y"),
            ),
          ],
        ),
        structured_query_field_filter(
          "active",
          @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
          structured_query_boolean(true),
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, valid_uncrossed_or),
    "OK",
  )
}

///|
async test "run query validates official not-in combination constraints" {
  let store = DocumentStore::new()
  let not_like_error = @moonrpc.Status::InvalidArgument.code().to_string() +
    ":Only a single 'NOT_EQUAL', 'NOT_IN', 'IS_NOT_NAN', or 'IS_NOT_NULL' filter allowed per query."
  let not_in_error = @moonrpc.Status::InvalidArgument.code().to_string() +
    ":'NOT_IN' cannot be used in the same query with 'IN', 'ARRAY_CONTAINS_ANY' or 'OR'."

  let two_not_in = structured_query_query("users")
  two_not_in.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_array_filter(
          "other",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["b"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, two_not_in),
    not_like_error,
  )

  let not_in_not_equal = structured_query_query("users")
  not_in_not_equal.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_field_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL,
          string_value("b"),
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, not_in_not_equal),
    not_like_error,
  )

  let not_in_in = structured_query_query("users")
  not_in_in.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::IN,
          ["b"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, not_in_in),
    not_in_error,
  )

  let not_in_array_any = structured_query_query("users")
  not_in_array_any.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_array_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["x"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, not_in_array_any),
    not_in_error,
  )

  let not_in_unrelated_or = structured_query_query("users")
  not_in_unrelated_or.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            structured_query_field_filter(
              "x",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("x"),
            ),
            structured_query_field_filter(
              "y",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("y"),
            ),
          ],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, not_in_unrelated_or),
    not_in_error,
  )

  let valid_not_in_equal = structured_query_query("users")
  valid_not_in_equal.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        structured_query_field_filter(
          "active",
          @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
          structured_query_boolean(true),
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, valid_not_in_equal),
    "OK",
  )

  let valid_in_array_any = structured_query_query("users")
  valid_in_array_any.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        structured_query_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::IN,
          ["a"],
        ),
        structured_query_array_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["x"],
        ),
      ],
    ),
  )
  assert_eq(
    structured_query_error_status_and_message(store, valid_in_array_any),
    "OK",
  )
}
