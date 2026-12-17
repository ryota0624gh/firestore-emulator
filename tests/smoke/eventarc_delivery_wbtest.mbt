///|
fn eventarc_create_request(
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value(document_id)
  document.fields["score"] = integer_value(1)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_smoke_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(document)
  request
}

///|
async fn eventarc_execute(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
) -> Unit {
  let outcome = execute_simulation_rpc_async(store, branch, path, payload)
  assert_eq(outcome.status, 0)
}

///|
async fn eventarc_configure(
  store : DocumentStore,
  branch : String,
  config : String,
) -> Unit {
  ignore(
    eventarc_execute(
      store,
      branch,
      @simulation.configure_delivery_path,
      @utf8.encode(config),
    ),
  )
}

///|
async fn eventarc_create(
  store : DocumentStore,
  branch : String,
  document_id : String,
) -> Unit {
  ignore(
    eventarc_execute(
      store,
      branch,
      create_document_path,
      document_crud_smoke_encode(eventarc_create_request(document_id)),
    ),
  )
}

///|
async fn eventarc_advance(
  store : DocumentStore,
  branch : String,
  delta_millis : Int64,
) -> Unit {
  ignore(
    eventarc_execute(
      store,
      branch,
      advance_virtual_clock_path,
      deterministic_simulation_clock_payload(delta_millis),
    ),
  )
}

///|
async fn eventarc_duplicate_scenario() -> @delivery.DeliveryState {
  let store = DocumentStore::new()
  let branch = "delivery-duplicate"
  store.create_branch(branch, "main", 1L)
  let config =
    #|{"subscriptionId":"dup","endpoint":"record://ack","duplicateProbability":0.5,"orderingKey":"","ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_advance(store, branch, 1L)
  store.delivery_state(branch)
}

///|
async test "duplicate delivery is seed fixed and carries an Eventarc CloudEvent" {
  let first = eventarc_duplicate_scenario()
  let second = eventarc_duplicate_scenario()
  assert_eq(
    @delivery.encode_delivery_state_json(first),
    @delivery.encode_delivery_state_json(second),
  )
  assert_eq(first.delivered_payloads.length(), 2)
  assert_eq(first.attempts.length(), 2)
  assert_eq(first.attempts[0].outcome, "ack")
  assert_eq(first.attempts[1].outcome, "duplicateAck")
  assert_true(first.attempts[1].duplicate)
  let payload = first.delivered_payloads[0]
  assert_true(payload.contains("\"specversion\":\"1.0\""))
  assert_true(
    payload.contains("\"type\":\"google.cloud.firestore.document.v1.created\""),
  )
  assert_true(payload.contains("\"orderingkey\""))
  assert_true(payload.contains("\"emulatorbranch\":\"delivery-duplicate\""))
  assert_true(payload.contains("\"time\":\"2024-01-01T00:00:00.001Z\""))
  assert_true(payload.contains("users/alpha"))
  assert_true(payload.contains("\"displayName\""))
  assert_eq(first.attempts[0].ordering_key.has_suffix("users/alpha"), true)
}

///|
async fn eventarc_reorder_scenario() -> @delivery.DeliveryState {
  let store = DocumentStore::new()
  let branch = "delivery-reorder"
  store.create_branch(branch, "main", 1L)
  let config =
    #|{"subscriptionId":"reorder","endpoint":"record://ack","reorderProbability":0.5,"delayMs":10,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_create(store, branch, "beta")
  eventarc_advance(store, branch, 20L)
  store.delivery_state(branch)
}

///|
async test "ordering keys are reordered deterministically only in the delivery batch" {
  let first = eventarc_reorder_scenario()
  let second = eventarc_reorder_scenario()
  assert_eq(
    @delivery.encode_delivery_state_json(first),
    @delivery.encode_delivery_state_json(second),
  )
  assert_eq(first.attempts.length(), 2)
  assert_eq(first.attempts[0].message_id, "delivery-reorder-delivery-2")
  assert_eq(first.attempts[1].message_id, "delivery-reorder-delivery-1")
  assert_true(first.delivered_payloads[0].contains("users/beta"))
  assert_true(first.delivered_payloads[1].contains("users/alpha"))
  assert_true(first.attempts[0].ordering_key.has_suffix("users/beta"))
  assert_true(first.attempts[1].ordering_key.has_suffix("users/alpha"))
}

