///|
fn strict001_strict_store() -> DocumentStore {
  let store = DocumentStore::new()
  store.set_production_strict(true)
  store
}

///|
fn strict001_large_string(length : Int32) -> String {
  let chars : Array[Char] = []
  for _ in 0..<length {
    chars.push('x')
  }
  String::from_array(chars)
}

///|
fn strict001_timestamp_value(millis : Int64) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_from_unix_millis(millis),
  )
  value
}

///|
fn strict001_score_update(
  name : String,
  score : Int64,
) -> @firestore.UpdateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.name = name
  input.fields["score"] = integer_value(score)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(input)
  request
}

///|
fn strict001_composite_query() -> @firestore.StructuredQuery {
  let query = core004_query("users")
  query.where_ = Some(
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
  query
}

///|
fn strict001_index_field(
  field_path : String,
  descending : Bool,
  array_contains : Bool,
) -> CompositeIndexField {
  CompositeIndexField::{ field_path, descending, array_contains, }
}

///|
fn strict001_index_request(
  collection_id : String,
  all_descendants : Bool,
  fields : Array[CompositeIndexField],
) -> CreateIndexRequest {
  CreateIndexRequest::{ collection_id, all_descendants, fields, }
}

///|
fn strict001_composite_index_request() -> CreateIndexRequest {
  strict001_index_request("users", false, [
    strict001_index_field("tags", false, true),
    strict001_index_field("age", false, false),
  ])
}

///|
async fn strict001_run_query_status(
  store : DocumentStore,
  branch : String,
  query : @firestore.StructuredQuery,
  now_millis : Int64,
) -> Int32 {
  try {
    ignore(store.run_query(branch, core004_run_request(query), now_millis))
    0
  } catch {
    @wire.StatusError(status, _) => status.code()
    _ => -1
  }
}

///|
test "strict profile enforces the production document size limit" {
  let strict = strict001_strict_store()
  let document = core003_document("")
  document.fields["payload"] = string_value(
    strict001_large_string(strict_max_document_bytes),
  )
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          core003_create_request("large", document),
          1000L,
        ),
      )
    },
    @moonrpc.Status::ResourceExhausted,
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      core003_create_request("large", document),
      1000L,
    ),
  )
}

///|
fn strict001_nested_map_value(levels : Int32) -> @firestore.Value {
  let mut value = string_value("x")
  for _ in 0..<levels {
    let fields : Map[String, @firestore.Value] = Map([])
    fields["child"] = value
    value = map_value(fields)
  }
  value
}

