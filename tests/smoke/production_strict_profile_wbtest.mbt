///|
fn production_strict_profile_strict_store() -> DocumentStore {
  let store = DocumentStore::new()
  store.set_production_strict(true)
  store
}

///|
fn production_strict_profile_large_string(length : Int32) -> String {
  let chars : Array[Char] = []
  for _ in 0..<length {
    chars.push('x')
  }
  String::from_array(chars)
}

///|
fn production_strict_profile_timestamp_value(
  millis : Int64,
) -> @firestore.Value {
  let value : @firestore.Value = Default::default()
  value.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_from_unix_millis(millis),
  )
  value
}

///|
fn production_strict_profile_create_request(
  collection_id : String,
  document_id : String,
  document : @firestore.Document,
) -> @firestore.CreateDocumentRequest {
  let request = document_crud_create_request(document_id, document)
  request.collection_id = collection_id
  request
}

///|
fn production_strict_profile_nested_ttl_document(
  field_name : String,
  expiration_millis : Int64,
) -> @firestore.Document {
  let document = document_crud_document("")
  let metadata : Map[String, @firestore.Value] = Map([])
  metadata[field_name] = production_strict_profile_timestamp_value(
    expiration_millis,
  )
  document.fields["metadata"] = map_value(metadata)
  document
}

///|
fn production_strict_profile_score_update(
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
fn production_strict_profile_composite_query() -> @firestore.StructuredQuery {
  let query = structured_query_query("users")
  query.where_ = Some(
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
  query
}

///|
fn production_strict_profile_index_field(
  field_path : String,
  descending : Bool,
  array_contains : Bool,
) -> CompositeIndexField {
  CompositeIndexField::{ field_path, descending, array_contains, }
}

///|
fn production_strict_profile_index_request(
  collection_id : String,
  all_descendants : Bool,
  fields : Array[CompositeIndexField],
) -> CreateIndexRequest {
  CreateIndexRequest::{ collection_id, all_descendants, fields, }
}

///|
fn production_strict_profile_composite_index_request() -> CreateIndexRequest {
  production_strict_profile_index_request("users", false, [
    production_strict_profile_index_field("tags", false, true),
    production_strict_profile_index_field("age", false, false),
  ])
}

///|
async fn production_strict_profile_run_query_status(
  store : DocumentStore,
  branch : String,
  query : @firestore.StructuredQuery,
  now_millis : Int64,
) -> Int32 {
  try {
    ignore(
      store.run_query(branch, structured_query_run_request(query), now_millis),
    )
    0
  } catch {
    @wire.StatusError(status, _) => status.code()
    _ => -1
  }
}

///|
test "strict profile enforces the production document size limit" {
  let strict = production_strict_profile_strict_store()
  let document = document_crud_document("")
  document.fields["payload"] = string_value(
    production_strict_profile_large_string(strict_max_document_bytes),
  )
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          document_crud_create_request("large", document),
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
      document_crud_create_request("large", document),
      1000L,
    ),
  )
}

