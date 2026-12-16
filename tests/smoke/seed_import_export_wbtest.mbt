///|
test "leveldb log roundtrips empty and fragmented records with stable crc" {
  assert_eq(leveldb_masked_crc(1, b"abc"), 2649256178U)
  assert_eq(leveldb_masked_crc(1, b""), 1126705925U)
  assert_eq(leveldb_masked_crc(2, b"x"), 981419426U)
  let sizes = [0, 1, 100, 32760, 32761, 32762, 32768, 65536]
  let writer = LevelLogWriter::new()
  for size in sizes {
    writer.write_record(Bytes::make(size, b'x'))
  }
  let reader = LevelLogReader::new(writer.bytes())
  for size in sizes {
    match reader.next_record() {
      Some(record) => assert_eq(record.length(), size)
      None => fail("missing record of size \{size}")
    }
  }
  assert_true(reader.next_record() is None)
}

///|
test "official export entity roundtrips Firestore typed values" {
  let document : @firestore.Document = Default::default()
  document.name = "projects/p/databases/(default)/documents/items/item"
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = 1700000000L
  timestamp.nanos = 123456000
  document.fields["when"] = timestamp_firestore_value(timestamp)
  document.fields["location"] = geo_firestore_value(35.0, 139.0)
  document.fields["owner"] = reference_firestore_value(
    "projects/p/databases/(default)/documents/users/owner",
  )
  document.fields["payload"] = bytes_firestore_value(b"\x00\x01\xff")
  document.fields["empty"] = array_value([])
  document.fields["labels"] = array_value([string_value("a"), integer_value(2)])
  let nested : Map[String, @firestore.Value] = Map([])
  nested["leaf"] = string_value("value")
  document.fields["nested"] = map_value(nested)

  let decoded = decode_export_entity(encode_export_entity(document))
  assert_eq(decoded.name, document.name)
  assert_eq(decoded.fields, document.fields)
}

///|
test "seed import canonicalizes document order for reproducible revisions" {
  let store = DocumentStore::new()
  let z_document : @firestore.Document = Default::default()
  z_document.name = "projects/p/databases/(default)/documents/items/z"
  let a_document : @firestore.Document = Default::default()
  a_document.name = "projects/p/databases/(default)/documents/items/a"
  assert_eq(import_seed_documents(store, [z_document, a_document]), 2)
  let state = store.branch("main")
  assert_eq(state.document_revisions[a_document.name], 1L)
  assert_eq(state.document_revisions[z_document.name], 2L)
}

///|
test "JSON fixture parses tagged values and relative references" {
  let documents = parse_seed_fixture(
    (
      #|{
      #|  "version": 1,
      #|  "project": "p",
      #|  "documents": [{
      #|    "path": "items/item",
      #|    "fields": {
      #|      "int": { "$integer": "9223372036854775807" },
      #|      "double": { "$double": "1.25" },
      #|      "timestamp": { "$timestamp": { "seconds": "1700000000", "nanos": 7 } },
      #|      "geo": { "$geoPoint": { "latitude": 1.5, "longitude": 2.5 } },
      #|      "reference": { "$reference": "users/owner" },
      #|      "bytes": { "$bytes": "AAH/" }
      #|    }
      #|  }]
      #|}
    ),
  )
  assert_eq(documents.length(), 1)
  let fields = documents[0].fields
  assert_eq(fields["int"], integer_value(9223372036854775807L))
  assert_eq(fields["double"], double_value(1.25))
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = 1700000000L
  timestamp.nanos = 7
  assert_eq(fields["timestamp"], timestamp_firestore_value(timestamp))
  assert_eq(fields["geo"], geo_firestore_value(1.5, 2.5))
  assert_eq(
    fields["reference"],
    reference_firestore_value(
      "projects/p/databases/(default)/documents/users/owner",
    ),
  )
  assert_eq(fields["bytes"], bytes_firestore_value(b"\x00\x01\xff"))
}

///|
fn seed_import_export_index_metadata_error(text : String) -> String {
  try {
    ignore(parse_seed_index_metadata(text))
    "expected index metadata parsing to fail"
  } catch {
    Failure::Failure(message) => message
    error => "unexpected error type: \{error}"
  }
}

