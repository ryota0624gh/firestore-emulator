///|
fn strict001_smoke_expect(condition : Bool, message : String) -> Unit raise {
  if !condition {
    raise Failure::Failure("STRICT-001 smoke: \{message}")
  }
}

///|
async fn strict001_smoke_rpc(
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
async fn strict001_set_profile(
  channel : @net.MuxChannel,
  profile : String,
) -> Unit {
  let request = ProductionProfile::{ profile, }
  let response : ProductionProfile = decode_control_message(
    branch002_control_unary(
      channel,
      set_production_profile_path,
      encode_control_message(request),
    ),
  )
  strict001_smoke_expect(
    response.profile == profile,
    "SetProductionProfile returned \{response.profile}, expected \{profile}",
  )
}

///|
async fn strict001_get_profile(channel : @net.MuxChannel) -> String {
  let response : ProductionProfile = decode_control_message(
    branch002_control_unary(channel, get_production_profile_path, b""),
  )
  response.profile
}

///|
fn strict001_smoke_composite_query() -> @firestore.RunQueryRequest {
  let age_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  age_filter.field = Some(core004_smoke_field_reference("age"))
  age_filter.op = @firestore.StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL
  age_filter.value = Some(integer_value(20L))
  let age : @firestore.StructuredQuery_Filter = Default::default()
  age.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    age_filter,
  )
  let tags_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  tags_filter.field = Some(core004_smoke_field_reference("tags"))
  tags_filter.op = @firestore.StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS
  tags_filter.value = Some(string_value("x"))
  let tags : @firestore.StructuredQuery_Filter = Default::default()
  tags.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    tags_filter,
  )
  let composite : @firestore.StructuredQuery_CompositeFilter = Default::default()
  composite.op = @firestore.StructuredQuery_CompositeFilter_Operator::AND
  composite.filters = [age, tags]
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::CompositeFilter(
    composite,
  )
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "users"
  let query : @firestore.StructuredQuery = Default::default()
  query.from.push(selector)
  query.where_ = Some(filter)
  let request : @firestore.RunQueryRequest = Default::default()
  request.parent = core004_smoke_parent()
  request.query_type = @firestore.RunQueryRequest_QueryType::StructuredQuery(
    query,
  )
  request
}

///|
fn strict001_smoke_index_field(
  field_path : String,
  descending : Bool,
  array_contains : Bool,
) -> CompositeIndexField {
  CompositeIndexField::{ field_path, descending, array_contains, }
}

///|
fn strict001_smoke_index_request() -> CreateIndexRequest {
  CreateIndexRequest::{
    collection_id: "users",
    all_descendants: false,
    fields: [
      strict001_smoke_index_field("tags", false, true),
      strict001_smoke_index_field("age", false, false),
    ],
  }
}

///|
fn strict001_smoke_update(score : Int64) -> @firestore.UpdateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.name = core003_smoke_document_name()
  document.fields["score"] = integer_value(score)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(document)
  request
}

///|
fn strict001_smoke_large_string(length : Int32) -> String {
  let chars : Array[Char] = []
  for _ in 0..<length {
    chars.push('x')
  }
  String::from_array(chars)
}

///|
fn strict001_smoke_large_create() -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["payload"] = string_value(
    strict001_smoke_large_string(strict_max_document_bytes),
  )
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = core003_smoke_parent()
  request.collection_id = "users"
  request.document_id = "large"
  request.document = Some(document)
  request
}

///|
fn strict001_smoke_ttl_create() -> @firestore.CreateDocumentRequest {
  let timestamp : @firestore.Value = Default::default()
  timestamp.value_type = @firestore.Value_ValueType::TimestampValue(
    timestamp_from_unix_millis(simulation_initial_clock_millis()),
  )
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("ttl")
  document.fields["ttl"] = timestamp
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = core003_smoke_parent()
  request.collection_id = "users"
  request.document_id = "alice"
  request.document = Some(document)
  request
}