///|
fn production_strict_profile_nested_map_value(
  levels : Int32,
) -> @firestore.Value {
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
  let strict = production_strict_profile_strict_store()
  let long_field = document_crud_document("")
  long_field.fields[production_strict_profile_large_string(1501)] = string_value(
    "x",
  )
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          document_crud_create_request("long-field", long_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let reserved_field = document_crud_document("")
  reserved_field.fields["__reserved__"] = string_value("x")
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          document_crud_create_request("reserved-field", reserved_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let deep_field = document_crud_document("")
  deep_field.fields["nested"] = production_strict_profile_nested_map_value(20)
  expect_status_error(
    () => {
      ignore(
        strict.create_document(
          "branch-a",
          document_crud_create_request("deep-field", deep_field),
          1000L,
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )

  let long_named_document = document_crud_document("")
  let segment = production_strict_profile_large_string(1500)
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
      document_crud_create_request("reserved-field", reserved_field),
      1000L,
    ),
  )
}

///|
test "strict profile throttles hot document writes and compat does not" {
  let strict = production_strict_profile_strict_store()
  ignore(
    strict.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  for i in 0..<4 {
    ignore(
      strict.update_document(
        "branch-a",
        production_strict_profile_score_update(
          document_crud_alice(),
          (i + 2).to_int64(),
        ),
        1001L + i.to_int64(),
      ),
    )
  }
  expect_status_error(
    () => {
      ignore(
        strict.update_document(
          "branch-a",
          production_strict_profile_score_update(document_crud_alice(), 9L),
          1005L,
        ),
      )
    },
    @moonrpc.Status::ResourceExhausted,
  )
  ignore(
    strict.update_document(
      "branch-a",
      production_strict_profile_score_update(document_crud_alice(), 10L),
      2001L,
    ),
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      document_crud_create_request("alice", document_crud_document("")),
      1000L,
    ),
  )
  for i in 0..<7 {
    ignore(
      compat.update_document(
        "branch-a",
        production_strict_profile_score_update(
          document_crud_alice(),
          (i + 2).to_int64(),
        ),
        1001L + i.to_int64(),
      ),
    )
  }
}

///|
async test "strict composite query requires an explicit index and deterministic build" {
  let query = production_strict_profile_composite_query()
  let base = simulation_initial_clock_millis()
  let compat = DocumentStore::new()
  assert_eq(
    production_strict_profile_run_query_status(
      compat,
      "branch-a",
      query,
      base + 1L,
    ),
    0,
  )

  let strict = production_strict_profile_strict_store()
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "branch-a",
      query,
      base + 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  // A missing strict query never starts an implicit build in the follow-up
  // explicit-index model.
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "branch-a",
      query,
      base + 10000L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )

  let created = strict.create_index(
    "branch-a",
    production_strict_profile_composite_index_request(),
  )
  assert_eq(created.state, "BUILDING")
  assert_eq(
    created.ready_at_virtual_millis,
    base + 1L + strict_composite_index_build_millis,
  )
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "branch-a",
      query,
      base + 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "branch-a",
      query,
      created.ready_at_virtual_millis - 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    production_strict_profile_run_query_status(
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

  let baseline = production_strict_profile_strict_store()
  ignore(
    baseline.create_index(
      "main",
      production_strict_profile_composite_index_request(),
    ),
  )
  assert_eq(
    production_strict_profile_run_query_status(
      baseline,
      "branch-copy",
      query,
      base + 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    production_strict_profile_run_query_status(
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
  let strict = production_strict_profile_strict_store()
  ignore(
    strict.set_ttl_policy("branch-a", TtlPolicy::{
      collection_id: "users",
      field_path: "ttl",
    }),
  )
  let document = document_crud_document("")
  document.fields["ttl"] = production_strict_profile_timestamp_value(1000L)
  ignore(
    strict.create_document(
      "branch-a",
      document_crud_create_request("expiring", document),
      1000L,
    ),
  )
  let name = document_crud_parent() + "/users/expiring"
  cleanup_strict_ttl_documents(
    strict.production_strict,
    strict.branch("branch-a"),
    1000L + strict_ttl_delete_delay_millis - 1L,
  )
  ignore(strict.get_document("branch-a", document_crud_get_request(name)))
  cleanup_strict_ttl_documents(
    strict.production_strict,
    strict.branch("branch-a"),
    1000L + strict_ttl_delete_delay_millis,
  )
  expect_status_error(
    () => {
      ignore(strict.get_document("branch-a", document_crud_get_request(name)))
    },
    @moonrpc.Status::NotFound,
  )

  let compat = DocumentStore::new()
  ignore(
    compat.create_document(
      "branch-a",
      document_crud_create_request("expiring", document),
      1000L,
    ),
  )
  cleanup_strict_ttl_documents(
    compat.production_strict,
    compat.branch("branch-a"),
    1000L + strict_ttl_delete_delay_millis,
  )
  ignore(compat.get_document("branch-a", document_crud_get_request(name)))
}

///|
test "TTL policy cleans only the configured collection field" {
  let strict = production_strict_profile_strict_store()
  ignore(
    strict.set_ttl_policy("branch-ttl-fields", TtlPolicy::{
      collection_id: "users",
      field_path: "metadata.expiresAt",
    }),
  )
  ignore(
    strict.create_document(
      "branch-ttl-fields",
      production_strict_profile_create_request(
        "users",
        "configured",
        production_strict_profile_nested_ttl_document("expiresAt", 1000L),
      ),
      1000L,
    ),
  )
  let legacy = document_crud_document("")
  legacy.fields["ttl"] = production_strict_profile_timestamp_value(1000L)
  ignore(
    strict.create_document(
      "branch-ttl-fields",
      production_strict_profile_create_request("users", "legacy-only", legacy),
      1001L,
    ),
  )
  ignore(
    strict.create_document(
      "branch-ttl-fields",
      production_strict_profile_create_request(
        "orders",
        "other-collection",
        production_strict_profile_nested_ttl_document("expiresAt", 1000L),
      ),
      1002L,
    ),
  )
  cleanup_strict_ttl_documents(
    strict.production_strict,
    strict.branch("branch-ttl-fields"),
    1000L + strict_ttl_delete_delay_millis,
  )
  expect_status_error(
    () => {
      ignore(
        strict.get_document(
          "branch-ttl-fields",
          document_crud_get_request(
            document_crud_parent() + "/users/configured",
          ),
        ),
      )
    },
    @moonrpc.Status::NotFound,
  )
  ignore(
    strict.get_document(
      "branch-ttl-fields",
      document_crud_get_request(document_crud_parent() + "/users/legacy-only"),
    ),
  )
  ignore(
    strict.get_document(
      "branch-ttl-fields",
      document_crud_get_request(
        document_crud_parent() + "/orders/other-collection",
      ),
    ),
  )
}

///|
test "TTL policy replacement and delete control cleanup eligibility" {
  let strict = production_strict_profile_strict_store()
  ignore(
    strict.set_ttl_policy("branch-ttl-change", TtlPolicy::{
      collection_id: "users",
      field_path: "first",
    }),
  )
  let first_only = document_crud_document("")
  first_only.fields["first"] = production_strict_profile_timestamp_value(1000L)
  let second_only = document_crud_document("")
  second_only.fields["second"] = production_strict_profile_timestamp_value(
    1000L,
  )
  ignore(
    strict.create_document(
      "branch-ttl-change",
      production_strict_profile_create_request(
        "users", "first-only", first_only,
      ),
      1000L,
    ),
  )
  ignore(
    strict.create_document(
      "branch-ttl-change",
      production_strict_profile_create_request(
        "users", "second-only", second_only,
      ),
      1001L,
    ),
  )
  ignore(
    strict.set_ttl_policy("branch-ttl-change", TtlPolicy::{
      collection_id: "users",
      field_path: "second",
    }),
  )
  cleanup_strict_ttl_documents(
    strict.production_strict,
    strict.branch("branch-ttl-change"),
    1000L + strict_ttl_delete_delay_millis,
  )
  ignore(
    strict.get_document(
      "branch-ttl-change",
      document_crud_get_request(document_crud_parent() + "/users/first-only"),
    ),
  )
  expect_status_error(
    () => {
      ignore(
        strict.get_document(
          "branch-ttl-change",
          document_crud_get_request(
            document_crud_parent() + "/users/second-only",
          ),
        ),
      )
    },
    @moonrpc.Status::NotFound,
  )

  strict.delete_ttl_policy("branch-ttl-change", TtlPolicyKey::{
    collection_id: "users",
  })
  cleanup_strict_ttl_documents(
    strict.production_strict,
    strict.branch("branch-ttl-change"),
    1000L + strict_ttl_delete_delay_millis + 1000L,
  )
  ignore(
    strict.get_document(
      "branch-ttl-change",
      document_crud_get_request(document_crud_parent() + "/users/first-only"),
    ),
  )
}

///|
test "TTL policy administration validates definitions and frozen main writes" {
  let store = production_strict_profile_strict_store()
  expect_status_error(
    () => {
      ignore(
        store.set_ttl_policy("branch-ttl-validation", TtlPolicy::{
          collection_id: "users",
          field_path: "__name__",
        }),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.set_ttl_policy("branch-ttl-validation", TtlPolicy::{
          collection_id: "users",
          field_path: "bad..path",
        }),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
  expect_status_error(
    () => {
      ignore(
        store.get_ttl_policy("branch-ttl-validation", TtlPolicyKey::{
          collection_id: "users",
        }),
      )
    },
    @moonrpc.Status::NotFound,
  )
  expect_status_error(
    () => {
      store.delete_ttl_policy("branch-ttl-validation", TtlPolicyKey::{
        collection_id: "users",
      })
    },
    @moonrpc.Status::NotFound,
  )

  let frozen_store = production_strict_profile_strict_store()
  ignore(frozen_store.branch("branch-ttl-freezes-main"))
  expect_status_error(
    () => {
      ignore(
        frozen_store.set_ttl_policy("main", TtlPolicy::{
          collection_id: "users",
          field_path: "expiresAt",
        }),
      )
    },
    @moonrpc.Status::FailedPrecondition,
  )
}

///|
test "branch reset and main baseline preserve TTL policies deterministically" {
  let store = production_strict_profile_strict_store()
  let parent_policy = TtlPolicy::{
    collection_id: "users",
    field_path: "metadata.expiresAt",
  }
  ignore(store.set_ttl_policy("parent", parent_policy))
  store.create_branch("child", "parent", 0L)
  assert_eq(
    store.get_ttl_policy("child", TtlPolicyKey::{ collection_id: "users", }),
    parent_policy,
  )
  ignore(
    store.set_ttl_policy("child", TtlPolicy::{
      collection_id: "users",
      field_path: "other",
    }),
  )
  store.reset_branch("child", "parent", 0L)
  assert_eq(
    store.get_ttl_policy("child", TtlPolicyKey::{ collection_id: "users", }),
    parent_policy,
  )

  let main_store = production_strict_profile_strict_store()
  ignore(main_store.set_ttl_policy("main", parent_policy))
  main_store.create_branch("child-of-main", "main", 0L)
  assert_eq(
    main_store.get_ttl_policy("child-of-main", TtlPolicyKey::{
      collection_id: "users",
    }),
    parent_policy,
  )
  assert_eq(
    operation_log(main_store, "child-of-main").baseline_fingerprint,
    main_baseline_fingerprint(main_store),
  )
  let without_policy = production_strict_profile_strict_store()
  assert_true(
    main_baseline_fingerprint(main_store) !=
    main_baseline_fingerprint(without_policy),
  )
}

///|
async test "TTL policy operation log replay reproduces cleanup state" {
  let store = production_strict_profile_strict_store()
  let branch = "production-strict-ttl-replay"
  let first_policy = TtlPolicy::{
    collection_id: "users",
    field_path: "expire_a",
  }
  let set_policy = execute_simulation_rpc_async(
    store,
    branch,
    set_ttl_policy_path,
    encode_control_message(first_policy),
  )
  assert_eq(set_policy.status, 0)
  let expiration = simulation_initial_clock_millis()
  let first_document = document_crud_document("")
  first_document.fields["expire_a"] = production_strict_profile_timestamp_value(
    expiration,
  )
  let second_document = document_crud_document("")
  second_document.fields["expire_b"] = production_strict_profile_timestamp_value(
    expiration,
  )
  let first_create = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(
      production_strict_profile_create_request(
        "users", "ttl-replay-first", first_document,
      ),
    ),
  )
  assert_eq(first_create.status, 0)
  let second_create = execute_simulation_rpc_async(
    store,
    branch,
    create_document_path,
    document_crud_smoke_encode(
      production_strict_profile_create_request(
        "users", "ttl-replay-second", second_document,
      ),
    ),
  )
  assert_eq(second_create.status, 0)
  let half_delay = strict_ttl_delete_delay_millis / 2L
  let first_advance = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(half_delay),
  )
  assert_eq(first_advance.status, 0)
  ignore(
    store.get_document(
      branch,
      document_crud_get_request(
        document_crud_parent() + "/users/ttl-replay-first",
      ),
    ),
  )
  ignore(
    store.get_document(
      branch,
      document_crud_get_request(
        document_crud_parent() + "/users/ttl-replay-second",
      ),
    ),
  )

  let replace_policy = execute_simulation_rpc_async(
    store,
    branch,
    set_ttl_policy_path,
    encode_control_message(TtlPolicy::{
      collection_id: "users",
      field_path: "expire_b",
    }),
  )
  assert_eq(replace_policy.status, 0)
  let second_advance = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(half_delay),
  )
  assert_eq(second_advance.status, 0)
  ignore(
    store.get_document(
      branch,
      document_crud_get_request(
        document_crud_parent() + "/users/ttl-replay-first",
      ),
    ),
  )
  expect_status_error(
    () => {
      ignore(
        store.get_document(
          branch,
          document_crud_get_request(
            document_crud_parent() + "/users/ttl-replay-second",
          ),
        ),
      )
    },
    @moonrpc.Status::NotFound,
  )

  let state_before = encode_branch_state(store, branch)
  let log = operation_log(store, branch)
  let decoded = decode_operation_log(encode_operation_log(log))
  assert_eq(decoded, log)
  let replay_store = production_strict_profile_strict_store()
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
  assert_eq(encode_branch_state(replay_store, branch), state_before)
}

///|
async test "strict profile operation log replay reproduces production errors" {
  let store = production_strict_profile_strict_store()
  let branch = "production-strict-profile-replay"
  let query_payload = structured_query_smoke_encode(
    production_strict_profile_smoke_composite_query(),
  )
  let missing_query = execute_simulation_rpc_async(
    store, branch, run_query_path, query_payload,
  )
  assert_eq(missing_query.status, @moonrpc.Status::FailedPrecondition.code())
  let create_index = execute_simulation_rpc_async(
    store,
    branch,
    create_index_path,
    encode_control_message(production_strict_profile_composite_index_request()),
  )
  assert_eq(create_index.status, 0)
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(strict_composite_index_build_millis),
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
    document_crud_smoke_encode(document_crud_smoke_create_request()),
  )
  assert_eq(created.status, 0)
  for i in 0..<4 {
    let updated = execute_simulation_rpc_async(
      store,
      branch,
      update_document_path,
      document_crud_smoke_encode(
        production_strict_profile_smoke_update((i + 2).to_int64()),
      ),
    )
    assert_eq(updated.status, 0)
  }
  let throttled = execute_simulation_rpc_async(
    store,
    branch,
    update_document_path,
    document_crud_smoke_encode(production_strict_profile_smoke_update(9L)),
  )
  assert_eq(throttled.status, @moonrpc.Status::ResourceExhausted.code())

  let log = operation_log(store, branch)
  let serialized = encode_operation_log(log)
  let decoded = decode_operation_log(serialized)
  assert_eq(decoded, log)
  let replay_store = production_strict_profile_strict_store()
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
}

///|
fn production_strict_profile_and_query(
  filters : Array[@firestore.StructuredQuery_Filter],
) -> @firestore.StructuredQuery {
  let query = structured_query_query("users")
  query.where_ = Some(
    structured_query_composite_filter(
      @firestore.StructuredQuery_CompositeFilter_Operator::AND,
      filters,
    ),
  )
  query
}

///|
fn production_strict_profile_ordered_query(
  paths : Array[String],
  collection_group : Bool,
) -> @firestore.StructuredQuery {
  let query = structured_query_query("users")
  query.from[0].all_descendants = collection_group
  for path in paths {
    query.order_by.push(
      structured_query_order(
        path,
        @firestore.StructuredQuery_Direction::ASCENDING,
      ),
    )
  }
  query
}

///|
fn production_strict_profile_equality_range_query() -> @firestore.StructuredQuery {
  production_strict_profile_and_query([
    structured_query_field_filter(
      "state",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("active"),
    ),
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
  ])
}

///|
async fn production_strict_profile_explicit_index_make_ready(
  store : DocumentStore,
  branch : String,
  query : @firestore.StructuredQuery,
  request : CreateIndexRequest,
) -> Unit {
  let base = simulation_initial_clock_millis()
  assert_eq(
    production_strict_profile_run_query_status(store, branch, query, base + 1L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  let created = store.create_index(branch, request)
  ignore(
    advance_branch_clock(store, branch, strict_composite_index_build_millis),
  )
  assert_eq(
    production_strict_profile_run_query_status(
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
  let strict = production_strict_profile_strict_store()
  let base = simulation_initial_clock_millis()
  let equality_only = production_strict_profile_and_query([
    structured_query_field_filter(
      "state",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      string_value("active"),
    ),
    structured_query_field_filter(
      "active",
      @firestore.StructuredQuery_FieldFilter_Operator::EQUAL,
      structured_query_boolean(true),
    ),
  ])
  let range_same_field = production_strict_profile_and_query([
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL,
      integer_value(20L),
    ),
    structured_query_field_filter(
      "age",
      @firestore.StructuredQuery_FieldFilter_Operator::LESS_THAN,
      integer_value(40L),
    ),
  ])
  let array_only = production_strict_profile_and_query([
    structured_query_field_filter(
      "tags",
      @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS,
      string_value("x"),
    ),
  ])
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "shape-eq",
      equality_only,
      base + 1L,
    ),
    0,
  )
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "shape-range-one",
      range_same_field,
      base + 1L,
    ),
    0,
  )
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "shape-array",
      array_only,
      base + 1L,
    ),
    0,
  )
  assert_eq(
    production_strict_profile_run_query_status(
      strict,
      "shape-one-order",
      production_strict_profile_ordered_query(["age"], false),
      base + 1L,
    ),
    0,
  )

  let compat = DocumentStore::new()
  let equality_range = production_strict_profile_equality_range_query()
  let array_range = production_strict_profile_composite_query()
  let multi_order = production_strict_profile_ordered_query(
    ["age", "displayName"],
    false,
  )
  let collection_group_order = production_strict_profile_ordered_query(
    ["age"],
    true,
  )
  for
    query in [equality_range, array_range, multi_order, collection_group_order] {
    assert_eq(
      production_strict_profile_run_query_status(
        compat,
        "shape-compat",
        query,
        base + 1L,
      ),
      0,
    )
    assert_eq(
      production_strict_profile_run_query_status(
        strict,
        "shape-missing",
        query,
        base + 1L,
      ),
      @moonrpc.Status::FailedPrecondition.code(),
    )
  }

  production_strict_profile_explicit_index_make_ready(
    strict,
    "shape-equality-range",
    equality_range,
    production_strict_profile_index_request("users", false, [
      production_strict_profile_index_field("state", false, false),
      production_strict_profile_index_field("age", false, false),
    ]),
  )
  production_strict_profile_explicit_index_make_ready(
    strict,
    "shape-array-range",
    array_range,
    production_strict_profile_composite_index_request(),
  )
  production_strict_profile_explicit_index_make_ready(
    strict,
    "shape-multi-order",
    multi_order,
    production_strict_profile_index_request("users", false, [
      production_strict_profile_index_field("age", false, false),
      production_strict_profile_index_field("displayName", false, false),
    ]),
  )
  production_strict_profile_explicit_index_make_ready(
    strict,
    "shape-collection-group",
    collection_group_order,
    production_strict_profile_index_request("users", true, [
      production_strict_profile_index_field("age", false, false),
    ]),
  )
}

///|
async test "branch reset restores the parent index definition set deterministically" {
  let store = production_strict_profile_strict_store()
  store.create_branch("parent", "main", 0L)
  let parent_index = store.create_index(
    "parent",
    production_strict_profile_composite_index_request(),
  )
  store.create_branch("child", "parent", 0L)
  assert_eq(store.list_indexes("child").indexes.length(), 1)

  let child_only = production_strict_profile_index_request("users", false, [
    production_strict_profile_index_field("age", false, false),
    production_strict_profile_index_field("displayName", false, false),
  ])
  ignore(store.create_index("child", child_only))
  assert_eq(store.list_indexes("child").indexes.length(), 2)

  store.reset_branch("child", "parent", 0L)
  let indexes = store.list_indexes("child")
  assert_eq(indexes.indexes.length(), 1)
  assert_eq(indexes.indexes[0].name, parent_index.name)
  ignore(
    advance_branch_clock(
      store,
      "child",
      strict_composite_index_build_millis + 1L,
    ),
  )
  assert_eq(
    production_strict_profile_run_query_status(
      store,
      "child",
      production_strict_profile_composite_query(),
      parent_index.ready_at_virtual_millis,
    ),
    0,
  )
}

///|
async test "branch baselines restart inherited index builds deterministically" {
  let store = production_strict_profile_strict_store()
  let base = simulation_initial_clock_millis()
  store.create_branch("ready-parent", "main", 0L)
  ignore(
    store.create_index(
      "ready-parent",
      production_strict_profile_composite_index_request(),
    ),
  )
  ignore(
    advance_branch_clock(
      store, "ready-parent", strict_composite_index_build_millis,
    ),
  )
  store.create_branch("ready-child", "ready-parent", 0L)

  store.create_branch("building-parent", "main", 0L)
  ignore(
    store.create_index(
      "building-parent",
      production_strict_profile_composite_index_request(),
    ),
  )
  ignore(advance_branch_clock(store, "building-parent", 2000L))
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
      production_strict_profile_run_query_status(
        store,
        branch,
        production_strict_profile_composite_query(),
        base + strict_composite_index_build_millis - 1L,
      ),
      @moonrpc.Status::FailedPrecondition.code(),
    )
    assert_eq(
      production_strict_profile_run_query_status(
        store,
        branch,
        production_strict_profile_composite_query(),
        base + strict_composite_index_build_millis,
      ),
      0,
    )
  }
}