///|
async fn eventarc_redelivery_scenario() -> @delivery.DeliveryState {
  let store = DocumentStore::new()
  let branch = "delivery-redelivery"
  store.create_branch(branch, "main", 3L)
  let config =
    #|{"subscriptionId":"retry","endpoint":"record://ack","ackTimeoutProbability":1.0,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_advance(store, branch, 0L)
  assert_eq(store.delivery_state(branch).attempts.length(), 1)
  eventarc_advance(store, branch, 9L)
  assert_eq(store.delivery_state(branch).attempts.length(), 1)
  eventarc_advance(store, branch, 1L)
  store.delivery_state(branch)
}

///|
async test "ack deadline expiry redelivers with virtual backoff then dead letters" {
  let first = eventarc_redelivery_scenario()
  let second = eventarc_redelivery_scenario()
  assert_eq(
    @delivery.encode_delivery_state_json(first),
    @delivery.encode_delivery_state_json(second),
  )
  assert_eq(first.delivered_payloads.length(), 2)
  assert_eq(first.attempts.length(), 2)
  assert_eq(first.attempts[0].outcome, "ackDeadlineExceeded")
  assert_eq(first.attempts[1].outcome, "ackDeadlineExceeded")
  assert_eq(
    first.attempts[1].scheduled_at_millis -
    first.attempts[0].scheduled_at_millis,
    10L,
  )
  assert_eq(first.dead_letters.length(), 1)
  assert_true(
    first.delivered_payloads[0].contains(
      "\"emulatorbranch\":\"delivery-redelivery\"",
    ),
  )
  assert_true(
    first.delivered_payloads[1].contains(
      "\"emulatorbranch\":\"delivery-redelivery\"",
    ),
  )
  assert_true(
    first.dead_letters[0].payload.contains(
      "\"emulatorbranch\":\"delivery-redelivery\"",
    ),
  )
  assert_eq(
    first.messages[0].status,
    @delivery.DeliveryMessageStatus::DeadLettered,
  )
}

///|
async test "receiver nack is retried through the same deterministic path" {
  let store = DocumentStore::new()
  let branch = "delivery-nack"
  store.create_branch(branch, "main", 5L)
  let config =
    #|{"subscriptionId":"nack","endpoint":"record://nack","ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_advance(store, branch, 1L)
  eventarc_advance(store, branch, 10L)
  let state = store.delivery_state(branch)
  assert_eq(state.attempts.length(), 2)
  assert_eq(state.attempts[0].outcome, "nack")
  assert_eq(state.attempts[1].outcome, "nack")
  assert_eq(state.dead_letters.length(), 1)
}

///|
async test "reorder injection preserves sequence inside one ordering key" {
  let store = DocumentStore::new()
  let branch = "delivery-ordering-key"
  store.create_branch(branch, "main", 1L)
  let config =
    #|{"subscriptionId":"ordered","endpoint":"record://ack","orderingKey":"shared","reorderProbability":0.5,"delayMs":10,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_create(store, branch, "beta")
  eventarc_advance(store, branch, 20L)
  let state = store.delivery_state(branch)
  assert_eq(state.attempts.length(), 2)
  assert_eq(state.attempts[0].message_id, "delivery-ordering-key-delivery-1")
  assert_eq(state.attempts[1].message_id, "delivery-ordering-key-delivery-2")
  assert_eq(state.attempts[0].ordering_key, "shared")
  assert_eq(state.attempts[1].ordering_key, "shared")
}

