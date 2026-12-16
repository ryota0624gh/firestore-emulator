///|
fn core004_parent() -> String {
  "projects/demo/databases/(default)/documents"
}

///|
fn core004_boolean(value : Bool) -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::BooleanValue(value)
  result
}

///|
fn core004_null() -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::NullValue(
    @wellknown.NullValue::NULL_VALUE,
  )
  result
}

///|
fn core004_array_value(values : Array[@firestore.Value]) -> @firestore.Value {
  let array : @firestore.ArrayValue = Default::default()
  array.values = values
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::ArrayValue(array)
  result
}

///|
fn core004_strings(values : Array[String]) -> Array[@firestore.Value] {
  let result : Array[@firestore.Value] = []
  for value in values {
    result.push(string_value(value))
  }
  result
}

///|
fn core004_write_document(
  store : DocumentStore,
  branch : String,
  document : @firestore.Document,
) -> Unit raise {
  let update : @firestore.UpdateDocumentRequest = Default::default()
  update.document = Some(document)
  ignore(store.update_document(branch, update, 1000L))
}

///|
fn core004_put_user(
  store : DocumentStore,
  branch : String,
  id : String,
  age : Int64,
  tags : Array[String],
  active : Bool,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_parent() + "/users/" + id
  document.fields["displayName"] = string_value(id)
  document.fields["age"] = integer_value(age)
  document.fields["tags"] = core004_array_value(core004_strings(tags))
  document.fields["active"] = core004_boolean(active)
  if id == "alice" || id == "carol" {
    document.fields["state"] = core004_null()
  }
  core004_write_document(store, branch, document)
}

///|
fn core004_seed_users(store : DocumentStore, branch : String) -> Unit raise {
  core004_put_user(store, branch, "alice", 30L, ["x", "y"], true)
  core004_put_user(store, branch, "bob", 20L, ["x"], false)
  core004_put_user(store, branch, "carol", 30L, ["z"], true)
  core004_put_user(store, branch, "dave", 40L, [], false)
  let missing_age : @firestore.Document = Default::default()
  missing_age.name = core004_parent() + "/users/noage"
  missing_age.fields["displayName"] = string_value("noage")
  core004_write_document(store, branch, missing_age)
}

///|
fn core004_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn core004_field_filter(
  path : String,
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  value : @firestore.Value,
) -> @firestore.StructuredQuery_Filter {
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(core004_field_reference(path))
  field_filter.op = op
  field_filter.value = Some(value)
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  filter
}

///|
fn core004_unary_filter(
  path : String,
  op : @firestore.StructuredQuery_UnaryFilter_Operator,
) -> @firestore.StructuredQuery_Filter {
  let unary : @firestore.StructuredQuery_UnaryFilter = Default::default()
  unary.op = op
  unary.operand_type = @firestore.StructuredQuery_UnaryFilter_OperandType::Field(
    core004_field_reference(path),
  )
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::UnaryFilter(
    unary,
  )
  filter
}

