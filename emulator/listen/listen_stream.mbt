///|
/// Firestore Listen and Write bidirectional stream support inside worker
/// processes. Listen resume tokens are emulator-local big-endian branch
/// revisions; Write stream tokens bind the stream ID to a branch revision.

///|
priv struct RevisionChange {
  name : String
  revision : Int64
  timestamp : @wellknown.Timestamp
}

///|
priv struct ListenTargetSnapshot {
  documents : Map[String, @firestore.Document]
  ordered_names : Array[String]
}

///|
priv struct ListenTargetState {
  target_id : Int32
  target : @firestore.Target
  mut matched_documents : Map[String, @firestore.Document]
  mut ordered_names : Array[String]
}

///|
pub struct ListenClient {
  priv id : Int32
  priv branch : String
  priv conn : @ipc.UnixConn
  priv write_lock : @async.Mutex
  priv targets : Map[Int32, ListenTargetState]
  priv mut active : Bool
}

///|
pub struct ListenRegistry {
  priv mut next_client_id : Int32
  priv clients : Map[Int32, ListenClient]
  priv branch_revisions : Map[String, Int64]
}

///|
pub fn ListenRegistry::new() -> ListenRegistry {
  ListenRegistry::{
    next_client_id: 1,
    clients: Map([]),
    branch_revisions: Map([]),
  }
}

///|
pub fn ListenClient::id(self : ListenClient) -> Int32 {
  self.id
}

///|
pub fn ListenRegistry::open_client(
  self : ListenRegistry,
  branch : String,
  conn : @ipc.UnixConn,
) -> ListenClient {
  let id = self.next_client_id
  self.next_client_id = id + 1
  let client = ListenClient::{
    id,
    branch,
    conn,
    write_lock: @async.Mutex::Mutex(),
    targets: Map([]),
    active: true,
  }
  self.clients[id] = client
  client
}

///|
pub fn ListenRegistry::close_client(self : ListenRegistry, id : Int32) -> Unit {
  match self.clients.get(id) {
    Some(client) => client.active = false
    None => ()
  }
  self.clients.remove(id)
}

///|
pub fn[T : @protobuf.Write] encode_stream_proto(message : T) -> Bytes raise {
  let writer = @buffer.Buffer()
  @protobuf.Write::write(message, writer)
  writer.to_bytes()
}

///|
fn[T : @protobuf.Read] decode_stream_proto(payload : Bytes) -> T raise {
  @protobuf.BytesReader::from_bytes(payload) |> @protobuf.Read::read
}

///|
fn decode_listen_request(payload : Bytes) -> @firestore.ListenRequest raise {
  decode_stream_proto(payload) catch {
    _ => raise invalid_argument("malformed ListenRequest protobuf")
  }
}

///|
pub fn decode_write_stream_request(
  payload : Bytes,
) -> @firestore.WriteRequest raise {
  decode_stream_proto(payload) catch {
    _ => raise invalid_argument("malformed WriteRequest protobuf")
  }
}

///|
fn encode_listen_resume_token(revision : Int64) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_int64_be(revision)
  buf.to_bytes()
}

///|
fn decode_listen_resume_token(token : Bytes) -> Int64? raise {
  if token.length() == 0 {
    return None
  }
  require_argument(
    token.length() == 8,
    "Listen resume token must be an emulator revision token",
  )
  let mut value = 0L
  for i in 0..<8 {
    value = value * 256L + token[i].to_int().to_int64()
  }
  Some(value)
}

///|
fn write_token_bytes(buf : @buffer.Buffer, bytes : Bytes) -> Unit {
  buf.write_int_be(bytes.length())
  buf.write_bytesview(bytes[:])
}

///|
fn encode_write_stream_token(stream_id : String, revision : Int64) -> Bytes {
  let buf = @buffer.Buffer()
  buf.write_bytesview(b"FSW1"[:])
  write_token_bytes(buf, @utf8.encode(stream_id))
  buf.write_int64_be(revision)
  buf.to_bytes()
}