///|
async test "mutable parent replay baseline preserves explicit index definitions" {
  let store = production_strict_profile_strict_store()
  store.create_branch("index-parent", "main", 0L)
  ignore(
    store.create_index(
      "index-parent",
      production_strict_profile_composite_index_request(),
    ),
  )
  store.create_branch("index-child", "index-parent", 0L)

  let advanced = execute_simulation_rpc_async(
    store,
    "index-child",
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(
      strict_composite_index_build_millis + 1L,
    ),
  )
  assert_eq(advanced.status, 0)
  let query = execute_simulation_rpc_async(
    store,
    "index-child",
    run_query_path,
    structured_query_smoke_encode(
      production_strict_profile_smoke_composite_query(),
    ),
  )
  assert_eq(query.status, 0)

  let log = operation_log(store, "index-child")
  assert_eq(log.baseline_kind, OperationLogBaselineKind::MutableParent)
  assert_true(log.baseline_snapshot.length() > 0)
  let decoded = decode_operation_log(encode_operation_log(log))
  let replay_store = production_strict_profile_strict_store()
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
}

///|
async test "main baseline index replay is independent of parent clock advances" {
  let store = production_strict_profile_strict_store()
  ignore(
    store.create_index(
      "main",
      production_strict_profile_composite_index_request(),
    ),
  )
  let branch = "main-index-replay"
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(strict_composite_index_build_millis),
  )
  assert_eq(advanced.status, 0)
  let query = execute_simulation_rpc_async(
    store,
    branch,
    run_query_path,
    structured_query_smoke_encode(
      production_strict_profile_smoke_composite_query(),
    ),
  )
  assert_eq(query.status, 0)
  let decoded = decode_operation_log(
    encode_operation_log(operation_log(store, branch)),
  )

  let replay_store = production_strict_profile_strict_store()
  ignore(
    replay_store.create_index(
      "main",
      production_strict_profile_composite_index_request(),
    ),
  )
  ignore(advance_branch_clock(replay_store, "main", 1234L))
  let replayed = replay_operation_log(replay_store, decoded)
  assert_eq(replayed, decoded.entries)
}