///|
fn core004_composite_filter(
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
fn core004_query(collection_id : String) -> @firestore.StructuredQuery {
  let query : @firestore.StructuredQuery = Default::default()
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = collection_id
  query.from.push(selector)
  query
}

///|
fn core004_run_request(
  query : @firestore.StructuredQuery,
) -> @firestore.RunQueryRequest {
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = core004_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn core004_order(
  path : String,
  direction : @firestore.StructuredQuery_Direction,
) -> @firestore.StructuredQuery_Order {
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(core004_field_reference(path))
  order.direction = direction
  order
}

///|
fn core004_cursor(
  before : Bool,
  values : Array[@firestore.Value],
) -> @firestore.Cursor {
  let cursor : @firestore.Cursor = Default::default()
  cursor.before = before
  cursor.values = values
  cursor
}

///|
fn core004_names(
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
fn core004_user_name(id : String) -> String {
  core004_parent() + "/users/" + id
}

///|
async test "run query filters orders offsets limits and projects documents" {
  let store = DocumentStore::new()
  core004_seed_users(store, "branch-a")
  let query = core004_query("users")
  query.where_ = Some(
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  )
  query.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::DESCENDING),
  )
  query.offset = 1
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  let projection : @firestore.StructuredQuery_Projection = Default::default()
  projection.fields.push(core004_field_reference("displayName"))
  query.select = Some(projection)

  let responses = store.run_query("branch-a", core004_run_request(query), 5000L)
  assert_eq(core004_names(responses), [
    core004_user_name("carol"),
    core004_user_name("alice"),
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
  core004_seed_users(store, "branch-a")

  let and_query = core004_query("users")
  and_query.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_field_filter(
          "age",
          @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
          integer_value(20L),
        ),
        core004_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
      ],
    ),
  )
  let and_responses = store.run_query(
    "branch-a",
    core004_run_request(and_query),
    5000L,
  )
  assert_eq(core004_names(and_responses), [
    core004_user_name("bob"),
    core004_user_name("alice"),
  ])

  let in_query = core004_query("users")
  in_query.where_ = Some(
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::IN,
      core004_array_value([integer_value(20L), integer_value(30L)]),
    ),
  )
  let in_responses = store.run_query(
    "branch-a",
    core004_run_request(in_query),
    5000L,
  )
  assert_eq(core004_names(in_responses), [
    core004_user_name("alice"),
    core004_user_name("bob"),
    core004_user_name("carol"),
  ])

  let any_query = core004_query("users")
  any_query.where_ = Some(
    core004_field_filter(
      "tags",
      @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
      core004_array_value([string_value("x"), string_value("z")]),
    ),
  )
  let any_responses = store.run_query(
    "branch-a",
    core004_run_request(any_query),
    5000L,
  )
  assert_eq(core004_names(any_responses), [
    core004_user_name("alice"),
    core004_user_name("bob"),
    core004_user_name("carol"),
  ])

  let not_in_query = core004_query("users")
  not_in_query.where_ = Some(
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
      core004_array_value([integer_value(20L)]),
    ),
  )
  let not_in_responses = store.run_query(
    "branch-a",
    core004_run_request(not_in_query),
    5000L,
  )
  assert_eq(core004_names(not_in_responses), [
    core004_user_name("alice"),
    core004_user_name("carol"),
    core004_user_name("dave"),
  ])
}

///|
async test "run query unary null filters and empty result response" {
  let store = DocumentStore::new()
  core004_seed_users(store, "branch-a")
  let null_query = core004_query("users")
  null_query.where_ = Some(
    core004_unary_filter(
      "state",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NULL,
    ),
  )
  let null_responses = store.run_query(
    "branch-a",
    core004_run_request(null_query),
    5000L,
  )
  assert_eq(core004_names(null_responses), [
    core004_user_name("alice"),
    core004_user_name("carol"),
  ])

  let not_null_query = core004_query("users")
  not_null_query.where_ = Some(
    core004_unary_filter(
      "active",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL,
    ),
  )
  let not_null_responses = store.run_query(
    "branch-a",
    core004_run_request(not_null_query),
    5000L,
  )
  assert_eq(core004_names(not_null_responses).length(), 4)

  let empty_query = core004_query("missing_collection")
  let empty_responses = store.run_query(
    "branch-a",
    core004_run_request(empty_query),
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
  core004_seed_users(store, "branch-a")
  let base_query = core004_query("users")
  base_query.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )

  let start_at = base_query
  start_at.start_at = Some(core004_cursor(true, [integer_value(30L)]))
  let start_at_responses = store.run_query(
    "branch-a",
    core004_run_request(start_at),
    5000L,
  )
  assert_eq(core004_names(start_at_responses), [
    core004_user_name("alice"),
    core004_user_name("carol"),
    core004_user_name("dave"),
  ])

  let start_after = core004_query("users")
  start_after.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  start_after.start_at = Some(core004_cursor(false, [integer_value(30L)]))
  let start_after_responses = store.run_query(
    "branch-a",
    core004_run_request(start_after),
    5000L,
  )
  assert_eq(core004_names(start_after_responses), [core004_user_name("dave")])

  let end_at = core004_query("users")
  end_at.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  end_at.end_at = Some(core004_cursor(false, [integer_value(30L)]))
  let end_at_responses = store.run_query(
    "branch-a",
    core004_run_request(end_at),
    5000L,
  )
  assert_eq(core004_names(end_at_responses), [
    core004_user_name("bob"),
    core004_user_name("alice"),
    core004_user_name("carol"),
  ])

  let end_before = core004_query("users")
  end_before.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  end_before.end_at = Some(core004_cursor(true, [integer_value(30L)]))
  let end_before_responses = store.run_query(
    "branch-a",
    core004_run_request(end_before),
    5000L,
  )
  assert_eq(core004_names(end_before_responses), [core004_user_name("bob")])
}

