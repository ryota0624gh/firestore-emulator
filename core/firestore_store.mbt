///|
/// Branch-scoped in-memory Firestore document store and unary/server-streaming
/// RPC dispatch for CORE-003 document operations.

///|
priv struct BranchDocuments {
  mut documents : Map[String, @firestore.Document]
  mut next_auto_id : Int64
}

///|
pub struct DocumentStore {
  priv branches : Map[String, BranchDocuments]
}

///|
pub fn DocumentStore::new() -> DocumentStore {
  DocumentStore::{ branches: Map([]), }
}

///|
fn DocumentStore::branch(
  self : DocumentStore,
  branch : String,
) -> BranchDocuments {
  match self.branches.get(branch) {
    Some(state) => state
    None => {
      let state = BranchDocuments::{ documents: Map([]), next_auto_id: 0L, }
      self.branches[branch] = state
      state
    }
  }
}

///|
fn clone_documents(
  documents : Map[String, @firestore.Document],
) -> Map[String, @firestore.Document] {
  let cloned : Map[String, @firestore.Document] = Map([])
  for name, document in documents {
    cloned[name] = clone_document(document)
  }
  cloned
}

///|
fn clone_branch(state : BranchDocuments) -> BranchDocuments {
  BranchDocuments::{
    documents: clone_documents(state.documents),
    next_auto_id: state.next_auto_id,
  }
}

///|
fn next_auto_document_id(state : BranchDocuments) -> String {
  state.next_auto_id = state.next_auto_id + 1
  let mut id = state.next_auto_id.to_string()
  while id.length() < 20 {
    id = "0" + id
  }
  id
}

///|
fn check_precondition(
  precondition : @firestore.Precondition?,
  existing : @firestore.Document?,
) -> Unit raise {
  match precondition {
    None => ()
    Some(current) =>
      match current.condition_type {
        @firestore.Precondition_ConditionType::Exists(required) =>
          if required && existing is None {
            raise failed_precondition("the document does not exist")
          } else if !required && existing is Some(_) {
            raise failed_precondition("the document already exists")
          }
        @firestore.Precondition_ConditionType::UpdateTime(expected) => {
          require_argument(
            expected.nanos % 1000 == 0,
            "precondition update_time must be microsecond aligned",
          )
          match existing {
            Some(document) =>
              match document.update_time {
                Some(actual) =>
                  if !timestamp_equal(actual, expected) {
                    raise failed_precondition(
                      "the document update_time does not match",
                    )
                  }
                None =>
                  raise failed_precondition("the document has no update_time")
              }
            None => raise failed_precondition("the document does not exist")
          }
        }
        @firestore.Precondition_ConditionType::NotSet => ()
      }
  }
}

///|
fn reject_get_consistency(
  selector : @firestore.GetDocumentRequest_ConsistencySelector,
) -> Unit raise {
  match selector {
    @firestore.GetDocumentRequest_ConsistencySelector::NotSet => ()
    _ =>
      raise @wire.StatusError(
        @moonrpc.Status::Unimplemented,
        "transaction and read_time consistency are implemented by CORE-005 and later issues",
      )
  }
}

///|
fn reject_list_consistency(
  selector : @firestore.ListDocumentsRequest_ConsistencySelector,
) -> Unit raise {
  match selector {
    @firestore.ListDocumentsRequest_ConsistencySelector::NotSet => ()
    _ =>
      raise @wire.StatusError(
        @moonrpc.Status::Unimplemented,
        "transaction and read_time consistency are implemented by CORE-005 and later issues",
      )
  }
}

///|
fn reject_batch_get_consistency(
  selector : @firestore.BatchGetDocumentsRequest_ConsistencySelector,
) -> Unit raise {
  match selector {
    @firestore.BatchGetDocumentsRequest_ConsistencySelector::NotSet => ()
    _ =>
      raise @wire.StatusError(
        @moonrpc.Status::Unimplemented,
        "transaction and read_time consistency are implemented by CORE-005 and later issues",
      )
  }
}

///|
pub fn DocumentStore::get_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.GetDocumentRequest,
) -> @firestore.Document raise {
  validate_document_name(request.name)
  validate_mask(request.mask)
  reject_get_consistency(request.consistency_selector)
  let state = self.branch(branch)
  match state.documents.get(request.name) {
    Some(document) => apply_read_mask(document, request.mask)
    None => raise not_found("document not found: " + request.name)
  }
}

