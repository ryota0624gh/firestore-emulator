///|
fn seed_import_export_document_name() -> String {
  document_crud_smoke_parent() + "/items/imported"
}

///|
fn seed_import_export_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("seed import export smoke: \{message}")
  }
}

///|
async fn seed_import_export_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=document_crud_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn seed_import_export_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  seed_import_export_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  seed_import_export_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
async fn seed_import_export_get_named_document(
  channel : @net.MuxChannel,
  branch : String,
  name : String,
) -> @firestore.Document {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  let bytes = seed_import_export_single_response(
    seed_import_export_rpc(
      channel,
      branch,
      get_document_path,
      document_crud_smoke_encode(request),
    ),
    "GetDocument imported seed",
  )
  document_crud_smoke_decode_document(bytes)
}

///|
async fn seed_import_export_get_document(
  channel : @net.MuxChannel,
  branch : String,
) -> @firestore.Document {
  seed_import_export_get_named_document(
    channel,
    branch,
    seed_import_export_document_name(),
  )
}

///|
fn seed_import_export_expected_fields() -> Map[String, @firestore.Value] {
  let fields : Map[String, @firestore.Value] = Map([])
  fields["name"] = string_value("imported")
  fields["score"] = integer_value(42)
  fields["ratio"] = double_value(1.25)
  fields["precise_int"] = integer_value(9223372036854775807L)
  fields["flag"] = bool_firestore_value(true)
  fields["missing"] = null_firestore_value()
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = 1700000000L
  timestamp.nanos = 123456000
  fields["when"] = timestamp_firestore_value(timestamp)
  fields["location"] = geo_firestore_value(35.681236, 139.767125)
  fields["owner"] = reference_firestore_value(
    document_crud_smoke_parent() + "/users/owner",
  )
  fields["payload"] = bytes_firestore_value(b"\x00\x01\x02\xff")
  fields["labels"] = array_value([
    string_value("alpha"),
    integer_value(2),
    bool_firestore_value(false),
  ])
  let nested : Map[String, @firestore.Value] = Map([])
  nested["leaf"] = string_value("nested-value")
  fields["nested"] = map_value(nested)
  fields
}

///|
fn seed_import_export_verify_document(
  document : @firestore.Document,
) -> Unit raise {
  seed_import_export_expect(
    document.name == seed_import_export_document_name(),
    "imported document name mismatch: \{document.name}",
  )
  let expected = seed_import_export_expected_fields()
  seed_import_export_expect(
    document.fields.length() == expected.length(),
    "imported document field count \{document.fields.length()} != \{expected.length()}",
  )
  for name, expected_value in expected {
    match document.fields.get(name) {
      Some(actual) =>
        if actual != expected_value {
          let detail = match actual.value_type {
            @firestore.Value_ValueType::TimestampValue(timestamp) =>
              " actual timestamp seconds=\{timestamp.seconds} nanos=\{timestamp.nanos}"
            _ => ""
          }
          raise Failure::Failure(
            "seed import export smoke: field \{name} mismatch" + detail,
          )
        }
      None =>
        raise Failure::Failure(
          "seed import export smoke: field \{name} is missing",
        )
    }
  }
}

///|
fn seed_import_export_compare_exported_fields(
  exported : Array[@firestore.Document],
) -> Unit raise {
  seed_import_export_expect(
    exported.length() == 1,
    "export contained \{exported.length()} documents, expected 1",
  )
  seed_import_export_verify_document(exported[0])
}

///|
fn seed_import_export_captured_name(path : String) -> String {
  "projects/demo-fireside-export-oracle/databases/(default)/documents/" + path
}

///|
fn seed_import_export_expect_field(
  document : @firestore.Document,
  name : String,
  expected : @firestore.Value,
) -> Unit raise {
  match document.fields.get(name) {
    Some(actual) =>
      seed_import_export_expect(
        actual == expected,
        "captured field \{name} mismatch",
      )
    None =>
      raise Failure::Failure(
        "seed import export smoke: captured field \{name} is missing",
      )
  }
}