///|
test "composite index metadata rejects malformed input and version mismatch" {
  let malformed = seed_import_export_index_metadata_error("{")
  assert_true(malformed.contains("index metadata JSON parse failed"))

  let version_mismatch = seed_import_export_index_metadata_error(
    (
      #|{
      #|  "kind": "firestore-emulator/composite-indexes",
      #|  "version": 2,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "indexes": []
      #|}
    ),
  )
  assert_true(version_mismatch.contains("unsupported index metadata version 2"))

  let wrong_shape = seed_import_export_index_metadata_error(
    (
      #|{
      #|  "kind": "firestore-emulator/composite-indexes",
      #|  "version": 1,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "indexes": [{
      #|    "name": "not-canonical",
      #|    "collectionId": "users",
      #|    "allDescendants": false,
      #|    "readyAtVirtualMillis": "1704067200000",
      #|    "fields": [{ "fieldPath": "age", "mode": "ASCENDING" }]
      #|  }]
      #|}
    ),
  )
  assert_true(wrong_shape.contains("canonical definition"))
}

///|
fn seed_import_export_ttl_metadata_error(text : String) -> String {
  try {
    ignore(parse_seed_ttl_metadata(text))
    "expected TTL metadata parsing to fail"
  } catch {
    Failure::Failure(message) => message
    error => "unexpected error type: \{error}"
  }
}

///|
test "TTL policy metadata rejects malformed input and version mismatch" {
  let malformed = seed_import_export_ttl_metadata_error("{")
  assert_true(malformed.contains("TTL metadata JSON parse failed"))

  let version_mismatch = seed_import_export_ttl_metadata_error(
    (
      #|{
      #|  "kind": "firestore-emulator/ttl-policies",
      #|  "version": 2,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "policies": []
      #|}
    ),
  )
  assert_true(version_mismatch.contains("unsupported TTL metadata version 2"))

  let duplicate = seed_import_export_ttl_metadata_error(
    (
      #|{
      #|  "kind": "firestore-emulator/ttl-policies",
      #|  "version": 1,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "policies": [
      #|    { "collectionId": "users", "fieldPath": "expiresAt" },
      #|    { "collectionId": "users", "fieldPath": "other" }
      #|  ]
      #|}
    ),
  )
  assert_true(duplicate.contains("duplicate TTL metadata entry"))

  let invalid = seed_import_export_ttl_metadata_error(
    (
      #|{
      #|  "kind": "firestore-emulator/ttl-policies",
      #|  "version": 1,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "policies": [{ "collectionId": "users", "fieldPath": "__name__" }]
      #|}
    ),
  )
  assert_true(invalid.contains("invalid TTL policy definition"))
}

