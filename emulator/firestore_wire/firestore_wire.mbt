///|
/// Shared Firestore RPC status helpers and protobuf payload codecs.

///|
pub fn invalid_argument(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::InvalidArgument, message)
}

///|
pub fn failed_precondition(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::FailedPrecondition, message)
}

///|
pub fn not_found(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::NotFound, message)
}

///|
pub fn already_exists(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::AlreadyExists, message)
}

///|
pub fn aborted(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::Aborted, message)
}

///|
pub fn resource_exhausted(message : String) -> @wire.StatusError {
  @wire.StatusError(@moonrpc.Status::ResourceExhausted, message)
}

///|
pub fn require_argument(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise invalid_argument(message)
  }
}

///|
pub fn encode_document(document : @firestore.Document) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(document, writer)
  writer.to_bytes()
}

///|
pub fn encode_list_documents_response(
  response : @firestore.ListDocumentsResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
pub fn encode_batch_get_documents_response(
  response : @firestore.BatchGetDocumentsResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
pub fn encode_commit_response(
  response : @firestore.CommitResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
pub fn encode_begin_transaction_response(
  response : @firestore.BeginTransactionResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
pub fn decode_begin_transaction_request(
  payload : Bytes,
) -> @firestore.BeginTransactionRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed BeginTransactionRequest protobuf")
  }
}

///|
pub fn decode_rollback_request(
  payload : Bytes,
) -> @firestore.RollbackRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed RollbackRequest protobuf")
  }
}

///|
pub fn decode_commit_request(payload : Bytes) -> @firestore.CommitRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed CommitRequest protobuf")
  }
}

///|
pub fn decode_get_document_request(
  payload : Bytes,
) -> @firestore.GetDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed GetDocumentRequest protobuf")
  }
}

///|
pub fn decode_create_document_request(
  payload : Bytes,
) -> @firestore.CreateDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed CreateDocumentRequest protobuf")
  }
}

///|
pub fn decode_update_document_request(
  payload : Bytes,
) -> @firestore.UpdateDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed UpdateDocumentRequest protobuf")
  }
}

///|
pub fn decode_delete_document_request(
  payload : Bytes,
) -> @firestore.DeleteDocumentRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed DeleteDocumentRequest protobuf")
  }
}

///|
pub fn decode_batch_get_documents_request(
  payload : Bytes,
) -> @firestore.BatchGetDocumentsRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed BatchGetDocumentsRequest protobuf")
  }
}

///|
pub fn decode_list_documents_request(
  payload : Bytes,
) -> @firestore.ListDocumentsRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed ListDocumentsRequest protobuf")
  }
}

///|
pub fn encode_run_query_response(
  response : @firestore.RunQueryResponse,
) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(response, writer)
  writer.to_bytes()
}

///|
pub fn decode_run_query_request(
  payload : Bytes,
) -> @firestore.RunQueryRequest raise {
  try @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read catch {
    _ => raise invalid_argument("malformed RunQueryRequest protobuf")
  }
}

///|
/// Firestore unary RPC paths.

///|
pub let get_document_path : String = "/google.firestore.v1.Firestore/GetDocument"

///|
pub let create_document_path : String = "/google.firestore.v1.Firestore/CreateDocument"

///|
pub let update_document_path : String = "/google.firestore.v1.Firestore/UpdateDocument"

///|
pub let delete_document_path : String = "/google.firestore.v1.Firestore/DeleteDocument"

///|
pub let batch_get_documents_path : String = "/google.firestore.v1.Firestore/BatchGetDocuments"

///|
pub let commit_path : String = "/google.firestore.v1.Firestore/Commit"

///|
pub let begin_transaction_path : String = "/google.firestore.v1.Firestore/BeginTransaction"

///|
pub let rollback_path : String = "/google.firestore.v1.Firestore/Rollback"

///|
pub let list_documents_path : String = "/google.firestore.v1.Firestore/ListDocuments"

///|
pub let run_query_path : String = "/google.firestore.v1.Firestore/RunQuery"

///|
pub let listen_stream_path : String = "/google.firestore.v1.Firestore/Listen"

///|
pub let write_stream_path : String = "/google.firestore.v1.Firestore/Write"