///|
fn read_be_int32_at(data : Bytes, offset : Int32) -> Int32 {
  (data[offset].to_int() << 24) |
  (data[offset + 1].to_int() << 16) |
  (data[offset + 2].to_int() << 8) |
  data[offset + 3].to_int()
}

///|
fn decode_write_stream_token(token : Bytes) -> (String, Int64) raise {
  require_argument(
    token.length() >= 16 && token[:4].to_owned() == b"FSW1",
    "Write stream token is not an emulator stream token",
  )
  let stream_len = read_be_int32_at(token, 4)
  require_argument(
    stream_len >= 0 && token.length() == 16 + stream_len,
    "Write stream token is truncated",
  )
  let stream_id = @utf8.decode_lossy(token[8:8 + stream_len].to_owned()[:])
  let mut revision = 0L
  for i in 0..<8 {
    revision = revision * 256L + token[8 + stream_len + i].to_int().to_int64()
  }
  (stream_id, revision)
}

///|
fn string_array_contains(values : Array[String], needle : String) -> Bool {
  for value in values {
    if value == needle {
      return true
    }
  }
  false
}

///|

///|
fn changed_names_since(
  state : BranchDocuments,
  revision : Int64,
) -> Array[RevisionChange] {
  let changes : Array[RevisionChange] = []
  for name, revisions in state.history {
    let mut latest : DocumentRevision? = None
    for item in revisions {
      if item.revision > revision {
        match latest {
          Some(current) =>
            if item.revision > current.revision {
              latest = Some(item)
            }
          None => latest = Some(item)
        }
      }
    }
    match latest {
      Some(item) =>
        changes.push(RevisionChange::{
          name,
          revision: item.revision,
          timestamp: item.timestamp,
        })
      None => ()
    }
  }
  changes.sort_by((left, right) => compare_int64(left.revision, right.revision))
  changes
}

///|
fn target_change_response(
  change_type : @firestore.TargetChange_TargetChangeType,
  target_ids : Array[Int32],
  revision : Int64?,
  read_time : @wellknown.Timestamp?,
) -> @firestore.ListenResponse {
  let change : @firestore.TargetChange = Default::default()
  change.target_change_type = change_type
  change.target_ids = target_ids
  match revision {
    Some(value) => change.resume_token = encode_listen_resume_token(value)
    None => ()
  }
  change.read_time = read_time
  let response : @firestore.ListenResponse = Default::default()
  response.response_type = @firestore.ListenResponse_ResponseType::TargetChange(
    change,
  )
  response
}

///|
fn document_change_response(
  document : @firestore.Document,
  target_id : Int32,
) -> @firestore.ListenResponse {
  let change : @firestore.DocumentChange = Default::default()
  change.document = Some(clone_document(document))
  change.target_ids.push(target_id)
  let response : @firestore.ListenResponse = Default::default()
  response.response_type = @firestore.ListenResponse_ResponseType::DocumentChange(
    change,
  )
  response
}

///|
fn document_delete_response(
  name : String,
  target_id : Int32,
  read_time : @wellknown.Timestamp?,
) -> @firestore.ListenResponse {
  let deleted : @firestore.DocumentDelete = Default::default()
  deleted.document = name
  deleted.removed_target_ids.push(target_id)
  deleted.read_time = read_time
  let response : @firestore.ListenResponse = Default::default()
  response.response_type = @firestore.ListenResponse_ResponseType::DocumentDelete(
    deleted,
  )
  response
}

///|
fn document_remove_response(
  name : String,
  target_id : Int32,
  read_time : @wellknown.Timestamp?,
) -> @firestore.ListenResponse {
  let removed : @firestore.DocumentRemove = Default::default()
  removed.document = name
  removed.removed_target_ids.push(target_id)
  removed.read_time = read_time
  let response : @firestore.ListenResponse = Default::default()
  response.response_type = @firestore.ListenResponse_ResponseType::DocumentRemove(
    removed,
  )
  response
}

