///|
fn branch_seed_freeze_smoke_document_name(document_id : String) -> String {
  document_crud_smoke_parent() + "/items/" + document_id
}

///|
fn branch_seed_freeze_smoke_create_request(
  document_id : String,
  score : Int64,
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["kind"] = string_value("seed")
  document.fields["score"] = integer_value(score)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_smoke_parent()
  request.collection_id = "items"
  request.document_id = document_id
  request.document = Some(document)
  request
}

///|
fn branch_seed_freeze_smoke_get_request(
  document_id : String,
) -> @firestore.GetDocumentRequest {
  let request : @firestore.GetDocumentRequest = Default::default()
  request.name = branch_seed_freeze_smoke_document_name(document_id)
  request
}

///|
fn branch_seed_freeze_smoke_score_update(
  document_id : String,
  score : Int64,
) -> @firestore.UpdateDocumentRequest {
  let input : @firestore.Document = Default::default()
  input.name = branch_seed_freeze_smoke_document_name(document_id)
  input.fields["score"] = integer_value(score)
  let mask : @firestore.DocumentMask = Default::default()
  mask.field_paths.push("score")
  let request : @firestore.UpdateDocumentRequest = Default::default()
  request.document = Some(input)
  request.update_mask = Some(mask)
  request
}

///|
async fn branch_seed_freeze_smoke_get_score(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> @firestore.Value {
  let (status, messages, message) = document_crud_smoke_rpc(
    channel,
    branch,
    get_document_path,
    document_crud_smoke_encode(
      branch_seed_freeze_smoke_get_request(document_id),
    ),
  )
  document_crud_smoke_expect(
    status == 0,
    "GetDocument on \{branch}/\{document_id} failed with status \{status}: \{message}",
  )
  let document = document_crud_smoke_decode_document(messages[0])
  match document.fields.get("score") {
    Some(score) => score
    None => raise Failure::Failure("branch seed freeze smoke: score is missing")
  }
}

///|
/// One parallel-test lane. It intentionally does no initialization: the lane
/// starts from the frozen main baseline and writes only its own branch.
async fn branch_seed_freeze_parallel_lane(
  channel : @net.MuxChannel,
  branch : String,
  score : Int64,
) -> Unit {
  let update = branch_seed_freeze_smoke_score_update("shared", score)
  let (update_status, _, update_message) = document_crud_smoke_rpc(
    channel,
    branch,
    update_document_path,
    document_crud_smoke_encode(update),
  )
  document_crud_smoke_expect(
    update_status == 0,
    "parallel UpdateDocument on \{branch} failed with status \{update_status}: \{update_message}",
  )
  let actual = branch_seed_freeze_smoke_get_score(channel, branch, "shared")
  document_crud_smoke_expect(
    actual == integer_value(score),
    "parallel lane \{branch} read unexpected score",
  )
}

///|
/// End-to-end branch seed freeze smoke check. It seeds main, freezes it by first
/// branch use, verifies replication onto workers, and runs two parallel test
/// lanes against the same endpoint, database, and document name.
pub async fn run_branch_seed_freeze_smoke(listen_addr : String) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  @async.with_task_group(group => {
    let channel = connect_smoke_channel(host, port)
    let pump = group.spawn(allow_failure=true, () => channel.read_pump())

    let seed_count = 32
    let seed_started = @async.now()
    for i in 0..<seed_count {
      let document_id = "seed-" + i.to_string()
      let (status, _, message) = document_crud_smoke_rpc(
        channel,
        "main",
        create_document_path,
        document_crud_smoke_encode(
          branch_seed_freeze_smoke_create_request(document_id, i.to_int64()),
        ),
      )
      document_crud_smoke_expect(
        status == 0,
        "seed CreateDocument \{document_id} failed with status \{status}: \{message}",
      )
    }
    let shared_create = branch_seed_freeze_smoke_create_request("shared", 7L)
    let (shared_status, _, shared_message) = document_crud_smoke_rpc(
      channel,
      "main",
      create_document_path,
      document_crud_smoke_encode(shared_create),
    )
    document_crud_smoke_expect(
      shared_status == 0,
      "shared seed CreateDocument failed with status \{shared_status}: \{shared_message}",
    )
    let seed_elapsed = @async.now() - seed_started

    // First Firestore access on a non-main branch freezes main and forks the baseline.
    let baseline_a = branch_seed_freeze_smoke_get_score(
      channel, "branch-seed-freeze-a", "shared",
    )
    document_crud_smoke_expect(
      baseline_a == integer_value(7L),
      "branch-seed-freeze-a did not inherit the frozen baseline",
    )
    let baseline_b = branch_seed_freeze_smoke_get_score(
      channel, "branch-seed-freeze-b", "shared",
    )
    document_crud_smoke_expect(
      baseline_b == integer_value(7L),
      "branch-seed-freeze-b did not inherit the frozen baseline",
    )

    let (_, worker_a_body) = echo_debug(
      channel, "branch-seed-freeze-a", "worker-a",
    )
    let (_, worker_b_body) = echo_debug(
      channel, "branch-seed-freeze-b", "worker-b",
    )
    let worker_a = field_value(worker_a_body, "worker").unwrap_or("")
    let worker_b = field_value(worker_b_body, "worker").unwrap_or("")
    document_crud_smoke_expect(
      worker_a != "" && worker_b != "" && worker_a != worker_b,
      "branch-seed-freeze-a and branch-seed-freeze-b did not span workers: \{worker_a}, \{worker_b}",
    )

    let frozen_create = branch_seed_freeze_smoke_create_request(
      "after-freeze", 1L,
    )
    let (frozen_status, _, frozen_message) = document_crud_smoke_rpc(
      channel,
      "main",
      create_document_path,
      document_crud_smoke_encode(frozen_create),
    )
    document_crud_smoke_expect(
      frozen_status == @moonrpc.Status::FailedPrecondition.code(),
      "write to frozen main returned status \{frozen_status} (\{frozen_message}), expected FAILED_PRECONDITION",
    )
    let (frozen_ttl_status, _, frozen_ttl_message) = document_crud_smoke_rpc(
      channel,
      "main",
      set_ttl_policy_path,
      encode_control_message(TtlPolicy::{
        collection_id: "items",
        field_path: "expiresAt",
      }),
    )
    document_crud_smoke_expect(
      frozen_ttl_status == @moonrpc.Status::FailedPrecondition.code(),
      "TTL policy write to frozen main returned status \{frozen_ttl_status} (\{frozen_ttl_message}), expected FAILED_PRECONDITION",
    )

    let lane_a = group.spawn(() => {
      branch_seed_freeze_parallel_lane(channel, "branch-seed-freeze-a", 101L)
    })
    let lane_b = group.spawn(() => {
      branch_seed_freeze_parallel_lane(channel, "branch-seed-freeze-b", 202L)
    })
    lane_a.wait()
    lane_b.wait()

    let final_a = branch_seed_freeze_smoke_get_score(
      channel, "branch-seed-freeze-a", "shared",
    )
    let final_b = branch_seed_freeze_smoke_get_score(
      channel, "branch-seed-freeze-b", "shared",
    )
    let final_main = branch_seed_freeze_smoke_get_score(
      channel, "main", "shared",
    )
    document_crud_smoke_expect(
      final_a == integer_value(101L),
      "branch-seed-freeze-a final score was not isolated",
    )
    document_crud_smoke_expect(
      final_b == integer_value(202L),
      "branch-seed-freeze-b final score was not isolated",
    )
    document_crud_smoke_expect(
      final_main == integer_value(7L),
      "branch writes changed frozen main",
    )

    channel.close()
    pump.cancel()
    println(
      "branch-seed-freeze-smoke status=ok seed_writes=33 seed_replication_total_ms=\{seed_elapsed} seed_replication_avg_micros=\{seed_elapsed * 1000 / 33}",
    )
  })
}