///|
/// End-to-end STRICT-001 smoke check through the real router/worker path. It
/// verifies runtime compat/strict switching, document-size rejection,
/// explicit composite-index management, build delay, hot-document
/// throttling, and delayed TTL deletion.
pub async fn run_strict001_smoke(listen_addr : String) -> Unit {
  let (host, port) = parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let initial_profile = strict001_get_profile(channel)
    strict001_smoke_expect(
      initial_profile == "compat" || initial_profile == "strict",
      "initial production profile was \{initial_profile}",
    )
    let query_payload = core004_smoke_encode(strict001_smoke_composite_query())
    if initial_profile == "compat" {
      let (compat_query_status, _, compat_query_message) = strict001_smoke_rpc(
        channel, "strict001-compat", run_query_path, query_payload,
      )
      strict001_smoke_expect(
        compat_query_status == 0,
        "compat composite query failed with status \{compat_query_status}: \{compat_query_message}",
      )
    }

    strict001_set_profile(channel, "strict")
    strict001_smoke_expect(
      strict001_get_profile(channel) == "strict",
      "strict production profile was not active",
    )

    let explicit_branch : BranchInfo = Default::default()
    explicit_branch.branch_id = "strict001-explicit"
    ignore(
      branch002_control_unary(
        channel,
        create_branch_path,
        encode_control_message(explicit_branch),
      ),
    )
    let large_payload = core003_smoke_encode(strict001_smoke_large_create())
    let (strict_size_status, _, strict_size_message) = strict001_smoke_rpc(
      channel, "strict001-explicit", create_document_path, large_payload,
    )
    strict001_smoke_expect(
      strict_size_status == @moonrpc.Status::ResourceExhausted.code(),
      "oversized strict document returned status \{strict_size_status}: \{strict_size_message}",
    )

    let (first_query_status, _, first_query_message) = strict001_smoke_rpc(
      channel, "strict001-index", run_query_path, query_payload,
    )
    strict001_smoke_expect(
      first_query_status == @moonrpc.Status::FailedPrecondition.code() &&
      first_query_message.contains("explicit composite index"),
      "missing strict composite query returned status \{first_query_status}: \{first_query_message}",
    )
    let index_payload = encode_control_message(strict001_smoke_index_request())
    let (create_index_status, create_index_messages, create_index_message) = strict001_smoke_rpc(
      channel, "strict001-index", create_index_path, index_payload,
    )
    strict001_smoke_expect(
      create_index_status == 0 && create_index_messages.length() == 1,
      "CreateIndex failed with status \{create_index_status}: \{create_index_message}",
    )
    let created_index : CompositeIndex = decode_control_message(
      create_index_messages[0],
    )
    strict001_smoke_expect(
      created_index.state == "BUILDING",
      "CreateIndex returned state \{created_index.state}, expected BUILDING",
    )
    let (list_building_status, list_building_messages, list_building_message) = strict001_smoke_rpc(
      channel, "strict001-index", list_indexes_path, b"",
    )
    strict001_smoke_expect(
      list_building_status == 0 && list_building_messages.length() == 1,
      "ListIndexes while building failed with status \{list_building_status}: \{list_building_message}",
    )
    let building_indexes : CompositeIndexList = decode_control_message(
      list_building_messages[0],
    )
    strict001_smoke_expect(
      building_indexes.indexes.length() == 1 &&
      building_indexes.indexes[0].state == "BUILDING",
      "ListIndexes did not return the building explicit index",
    )
    let (building_query_status, _, building_query_message) = strict001_smoke_rpc(
      channel, "strict001-index", run_query_path, query_payload,
    )
    strict001_smoke_expect(
      building_query_status == @moonrpc.Status::FailedPrecondition.code() &&
      building_query_message.contains("still building"),
      "building strict composite query returned status \{building_query_status}: \{building_query_message}",
    )
    let (clock_status, _, clock_message) = strict001_smoke_rpc(
      channel,
      "strict001-index",
      advance_virtual_clock_path,
      sim001_clock_payload(strict_composite_index_build_millis),
    )
    strict001_smoke_expect(
      clock_status == 0,
      "AdvanceVirtualClock failed with status \{clock_status}: \{clock_message}",
    )
    let (ready_query_status, _, ready_query_message) = strict001_smoke_rpc(
      channel, "strict001-index", run_query_path, query_payload,
    )
    strict001_smoke_expect(
      ready_query_status == 0,
      "strict composite query after index build failed with status \{ready_query_status}: \{ready_query_message}",
    )
    let (list_ready_status, list_ready_messages, list_ready_message) = strict001_smoke_rpc(
      channel, "strict001-index", list_indexes_path, b"",
    )
    strict001_smoke_expect(
      list_ready_status == 0 && list_ready_messages.length() == 1,
      "ListIndexes when ready failed with status \{list_ready_status}: \{list_ready_message}",
    )
    let ready_indexes : CompositeIndexList = decode_control_message(
      list_ready_messages[0],
    )
    strict001_smoke_expect(
      ready_indexes.indexes.length() == 1 &&
      ready_indexes.indexes[0].state == "READY",
      "ListIndexes did not return the ready explicit index",
    )
    let delete_payload = encode_control_message(DeleteIndexRequest::{
      name: created_index.name,
    })
    let (delete_index_status, _, delete_index_message) = strict001_smoke_rpc(
      channel, "strict001-index", delete_index_path, delete_payload,
    )
    strict001_smoke_expect(
      delete_index_status == 0,
      "DeleteIndex failed with status \{delete_index_status}: \{delete_index_message}",
    )
    let (deleted_query_status, _, deleted_query_message) = strict001_smoke_rpc(
      channel, "strict001-index", run_query_path, query_payload,
    )
    strict001_smoke_expect(
      deleted_query_status == @moonrpc.Status::FailedPrecondition.code(),
      "strict composite query after DeleteIndex returned status \{deleted_query_status}: \{deleted_query_message}",
    )

    let create_payload = core003_smoke_encode(core003_smoke_create_request())
    let (hot_create_status, _, hot_create_message) = strict001_smoke_rpc(
      channel, "strict001-hot", create_document_path, create_payload,
    )
    strict001_smoke_expect(
      hot_create_status == 0,
      "hot fixture create failed with status \{hot_create_status}: \{hot_create_message}",
    )
    for i in 0..<4 {
      let (status, _, message) = strict001_smoke_rpc(
        channel,
        "strict001-hot",
        update_document_path,
        core003_smoke_encode(strict001_smoke_update((i + 2).to_int64())),
      )
      strict001_smoke_expect(
        status == 0,
        "hot update \{i} failed with status \{status}: \{message}",
      )
    }
    let (hot_status, _, hot_message) = strict001_smoke_rpc(
      channel,
      "strict001-hot",
      update_document_path,
      core003_smoke_encode(strict001_smoke_update(9L)),
    )
    strict001_smoke_expect(
      hot_status == @moonrpc.Status::ResourceExhausted.code(),
      "sixth hot document write returned status \{hot_status}: \{hot_message}",
    )

    let ttl_policy = TtlPolicy::{ collection_id: "users", field_path: "ttl", }
    let (set_ttl_status, set_ttl_messages, set_ttl_message) = strict001_smoke_rpc(
      channel,
      "strict001-ttl",
      set_ttl_policy_path,
      encode_control_message(ttl_policy),
    )
    strict001_smoke_expect(
      set_ttl_status == 0 && set_ttl_messages.length() == 1,
      "SetTtlPolicy failed with status \{set_ttl_status}: \{set_ttl_message}",
    )
    let returned_ttl_policy : TtlPolicy = decode_control_message(
      set_ttl_messages[0],
    )
    strict001_smoke_expect(
      returned_ttl_policy == ttl_policy,
      "SetTtlPolicy returned a different policy",
    )
    let (get_ttl_status, get_ttl_messages, get_ttl_message) = strict001_smoke_rpc(
      channel,
      "strict001-ttl",
      get_ttl_policy_path,
      encode_control_message(TtlPolicyKey::{ collection_id: "users", }),
    )
    strict001_smoke_expect(
      get_ttl_status == 0 && get_ttl_messages.length() == 1,
      "GetTtlPolicy failed with status \{get_ttl_status}: \{get_ttl_message}",
    )
    let fetched_ttl_policy : TtlPolicy = decode_control_message(
      get_ttl_messages[0],
    )
    strict001_smoke_expect(
      fetched_ttl_policy == ttl_policy,
      "GetTtlPolicy returned a different policy",
    )
    let (list_ttl_status, list_ttl_messages, list_ttl_message) = strict001_smoke_rpc(
      channel, "strict001-ttl", list_ttl_policies_path, b"",
    )
    strict001_smoke_expect(
      list_ttl_status == 0 && list_ttl_messages.length() == 1,
      "ListTtlPolicies failed with status \{list_ttl_status}: \{list_ttl_message}",
    )
    let ttl_policies : TtlPolicyList = decode_control_message(
      list_ttl_messages[0],
    )
    strict001_smoke_expect(
      ttl_policies.policies.length() == 1 &&
      ttl_policies.policies[0] == ttl_policy,
      "ListTtlPolicies did not return the configured policy",
    )

    let ttl_payload = core003_smoke_encode(strict001_smoke_ttl_create())
    let (ttl_create_status, _, ttl_create_message) = strict001_smoke_rpc(
      channel, "strict001-ttl", create_document_path, ttl_payload,
    )
    strict001_smoke_expect(
      ttl_create_status == 0,
      "TTL fixture create failed with status \{ttl_create_status}: \{ttl_create_message}",
    )
    let get_payload = core003_smoke_encode(core003_smoke_get_request())
    let (before_ttl_status, _, before_ttl_message) = strict001_smoke_rpc(
      channel, "strict001-ttl", get_document_path, get_payload,
    )
    strict001_smoke_expect(
      before_ttl_status == 0,
      "TTL document was deleted before the delayed cleanup bound: \{before_ttl_message}",
    )
    let (ttl_clock_status, _, ttl_clock_message) = strict001_smoke_rpc(
      channel,
      "strict001-ttl",
      advance_virtual_clock_path,
      sim001_clock_payload(strict_ttl_delete_delay_millis),
    )
    strict001_smoke_expect(
      ttl_clock_status == 0,
      "TTL AdvanceVirtualClock failed with status \{ttl_clock_status}: \{ttl_clock_message}",
    )
    let (after_ttl_status, _, after_ttl_message) = strict001_smoke_rpc(
      channel, "strict001-ttl", get_document_path, get_payload,
    )
    strict001_smoke_expect(
      after_ttl_status == @moonrpc.Status::NotFound.code(),
      "TTL document after the delayed cleanup bound returned status \{after_ttl_status}: \{after_ttl_message}",
    )

    strict001_set_profile(channel, initial_profile)
    strict001_smoke_expect(
      strict001_get_profile(channel) == initial_profile,
      "initial production profile was not restored",
    )
    if initial_profile == "compat" {
      let (compat_size_status, _, compat_size_message) = strict001_smoke_rpc(
        channel, "strict001-size-compat", create_document_path, large_payload,
      )
      strict001_smoke_expect(
        compat_size_status == 0,
        "oversized compat document failed with status \{compat_size_status}: \{compat_size_message}",
      )
    }
    channel.close()
    pump.cancel()
    println(
      "strict001-smoke status=ok profile-switch=verified index-admin=verified ttl=verified",
    )
  })
}