///|
fn existence_filter_response(
  target_id : Int32,
  names : Array[String],
  include_unchanged_names : Bool,
) -> @firestore.ListenResponse {
  let filter : @firestore.ExistenceFilter = Default::default()
  filter.target_id = target_id
  filter.count = names.length()
  if include_unchanged_names {
    filter.unchanged_names = Some(unchanged_names_bloom_filter(names))
  }
  let response : @firestore.ListenResponse = Default::default()
  response.response_type = @firestore.ListenResponse_ResponseType::Filter(
    filter,
  )
  response
}

///|
async fn evaluate_query_target(
  store : DocumentStore,
  branch : String,
  parent : String,
  query : @firestore.StructuredQuery,
) -> ListenTargetSnapshot {
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = parent
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  let responses = store.run_query(
    branch,
    request,
    store.branch(branch).clock_millis,
  )
  let documents : Map[String, @firestore.Document] = Map([])
  let ordered_names : Array[String] = []
  for response in responses {
    match response.document {
      Some(document) => {
        documents[document.name] = clone_document(document)
        ordered_names.push(document.name)
      }
      None => ()
    }
  }
  ListenTargetSnapshot::{ documents, ordered_names, }
}

///|
fn documents_at_revision(
  state : BranchDocuments,
  revision : Int64,
) -> Map[String, @firestore.Document] {
  let documents : Map[String, @firestore.Document] = Map([])
  for name, revisions in state.history {
    let mut latest_revision = -1L
    let mut selected : @firestore.Document? = None
    for item in revisions {
      if item.revision <= revision && item.revision >= latest_revision {
        latest_revision = item.revision
        selected = match item.document {
          Some(document) => Some(clone_document(document))
          None => None
        }
      }
    }
    match selected {
      Some(document) => documents[name] = document
      None => ()
    }
  }
  documents
}

///|
async fn evaluate_query_target_at_revision(
  store : DocumentStore,
  branch : String,
  parent : String,
  query : @firestore.StructuredQuery,
  revision : Int64,
) -> ListenTargetSnapshot {
  let state = store.branch(branch)
  let shadow_store = DocumentStore::new()
  shadow_store.production_strict = store.production_strict
  shadow_store.pitr_enabled = store.pitr_enabled
  let shadow_state = clone_branch(state)
  shadow_state.documents = documents_at_revision(state, revision)
  shadow_state.copy_on_write = false
  shadow_store.branches[branch] = shadow_state
  evaluate_query_target(shadow_store, branch, parent, query)
}

///|
async fn evaluate_resume_target_snapshot(
  store : DocumentStore,
  branch : String,
  target : @firestore.Target,
  revision : Int64,
) -> ListenTargetSnapshot? {
  match target.target_type {
    @firestore.Target_TargetType::Query(query_target) =>
      match query_target.query_type {
        @firestore.Target_QueryTarget_QueryType::StructuredQuery(query) =>
          Some(
            evaluate_query_target_at_revision(
              store,
              branch,
              query_target.parent,
              query,
              revision,
            ),
          )
        @firestore.Target_QueryTarget_QueryType::NotSet => None
      }
    _ => None
  }
}

///|
fn validate_listen_target(
  database : String,
  target : @firestore.Target,
) -> Unit raise {
  validate_database_name(database)
  require_argument(target.target_id >= 0, "target_id must not be negative")
  match target.expected_count {
    Some(expected_count) =>
      require_argument(
        expected_count.value >= 0,
        "Target.expected_count must not be negative",
      )
    None => ()
  }
  match target.target_type {
    @firestore.Target_TargetType::Documents(documents) => {
      require_argument(
        documents.documents.length() > 0,
        "DocumentsTarget.documents must not be empty",
      )
      let seen : Array[String] = []
      for name in documents.documents {
        validate_document_name(name)
        require_argument(
          database_name_of_document(name) == database,
          "listen document is not a child of the requested database: " + name,
        )
        require_argument(
          !string_array_contains(seen, name),
          "DocumentsTarget contains a duplicate document: " + name,
        )
        seen.push(name)
      }
    }
    @firestore.Target_TargetType::Query(query_target) => {
      validate_parent_name(query_target.parent)
      require_argument(
        database_name_of_parent(query_target.parent) == database,
        "listen query parent is not a child of the requested database",
      )
      match query_target.query_type {
        @firestore.Target_QueryTarget_QueryType::StructuredQuery(_) => ()
        @firestore.Target_QueryTarget_QueryType::NotSet =>
          raise invalid_argument(
            "Listen query target requires structured_query",
          )
      }
    }
    @firestore.Target_TargetType::NotSet =>
      raise invalid_argument("Listen target type is required")
  }
}