///|
pub fn DocumentStore::create_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.CreateDocumentRequest,
  now_millis : Int64,
) -> @firestore.Document raise {
  validate_parent_name(request.parent)
  validate_collection_id(request.collection_id)
  validate_mask(request.mask)
  let input = match request.document {
    Some(document) => document
    None => raise invalid_argument("document is required")
  }
  require_argument(
    input.name == "",
    "CreateDocumentRequest.document.name must not be set",
  )
  let state = self.branch(branch)
  let document_id = if request.document_id == "" {
    next_auto_document_id(state)
  } else {
    validate_document_id(request.document_id)
    request.document_id
  }
  let name = request.parent + "/" + request.collection_id + "/" + document_id
  validate_document_name(name)
  if state.documents.get(name) is Some(_) {
    raise already_exists("document already exists: " + name)
  }
  let timestamp = timestamp_from_unix_millis(now_millis)
  let stored : @firestore.Document = Default::default()
  stored.name = name
  for key, value in input.fields {
    stored.fields[key] = clone_value(value)
  }
  stored.create_time = Some(timestamp)
  stored.update_time = Some(timestamp)
  state.documents[name] = stored
  apply_read_mask(stored, request.mask)
}

///|
fn merged_update_fields(
  existing : @firestore.Document?,
  input : @firestore.Document,
  update_mask : @firestore.DocumentMask?,
) -> Map[String, @firestore.Value] raise {
  validate_mask(update_mask)
  match update_mask {
    None => {
      let fields : Map[String, @firestore.Value] = Map([])
      for key, value in input.fields {
        fields[key] = clone_value(value)
      }
      fields
    }
    Some(mask) => {
      let fields : Map[String, @firestore.Value] = Map([])
      match existing {
        Some(document) =>
          for key, value in document.fields {
            fields[key] = clone_value(value)
          }
        None => ()
      }
      let scratch : @firestore.Document = Default::default()
      scratch.fields = fields
      for path in mask.field_paths {
        match get_field(input, path) {
          Some(value) => set_field(scratch, path, value)
          None => delete_field(scratch, path)
        }
      }
      scratch.fields
    }
  }
}

///|
fn update_document_in_state(
  state : BranchDocuments,
  input : @firestore.Document,
  update_mask : @firestore.DocumentMask?,
  current_document : @firestore.Precondition?,
  update_transforms : Array[@firestore.DocumentTransform_FieldTransform],
  now_millis : Int64,
) -> (@firestore.Document, Array[@firestore.Value], Bool) raise {
  validate_document_name(input.name)
  let existing = state.documents.get(input.name)
  check_precondition(current_document, existing)
  let request_time = timestamp_from_unix_millis(now_millis)
  let updated : @firestore.Document = Default::default()
  updated.name = input.name
  updated.fields = merged_update_fields(existing, input, update_mask)
  updated.create_time = match existing {
    Some(document) => document.create_time
    None => Some(request_time)
  }
  let transform_results = apply_field_transforms(
    updated, update_transforms, request_time,
  )
  let changed = match existing {
    Some(document) => document.fields != updated.fields
    None => true
  }
  updated.update_time = match existing {
    Some(document) =>
      if changed {
        Some(request_time)
      } else {
        document.update_time
      }
    None => Some(request_time)
  }
  state.documents[input.name] = clone_document(updated)
  (updated, transform_results, changed)
}

///|
pub fn DocumentStore::update_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.UpdateDocumentRequest,
  now_millis : Int64,
) -> @firestore.Document raise {
  validate_mask(request.update_mask)
  validate_mask(request.mask)
  let input = match request.document {
    Some(document) => document
    None => raise invalid_argument("document is required")
  }
  validate_document_name(input.name)
  let state = self.branch(branch)
  let (updated, _, _) = update_document_in_state(
    state,
    input,
    request.update_mask,
    request.current_document,
    [],
    now_millis,
  )
  apply_read_mask(updated, request.mask)
}

///|
pub fn DocumentStore::delete_document(
  self : DocumentStore,
  branch : String,
  request : @firestore.DeleteDocumentRequest,
) -> Unit raise {
  validate_document_name(request.name)
  let state = self.branch(branch)
  let existing = state.documents.get(request.name)
  check_precondition(request.current_document, existing)
  state.documents.remove(request.name)
}

///|
fn compare_resource_names(left : String, right : String) -> Int32 {
  let left_parts = split_resource_name(left)
  let right_parts = split_resource_name(right)
  let shared = if left_parts.length() < right_parts.length() {
    left_parts.length()
  } else {
    right_parts.length()
  }
  for i in 0..<shared {
    let compared = compare_bytes(
      @utf8.encode(left_parts[i]),
      @utf8.encode(right_parts[i]),
    )
    if compared != 0 {
      return compared
    }
  }
  compare_int32(left_parts.length(), right_parts.length())
}