///|
async test "operation log replay reproduces delivery attempts from the same seed" {
  let branch = "delivery-replay"
  let config =
    #|{"subscriptionId":"dup","endpoint":"record://ack","duplicateProbability":0.5,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  let store = DocumentStore::new()
  store.create_branch(branch, "main", 7L)
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "alpha")
  eventarc_advance(store, branch, 0L)
  let log = operation_log(store, branch)
  let original_delivery = @delivery.encode_delivery_state_json(
    store.delivery_state(branch),
  )

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log)
  assert_eq(replayed, log.entries)
  assert_eq(
    @delivery.encode_delivery_state_json(replay_store.delivery_state(branch)),
    original_delivery,
  )
}

///|
async test "recovery replay reconstructs the queue without delivery side effects" {
  let branch = "delivery-recovery-replay"
  let config =
    #|{"subscriptionId":"recovery","endpoint":"record://ack","ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  let store = DocumentStore::new()
  store.create_branch(branch, "main", 11L)
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "before-recovery")
  eventarc_advance(store, branch, 0L)
  assert_eq(store.delivery_state(branch).attempts.length(), 1)
  let log = operation_log(store, branch)

  let replay_store = DocumentStore::new()
  let replayed = replay_operation_log(replay_store, log, recovery_replay=true)
  assert_eq(replayed, log.entries)
  let recovered = replay_store.delivery_state(branch)
  assert_eq(recovered.subscriptions.length(), 1)
  assert_eq(recovered.attempts.length(), 0)
  assert_eq(recovered.messages.length(), 1)
  assert_eq(
    recovered.messages[0].status,
    @delivery.DeliveryMessageStatus::Pending,
  )
  eventarc_create(replay_store, branch, "after-recovery")
  eventarc_advance(replay_store, branch, 0L)
  assert_eq(recovered.attempts.length(), 2)
  assert_true(recovered.delivered_payloads[0].contains("before-recovery"))
  assert_true(recovered.delivered_payloads[1].contains("after-recovery"))
}

///|
async test "delivery checkpoint round trips retry backoff and dead letters" {
  let state = eventarc_redelivery_scenario()
  let encoded = @delivery.encode_delivery_state_json(state)
  let decoded = @delivery.decode_delivery_state_json(encoded)
  assert_eq(@delivery.encode_delivery_state_json(decoded), encoded)
  assert_eq(decoded.attempts.length(), 2)
  assert_eq(decoded.dead_letters.length(), 1)
  assert_eq(decoded.messages[0].attempt_count, 2)
  assert_eq(
    decoded.messages[0].status,
    @delivery.DeliveryMessageStatus::DeadLettered,
  )
}

///|
async test "recovery checkpoint restores acknowledged state without redelivery" {
  let branch = "delivery-checkpoint-recovery"
  let config =
    #|{"subscriptionId":"checkpoint","endpoint":"record://ack","ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  let store = DocumentStore::new()
  store.create_branch(branch, "main", 17L)
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "before-recovery")
  eventarc_advance(store, branch, 0L)
  let checkpoint_text = @delivery.encode_delivery_state_json(
    store.delivery_state(branch),
  )
  let log = operation_log(store, branch)

  let replay_store = DocumentStore::new()
  ignore(replay_operation_log(replay_store, log, recovery_replay=true))
  let recovered = replay_store.delivery_state(branch)
  assert_eq(recovered.attempts.length(), 0)
  assert_eq(recovered.messages.length(), 1)
  @delivery.merge_delivery_recovery_checkpoint(
    recovered,
    @delivery.decode_delivery_state_json(checkpoint_text),
  )
  assert_eq(@delivery.encode_delivery_state_json(recovered), checkpoint_text)

  eventarc_create(replay_store, branch, "after-recovery")
  eventarc_advance(replay_store, branch, 0L)
  assert_eq(recovered.attempts.length(), 2)
  assert_eq(recovered.delivered_payloads.length(), 2)
  assert_true(recovered.delivered_payloads[0].contains("before-recovery"))
  assert_true(recovered.delivered_payloads[1].contains("after-recovery"))
}