///|
fn revision_at_read_time(
  state : BranchDocuments,
  read_time : @wellknown.Timestamp,
) -> Int64 {
  let mut revision = 0L
  for _name, revisions in state.history {
    for item in revisions {
      if timestamp_compare(item.timestamp, read_time) <= 0L &&
        item.revision > revision {
        revision = item.revision
      }
    }
  }
  revision
}

///|
fn revision_timestamp(
  state : BranchDocuments,
  revision : Int64,
) -> @wellknown.Timestamp {
  let mut latest_revision = -1L
  let mut latest : @wellknown.Timestamp? = None
  for _name, revisions in state.history {
    for item in revisions {
      if item.revision <= revision && item.revision > latest_revision {
        latest_revision = item.revision
        latest = Some(item.timestamp)
      }
    }
  }
  match latest {
    Some(timestamp) => timestamp
    None => timestamp_from_unix_millis(state.clock_millis)
  }
}

///|
async fn initial_target_documents(
  store : DocumentStore,
  branch : String,
  target : @firestore.Target,
) -> ListenTargetSnapshot {
  let state = store.branch(branch)
  let documents : Map[String, @firestore.Document] = Map([])
  let ordered_names : Array[String] = []
  match target.target_type {
    @firestore.Target_TargetType::Documents(document_target) =>
      for name in document_target.documents {
        match state.documents.get(name) {
          Some(document) => {
            documents[name] = clone_document(document)
            ordered_names.push(name)
          }
          None => ()
        }
      }
    @firestore.Target_TargetType::Query(query_target) =>
      match query_target.query_type {
        @firestore.Target_QueryTarget_QueryType::StructuredQuery(query) =>
          return evaluate_query_target(
            store,
            branch,
            query_target.parent,
            query,
          )
        @firestore.Target_QueryTarget_QueryType::NotSet => ()
      }
    @firestore.Target_TargetType::NotSet => ()
  }
  ListenTargetSnapshot::{ documents, ordered_names, }
}

///|
fn document_out_of_view_response(
  state : BranchDocuments,
  name : String,
  target_id : Int32,
  read_time : @wellknown.Timestamp?,
) -> @firestore.ListenResponse {
  if state.documents.get(name) is Some(_) {
    document_remove_response(name, target_id, read_time)
  } else {
    document_delete_response(name, target_id, read_time)
  }
}

///|
fn append_resume_changes(
  responses : Array[@firestore.ListenResponse],
  state : BranchDocuments,
  target : @firestore.Target,
  target_id : Int32,
  resume_revision : Int64,
  current_snapshot : ListenTargetSnapshot,
  resume_snapshot : ListenTargetSnapshot?,
) -> Unit {
  let current_documents = current_snapshot.documents
  let emitted_names : Array[String] = []
  for change in changed_names_since(state, resume_revision) {
    let current_document = current_documents.get(change.name)
    let mut before_matched = false
    match target.target_type {
      @firestore.Target_TargetType::Documents(documents) => {
        if !string_array_contains(documents.documents, change.name) {
          continue
        }
        before_matched = true
      }
      @firestore.Target_TargetType::Query(_) =>
        match resume_snapshot {
          Some(snapshot) =>
            before_matched = snapshot.documents.get(change.name) is Some(_)
          None => ()
        }
      @firestore.Target_TargetType::NotSet => ()
    }
    if current_document is None && !before_matched {
      continue
    }
    match current_document {
      Some(document) =>
        responses.push(document_change_response(document, target_id))
      None =>
        responses.push(
          document_out_of_view_response(
            state,
            change.name,
            target_id,
            Some(change.timestamp),
          ),
        )
    }
    emitted_names.push(change.name)
  }
  match resume_snapshot {
    Some(before_snapshot) =>
      match target.target_type {
        @firestore.Target_TargetType::Query(_) => {
          for name in current_snapshot.ordered_names {
            if before_snapshot.documents.get(name) is None &&
              !string_array_contains(emitted_names, name) {
              responses.push(
                document_change_response(current_documents[name], target_id),
              )
            }
          }
          let read_time = Some(revision_timestamp(state, state.revision))
          for name in before_snapshot.ordered_names {
            if current_documents.get(name) is None &&
              !string_array_contains(emitted_names, name) {
              responses.push(
                document_out_of_view_response(state, name, target_id, read_time),
              )
            }
          }
        }
        _ => ()
      }
    None => ()
  }
}