///|
fn parse_page_token(token : String) -> Int32 raise {
  if token == "" {
    return 0
  }
  let offset = @string.parse_int(token) catch {
    _ => raise invalid_argument("invalid page token")
  }
  if offset < 0 {
    raise invalid_argument("invalid page token")
  }
  offset
}

///|
fn first_path_segment(path : String) -> String {
  match path.split_once("/") {
    Some((first, _)) => first.to_owned()
    None => path
  }
}

///|
fn add_missing_list_document(
  names : Array[String],
  missing : Map[String, Bool],
  name : String,
) -> Unit {
  if missing.get(name) is Some(_) {
    return
  }
  missing[name] = true
  names.push(name)
}

///|
pub fn DocumentStore::list_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.ListDocumentsRequest,
) -> @firestore.ListDocumentsResponse raise {
  validate_parent_name(request.parent)
  validate_mask(request.mask)
  reject_list_consistency(request.consistency_selector)
  if request.collection_id != "" {
    validate_collection_id(request.collection_id)
  }
  let descending = match request.order_by {
    "" | "__name__" | "__name__ asc" | "__name__ ASC" => false
    "__name__ desc" | "__name__ DESC" => true
    _ =>
      raise @wire.StatusError(
        @moonrpc.Status::Unimplemented,
        "ListDocuments field ordering is implemented with query ordering in CORE-004",
      )
  }
  if request.show_missing && request.order_by != "" {
    raise invalid_argument("show_missing requests may not specify order_by")
  }
  if request.page_size < 0 {
    raise invalid_argument("page_size must not be negative")
  }
  let state = self.branch(branch)
  let names : Array[String] = []
  let missing_names : Map[String, Bool] = Map([])
  let parent_prefix = request.parent + "/"
  let collection_prefix = if request.collection_id == "" {
    parent_prefix
  } else {
    parent_prefix + request.collection_id + "/"
  }
  for name, _document in state.documents {
    if request.collection_id == "" {
      if name.has_prefix(parent_prefix) &&
        name.length() > parent_prefix.length() {
        names.push(name)
      }
    } else if name.has_prefix(collection_prefix) {
      let rest = name[collection_prefix.length():].to_owned()
      if rest.length() > 0 && !rest.contains_char('/') {
        names.push(name)
      } else if request.show_missing && rest.length() > 0 {
        let missing_name = collection_prefix + first_path_segment(rest)
        if state.documents.get(missing_name) is None {
          add_missing_list_document(names, missing_names, missing_name)
        }
      }
    }
  }
  names.sort_by(compare_resource_names)
  if descending {
    names.rev_in_place()
  }
  let offset = parse_page_token(request.page_token)
  if offset > names.length() {
    raise invalid_argument("invalid page token")
  }
  let limit = if request.page_size == 0 {
    names.length() - offset
  } else if request.page_size > names.length() - offset {
    names.length() - offset
  } else {
    request.page_size
  }
  let end = offset + limit
  let response : @firestore.ListDocumentsResponse = Default::default()
  for i in offset..<end {
    let name = names[i]
    match state.documents.get(name) {
      Some(document) =>
        response.documents.push(apply_read_mask(document, request.mask))
      None =>
        if missing_names.get(name) is Some(_) {
          let missing : @firestore.Document = Default::default()
          missing.name = name
          response.documents.push(missing)
        }
    }
  }
  if end < names.length() {
    response.next_page_token = end.to_string()
  }
  response
}

///|
pub fn DocumentStore::batch_get_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.BatchGetDocumentsRequest,
  now_millis : Int64,
) -> Array[@firestore.BatchGetDocumentsResponse] raise {
  validate_database_name(request.database)
  validate_mask(request.mask)
  reject_batch_get_consistency(request.consistency_selector)
  let state = self.branch(branch)
  let read_time = timestamp_from_unix_millis(now_millis)
  let responses : Array[@firestore.BatchGetDocumentsResponse] = []
  let seen : Array[String] = []
  for name in request.documents {
    validate_document_name(name)
    require_argument(
      database_name_of_document(name) == request.database,
      "document is not a child of the requested database: " + name,
    )
    let mut duplicate = false
    for existing_name in seen {
      if existing_name == name {
        duplicate = true
        break
      }
    }
    if duplicate {
      continue
    }
    seen.push(name)
    let response : @firestore.BatchGetDocumentsResponse = Default::default()
    response.read_time = Some(read_time)
    match state.documents.get(name) {
      Some(document) =>
        response.result = @firestore.BatchGetDocumentsResponse_Result::Found(
          apply_read_mask(document, request.mask),
        )
      None =>
        response.result = @firestore.BatchGetDocumentsResponse_Result::Missing(
          name,
        )
    }
    responses.push(response)
  }
  responses
}

