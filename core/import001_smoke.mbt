///|
fn import001_document_name() -> String {
  core003_smoke_parent() + "/items/imported"
}

///|
fn import001_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("IMPORT-001 smoke: \{message}")
  }
}

///|
async fn import001_rpc(
  channel : @net.MuxChannel,
  branch : String,
  path : String,
  payload : Bytes,
) -> (Int32, Array[Bytes], String) {
  let reply = channel.unary(
    path,
    payload,
    metadata=core003_smoke_metadata(branch),
    timeout_millis=3000,
  )
  (reply.grpc_status, reply.messages, reply.grpc_message)
}

///|
fn import001_single_response(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  import001_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  import001_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
async fn import001_get_named_document(
  channel : @net.MuxChannel,
  branch : String,
  name : String,
) -> @firestore.Document {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = name
  let bytes = import001_single_response(
    import001_rpc(
      channel,
      branch,
      get_document_path,
      core003_smoke_encode(request),
    ),
    "GetDocument imported seed",
  )
  core003_smoke_decode_document(bytes)
}

///|
async fn import001_get_document(
  channel : @net.MuxChannel,
  branch : String,
) -> @firestore.Document {
  import001_get_named_document(channel, branch, import001_document_name())
}

///|
fn import001_expected_fields() -> Map[String, @firestore.Value] {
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
    core003_smoke_parent() + "/users/owner",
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
fn import001_verify_document(document : @firestore.Document) -> Unit raise {
  import001_expect(
    document.name == import001_document_name(),
    "imported document name mismatch: \{document.name}",
  )
  let expected = import001_expected_fields()
  import001_expect(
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
            "IMPORT-001 smoke: field \{name} mismatch" + detail,
          )
        }
      None =>
        raise Failure::Failure("IMPORT-001 smoke: field \{name} is missing")
    }
  }
}

///|
fn import001_compare_exported_fields(
  exported : Array[@firestore.Document],
) -> Unit raise {
  import001_expect(
    exported.length() == 1,
    "export contained \{exported.length()} documents, expected 1",
  )
  import001_verify_document(exported[0])
}

///|
fn import001_captured_name(path : String) -> String {
  "projects/demo-fireside-export-oracle/databases/(default)/documents/" + path
}

///|
fn import001_expect_field(
  document : @firestore.Document,
  name : String,
  expected : @firestore.Value,
) -> Unit raise {
  match document.fields.get(name) {
    Some(actual) =>
      import001_expect(actual == expected, "captured field \{name} mismatch")
    None =>
      raise Failure::Failure(
        "IMPORT-001 smoke: captured field \{name} is missing",
      )
  }
}

///|
async fn import001_verify_captured_official_fixture(
  channel : @net.MuxChannel,
) -> Unit {
  let target = import001_get_named_document(
    channel,
    "main",
    import001_captured_name("fireside_export_fixture/reference-target"),
  )
  import001_expect_field(target, "kind", string_value("reference-target"))
  let values = import001_get_named_document(
    channel,
    "main",
    import001_captured_name("fireside_export_fixture/values"),
  )
  import001_expect_field(values, "emptyArray", array_value([]))
  import001_expect_field(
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
  import001_expect_field(
    values,
    "bytes",
    bytes_firestore_value(b"\x00\x01\x02\x7f\x80\xff"),
  )
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = 1700000000L
  timestamp.nanos = 123000000
  import001_expect_field(
    values,
    "timestamp",
    timestamp_firestore_value(timestamp),
  )
  import001_expect_field(
    values,
    "location",
    geo_firestore_value(3.139, 101.6869),
  )
  import001_expect_field(
    values,
    "reference",
    reference_firestore_value(
      import001_captured_name("fireside_export_fixture/reference-target"),
    ),
  )
  let leaf = import001_get_named_document(
    channel,
    "main",
    import001_captured_name("fireside_export_fixture/parent/children/leaf"),
  )
  import001_expect_field(leaf, "depth", integer_value(2))
}

///|
/// Verify deterministic startup seeding, frozen-main export, and the exported
/// official format. The workflow runs this mode once against a JSON-seeded
/// router and once against a router seeded from the generated official export.
pub async fn run_import001_smoke(
  listen_addr : String,
  output_dir : String,
  phase : String,
) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())
    defer pump.cancel()

    if phase != "captured" {
      let imported = import001_get_document(channel, "main")
      import001_verify_document(imported)
    }

    if phase == "json" {
      let (early_status, _, _) = import001_rpc(
        channel,
        "main",
        export_main_path,
        @utf8.encode(output_dir + "-early"),
      )
      import001_expect(
        early_status == @moonrpc.Status::FailedPrecondition.code(),
        "ExportMain before freeze returned status \{early_status}, expected FAILED_PRECONDITION",
      )
      // First non-main Firestore access freezes logical main under BRANCH-001.
      // Export must not depend on which worker materialized that branch.
      let frozen_copy = import001_get_document(channel, "import001-freeze")
      import001_verify_document(frozen_copy)
      let summary_bytes = import001_single_response(
        import001_rpc(
          channel,
          "main",
          export_main_path,
          @utf8.encode(output_dir),
        ),
        "ExportMain",
      )
      let summary = @utf8.decode_lossy(summary_bytes[:])
      import001_expect(
        summary.has_prefix("documents=1 path="),
        "unexpected ExportMain summary: \{summary}",
      )
      let exported = read_official_seed_export(
        output_dir +
        "/firestore_export/firestore_export.overall_export_metadata",
      )
      import001_compare_exported_fields(exported)
      println("IMPORT001_SMOKE_OK phase=json exported=1")
    } else if phase == "official" {
      println("IMPORT001_SMOKE_OK phase=official")
    } else if phase == "captured" {
      import001_verify_captured_official_fixture(channel)
      println("IMPORT001_SMOKE_OK phase=captured")
    } else {
      raise Failure::Failure("IMPORT-001 smoke: unknown phase \{phase}")
    }
  })
}