///|
fn allocate_target_id(client : ListenClient) -> Int32 {
  let mut candidate = 1
  while client.targets.get(candidate) is Some(_) {
    candidate += 1
  }
  candidate
}

///|
async fn send_listen_response(
  client : ListenClient,
  response : @firestore.ListenResponse,
) -> Unit {
  let payload = encode_stream_proto(response)
  client.write_lock.acquire()
  defer client.write_lock.release()
  @ipc.write_frame(client.conn, @ipc.IpcFrame::ResponseMessage(payload))
}

///|
async fn send_listen_end(
  client : ListenClient,
  status : Int32,
  message : String,
) -> Unit {
  client.write_lock.acquire()
  defer client.write_lock.release()
  @ipc.write_frame(client.conn, @ipc.IpcFrame::ResponseEnd(status~, message~))
}

///|
async fn send_listen_responses(
  client : ListenClient,
  responses : Array[@firestore.ListenResponse],
) -> Bool {
  for response in responses {
    let sent = try {
      send_listen_response(client, response)
      true
    } catch {
      _ => false
    }
    if !sent {
      return false
    }
  }
  true
}

///|
async fn add_listen_target(
  registry : ListenRegistry,
  store : DocumentStore,
  client : ListenClient,
  database : String,
  target : @firestore.Target,
) -> Unit {
  validate_listen_target(database, target)
  let state = store.branch(client.branch)
  state.rpc_lock.acquire()
  if registry.branch_revisions.get(client.branch) is None {
    registry.branch_revisions[client.branch] = state.revision
  }
  defer state.rpc_lock.release()
  let target_id = if target.target_id == 0 {
    allocate_target_id(client)
  } else {
    require_argument(
      client.targets.get(target.target_id) is None,
      "target_id is already active on this Listen stream",
    )
    target.target_id
  }
  target.target_id = target_id
  let resume_revision = match target.resume_type {
    @firestore.Target_ResumeType::ResumeToken(token) =>
      decode_listen_resume_token(token)
    @firestore.Target_ResumeType::ReadTime(read_time) => {
      validate_read_time(state, read_time)
      Some(revision_at_read_time(state, read_time))
    }
    @firestore.Target_ResumeType::NotSet => None
  }
  match resume_revision {
    Some(value) =>
      require_argument(
        value <= state.revision,
        "Listen resume token is ahead of the branch revision",
      )
    None => ()
  }
  let current_snapshot = initial_target_documents(store, client.branch, target)
  let mut resume_snapshot : ListenTargetSnapshot? = None
  match resume_revision {
    Some(value) =>
      resume_snapshot = evaluate_resume_target_snapshot(
        store,
        client.branch,
        target,
        value,
      )
    None => ()
  }
  let current_documents = current_snapshot.documents
  let target_state = ListenTargetState::{
    target_id,
    target,
    matched_documents: current_documents,
    ordered_names: current_snapshot.ordered_names,
  }
  client.targets[target_id] = target_state
  let responses : Array[@firestore.ListenResponse] = []
  responses.push(
    target_change_response(
      @firestore.TargetChange_TargetChangeType::ADD,
      [target_id],
      None,
      None,
    ),
  )
  match resume_revision {
    Some(value) => {
      append_resume_changes(
        responses, state, target, target_id, value, current_snapshot, resume_snapshot,
      )
      if resume_snapshot is Some(_) {
        match target.expected_count {
          Some(expected_count) =>
            responses.push(
              existence_filter_response(
                target_id,
                current_snapshot.ordered_names,
                expected_count.value > 0,
              ),
            )
          None => ()
        }
      }
    }
    None =>
      for name in target_state.ordered_names {
        responses.push(
          document_change_response(current_documents[name], target_id),
        )
      }
  }
  let read_time = revision_timestamp(state, state.revision)
  responses.push(
    target_change_response(
      @firestore.TargetChange_TargetChangeType::CURRENT,
      [target_id],
      Some(state.revision),
      Some(read_time),
    ),
  )
  ignore(send_listen_responses(client, responses))
  if target.once {
    client.targets.remove(target_id)
    ignore(
      send_listen_responses(client, [
        target_change_response(
          @firestore.TargetChange_TargetChangeType::REMOVE,
          [target_id],
          None,
          None,
        ),
      ]),
    )
  }
}

