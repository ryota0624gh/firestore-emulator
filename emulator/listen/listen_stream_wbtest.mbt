///|
fn listen_test_parent() -> String {
  "projects/demo/databases/(default)/documents"
}

///|
fn listen_test_document_name(id : String) -> String {
  listen_test_parent() + "/users/" + id
}

///|
fn listen_test_boolean(value : Bool) -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::BooleanValue(value)
  result
}

///|
fn listen_test_integer(value : Int64) -> @firestore.Value {
  let result : @firestore.Value = Default::default()
  result.value_type = @firestore.Value_ValueType::IntegerValue(value)
  result
}

///|
fn listen_test_put_user(
  store : DocumentStore,
  branch : String,
  id : String,
  score : Int64,
  active : Bool,
  now_millis : Int64,
) -> Unit raise {
  let document : @firestore.Document = Default::default()
  document.name = listen_test_document_name(id)
  document.fields["score"] = listen_test_integer(score)
  document.fields["active"] = listen_test_boolean(active)
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(document)
  ignore(store.update_document(branch, request, now_millis))
}

///|
fn listen_test_field_reference(
  path : String,
) -> @firestore.StructuredQuery_FieldReference {
  let reference : @firestore.StructuredQuery_FieldReference = Default::default()
  reference.field_path = path
  reference
}

///|
fn listen_test_query() -> @firestore.StructuredQuery {
  let selector : @firestore.StructuredQuery_CollectionSelector = Default::default()
  selector.collection_id = "users"
  let query : @firestore.StructuredQuery = Default::default()
  query.from.push(selector)
  let field_filter : @firestore.StructuredQuery_FieldFilter = Default::default()
  field_filter.field = Some(listen_test_field_reference("active"))
  field_filter.op = @firestore.StructuredQuery_FieldFilter_Operator::EQUAL
  field_filter.value = Some(listen_test_boolean(true))
  let filter : @firestore.StructuredQuery_Filter = Default::default()
  filter.filter_type = @firestore.StructuredQuery_Filter_FilterType::FieldFilter(
    field_filter,
  )
  query.where_ = Some(filter)
  let order : @firestore.StructuredQuery_Order = Default::default()
  order.field = Some(listen_test_field_reference("score"))
  order.direction = @firestore.StructuredQuery_Direction::DESCENDING
  query.order_by.push(order)
  let limit : @wellknown.Int32Value = Default::default()
  limit.value = 2
  query.limit = Some(limit)
  query
}

///|
fn listen_test_query_target(
  query : @firestore.StructuredQuery,
) -> @firestore.Target {
  let query_target : @firestore.Target_QueryTarget = Default::default()
  query_target.parent = listen_test_parent()
  query_target.query_type = @firestore.Target_QueryTarget_QueryType::StructuredQuery(
    query,
  )
  let target : @firestore.Target = Default::default()
  target.target_id = 1
  target.target_type = @firestore.Target_TargetType::Query(query_target)
  target
}

///|
fn listen_test_seed_branch(
  store : DocumentStore,
  branch : String,
) -> Unit raise {
  listen_test_put_user(store, branch, "alice", 10L, true, 1000L)
  listen_test_put_user(store, branch, "bob", 20L, true, 1001L)
  listen_test_put_user(store, branch, "carol", 30L, true, 1002L)
}

///|
test "md5 and bloom filter membership match the Firestore wire encoding" {
  assert_eq(
    md5_digest(b""),
    b"\xd4\x1d\x8c\xd9\x8f\x00\xb2\x04\xe9\x80\x09\x98\xec\xf8\x42\x7e",
  )
  assert_eq(
    md5_digest(@utf8.encode("abc")),
    b"\x90\x01\x50\x98\x3c\xd2\x4f\xb0\xd6\x96\x3f\x7d\x28\xe1\x7f\x72",
  )
  let bits : @firestore.BitSequence = Default::default()
  bits.bitmap = b"\xed\x05"
  bits.padding = 5
  let golden : @firestore.BloomFilter = Default::default()
  golden.bits = Some(bits)
  golden.hash_count = 8
  assert_true(bloom_filter_might_contain(golden, "ÀÒ∑"))
  assert_false(bloom_filter_might_contain(golden, "Ò∑À"))
}

///|
async test "query resume reconciles unchanged documents across filter order and limit" {
  let store = DocumentStore::new()
  listen_test_seed_branch(store, "branch-a")
  let query = listen_test_query()
  let target = listen_test_query_target(query)
  let resume_revision = store.branch("branch-a").revision
  let before = match
    evaluate_resume_target_snapshot(store, "branch-a", target, resume_revision) {
    Some(snapshot) => snapshot
    None => fail("query resume snapshot was not evaluated")
  }
  assert_eq(before.ordered_names, [
    listen_test_document_name("carol"),
    listen_test_document_name("bob"),
  ])

  listen_test_put_user(store, "branch-a", "carol", 30L, false, 1003L)
  let state = store.branch("branch-a")
  let current = initial_target_documents(store, "branch-a", target)
  assert_eq(current.ordered_names, [
    listen_test_document_name("bob"),
    listen_test_document_name("alice"),
  ])
  let responses : Array[@firestore.ListenResponse] = []
  append_resume_changes(
    responses,
    state,
    target,
    1,
    resume_revision,
    current,
    Some(before),
  )
  assert_eq(responses.length(), 2)
  match responses[0].response_type {
    @firestore.ListenResponse_ResponseType::DocumentRemove(removed) =>
      assert_eq(removed.document, listen_test_document_name("carol"))
    _ => fail("carol leaving the filtered limit window was not a remove")
  }
  match responses[1].response_type {
    @firestore.ListenResponse_ResponseType::DocumentChange(change) =>
      match change.document {
        Some(document) =>
          assert_eq(document.name, listen_test_document_name("alice"))
        None =>
          fail("unchanged alice entering the limit window had no document")
      }
    _ => fail("unchanged alice entering the limit window was not a change")
  }

  let filter_response = existence_filter_response(
    1,
    current.ordered_names,
    true,
  )
  match filter_response.response_type {
    @firestore.ListenResponse_ResponseType::Filter(filter) => {
      assert_eq(filter.count, 2)
      match filter.unchanged_names {
        Some(unchanged) => {
          assert_true(
            bloom_filter_might_contain(
              unchanged,
              listen_test_document_name("alice"),
            ),
          )
          assert_true(
            bloom_filter_might_contain(
              unchanged,
              listen_test_document_name("bob"),
            ),
          )
        }
        None => fail("unchanged_names bloom filter was omitted")
      }
    }
    _ => fail("existence filter response had the wrong type")
  }
}

///|
async test "query resume reconciliation stays within the requested branch" {
  let store = DocumentStore::new()
  listen_test_seed_branch(store, "branch-a")
  listen_test_seed_branch(store, "branch-b")
  let query = listen_test_query()
  let target = listen_test_query_target(query)
  let resume_revision = store.branch("branch-a").revision
  let before = match
    evaluate_resume_target_snapshot(store, "branch-a", target, resume_revision) {
    Some(snapshot) => snapshot
    None => fail("query resume snapshot was not evaluated")
  }
  listen_test_put_user(store, "branch-b", "zeta", 99L, true, 1003L)
  let state = store.branch("branch-a")
  let current = initial_target_documents(store, "branch-a", target)
  let responses : Array[@firestore.ListenResponse] = []
  append_resume_changes(
    responses,
    state,
    target,
    1,
    resume_revision,
    current,
    Some(before),
  )
  assert_eq(responses.length(), 0)
}
