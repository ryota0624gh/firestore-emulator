///|
using @store {
  type BranchDocuments,
  type DocumentStore,
  batch_get_documents_path,
  commit_path,
  create_document_path,
  decode_batch_get_documents_request,
  decode_commit_request,
  decode_create_document_request,
  decode_delete_document_request,
  decode_get_document_request,
  decode_list_documents_request,
  decode_run_query_request,
  decode_update_document_request,
  delete_document_path,
  get_document_path,
  list_documents_path,
  push_unique,
  run_query_path,
  update_document_path,
  write_fault_document_name,
}

///|
using @fault {
  type FaultRequestContext,
  type FaultRule,
  fault_context,
  fault_target_matches,
}