///|
async fn seed_import_export_verify_captured_official_fixture(
  channel : @net.MuxChannel,
) -> Unit {
  let target = seed_import_export_get_named_document(
    channel,
    "main",
    seed_import_export_captured_name("fireside_export_fixture/reference-target"),
  )
  seed_import_export_expect_field(
    target,
    "kind",
    string_value("reference-target"),
  )
  let values = seed_import_export_get_named_document(
    channel,
    "main",
    seed_import_export_captured_name("fireside_export_fixture/values"),
  )
  seed_import_export_expect_field(values, "emptyArray", array_value([]))
  seed_import_export_expect_field(
    values,
    "array",
    array_value([
      null_firestore_value(),
      bool_firestore_value(true),
      integer_value(42),
      double_value(4.25),
      string_value("array-value"),
    ]),
  )
  seed_import_export_expect_field(
    values,
    "bytes",
    bytes_firestore_value(b"\x00\x01\x02\x7f\x80\xff"),
  )
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = 1700000000L
  timestamp.nanos = 123000000
  seed_import_export_expect_field(
    values,
    "timestamp",
    timestamp_firestore_value(timestamp),
  )
  seed_import_export_expect_field(
    values,
    "location",
    geo_firestore_value(3.139, 101.6869),
  )
  seed_import_export_expect_field(
    values,
    "reference",
    reference_firestore_value(
      seed_import_export_captured_name(
        "fireside_export_fixture/reference-target",
      ),
    ),
  )
  let leaf = seed_import_export_get_named_document(
    channel,
    "main",
    seed_import_export_captured_name(
      "fireside_export_fixture/parent/children/leaf",
    ),
  )
  seed_import_export_expect_field(leaf, "depth", integer_value(2))
}

///|
/// Verify deterministic startup seeding, frozen-main export, and the exported
/// official format. The workflow runs this mode once against a JSON-seeded
/// router and once against a router seeded from the generated official export.
pub async fn run_seed_import_export_smoke(
  listen_addr : String,
  output_dir : String,
  phase : String,
) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()

    if phase != "captured" {
      let imported = seed_import_export_get_document(channel, "main")
      seed_import_export_verify_document(imported)
    }

    if phase == "json" {
      let (early_status, _, _) = seed_import_export_rpc(
        channel,
        "main",
        export_main_path,
        @utf8.encode(output_dir + "-early"),
      )
      seed_import_export_expect(
        early_status == @moonrpc.Status::FailedPrecondition.code(),
        "ExportMain before freeze returned status \{early_status}, expected FAILED_PRECONDITION",
      )
      // First non-main Firestore access freezes logical main.
      // Export must not depend on which worker materialized that branch.
      let frozen_copy = seed_import_export_get_document(
        channel, "seed-import-export-freeze",
      )
      seed_import_export_verify_document(frozen_copy)
      let summary_bytes = seed_import_export_single_response(
        seed_import_export_rpc(
          channel,
          "main",
          export_main_path,
          @utf8.encode(output_dir),
        ),
        "ExportMain",
      )
      let summary = @utf8.decode_lossy(summary_bytes[:])
      seed_import_export_expect(
        summary.has_prefix("documents=1 path="),
        "unexpected ExportMain summary: \{summary}",
      )
      let exported = read_official_seed_export(
        output_dir +
        "/firestore_export/firestore_export.overall_export_metadata",
      )
      seed_import_export_compare_exported_fields(exported)
      println("SEED_IMPORT_EXPORT_SMOKE_OK phase=json exported=1")
    } else if phase == "official" {
      println("SEED_IMPORT_EXPORT_SMOKE_OK phase=official")
    } else if phase == "captured" {
      seed_import_export_verify_captured_official_fixture(channel)
      println("SEED_IMPORT_EXPORT_SMOKE_OK phase=captured")
    } else {
      raise Failure::Failure("seed import export smoke: unknown phase \{phase}")
    }
  })
}