///|
fn core004_put_post(
  store : DocumentStore,
  branch : String,
  user_id : String,
  post_id : String,
  title : String,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_user_name(user_id) + "/posts/" + post_id
  document.fields["title"] = string_value(title)
  core004_write_document(store, branch, document)
}

///|
async test "run query supports direct collections and collection groups" {
  let store = DocumentStore::new()
  core004_put_post(store, "branch-a", "alice", "p1", "a1")
  core004_put_post(store, "branch-a", "alice", "p2", "a2")
  core004_put_post(store, "branch-a", "bob", "p1", "b1")
  core004_put_post(store, "branch-a", "u-a", "p1", "ua")
  core004_put_post(store, "branch-a", "u-a!", "p1", "uabang")

  let direct_query = core004_query("posts")
  let direct_request = core004_run_request(direct_query)
  direct_request.parent = core004_user_name("alice")
  let direct_responses = store.run_query("branch-a", direct_request, 5000L)
  assert_eq(core004_names(direct_responses).length(), 2)

  let group_query = core004_query("posts")
  group_query.from[0].all_descendants = true
  let group_responses = store.run_query(
    "branch-a",
    core004_run_request(group_query),
    5000L,
  )
  assert_eq(core004_names(group_responses), [
    core004_user_name("alice") + "/posts/p1",
    core004_user_name("alice") + "/posts/p2",
    core004_user_name("bob") + "/posts/p1",
    core004_user_name("u-a") + "/posts/p1",
    core004_user_name("u-a!") + "/posts/p1",
  ])
}

///|
async test "run query scans large collections in chunks" {
  let store = DocumentStore::new()
  for i in 0..<300 {
    core004_put_user(
      store,
      "branch-a",
      "user-" + i.to_string(),
      i.to_int64(),
      [],
      true,
    )
  }
  let query = core004_query("users")
  query.where_ = Some(
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(290L),
    ),
  )
  let responses = store.run_query("branch-a", core004_run_request(query), 5000L)
  assert_eq(responses.length(), 10)
}

///|
fn core004_put_value(
  store : DocumentStore,
  branch : String,
  collection : String,
  id : String,
  field : String,
  value : @firestore.Value,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = core004_parent() + "/" + collection + "/" + id
  document.fields[field] = value
  core004_write_document(store, branch, document)
}