///|
async fn remove_listen_target(client : ListenClient, target_id : Int32) -> Unit {
  require_argument(target_id > 0, "removeTarget target_id must be positive")
  require_argument(
    client.targets.get(target_id) is Some(_),
    "removeTarget target_id is not active on this Listen stream",
  )
  client.targets.remove(target_id)
  ignore(
    send_listen_responses(client, [
      target_change_response(
        @firestore.TargetChange_TargetChangeType::REMOVE,
        [target_id],
        None,
        None,
      ),
    ]),
  )
}

///|
/// Handle one incremental Listen request message. Returning false means the
/// response stream has already been ended with an error and the worker should
/// close the IPC stream.
pub async fn handle_listen_stream_message(
  registry : ListenRegistry,
  store : DocumentStore,
  client : ListenClient,
  payload : Bytes,
) -> Bool {
  let result = try {
    let request = decode_listen_request(payload)
    validate_database_name(request.database)
    match request.target_change {
      @firestore.ListenRequest_TargetChange::AddTarget(target) =>
        add_listen_target(registry, store, client, request.database, target)
      @firestore.ListenRequest_TargetChange::RemoveTarget(target_id) =>
        remove_listen_target(client, target_id)
      @firestore.ListenRequest_TargetChange::NotSet =>
        raise invalid_argument("ListenRequest target_change is required")
    }
    true
  } catch {
    @wire.StatusError(status, message) => {
      ignore(send_listen_end(client, status.code(), message) catch { _ => () })
      false
    }
    error => {
      ignore(
        send_listen_end(
          client,
          status_internal(),
          "internal Listen stream error: \{error}",
        ) catch {
          _ => ()
        },
      )
      false
    }
  }
  result
}

///|
fn target_documents_equal(
  left : @firestore.Document?,
  right : @firestore.Document?,
) -> Bool {
  match (left, right) {
    (Some(left_document), Some(right_document)) =>
      left_document == right_document
    (None, None) => true
    _ => false
  }
}

///|
fn publish_document_target_changes(
  target_state : ListenTargetState,
  state : BranchDocuments,
  changes : Array[RevisionChange],
  responses : Array[@firestore.ListenResponse],
) -> Unit {
  match target_state.target.target_type {
    @firestore.Target_TargetType::Documents(documents) =>
      for change in changes {
        if !string_array_contains(documents.documents, change.name) {
          continue
        }
        match state.documents.get(change.name) {
          Some(document) => {
            target_state.matched_documents[change.name] = clone_document(
              document,
            )
            responses.push(
              document_change_response(document, target_state.target_id),
            )
          }
          None => {
            target_state.matched_documents.remove(change.name)
            responses.push(
              document_delete_response(
                change.name,
                target_state.target_id,
                Some(change.timestamp),
              ),
            )
          }
        }
      }
    _ => ()
  }
}

