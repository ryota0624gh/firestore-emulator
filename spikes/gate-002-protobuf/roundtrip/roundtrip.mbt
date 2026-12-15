///|
pub fn timestamp(seconds : Int64, nanos : Int32) -> @wellknown.Timestamp {
  let timestamp : @wellknown.Timestamp = Default::default()
  timestamp.seconds = seconds
  timestamp.nanos = nanos
  timestamp
}

///|
pub fn int32_value(value : Int32) -> @wellknown.Int32Value {
  let wrapped : @wellknown.Int32Value = Default::default()
  wrapped.value = value
  wrapped
}

///|
pub fn encode_document(document : @firestore.Document) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(document, writer)
  writer.to_bytes()
}

///|
pub fn decode_document(bytes : Bytes) -> @firestore.Document raise {
  @protobuf.BytesReader::from_bytes(bytes) |> @protobuf.Read::read
}

///|
pub fn encode_value(value : @firestore.Value) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(value, writer)
  writer.to_bytes()
}

///|
pub fn decode_value(bytes : Bytes) -> @firestore.Value raise {
  @protobuf.BytesReader::from_bytes(bytes) |> @protobuf.Read::read
}

///|
pub fn encode_structured_query(
  query : @firestore.StructuredQuery,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(query, writer)
  writer.to_bytes()
}

///|
pub fn decode_structured_query(
  bytes : Bytes,
) -> @firestore.StructuredQuery raise {
  @protobuf.BytesReader::from_bytes(bytes) |> @protobuf.Read::read
}

///|
pub fn encode_commit_request(request : @firestore.CommitRequest) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(request, writer)
  writer.to_bytes()
}

///|
pub fn decode_commit_request(bytes : Bytes) -> @firestore.CommitRequest raise {
  @protobuf.BytesReader::from_bytes(bytes) |> @protobuf.Read::read
}