///|
async test "run query uses Firestore scalar comparison semantics" {
  let store = DocumentStore::new()
  let nan = double_value(0.0 / 0.0)
  core004_put_value(store, "branch-a", "values", "null", "val", core004_null())
  core004_put_value(store, "branch-a", "values", "nan", "val", nan)
  core004_put_value(
    store,
    "branch-a",
    "values",
    "bool",
    "val",
    core004_boolean(false),
  )
  core004_put_value(
    store,
    "branch-a",
    "values",
    "negone",
    "val",
    integer_value(-1L),
  )
  core004_put_value(
    store,
    "branch-a",
    "values",
    "zero",
    "val",
    double_value(0.0),
  )
  core004_put_value(
    store,
    "branch-a",
    "values",
    "bignum",
    "val",
    integer_value(9007199254740993L),
  )

  let less_than_zero = core004_query("values")
  less_than_zero.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      integer_value(0L),
    ),
  )
  let negative_responses = store.run_query(
    "branch-a",
    core004_run_request(less_than_zero),
    5000L,
  )
  assert_eq(core004_names(negative_responses), [
    core004_parent() + "/values/negone",
  ])

  let cross_type = core004_query("values")
  cross_type.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      string_value("zz"),
    ),
  )
  let cross_type_responses = store.run_query(
    "branch-a",
    core004_run_request(cross_type),
    5000L,
  )
  assert_eq(core004_names(cross_type_responses), [])

  let equal_nan = core004_query("values")
  equal_nan.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      nan,
    ),
  )
  let equal_nan_responses = store.run_query(
    "branch-a",
    core004_run_request(equal_nan),
    5000L,
  )
  assert_eq(core004_names(equal_nan_responses), [])

  let not_equal_nan = core004_query("values")
  not_equal_nan.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL,
      nan,
    ),
  )
  let not_equal_nan_responses = store.run_query(
    "branch-a",
    core004_run_request(not_equal_nan),
    5000L,
  )
  assert_eq(core004_names(not_equal_nan_responses), [
    core004_parent() + "/values/bool",
    core004_parent() + "/values/nan",
    core004_parent() + "/values/negone",
    core004_parent() + "/values/zero",
    core004_parent() + "/values/bignum",
  ])

  let equal_null = core004_query("values")
  equal_null.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      core004_null(),
    ),
  )
  let equal_null_responses = store.run_query(
    "branch-a",
    core004_run_request(equal_null),
    5000L,
  )
  assert_eq(core004_names(equal_null_responses), [])

  let not_nan = core004_query("values")
  not_nan.where_ = Some(
    core004_unary_filter(
      "val",
      @firestore.StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN,
    ),
  )
  let not_nan_responses = store.run_query(
    "branch-a",
    core004_run_request(not_nan),
    5000L,
  )
  assert_eq(core004_names(not_nan_responses), [
    core004_parent() + "/values/bool",
    core004_parent() + "/values/negone",
    core004_parent() + "/values/zero",
    core004_parent() + "/values/bignum",
  ])

  let precise_boundary = core004_query("values")
  precise_boundary.where_ = Some(
    core004_field_filter(
      "val",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN,
      double_value(9007199254740992.0),
    ),
  )
  let precise_responses = store.run_query(
    "branch-a",
    core004_run_request(precise_boundary),
    5000L,
  )
  assert_eq(core004_names(precise_responses), [
    core004_parent() + "/values/bignum",
  ])
}