///|
async fn publish_query_target_changes(
  store : DocumentStore,
  branch : String,
  target_state : ListenTargetState,
  state : BranchDocuments,
  responses : Array[@firestore.ListenResponse],
) -> Unit {
  match target_state.target.target_type {
    @firestore.Target_TargetType::Query(query_target) =>
      match query_target.query_type {
        @firestore.Target_QueryTarget_QueryType::StructuredQuery(query) => {
          let current = evaluate_query_target(
            store,
            branch,
            query_target.parent,
            query,
          )
          for name in current.ordered_names {
            let document = current.documents[name]
            if !target_documents_equal(
                target_state.matched_documents.get(name),
                Some(document),
              ) {
              responses.push(
                document_change_response(document, target_state.target_id),
              )
            }
          }
          for name in sorted_string_keys(target_state.matched_documents) {
            if current.documents.get(name) is None {
              if state.documents.get(name) is Some(_) {
                responses.push(
                  document_remove_response(
                    name,
                    target_state.target_id,
                    Some(timestamp_from_unix_millis(state.clock_millis)),
                  ),
                )
              } else {
                responses.push(
                  document_delete_response(
                    name,
                    target_state.target_id,
                    Some(timestamp_from_unix_millis(state.clock_millis)),
                  ),
                )
              }
            }
          }
          target_state.matched_documents = current.documents
          target_state.ordered_names = current.ordered_names
        }
        @firestore.Target_QueryTarget_QueryType::NotSet => ()
      }
    _ => ()
  }
}

///|
/// Publish changes since the last published branch revision to listeners on
/// this worker. Query targets are re-evaluated after each atomic mutation batch;
/// this is intentionally simple and favors correctness over scan efficiency.
pub async fn publish_listen_branch(
  registry : ListenRegistry,
  store : DocumentStore,
  branch : String,
) -> Unit {
  let state = store.branch(branch)
  state.rpc_lock.acquire()
  defer state.rpc_lock.release()
  let current_revision = state.revision
  let last_revision = registry.branch_revisions
    .get(branch)
    .unwrap_or(current_revision)
  if current_revision <= last_revision {
    registry.branch_revisions[branch] = current_revision
    return
  }
  let changes = changed_names_since(state, last_revision)
  registry.branch_revisions[branch] = current_revision
  if changes.length() == 0 {
    return
  }
  let client_ids : Array[Int32] = []
  for id, _client in registry.clients {
    client_ids.push(id)
  }
  let disconnected : Array[Int32] = []
  for client_id in client_ids {
    match registry.clients.get(client_id) {
      Some(client) =>
        if client.branch == branch && client.active {
          let target_ids : Array[Int32] = []
          for target_id, _target in client.targets {
            target_ids.push(target_id)
          }
          target_ids.sort_by(compare_int32)
          for target_id in target_ids {
            match client.targets.get(target_id) {
              Some(target_state) => {
                let responses : Array[@firestore.ListenResponse] = []
                publish_document_target_changes(
                  target_state, state, changes, responses,
                )
                publish_query_target_changes(
                  store, branch, target_state, state, responses,
                )
                if responses.length() > 0 {
                  responses.push(
                    target_change_response(
                      @firestore.TargetChange_TargetChangeType::NO_CHANGE,
                      [target_id],
                      Some(current_revision),
                      Some(revision_timestamp(state, current_revision)),
                    ),
                  )
                  if !send_listen_responses(client, responses) {
                    disconnected.push(client_id)
                    break
                  }
                }
              }
              None => ()
            }
          }
        }
      None => ()
    }
  }
  for client_id in disconnected {
    registry.close_client(client_id)
  }
}