///|
test "index creation validates definitions and identical creation is idempotent" {
  let store = production_strict_profile_strict_store()
  let request = production_strict_profile_composite_index_request()
  let created = store.create_index("branch-index-validation", request)
  ignore(advance_branch_clock(store, "branch-index-validation", 1000L))
  let duplicate = store.create_index("branch-index-validation", request)
  assert_eq(duplicate.name, created.name)
  assert_eq(duplicate.ready_at_virtual_millis, created.ready_at_virtual_millis)

  expect_status_error(
    () => {
      ignore(
        store.create_index(
          "branch-index-validation",
          production_strict_profile_index_request("users", false, []),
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
          production_strict_profile_index_request("users", false, [
            production_strict_profile_index_field("age", false, false),
            production_strict_profile_index_field("age", false, false),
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
          production_strict_profile_index_request("users", false, [
            production_strict_profile_index_field("tags", true, true),
          ]),
        ),
      )
    },
    @moonrpc.Status::InvalidArgument,
  )
}

///|
test "index control wire roundtrip and delete validation" {
  let request = production_strict_profile_composite_index_request()
  let decoded_request : CreateIndexRequest = decode_control_message(
    encode_control_message(request),
  )
  assert_eq(decoded_request, request)

  let store = production_strict_profile_strict_store()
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