///|
async test "run query orders unicode strings and scopes collections by database" {
  let store = DocumentStore::new()
  core004_put_value(
    store,
    "branch-a",
    "unicode",
    "zascii",
    "val",
    string_value("z"),
  )
  core004_put_value(
    store,
    "branch-a",
    "unicode",
    "cjk",
    "val",
    string_value("中"),
  )
  core004_put_value(
    store,
    "branch-a",
    "unicode",
    "bmpmax",
    "val",
    string_value("\u{ffff}"),
  )
  core004_put_value(
    store,
    "branch-a",
    "unicode",
    "emoji",
    "val",
    string_value("😀"),
  )
  let unicode_query = core004_query("unicode")
  unicode_query.order_by.push(
    core004_order("val", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  let unicode_responses = store.run_query(
    "branch-a",
    core004_run_request(unicode_query),
    5000L,
  )
  assert_eq(core004_names(unicode_responses), [
    core004_parent() + "/unicode/zascii",
    core004_parent() + "/unicode/cjk",
    core004_parent() + "/unicode/bmpmax",
    core004_parent() + "/unicode/emoji",
  ])

  let other_project : @firestore.Document = Default::default()
  other_project.name = "projects/other/databases/(default)/documents/users/shared"
  other_project.fields["displayName"] = string_value("other")
  core004_write_document(store, "branch-a", other_project)
  let demo_user : @firestore.Document = Default::default()
  demo_user.name = core004_parent() + "/users/shared"
  demo_user.fields["displayName"] = string_value("demo")
  core004_write_document(store, "branch-a", demo_user)
  let user_responses = store.run_query(
    "branch-a",
    core004_run_request(core004_query("users")),
    5000L,
  )
  assert_eq(core004_names(user_responses), [core004_parent() + "/users/shared"])

  let dotted : @firestore.Document = Default::default()
  dotted.name = core004_parent() + "/nested/n1"
  dotted.fields["weird.name"] = string_value("n1")
  core004_write_document(store, "branch-a", dotted)
  let dotted_query = core004_query("nested")
  dotted_query.where_ = Some(
    core004_field_filter(
      "`weird.name`",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("n1"),
    ),
  )
  let dotted_responses = store.run_query(
    "branch-a",
    core004_run_request(dotted_query),
    5000L,
  )
  assert_eq(core004_names(dotted_responses), [core004_parent() + "/nested/n1"])
}

///|
async test "run query validates name cursors and marks the final response done" {
  let store = DocumentStore::new()
  core004_seed_users(store, "branch-a")
  let bob_reference = reference_value(core004_user_name("bob"))

  let no_order = core004_query("users")
  no_order.start_at = Some(core004_cursor(true, [bob_reference]))
  let no_order_failed = try {
    ignore(store.run_query("branch-a", core004_run_request(no_order), 5000L))
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(no_order_failed)

  let implicit_name_cursor = core004_query("users")
  implicit_name_cursor.order_by.push(
    core004_order("age", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  implicit_name_cursor.start_at = Some(
    core004_cursor(true, [integer_value(20L), bob_reference]),
  )
  let implicit_name_failed = try {
    ignore(
      store.run_query(
        "branch-a",
        core004_run_request(implicit_name_cursor),
        5000L,
      ),
    )
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(implicit_name_failed)

  let string_name_cursor = core004_query("users")
  string_name_cursor.order_by.push(
    core004_order("__name__", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  string_name_cursor.start_at = Some(
    core004_cursor(true, [string_value(core004_user_name("bob"))]),
  )
  let string_name_failed = try {
    ignore(
      store.run_query(
        "branch-a",
        core004_run_request(string_name_cursor),
        5000L,
      ),
    )
    false
  } catch {
    @wire.StatusError(status, _) => status == @moonrpc.Status::InvalidArgument
    _ => false
  }
  assert_true(string_name_failed)

  let valid_name_cursor = core004_query("users")
  valid_name_cursor.order_by.push(
    core004_order("__name__", @firestore.StructuredQuery_Direction::ASCENDING),
  )
  valid_name_cursor.start_at = Some(core004_cursor(true, [bob_reference]))
  let valid_responses = store.run_query(
    "branch-a",
    core004_run_request(valid_name_cursor),
    5000L,
  )
  assert_eq(core004_names(valid_responses)[0], core004_user_name("bob"))
  match valid_responses[valid_responses.length() - 1].continuation_selector {
    @firestore.RunQueryResponse_ContinuationSelector::Done(value) =>
      assert_true(value)
    _ => fail("final RunQuery response did not set done")
  }
}

///|
async fn core004_error_status_and_message(
  store : DocumentStore,
  query : @firestore.StructuredQuery,
) -> String {
  try {
    ignore(store.run_query("branch-a", core004_run_request(query), 5000L))
    "OK"
  } catch {
    @wire.StatusError(status, message) =>
      status.code().to_string() + ":" + message
    error => "unexpected error type: \{error}"
  }
}

///|
fn core004_array_filter(
  path : String,
  op : @firestore.StructuredQuery_FieldFilter_Operator,
  values : Array[String],
) -> @firestore.StructuredQuery_Filter {
  core004_field_filter(path, op, core004_array_value(core004_strings(values)))
}

///|
async test "run query validates official array-contains combination constraints" {
  let store = DocumentStore::new()
  let array_error = @moonrpc.Status::FailedPrecondition.code().to_string() +
    ":Only a single array-contains clause is allowed in a query"

  let and_two_contains = core004_query("users")
  and_two_contains.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        core004_field_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("y"),
        ),
      ],
    ),
  )
  assert_eq(
    core004_error_status_and_message(store, and_two_contains),
    array_error,
  )

  let and_contains_any = core004_query("users")
  and_contains_any.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        core004_array_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["y"],
        ),
      ],
    ),
  )
  assert_eq(
    core004_error_status_and_message(store, and_contains_any),
    array_error,
  )

  let nested_crossed_or = core004_query("users")
  nested_crossed_or.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            core004_field_filter(
              "tags",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("x"),
            ),
            core004_field_filter(
              "other",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("z"),
            ),
          ],
        ),
        core004_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            core004_array_filter(
              "tags2",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
              ["y"],
            ),
            core004_field_filter(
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
    core004_error_status_and_message(store, nested_crossed_or),
    array_error,
  )

  let valid_or_contains = core004_query("users")
  valid_or_contains.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::OR,
      [
        core004_field_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
          string_value("x"),
        ),
        core004_array_filter(
          "tags2",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["y"],
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, valid_or_contains), "OK")

  let valid_uncrossed_or = core004_query("users")
  valid_uncrossed_or.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            core004_field_filter(
              "tags",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("x"),
            ),
            core004_field_filter(
              "tags2",
              @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
              string_value("y"),
            ),
          ],
        ),
        core004_field_filter(
          "active",
          @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
          core004_boolean(true),
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, valid_uncrossed_or), "OK")
}