///|
async test "recovery checkpoint continues retry backoff and dead letters deterministically" {
  let branch = "delivery-checkpoint-retry"
  let config =
    #|{"subscriptionId":"retry-checkpoint","endpoint":"record://ack","ackTimeoutProbability":1.0,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  let store = DocumentStore::new()
  store.create_branch(branch, "main", 3L)
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "retry-write")
  eventarc_advance(store, branch, 0L)
  assert_eq(store.delivery_state(branch).attempts.length(), 1)
  let checkpoint_text = @delivery.encode_delivery_state_json(
    store.delivery_state(branch),
  )
  let log = operation_log(store, branch)

  let replay_store = DocumentStore::new()
  ignore(replay_operation_log(replay_store, log, recovery_replay=true))
  let recovered = replay_store.delivery_state(branch)
  assert_eq(recovered.attempts.length(), 0)
  @delivery.merge_delivery_recovery_checkpoint(
    recovered,
    @delivery.decode_delivery_state_json(checkpoint_text),
  )
  assert_eq(@delivery.encode_delivery_state_json(recovered), checkpoint_text)

  eventarc_advance(replay_store, branch, 9L)
  assert_eq(recovered.attempts.length(), 1)
  eventarc_advance(replay_store, branch, 1L)
  assert_eq(recovered.attempts.length(), 2)
  assert_eq(recovered.messages[0].attempt_count, 2)
  assert_eq(
    recovered.messages[0].status,
    @delivery.DeliveryMessageStatus::DeadLettered,
  )
  assert_eq(recovered.dead_letters.length(), 1)
  eventarc_advance(replay_store, branch, 20L)
  assert_eq(recovered.attempts.length(), 2)
}

///|
async test "recovery merge keeps journaled messages missing from the checkpoint pending" {
  let branch = "delivery-checkpoint-live-tail"
  let config =
    #|{"subscriptionId":"tail-checkpoint","endpoint":"record://ack","delayMs":10,"ackDeadlineMs":5,"retryInitialBackoffMs":10,"retryMaxBackoffMs":20,"maxAttempts":2}
  let store = DocumentStore::new()
  store.create_branch(branch, "main", 19L)
  eventarc_configure(store, branch, config)
  eventarc_create(store, branch, "checkpointed-write")
  let checkpoint_text = @delivery.encode_delivery_state_json(
    store.delivery_state(branch),
  )
  eventarc_create(store, branch, "uncheckpointed-write")
  let log = operation_log(store, branch)

  let replay_store = DocumentStore::new()
  ignore(replay_operation_log(replay_store, log, recovery_replay=true))
  let recovered = replay_store.delivery_state(branch)
  @delivery.merge_delivery_recovery_checkpoint(
    recovered,
    @delivery.decode_delivery_state_json(checkpoint_text),
  )
  assert_eq(recovered.messages.length(), 2)
  assert_eq(recovered.messages[0].id, branch + "-delivery-1")
  assert_eq(recovered.messages[1].id, branch + "-delivery-2")
  assert_eq(recovered.next_sequence, 3L)
  assert_eq(recovered.attempts.length(), 0)

  eventarc_advance(replay_store, branch, 10L)
  assert_eq(recovered.attempts.length(), 2)
  assert_eq(recovered.delivered_payloads.length(), 2)
  assert_true(recovered.delivered_payloads[0].contains("checkpointed-write"))
  assert_true(recovered.delivered_payloads[1].contains("uncheckpointed-write"))
}

///|
async test "inactive main replica accepts but does not install a delivery subscription" {
  let store = DocumentStore::new()
  let config =
    #|{"subscriptionId":"main-events","endpoint":"record://ack"}
  let outcome = execute_simulation_rpc_async(
    store,
    "main",
    @simulation.configure_delivery_path,
    @utf8.encode(config),
    delivery_active=false,
  )
  assert_eq(outcome.status, 0)
  assert_eq(store.delivery_state("main").subscriptions.length(), 0)
  let active_outcome = execute_simulation_rpc_async(
    store,
    "main",
    @simulation.configure_delivery_path,
    @utf8.encode(config),
  )
  assert_eq(active_outcome.status, 0)
  assert_eq(store.delivery_state("main").subscriptions.length(), 1)
}