///|
fn write_result(
  update_time : @wellknown.Timestamp?,
  transform_results : Array[@firestore.Value],
) -> @firestore.WriteResult {
  let result : @firestore.WriteResult = Default::default()
  result.update_time = update_time
  result.transform_results = transform_results
  result
}

///|
/// Apply one protobuf Write inside a branch. This is the shared write engine
/// used by the transform tests now and by Commit/BatchWrite in later issues.
pub fn DocumentStore::apply_write(
  self : DocumentStore,
  branch : String,
  write : @firestore.Write,
  now_millis : Int64,
) -> @firestore.WriteResult raise {
  let state = self.branch(branch)
  match write.operation {
    @firestore.Write_Operation::Update(input) => {
      validate_document_name(input.name)
      let (updated, transform_results, changed) = update_document_in_state(
        state,
        input,
        write.update_mask,
        write.current_document,
        write.update_transforms,
        now_millis,
      )
      ignore(changed)
      write_result(updated.update_time, transform_results)
    }
    @firestore.Write_Operation::Delete(name) => {
      validate_document_name(name)
      require_argument(
        write.update_mask is None,
        "update_mask is valid only for an update write",
      )
      require_argument(
        write.update_transforms.length() == 0,
        "update_transforms are valid only for an update write",
      )
      let existing = state.documents.get(name)
      check_precondition(write.current_document, existing)
      state.documents.remove(name)
      write_result(None, [])
    }
    @firestore.Write_Operation::Transform(transform) => {
      validate_document_name(transform.document)
      require_argument(
        write.update_mask is None,
        "update_mask is valid only for an update write",
      )
      require_argument(
        write.update_transforms.length() == 0,
        "update_transforms are valid only for an update write",
      )
      require_argument(
        transform.field_transforms.length() > 0,
        "DocumentTransform.field_transforms must not be empty",
      )
      let existing = state.documents.get(transform.document)
      check_precondition(write.current_document, existing)
      match existing {
        Some(document) => {
          let request_time = timestamp_from_unix_millis(now_millis)
          let updated = clone_document(document)
          let results = apply_field_transforms(
            updated,
            transform.field_transforms,
            request_time,
          )
          if updated.fields != document.fields {
            updated.update_time = Some(request_time)
          }
          state.documents[transform.document] = clone_document(updated)
          write_result(updated.update_time, results)
        }
        None => raise not_found("document not found: " + transform.document)
      }
    }
    @firestore.Write_Operation::NotSet =>
      raise invalid_argument("write operation is required")
  }
}

///|
fn validate_write_database(
  database : String,
  write : @firestore.Write,
) -> Unit raise {
  let name = match write.operation {
    @firestore.Write_Operation::Update(document) => document.name
    @firestore.Write_Operation::Delete(name) => name
    @firestore.Write_Operation::Transform(transform) => transform.document
    @firestore.Write_Operation::NotSet => ""
  }
  if name != "" {
    validate_document_name(name)
    require_argument(
      database_name_of_document(name) == database,
      "write document is not a child of the requested database: " + name,
    )
  }
}

///|
/// Apply a non-transactional Commit atomically. This exists in CORE-003
/// because protobuf Write is the only public carrier for document transforms;
/// transaction-aware Commit semantics remain CORE-005 scope.
pub fn DocumentStore::commit_documents(
  self : DocumentStore,
  branch : String,
  request : @firestore.CommitRequest,
  now_millis : Int64,
) -> @firestore.CommitResponse raise {
  validate_database_name(request.database)
  require_argument(
    request.writes.length() > 0,
    "CommitRequest.writes must not be empty",
  )
  if request.transaction.length() > 0 {
    raise @wire.StatusError(
      @moonrpc.Status::Unimplemented,
      "transactional Commit is implemented by CORE-005",
    )
  }
  let state = self.branch(branch)
  let working_state = clone_branch(state)
  let working = DocumentStore::new()
  working.branches[branch] = working_state
  let results : Array[@firestore.WriteResult] = []
  for write in request.writes {
    validate_write_database(request.database, write)
    results.push(working.apply_write(branch, write, now_millis))
  }
  state.documents = working_state.documents
  state.next_auto_id = working_state.next_auto_id
  let response : @firestore.CommitResponse = Default::default()
  response.write_results = results
  response.commit_time = Some(timestamp_from_unix_millis(now_millis))
  response
}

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
pub let list_documents_path : String = "/google.firestore.v1.Firestore/ListDocuments"

///|
pub let run_query_path : String = "/google.firestore.v1.Firestore/RunQuery"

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
    store.delete_document(branch, request)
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
  } else if path == list_documents_path {
    let request = decode_list_documents_request(payload)
    let response = store.list_documents(branch, request)
    [encode_list_documents_response(response)]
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
