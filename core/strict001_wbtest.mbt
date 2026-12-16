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
async test "strict composite query fails while the deterministic index build is pending" {
  let query = strict001_composite_query()
  let compat = DocumentStore::new()
  assert_eq(strict001_run_query_status(compat, "branch-a", query, 5000L), 0)

  let strict = strict001_strict_store()
  assert_eq(
    strict001_run_query_status(strict, "branch-a", query, 5000L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(strict, "branch-a", query, 9999L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(strict001_run_query_status(strict, "branch-a", query, 10000L), 0)

  let baseline = strict001_strict_store()
  assert_eq(
    strict001_run_query_status(baseline, "main", query, 5000L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(baseline, "branch-copy", query, 9999L),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    strict001_run_query_status(baseline, "branch-copy", query, 10000L),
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
  let first_query = execute_simulation_rpc_async(
    store, branch, run_query_path, query_payload,
  )
  assert_eq(first_query.status, @moonrpc.Status::FailedPrecondition.code())
  let advanced = execute_simulation_rpc_async(
    store,
    branch,
    advance_virtual_clock_path,
    sim001_clock_payload(5000L),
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
