///|
fn branch_seed_freeze_seed_create() -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value("seed")
  document.fields["score"] = integer_value(1)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_parent()
  request.collection_id = "users"
  request.document_id = "seeded"
  request.document = Some(document)
  request
}

///|
fn branch_seed_freeze_seeded_name() -> String {
  document_crud_parent() + "/users/seeded"
}

///|
fn branch_seed_freeze_score_update(
  score : Int64,
) -> @firestore.UpdateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.name = branch_seed_freeze_seeded_name()
  input.fields["score"] = integer_value(score)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(input)
  request.update_mask = Some(mask)
  request
}

///|
test "main seeds before freeze and branches share baseline copy-on-write" {
  let store = DocumentStore::new()
  ignore(store.create_document("main", branch_seed_freeze_seed_create(), 1000L))

  let seeded = store.get_document(
    "branch-a",
    document_crud_get_request(branch_seed_freeze_seeded_name()),
  )
  assert_eq(seeded.fields["score"], integer_value(1))
  match store.branches.get("branch-a") {
    Some(state) => assert_true(state.copy_on_write)
    None => fail("branch-a was not created")
  }

  ignore(
    store.update_document(
      "branch-a",
      branch_seed_freeze_score_update(10L),
      2000L,
    ),
  )
  match store.branches.get("branch-a") {
    Some(state) => assert_true(!state.copy_on_write)
    None => fail("branch-a was not created")
  }

  let branch_a = store.get_document(
    "branch-a",
    document_crud_get_request(branch_seed_freeze_seeded_name()),
  )
  assert_eq(branch_a.fields["score"], integer_value(10L))
  let branch_b = store.get_document(
    "branch-b",
    document_crud_get_request(branch_seed_freeze_seeded_name()),
  )
  assert_eq(branch_b.fields["score"], integer_value(1L))
  let main = store.get_document(
    "main",
    document_crud_get_request(branch_seed_freeze_seeded_name()),
  )
  assert_eq(main.fields["score"], integer_value(1L))
}

///|
test "frozen main rejects document writes and commits" {
  let store = DocumentStore::new()
  ignore(store.create_document("main", branch_seed_freeze_seed_create(), 1000L))
  ignore(
    store.get_document(
      "branch-a",
      document_crud_get_request(branch_seed_freeze_seeded_name()),
    ),
  )

  expect_status_error(
    () => {
      ignore(
        store.create_document("main", branch_seed_freeze_seed_create(), 2000L),
      )
    },
    @moonrpc.Status::FailedPrecondition,
  )
  expect_status_error(
    () => {
      ignore(
        store.update_document(
          "main",
          branch_seed_freeze_score_update(2L),
          2000L,
        ),
      )
    },
    @moonrpc.Status::FailedPrecondition,
  )
  let delete : @firestore.DeleteDocumentRequest = Default::default()
  delete.name = branch_seed_freeze_seeded_name()
  expect_status_error(
    () => store.delete_document("main", delete, 2000L),
    @moonrpc.Status::FailedPrecondition,
  )

  let input : @firestore.Document = Default::default()
  input.name = branch_seed_freeze_seeded_name()
  input.fields["score"] = integer_value(2)
  let write : @firestore.Write = Default::default()
  write.operation = @firestore.Write_Operation::Update(input)
  let commit : @firestore.CommitRequest = Default::default()
  commit.database = document_crud_database()
  commit.writes.push(write)
  expect_status_error(
    () => ignore(store.commit_documents("main", commit, 2000L)),
    @moonrpc.Status::FailedPrecondition,
  )
}