///|
pub fn apply_write_stream_request(
  self : DocumentStore,
  branch : String,
  request : @firestore.WriteRequest,
  now_millis : Int64,
) -> @firestore.WriteResponse raise {
  validate_database_name(request.database)
  let state = self.branch(branch)
  let first_message = request.stream_id != ""
  let mut stream_id = request.stream_id
  if first_message {
    require_argument(
      request.writes.length() == 0,
      "the first WriteRequest must not contain writes",
    )
    if request.stream_token.length() == 0 {
      require_argument(
        request.stream_id.length() > 0,
        "new Write streams require a worker-assigned stream ID",
      )
    } else {
      let (token_stream_id, token_revision) = decode_write_stream_token(
        request.stream_token,
      )
      require_argument(
        token_stream_id == request.stream_id,
        "Write stream token does not belong to the requested stream",
      )
      require_argument(
        token_revision == state.revision,
        "Write stream token is not current",
      )
    }
  } else {
    require_argument(
      request.stream_token.length() > 0,
      "Write requests after the first message require stream_token",
    )
    let (token_stream_id, token_revision) = decode_write_stream_token(
      request.stream_token,
    )
    stream_id = token_stream_id
    require_argument(
      token_revision == state.revision,
      "Write stream token is stale",
    )
  }
  let results : Array[@firestore.WriteResult] = []
  let mut committed = false
  if request.writes.length() > 0 {
    let commit : @firestore.CommitRequest = Default::default()
    commit.database = request.database
    for write in request.writes {
      commit.writes.push(write)
    }
    let commit_response = self.commit_documents(branch, commit, now_millis)
    for result in commit_response.write_results {
      results.push(result)
    }
    committed = true
  }
  let response : @firestore.WriteResponse = Default::default()
  if first_message {
    response.stream_id = request.stream_id
  }
  response.stream_token = encode_write_stream_token(
    stream_id,
    self.branch(branch).revision,
  )
  for result in results {
    response.write_results.push(result)
  }
  if committed {
    response.commit_time = Some(timestamp_from_unix_millis(now_millis))
  }
  response
}

///|
pub struct WriteStreamState {
  priv mut initialized : Bool
  priv mut database : String
  priv mut stream_id : String
}

///|
pub fn WriteStreamState::new() -> WriteStreamState {
  WriteStreamState::{ initialized: false, database: "", stream_id: "", }
}

///|
fn generated_write_stream_id(worker_id : Int32, branch : String) -> String {
  "write-stream-" +
  worker_id.to_string() +
  "-" +
  @async.now().to_string() +
  "-" +
  simulation_seed_for_branch(branch).to_string()
}

///|
/// Normalize one client WriteRequest into the state-machine form executed and
/// recorded by the deterministic simulation layer. The first message is the
/// handshake; later messages carry the latest stream token and writes.
pub fn normalize_write_stream_request(
  state : WriteStreamState,
  worker_id : Int32,
  branch : String,
  payload : Bytes,
) -> Bytes raise {
  let request = decode_write_stream_request(payload)
  if !state.initialized {
    validate_database_name(request.database)
    if request.stream_id == "" {
      require_argument(
        request.stream_token.length() == 0,
        "stream_token without stream_id cannot resume a Write stream",
      )
      request.stream_id = generated_write_stream_id(worker_id, branch)
    } else if request.stream_token.length() > 0 {
      let (token_stream_id, _) = decode_write_stream_token(request.stream_token)
      require_argument(
        token_stream_id == request.stream_id,
        "Write stream token does not match stream_id",
      )
    }
    state.initialized = true
    state.database = request.database
    state.stream_id = request.stream_id
  } else {
    if request.database == "" {
      request.database = state.database
    }
    require_argument(
      request.database == state.database,
      "Write stream database cannot change",
    )
    require_argument(
      request.stream_id == "",
      "stream_id may only be set in the first WriteRequest",
    )
    require_argument(
      request.stream_token.length() > 0,
      "Write requests after the first message require stream_token",
    )
    let (token_stream_id, _) = decode_write_stream_token(request.stream_token)
    require_argument(
      token_stream_id == state.stream_id,
      "Write stream token belongs to a different stream",
    )
  }
  encode_stream_proto(request)
}