///|
async test "run query validates official not-in combination constraints" {
  let store = DocumentStore::new()
  let not_like_error = @moonrpc.Status::InvalidArgument.code().to_string() +
    ":Only a single 'NOT_EQUAL', 'NOT_IN', 'IS_NOT_NAN', or 'IS_NOT_NULL' filter allowed per query."
  let not_in_error = @moonrpc.Status::InvalidArgument.code().to_string() +
    ":'NOT_IN' cannot be used in the same query with 'IN', 'ARRAY_CONTAINS_ANY' or 'OR'."

  let two_not_in = core004_query("users")
  two_not_in.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_array_filter(
          "other",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["b"],
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, two_not_in), not_like_error)

  let not_in_not_equal = core004_query("users")
  not_in_not_equal.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_field_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_EQUAL,
          string_value("b"),
        ),
      ],
    ),
  )
  assert_eq(
    core004_error_status_and_message(store, not_in_not_equal),
    not_like_error,
  )

  let not_in_in = core004_query("users")
  not_in_in.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::IN,
          ["b"],
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, not_in_in), not_in_error)

  let not_in_array_any = core004_query("users")
  not_in_array_any.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_array_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["x"],
        ),
      ],
    ),
  )
  assert_eq(
    core004_error_status_and_message(store, not_in_array_any),
    not_in_error,
  )

  let not_in_unrelated_or = core004_query("users")
  not_in_unrelated_or.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_composite_filter(
          @firestore.StructuredQuery_CompositeFilter_Operator::OR,
          [
            core004_field_filter(
              "x",
              @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
              string_value("x"),
            ),
            core004_field_filter(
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
    core004_error_status_and_message(store, not_in_unrelated_or),
    not_in_error,
  )

  let valid_not_in_equal = core004_query("users")
  valid_not_in_equal.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::NOT_IN,
          ["a"],
        ),
        core004_field_filter(
          "active",
          @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
          core004_boolean(true),
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, valid_not_in_equal), "OK")

  let valid_in_array_any = core004_query("users")
  valid_in_array_any.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      [
        core004_array_filter(
          "state",
          @firestore.StructuredQuery_FieldFilter_Operator::IN,
          ["a"],
        ),
        core004_array_filter(
          "tags",
          @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY,
          ["x"],
        ),
      ],
    ),
  )
  assert_eq(core004_error_status_and_message(store, valid_in_array_any), "OK")
}