///|
test "strict profile enforces production document field constraints" {
  let strict = strict001_strict_store()
  let long_field = core003_document("")
  long_field.fields[strict001_large_string(1501)] = string_value("x")
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          core003_create_request("long-field", long_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let reserved_field = core003_document("")
  reserved_field.fields["__reserved__"] = string_value("x")
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          core003_create_request("reserved-field", reserved_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let deep_field = core003_document("")
  deep_field.fields["nested"] = strict001_nested_map_value(20)
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          core003_create_request("deep-field", deep_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let long_named_document = core003_document("")
  let segment = strict001_large_string(1500)
  long_named_document.name = "projects/p/databases/d/documents/c/" +
    segment +
    "/c/" +
    segment +
    "/c/" +
    segment +
    "/c/" +
    segment +
    "/c/" +
    segment
  expect_status_error(
    () => validate_strict_document_limits(true, long_named_document),
    @moonrpc.Status::InvalidArgument,
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      core003_create_request("reserved-field", reserved_field),
      1000L,
    ),
  )
}

///|
test "strict profile throttles hot document writes and compat does not" {
  let strict = strict001_strict_store()
  ignore(
    strict.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  for i in 0..<4 {
    ignore(
      strict.update_document(
        "branch-a",
        strict001_score_update(core003_alice(), (i + 2).to_int64()),
        1001L + i.to_int64(),
      ),
    )
  }
  expect_status_error(
    () => {
      ignore(
        strict.update_document(
          "branch-a",
          strict001_score_update(core003_alice(), 9L),
          1005L,
        ),
      )
    },
    @moonrpc.Status::ResourceExhausted,
  )
  ignore(
    strict.update_document(
      "branch-a",
      strict001_score_update(core003_alice(), 10L),
      2001L,
    ),
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      core003_create_request("alice", core003_document("")),
      1000L,
    ),
  )
  for i in 0..<7 {
    ignore(
      compat.update_document(
        "branch-a",
        strict001_score_update(core003_alice(), (i + 2).to_int64()),
        1001L + i.to_int64(),
      ),
    )
  }
}

///|
async test "strict composite query requires an explicit index and deterministic build" {
  let query = strict001_composite_query()
  let base = simulation_initial_clock_millis()
  let compat = DocumentStore::new()
  assert_eq(strict001_run_query_status(compat, "branch-a", query, base + 1L), 0)

  let strict = strict001_strict_store()
  assert_eq(
    strict001_run_query_status(strict, "branch-a", query, base + 1L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  // A missing strict query never starts an implicit build in the follow-up
  // explicit-index model.
  assert_eq(
    strict001_run_query_status(strict, "branch-a", query, base + 10000L),
    @moonrpc.Status::FailedPrecondition.code(),
  )

  let created = strict.create_index(
    "branch-a",
    strict001_composite_index_request(),
  )
  assert_eq(created.state, "BUILDING")
  assert_eq(
    created.ready_at_virtual_millis,
    base + 1L + strict_composite_index_build_millis,
  )
  assert_eq(
    strict001_run_query_status(strict, "branch-a", query, base + 1L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(
      strict,
      "branch-a",
      query,
      created.ready_at_virtual_millis - 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(
      strict,
      "branch-a",
      query,
      created.ready_at_virtual_millis,
    ),
    0,
  )
  let listed = strict.list_indexes("branch-a")
  assert_eq(listed.indexes.length(), 1)
  assert_eq(listed.indexes[0].name, created.name)

  let baseline = strict001_strict_store()
  ignore(baseline.create_index("main", strict001_composite_index_request()))
  assert_eq(
    strict001_run_query_status(baseline, "branch-copy", query, base + 1L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(
      baseline,
      "branch-copy",
      query,
      base + 1L + strict_composite_index_build_millis,
    ),
    0,
  )
}

///|
test "strict profile delays TTL deletion deterministically" {
  let strict = strict001_strict_store()
  let document = core003_document("")
  document.fields["ttl"] = strict001_timestamp_value(1000L)
  ignore(
    strict.create_document(
      "branch-a",
      core003_create_request("expiring", document),
      1000L,
    ),
  )
  let name = core003_parent() + "/users/expiring"
  strict.cleanup_strict_ttl_documents(
    "branch-a",
    1000L + strict_ttl_delete_delay_millis - 1L,
  )
  ignore(strict.get_document("branch-a", core003_get_request(name)))
  strict.cleanup_strict_ttl_documents(
    "branch-a",
    1000L + strict_ttl_delete_delay_millis,
  )
  expect_status_error(
    () => ignore(strict.get_document("branch-a", core003_get_request(name))),
    @moonrpc.Status::NotFound,
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      core003_create_request("expiring", document),
      1000L,
    ),
  )
  compat.cleanup_strict_ttl_documents(
    "branch-a",
    1000L + strict_ttl_delete_delay_millis,
  )
  ignore(compat.get_document("branch-a", core003_get_request(name)))
}

///|
async test "strict profile operation log replay reproduces production errors" {
  let store = strict001_strict_store()
  let branch = "strict001-replay"
  let query_payload = core004_smoke_encode(strict001_smoke_composite_query())
  let missing_query = execute_simulation_rpc_async(
    store, branch, run_query_path, query_payload,
  )
  assert_eq(missing_query.status, @moonrpc.Status::FailedPrecondition.code())
  let create_index = execute_simulation_rpc_async(
    store,
    branch,
    create_index_path,
    encode_control_message(strict001_composite_index_request()),
  )
  assert_eq(create_index.status, 0)
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    sim001_clock_payload(strict_composite_index_build_millis),
  )
  assert_eq(advanced.status, 0)
  let ready_query = execute_simulation_rpc_async(
    store, branch, run_query_path, query_payload,
  )
  assert_eq(ready_query.status, 0)

  let created = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    core003_smoke_encode(core003_smoke_create_request()),
  )
  assert_eq(created.status, 0)
  for i in 0..<4 {
    let updated = execute_simulation_rpc_async(
      store,
      branch,
      update_document_path,
      core003_smoke_encode(strict001_smoke_update((i + 2).to_int64())),
    )
    assert_eq(updated.status, 0)
  }
  let throttled = execute_simulation_rpc_async(
    store,
    branch,
    update_document_path,
    core003_smoke_encode(strict001_smoke_update(9L)),
  )
  assert_eq(throttled.status, @moonrpc.Status::ResourceExhausted.code())

  let log = store.operation_log(branch)
  let serialized = encode_operation_log(log)
  let decoded = decode_operation_log(serialized)
  assert_eq(decoded, log)
  let replay_store = strict001_strict_store()
  let replayed = replay_store.replay_operation_log(decoded)
  assert_eq(replayed, decoded.entries)
}

///|
fn strict001_and_query(
  filters : Array[@firestore.StructuredQuery_Filter],
) -> @firestore.StructuredQuery {
  let query = core004_query("users")
  query.where_ = Some(
    core004_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      filters,
    ),
  )
  query
}

///|
fn strict001_ordered_query(
  paths : Array[String],
  collection_group : Bool,
) -> @firestore.StructuredQuery {
  let query = core004_query("users")
  query.from[0].all_descendants = collection_group
  for path in paths {
    query.order_by.push(
      core004_order(path, @firestore.StructuredQuery_Direction::ASCENDING),
    )
  }
  query
}

///|
fn strict001_equality_range_query() -> @firestore.StructuredQuery {
  strict001_and_query([
    core004_field_filter(
      "state",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("active"),
    ),
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  ])
}

///|
async fn strict001_explicit_index_make_ready(
  store : DocumentStore,
  branch : String,
  query : @firestore.StructuredQuery,
  request : CreateIndexRequest,
) -> Unit {
  let base = simulation_initial_clock_millis()
  assert_eq(
    strict001_run_query_status(store, branch, query, base + 1L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  let created = store.create_index(branch, request)
  ignore(
    store.advance_branch_clock(branch, strict_composite_index_build_millis),
  )
  assert_eq(
    strict001_run_query_status(
      store,
      branch,
      query,
      created.ready_at_virtual_millis,
    ),
    0,
  )
}

///|
async test "strict index requirement covers representative query shapes" {
  let strict = strict001_strict_store()
  let base = simulation_initial_clock_millis()
  let equality_only = strict001_and_query([
    core004_field_filter(
      "state",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("active"),
    ),
    core004_field_filter(
      "active",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      core004_boolean(true),
    ),
  ])
  let range_same_field = strict001_and_query([
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
    core004_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      integer_value(40L),
    ),
  ])
  let array_only = strict001_and_query([
    core004_field_filter(
      "tags",
      @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
      string_value("x"),
    ),
  ])
  assert_eq(
    strict001_run_query_status(strict, "shape-eq", equality_only, base + 1L),
    0,
  )
  assert_eq(
    strict001_run_query_status(
      strict,
      "shape-range-one",
      range_same_field,
      base + 1L,
    ),
    0,
  )
  assert_eq(
    strict001_run_query_status(strict, "shape-array", array_only, base + 1L),
    0,
  )
  assert_eq(
    strict001_run_query_status(
      strict,
      "shape-one-order",
      strict001_ordered_query(["age"], false),
      base + 1L,
    ),
    0,
  )

  let compat = DocumentStore::new()
  let equality_range = strict001_equality_range_query()
  let array_range = strict001_composite_query()
  let multi_order = strict001_ordered_query(["age", "displayName"], false)
  let collection_group_order = strict001_ordered_query(["age"], true)
  for
    query in [equality_range, array_range, multi_order, collection_group_order] {
    assert_eq(
      strict001_run_query_status(compat, "shape-compat", query, base + 1L),
      0,
    )
    assert_eq(
      strict001_run_query_status(strict, "shape-missing", query, base + 1L),
      @moonrpc.Status::FailedPrecondition.code(),
    )
  }

  strict001_explicit_index_make_ready(
    strict,
    "shape-equality-range",
    equality_range,
    strict001_index_request("users", false, [
      strict001_index_field("state", false, false),
      strict001_index_field("age", false, false),
    ]),
  )
  strict001_explicit_index_make_ready(
    strict,
    "shape-array-range",
    array_range,
    strict001_composite_index_request(),
  )
  strict001_explicit_index_make_ready(
    strict,
    "shape-multi-order",
    multi_order,
    strict001_index_request("users", false, [
      strict001_index_field("age", false, false),
      strict001_index_field("displayName", false, false),
    ]),
  )
  strict001_explicit_index_make_ready(
    strict,
    "shape-collection-group",
    collection_group_order,
    strict001_index_request("users", true, [
      strict001_index_field("age", false, false),
    ]),
  )
}

///|
async test "branch reset restores the parent index definition set deterministically" {
  let store = strict001_strict_store()
  store.create_branch("parent", "main", 0L)
  let parent_index = store.create_index(
    "parent",
    strict001_composite_index_request(),
  )
  store.create_branch("child", "parent", 0L)
  assert_eq(store.list_indexes("child").indexes.length(), 1)

  let child_only = strict001_index_request("users", false, [
    strict001_index_field("age", false, false),
    strict001_index_field("displayName", false, false),
  ])
  ignore(store.create_index("child", child_only))
  assert_eq(store.list_indexes("child").indexes.length(), 2)

  store.reset_branch("child", "parent", 0L)
  let indexes = store.list_indexes("child")
  assert_eq(indexes.indexes.length(), 1)
  assert_eq(indexes.indexes[0].name, parent_index.name)
  ignore(
    store.advance_branch_clock(
      "child",
      strict_composite_index_build_millis + 1L,
    ),
  )
  assert_eq(
    strict001_run_query_status(
      store,
      "child",
      strict001_composite_query(),
      parent_index.ready_at_virtual_millis,
    ),
    0,
  )
}

///|
async test "branch baselines restart inherited index builds deterministically" {
  let store = strict001_strict_store()
  let base = simulation_initial_clock_millis()
  store.create_branch("ready-parent", "main", 0L)
  ignore(
    store.create_index("ready-parent", strict001_composite_index_request()),
  )
  ignore(
    store.advance_branch_clock(
      "ready-parent", strict_composite_index_build_millis,
    ),
  )
  store.create_branch("ready-child", "ready-parent", 0L)

  store.create_branch("building-parent", "main", 0L)
  ignore(
    store.create_index("building-parent", strict001_composite_index_request()),
  )
  ignore(store.advance_branch_clock("building-parent", 2000L))
  store.create_branch("building-child", "building-parent", 0L)

  for branch in ["ready-child", "building-child"] {
    let indexes = store.list_indexes(branch)
    assert_eq(indexes.indexes.length(), 1)
    assert_eq(indexes.indexes[0].state, "BUILDING")
    assert_eq(
      indexes.indexes[0].ready_at_virtual_millis,
      base + strict_composite_index_build_millis,
    )
    assert_eq(
      strict001_run_query_status(
        store,
        branch,
        strict001_composite_query(),
        base + strict_composite_index_build_millis - 1L,
      ),
      @moonrpc.Status::FailedPrecondition.code(),
    )
    assert_eq(
      strict001_run_query_status(
        store,
        branch,
        strict001_composite_query(),
        base + strict_composite_index_build_millis,
      ),
      0,
    )
  }
}

///|
async test "mutable parent replay baseline preserves explicit index definitions" {
  let store = strict001_strict_store()
  store.create_branch("index-parent", "main", 0L)
  ignore(
    store.create_index("index-parent", strict001_composite_index_request()),
  )
  store.create_branch("index-child", "index-parent", 0L)

  let advanced = execute_simulation_rpc_async(
    store,
    "index-child",
    advance_virtual_clock_path,
    sim001_clock_payload(strict_composite_index_build_millis + 1L),
  )
  assert_eq(advanced.status, 0)
  let query = execute_simulation_rpc_async(
    store,
    "index-child",
    run_query_path,
    core004_smoke_encode(strict001_smoke_composite_query()),
  )
  assert_eq(query.status, 0)

  let log = store.operation_log("index-child")
  assert_eq(log.baseline_kind, OperationLogBaselineKind::MutableParent)
  assert_true(log.baseline_snapshot.length() > 0)
  let decoded = decode_operation_log(encode_operation_log(log))
  let replay_store = strict001_strict_store()
  let replayed = replay_store.replay_operation_log(decoded)
  assert_eq(replayed, decoded.entries)
}

///|
async test "main baseline index replay is independent of parent clock advances" {
  let store = strict001_strict_store()
  ignore(store.create_index("main", strict001_composite_index_request()))
  let branch = "main-index-replay"
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    sim001_clock_payload(strict_composite_index_build_millis),
  )
  assert_eq(advanced.status, 0)
  let query = execute_simulation_rpc_async(
    store,
    branch,
    run_query_path,
    core004_smoke_encode(strict001_smoke_composite_query()),
  )
  assert_eq(query.status, 0)
  let decoded = decode_operation_log(
    encode_operation_log(store.operation_log(branch)),
  )

  let replay_store = strict001_strict_store()
  ignore(replay_store.create_index("main", strict001_composite_index_request()))
  ignore(replay_store.advance_branch_clock("main", 1234L))
  let replayed = replay_store.replay_operation_log(decoded)
  assert_eq(replayed, decoded.entries)
}

///|
test "index creation validates definitions and identical creation is idempotent" {
  let store = strict001_strict_store()
  let request = strict001_composite_index_request()
  let created = store.create_index("branch-index-validation", request)
  ignore(store.advance_branch_clock("branch-index-validation", 1000L))
  let duplicate = store.create_index("branch-index-validation", request)
  assert_eq(duplicate.name, created.name)
  assert_eq(duplicate.ready_at_virtual_millis, created.ready_at_virtual_millis)

  expect_status_error(
    () => {
      ignore(
        store.create_index(
          "branch-index-validation",
          strict001_index_request("users", false, []),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.create_index(
          "branch-index-validation",
          strict001_index_request("users", false, [
            strict001_index_field("age", false, false),
            strict001_index_field("age", false, false),
          ]),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.create_index(
          "branch-index-validation",
          strict001_index_request("users", false, [
            strict001_index_field("tags", true, true),
          ]),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "index control wire roundtrip and delete validation" {
  let request = strict001_composite_index_request()
  let decoded_request : CreateIndexRequest = decode_control_message(
    encode_control_message(request),
  )
  assert_eq(decoded_request, request)

  let store = strict001_strict_store()
  let created = store.create_index("branch-wire", request)
  let decoded_index : CompositeIndex = decode_control_message(
    encode_control_message(created),
  )
  assert_eq(decoded_index, created)
  let list = store.list_indexes("branch-wire")
  let decoded_list : CompositeIndexList = decode_control_message(
    encode_control_message(list),
  )
  assert_eq(decoded_list, list)

  store.delete_index("branch-wire", DeleteIndexRequest::{ name: created.name, })
  assert_eq(store.list_indexes("branch-wire").indexes.length(), 0)
  expect_status_error(
    () => {
      store.delete_index("branch-wire", DeleteIndexRequest::{
        name: created.name,
      })
    },
    @moonrpc.Status::NotFound,
  )
}

///|
test "production profile control wire roundtrip and validation" {
  let profile = ProductionProfile::{ profile: "strict", }
  let decoded : ProductionProfile = decode_control_message(
    encode_control_message(profile),
  )
  assert_eq(decoded, profile)
  assert_true(parse_production_profile("strict"))
  assert_true(!parse_production_profile("compat"))
  expect_status_error(
    () => ignore(parse_production_profile("permissive")),
    @moonrpc.Status::InvalidArgument,
  )
}
