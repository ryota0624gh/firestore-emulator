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
  assert_eq(store.import_seed_documents([z_document, a_document]), 2)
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