///|
async test "frozen main export/import restores indexes for fingerprint replay and strict readiness" {
  let source = production_strict_profile_strict_store()
  let seed_document : @firestore.Document = Default::default()
  seed_document.name = "projects/p/databases/(default)/documents/users/seeded"
  seed_document.fields["score"] = integer_value(1)
  seed_document.fields["expiresAt"] = timestamp_firestore_value(
    timestamp_from_unix_millis(simulation_initial_clock_millis()),
  )
  assert_eq(import_seed_documents(source, [seed_document]), 1)
  ignore(
    source.set_ttl_policy("main", TtlPolicy::{
      collection_id: "users",
      field_path: "expiresAt",
    }),
  )
  let created = source.create_index(
    "main",
    production_strict_profile_composite_index_request(),
  )
  ignore(advance_branch_clock(source, "main", 2000L))
  let export_clock = branch_clock_millis(source, "main")

  let branch = "frozen-main-export-replay"
  let branch_index = execute_simulation_rpc_async(
    source,
    branch,
    create_index_path,
    encode_control_message(
      production_strict_profile_index_request("users", false, [
        production_strict_profile_index_field("state", false, false),
        production_strict_profile_index_field("age", false, false),
      ]),
    ),
  )
  assert_eq(branch_index.status, 0)
  let branch_policy = execute_simulation_rpc_async(
    source,
    branch,
    set_ttl_policy_path,
    encode_control_message(TtlPolicy::{
      collection_id: "branchOnly",
      field_path: "expiresAt",
    }),
  )
  assert_eq(branch_policy.status, 0)
  let advanced = execute_simulation_rpc_async(
    source,
    branch,
    advance_virtual_clock_path,
    deterministic_simulation_clock_payload(strict_ttl_delete_delay_millis),
  )
  assert_eq(advanced.status, 0)
  let expired_read = execute_simulation_rpc_async(
    source,
    branch,
    get_document_path,
    document_crud_smoke_encode(document_crud_get_request(seed_document.name)),
  )
  assert_eq(expired_read.status, @moonrpc.Status::NotFound.code())
  let query = execute_simulation_rpc_async(
    source,
    branch,
    run_query_path,
    structured_query_smoke_encode(
      production_strict_profile_smoke_composite_query(),
    ),
  )
  assert_eq(query.status, 0)
  let branch_index_query = execute_simulation_rpc_async(
    source,
    branch,
    run_query_path,
    structured_query_smoke_encode(
      structured_query_run_request(
        production_strict_profile_equality_range_query(),
      ),
    ),
  )
  assert_eq(branch_index_query.status, 0)
  let log = operation_log(source, branch)
  let source_fingerprint = main_baseline_fingerprint(source)

  let dir = "/tmp/firestore-emulator-frozen-main-roundtrip"
  if @fs.exists(dir) {
    @fs.rmdir(dir, recursive=true, allow_missing=true)
  }
  assert_eq(export_frozen_main(source, dir), 1)
  assert_true(
    @fs.exists(dir + "/firestore_export/firestore-emulator-indexes.json"),
  )
  assert_true(
    @fs.exists(dir + "/firestore_export/firestore-emulator-ttl-policies.json"),
  )

  let imported = production_strict_profile_strict_store()
  assert_eq(load_seed_import_file(imported, dir), 1)
  assert_eq(main_baseline_fingerprint(imported), source_fingerprint)
  let imported_direct = production_strict_profile_strict_store()
  assert_eq(
    load_seed_import_file(
      imported_direct,
      dir + "/firestore_export/firestore_export.overall_export_metadata",
    ),
    1,
  )
  assert_eq(imported_direct.list_indexes("main").indexes.length(), 1)
  assert_eq(
    imported_direct.get_ttl_policy("main", TtlPolicyKey::{
      collection_id: "users",
    }),
    TtlPolicy::{ collection_id: "users", field_path: "expiresAt", },
  )

  let decoded = decode_operation_log(encode_operation_log(log))
  let replayed = replay_operation_log(imported, decoded)
  assert_eq(replayed, decoded.entries)
  assert_eq(
    imported.get_ttl_policy(branch, TtlPolicyKey::{ collection_id: "users", }),
    TtlPolicy::{ collection_id: "users", field_path: "expiresAt", },
  )
  assert_eq(
    imported.get_ttl_policy(branch, TtlPolicyKey::{
      collection_id: "branchOnly",
    }),
    TtlPolicy::{ collection_id: "branchOnly", field_path: "expiresAt", },
  )

  let indexes = imported.list_indexes("main")
  assert_eq(indexes.indexes.length(), 1)
  assert_eq(indexes.indexes[0].name, created.name)
  let expected_ready = simulation_initial_clock_millis() +
    (created.ready_at_virtual_millis - export_clock)
  assert_eq(indexes.indexes[0].ready_at_virtual_millis, expected_ready)
  let strict_query = production_strict_profile_composite_query()
  assert_eq(
    production_strict_profile_run_query_status(
      imported,
      "main",
      strict_query,
      expected_ready - 1L,
    ),
    @moonrpc.Status::FailedPrecondition.code(),
  )
  assert_eq(
    production_strict_profile_run_query_status(
      imported, "main", strict_query, expected_ready,
    ),
    0,
  )
}

///|
async test "official exports without index metadata still import and malformed sidecars fail explicitly" {
  let dir = "/tmp/firestore-emulator-missing-sidecar-metadata"
  if @fs.exists(dir) {
    @fs.rmdir(dir, recursive=true, allow_missing=true)
  }
  assert_eq(write_official_seed_export([], dir, 1704067200000000L), 0)
  let imported = DocumentStore::new()
  assert_eq(load_seed_import_file(imported, dir), 0)
  assert_eq(imported.list_indexes("main").indexes.length(), 0)
  assert_eq(imported.list_ttl_policies("main").policies.length(), 0)

  @fs.write_file(
    dir + "/firestore_export/firestore-emulator-ttl-policies.json",
    "{malformed",
    create_mode=CreateOrTruncate,
  )
  let ttl_message = try {
    ignore(load_seed_import_file(DocumentStore::new(), dir))
    "expected malformed TTL metadata to fail"
  } catch {
    Failure::Failure(failure) => failure
    error => "unexpected error type: \{error}"
  }
  assert_true(ttl_message.contains("TTL metadata JSON parse failed"))

  @fs.write_file(
    dir + "/firestore_export/firestore-emulator-ttl-policies.json",
    (
      #|{
      #|  "kind": "firestore-emulator/ttl-policies",
      #|  "version": 1,
      #|  "exportedAtVirtualMillis": "1704067200000",
      #|  "policies": []
      #|}
    ),
    create_mode=CreateOrTruncate,
  )
  @fs.write_file(
    dir + "/firestore_export/firestore-emulator-indexes.json",
    "{malformed",
    create_mode=CreateOrTruncate,
  )
  let message = try {
    ignore(load_seed_import_file(DocumentStore::new(), dir))
    "expected malformed index metadata to fail"
  } catch {
    Failure::Failure(failure) => failure
    error => "unexpected error type: \{error}"
  }
  assert_true(message.contains("index metadata JSON parse failed"))
}
