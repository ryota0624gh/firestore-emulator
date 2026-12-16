///|
using @store {
  type DocumentStore,
  decode_batch_get_documents_request,
  decode_begin_transaction_request,
  decode_commit_request,
  decode_create_document_request,
  decode_delete_document_request,
  decode_get_document_request,
  decode_list_documents_request,
  decode_run_query_request,
  decode_rollback_request,
  decode_update_document_request,
  encode_batch_get_documents_response,
  encode_begin_transaction_response,
  encode_commit_response,
  encode_document,
  encode_list_documents_response,
  encode_run_query_response,
  batch_get_documents_path,
  begin_transaction_path,
  commit_path,
  create_document_path,
  delete_document_path,
  get_document_path,
  list_documents_path,
  rollback_path,
  run_query_path,
  update_document_path,
  write_stream_path,
  query_scan_chunk,
}

///|
using @listen {
  decode_write_stream_request,
  encode_stream_proto,
  apply_write_stream_request,
}

///|
/// Dispatch one unary request payload. BatchGetDocuments is server-streaming,
/// so every dispatch returns the response messages to write before OK.
pub fn dispatch_document_rpc(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  now_millis : Int64,
) -> Array[Bytes] raise {
  if path == get_document_path {
    let request = decode_get_document_request(payload)
    let response = store.get_document(branch, request)
    [encode_document(response)]
  } else if path == create_document_path {
    let request = decode_create_document_request(payload)
    let response = store.create_document(branch, request, now_millis)
    [encode_document(response)]
  } else if path == update_document_path {
    let request = decode_update_document_request(payload)
    let response = store.update_document(branch, request, now_millis)
    [encode_document(response)]
  } else if path == delete_document_path {
    let request = decode_delete_document_request(payload)
    store.delete_document(branch, request, now_millis)
    [b""]
  } else if path == batch_get_documents_path {
    let request = decode_batch_get_documents_request(payload)
    let responses = store.batch_get_documents(branch, request, now_millis)
    let encoded : Array[Bytes] = []
    for response in responses {
      encoded.push(encode_batch_get_documents_response(response))
    }
    encoded
  } else if path == commit_path {
    let request = decode_commit_request(payload)
    let response = store.commit_documents(branch, request, now_millis)
    [encode_commit_response(response)]
  } else if path == begin_transaction_path {
    let request = decode_begin_transaction_request(payload)
    let response = store.begin_transaction(branch, request, now_millis)
    [encode_begin_transaction_response(response)]
  } else if path == rollback_path {
    let request = decode_rollback_request(payload)
    store.rollback_transaction(branch, request)
    [b""]
  } else if path == list_documents_path {
    let request = decode_list_documents_request(payload)
    let response = store.list_documents(branch, request)
    [encode_list_documents_response(response)]
  } else if path == write_stream_path {
    let request = decode_write_stream_request(payload)
    let response = apply_write_stream_request(
      store, branch, request, now_millis,
    )
    [encode_stream_proto(response)]
  } else {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "Firestore RPC is implemented by CORE-005 and later issues: " + path,
    )
  }
}

///|
/// Async dispatch used by worker processes. RunQuery copies a lightweight
/// snapshot first, then scans/filters/encodes in bounded chunks and yields
/// between chunks to reduce head-of-line blocking in the worker event loop.
pub async fn dispatch_document_rpc_async(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
  now_millis : Int64,
) -> Array[Bytes] {
  if path != run_query_path {
    return dispatch_document_rpc(store, branch, path, payload, now_millis)
  }
  let request = decode_run_query_request(payload)
  let responses = store.run_query(branch, request, now_millis)
  let encoded : Array[Bytes] = []
  let mut count = 0
  for response in responses {
    encoded.push(encode_run_query_response(response))
    count += 1
    if count % query_scan_chunk == 0 {
      @async.sleep(0)
    }
  }
  encoded
}
