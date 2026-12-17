///|
/// Eventarc-style CloudEvents delivery and deterministic retry simulation.
/// Delivery time is branch virtual time; wall-clock time is used only by the
/// local HTTP transport itself.

///|
using @firestore_wire {
  compare_plain_strings,
  database_name_of_document,
  invalid_argument,
}

///|
#derive(Eq, Debug)
pub(all) enum DeliveryMessageStatus {
  Pending
  InFlight
  Acked
  DeadLettered
}

///|
#derive(Eq, Debug)
pub(all) enum DeliveryPushResult {
  PushAck
  PushNack
  PushTransportError
}

///|
/// One branch-scoped push subscription. `ordering_key` empty means the document
/// resource name. The failure-injection probabilities are draws from the
/// branch-seeded delivery generator, so a fixed branch seed reproduces them.
#derive(Eq, Debug)
pub(all) struct DeliverySubscription {
  id : String
  endpoint : String
  ordering_key : String
  ack_deadline_millis : Int64
  retry_initial_backoff_millis : Int64
  retry_max_backoff_millis : Int64
  max_attempts : Int32
  duplicate_probability : Double
  reorder_probability : Double
  nack_probability : Double
  ack_timeout_probability : Double
  delay_millis : Int64
}

///|
#derive(Eq, Debug)
pub(all) struct DeliveryMessage {
  id : String
  subscription_id : String
  event_type : String
  ordering_key : String
  document_name : String
  payload : String
  enqueue_time_millis : Int64
  mut due_time_millis : Int64
  mut ack_deadline_time_millis : Int64
  mut attempt_count : Int32
  mut status : DeliveryMessageStatus
  mut duplicate_sent : Bool
}

///|
#derive(Eq, Debug)
pub(all) struct DeliveryAttempt {
  message_id : String
  subscription_id : String
  ordering_key : String
  attempt : Int32
  scheduled_at_millis : Int64
  outcome : String
  duplicate : Bool
}

///|
pub(all) struct DeliveryState {
  branch : String
  mut subscriptions : Map[String, DeliverySubscription]
  messages : Array[DeliveryMessage]
  attempts : Array[DeliveryAttempt]
  dead_letters : Array[DeliveryMessage]
  delivered_payloads : Array[String]
  mut next_sequence : Int64
  mut rng_state : Int64
}

///|
pub fn DeliveryState::new(branch : String, seed : Int64) -> DeliveryState {
  DeliveryState::{
    branch,
    subscriptions: Map([]),
    messages: [],
    attempts: [],
    dead_letters: [],
    delivered_payloads: [],
    next_sequence: 1L,
    rng_state: {
      let modulus = 2147483648L
      let normalized = seed % modulus
      let positive_seed = if normalized < 0L {
        normalized + modulus
      } else {
        normalized
      }
      (positive_seed * 1103515245L + 12345L) % modulus
    },
  }
}

///|
fn delivery_config_error(message : String) -> @wire.StatusError {
  invalid_argument("invalid delivery config: " + message)
}

///|
fn delivery_json_object(
  value : @json.Json,
  label : String,
) -> Map[String, @json.Json] raise {
  match value {
    Object(obj) => obj
    _ => raise delivery_config_error(label + " must be an object")
  }
}

///|
fn delivery_json_string(
  obj : Map[String, @json.Json],
  key : String,
  default_value : String,
) -> String raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(String(value)) => value
    Some(_) => raise delivery_config_error(key + " must be a string")
  }
}

///|
fn delivery_json_int64(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Int64,
) -> Int64 raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(Number(value, ..)) => {
      if value != value.floor() {
        raise delivery_config_error(key + " must be an integer")
      }
      value.to_int64()
    }
    Some(_) => raise delivery_config_error(key + " must be a number")
  }
}

///|
fn delivery_json_int32(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Int32,
) -> Int32 raise {
  let value = delivery_json_int64(obj, key, default_value.to_int64())
  if value < -2147483648L || value > 2147483647L {
    raise delivery_config_error(key + " is out of range")
  }
  value.to_int()
}

///|
fn delivery_json_double(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Double,
) -> Double raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(Number(value, ..)) => value
    Some(_) => raise delivery_config_error(key + " must be a number")
  }
}

///|
fn validate_probability(name : String, value : Double) -> Unit raise {
  if value.is_nan() || value < 0.0 || value > 1.0 {
    raise delivery_config_error(name + " must be between 0 and 1")
  }
}

///|
pub fn validate_delivery_subscription(
  subscription : DeliverySubscription,
) -> Unit raise {
  if subscription.id == "" {
    raise delivery_config_error("subscriptionId is required")
  }
  if subscription.endpoint == "" {
    raise delivery_config_error("endpoint is required")
  }
  let is_http = subscription.endpoint.has_prefix("http://")
  let is_record = subscription.endpoint.has_prefix("record://")
  if !is_http && !is_record {
    raise delivery_config_error(
      "endpoint must use cleartext http:// or the deterministic record:// test transport",
    )
  }
  if is_record &&
    subscription.endpoint != "record://ack" &&
    subscription.endpoint != "record://nack" {
    raise delivery_config_error(
      "record:// endpoint must be record://ack or record://nack",
    )
  }
  if is_http {
    ignore(parse_http_endpoint(subscription.endpoint))
  }
  if subscription.ack_deadline_millis <= 0L {
    raise delivery_config_error("ackDeadlineMs must be positive")
  }
  if subscription.retry_initial_backoff_millis < 0L ||
    subscription.retry_max_backoff_millis < 0L ||
    subscription.delay_millis < 0L {
    raise delivery_config_error("delivery times must not be negative")
  }
  if subscription.retry_max_backoff_millis != 0L &&
    subscription.retry_max_backoff_millis <
    subscription.retry_initial_backoff_millis {
    raise delivery_config_error(
      "retryMaxBackoffMs must not be smaller than retryInitialBackoffMs",
    )
  }
  if subscription.max_attempts <= 0 {
    raise delivery_config_error("maxAttempts must be positive")
  }
  validate_probability(
    "duplicateProbability",
    subscription.duplicate_probability,
  )
  validate_probability("reorderProbability", subscription.reorder_probability)
  validate_probability("nackProbability", subscription.nack_probability)
  validate_probability(
    "ackTimeoutProbability",
    subscription.ack_timeout_probability,
  )
}

///|
pub fn default_delivery_subscription() -> DeliverySubscription {
  DeliverySubscription::{
    id: "default",
    endpoint: "record://ack",
    ordering_key: "",
    ack_deadline_millis: 10000L,
    retry_initial_backoff_millis: 100L,
    retry_max_backoff_millis: 1000L,
    max_attempts: 3,
    duplicate_probability: 0.0,
    reorder_probability: 0.0,
    nack_probability: 0.0,
    ack_timeout_probability: 0.0,
    delay_millis: 0L,
  }
}

///|
/// Parse the JSON payload accepted by ConfigureDelivery. The wire format is
/// intentionally emulator-internal JSON because delivery subscriptions are a
/// deterministic simulation control surface rather than a Firestore API.
pub fn parse_delivery_subscription(text : String) -> DeliverySubscription raise {
  let json = @json.parse(text) catch {
    error => raise delivery_config_error("JSON parse failed: \{error}")
  }
  let obj = delivery_json_object(json, "delivery subscription")
  let subscription = DeliverySubscription::{
    id: delivery_json_string(obj, "subscriptionId", "default"),
    endpoint: delivery_json_string(obj, "endpoint", ""),
    ordering_key: delivery_json_string(obj, "orderingKey", ""),
    ack_deadline_millis: delivery_json_int64(obj, "ackDeadlineMs", 10000L),
    retry_initial_backoff_millis: delivery_json_int64(
      obj, "retryInitialBackoffMs", 100L,
    ),
    retry_max_backoff_millis: delivery_json_int64(
      obj, "retryMaxBackoffMs", 1000L,
    ),
    max_attempts: delivery_json_int32(obj, "maxAttempts", 3),
    duplicate_probability: delivery_json_double(
      obj, "duplicateProbability", 0.0,
    ),
    reorder_probability: delivery_json_double(obj, "reorderProbability", 0.0),
    nack_probability: delivery_json_double(obj, "nackProbability", 0.0),
    ack_timeout_probability: delivery_json_double(
      obj, "ackTimeoutProbability", 0.0,
    ),
    delay_millis: delivery_json_int64(obj, "delayMs", 0L),
  }
  validate_delivery_subscription(subscription)
  subscription
}

///|
fn next_delivery_random(state : DeliveryState) -> Int32 {
  state.rng_state = (state.rng_state * 1103515245L + 12345L) % 2147483648L
  (state.rng_state / 32768L % 65536L).to_int()
}

///|
fn delivery_probability_hit(
  state : DeliveryState,
  probability : Double,
) -> Bool {
  if probability >= 1.0 {
    return true
  }
  if probability <= 0.0 {
    return false
  }
  next_delivery_random(state).to_double() < probability * 65536.0
}

///|
fn sorted_subscription_keys(
  subscriptions : Map[String, DeliverySubscription],
) -> Array[String] {
  let keys : Array[String] = []
  for key, _subscription in subscriptions {
    keys.push(key)
  }
  keys.sort_by(compare_plain_strings)
  keys
}

///|
fn mutation_event_type(
  before : @firestore.Document?,
  after : @firestore.Document?,
) -> String {
  match (before, after) {
    (None, Some(_)) => "google.cloud.firestore.document.v1.created"
    (Some(_), None) => "google.cloud.firestore.document.v1.deleted"
    (Some(_), Some(_)) => "google.cloud.firestore.document.v1.updated"
    (None, None) => ""
  }
}

///|
fn event_document_json(document : @firestore.Document) -> @json.Json {
  ToJson::to_json(document)
}

///|
fn pad_decimal(value : Int64, width : Int32) -> String {
  let mut padded = value.to_string()
  while padded.length() < width {
    padded = "0" + padded
  }
  padded
}

///|
/// Format a non-negative Unix timestamp as CloudEvents-compatible UTC RFC3339.
/// The deterministic simulation clock starts in 2024 and never moves backward,
/// so negative civil-date handling is unnecessary here.
fn format_rfc3339_unix_millis(millis : Int64) -> String {
  let days = millis / 86400000L
  let millis_of_day = millis % 86400000L
  let hour = millis_of_day / 3600000L
  let minute = millis_of_day % 3600000L / 60000L
  let second = millis_of_day % 60000L / 1000L
  let millisecond = millis_of_day % 1000L
  let z = days + 719468L
  let era = z / 146097L
  let day_of_era = z % 146097L
  let year_of_era = (
      day_of_era -
      day_of_era / 1460L +
      day_of_era / 36524L -
      day_of_era / 146096L
    ) /
    365L
  let mut year = year_of_era + era * 400L
  let day_of_year = day_of_era -
    (365L * year_of_era + year_of_era / 4L - year_of_era / 100L)
  let month_prime = (5L * day_of_year + 2L) / 153L
  let day = day_of_year - (153L * month_prime + 2L) / 5L + 1L
  let month = month_prime + (if month_prime < 10L { 3L } else { -9L })
  if month <= 2L {
    year = year + 1L
  }
  pad_decimal(year, 4) +
  "-" +
  pad_decimal(month, 2) +
  "-" +
  pad_decimal(day, 2) +
  "T" +
  pad_decimal(hour, 2) +
  ":" +
  pad_decimal(minute, 2) +
  ":" +
  pad_decimal(second, 2) +
  "." +
  pad_decimal(millisecond, 3) +
  "Z"
}

///|
fn encode_cloudevent(
  state : DeliveryState,
  subscription : DeliverySubscription,
  event_type : String,
  before : @firestore.Document?,
  after : @firestore.Document?,
  now_millis : Int64,
  sequence : Int64,
) -> (String, String, String) {
  let document = match after {
    Some(value) => value
    None =>
      match before {
        Some(value) => value
        None => abort("delivery event requires a document")
      }
  }
  let data_obj : Map[String, @json.Json] = Map([])
  match after {
    Some(value) => data_obj["value"] = event_document_json(value)
    None => ()
  }
  match before {
    Some(value) => data_obj["oldValue"] = event_document_json(value)
    None => ()
  }
  let event_id = state.branch + "-delivery-" + sequence.to_string()
  let root : Map[String, @json.Json] = Map([])
  root["specversion"] = @json.Json::string("1.0")
  root["id"] = @json.Json::string(event_id)
  root["source"] = @json.Json::string(
    "//firestore-emulator/" + database_name_of_document(document.name),
  )
  root["type"] = @json.Json::string(event_type)
  root["subject"] = @json.Json::string(document.name)
  root["time"] = @json.Json::string(format_rfc3339_unix_millis(now_millis))
  root["datacontenttype"] = @json.Json::string("application/json")
  let ordering_key = if subscription.ordering_key == "" {
    document.name
  } else {
    subscription.ordering_key
  }
  root["orderingkey"] = @json.Json::string(ordering_key)
  root["emulatorbranch"] = @json.Json::string(state.branch)
  root["data"] = @json.Json::object(data_obj)
  (event_id, ordering_key, @json.Json::object(root).stringify())
}

///|
/// Enqueue one logical document mutation to every branch subscription. The
/// payload is materialized when the mutation commits, so later document writes
/// cannot change the delivered event.
pub fn enqueue_document_mutation(
  state : DeliveryState,
  before : @firestore.Document?,
  after : @firestore.Document?,
  now_millis : Int64,
) -> Unit {
  let event_type = mutation_event_type(before, after)
  if event_type == "" {
    return
  }
  for key in sorted_subscription_keys(state.subscriptions) {
    let subscription = state.subscriptions[key]
    let sequence = state.next_sequence
    state.next_sequence = sequence + 1L
    let (event_id, ordering_key, payload) = encode_cloudevent(
      state, subscription, event_type, before, after, now_millis, sequence,
    )
    state.messages.push(DeliveryMessage::{
      id: event_id,
      subscription_id: subscription.id,
      event_type,
      ordering_key,
      document_name: match after {
        Some(document) => document.name
        None =>
          match before {
            Some(document) => document.name
            None => ""
          }
      },
      payload,
      enqueue_time_millis: now_millis,
      due_time_millis: now_millis + subscription.delay_millis,
      ack_deadline_time_millis: 0L,
      attempt_count: 0,
      status: DeliveryMessageStatus::Pending,
      duplicate_sent: false,
    })
  }
}

///|
fn find_subscription(
  state : DeliveryState,
  message : DeliveryMessage,
) -> DeliverySubscription? {
  state.subscriptions.get(message.subscription_id)
}

///|
fn backoff_millis(
  subscription : DeliverySubscription,
  attempt : Int32,
) -> Int64 {
  let mut backoff = if subscription.retry_initial_backoff_millis == 0L {
    1L
  } else {
    subscription.retry_initial_backoff_millis
  }
  let mut shift = 1
  while shift < attempt {
    if backoff >= @int64.MAX_VALUE / 2L {
      backoff = @int64.MAX_VALUE
      break
    }
    backoff = backoff * 2L
    shift += 1
  }
  if subscription.retry_max_backoff_millis > 0L &&
    backoff > subscription.retry_max_backoff_millis {
    subscription.retry_max_backoff_millis
  } else {
    backoff
  }
}

///|
fn schedule_retry(
  state : DeliveryState,
  message : DeliveryMessage,
  subscription : DeliverySubscription,
  now_millis : Int64,
  include_ack_deadline : Bool,
) -> Unit {
  if message.attempt_count >= subscription.max_attempts {
    message.status = DeliveryMessageStatus::DeadLettered
    state.dead_letters.push(message)
    return
  }
  let mut retry_at = now_millis +
    backoff_millis(subscription, message.attempt_count)
  if include_ack_deadline && retry_at < message.ack_deadline_time_millis {
    retry_at = message.ack_deadline_time_millis
  }
  message.due_time_millis = retry_at
  message.status = DeliveryMessageStatus::Pending
}

///|
fn parse_http_endpoint(endpoint : String) -> (String, Int32, String)? raise {
  if !endpoint.has_prefix("http://") {
    return None
  }
  let rest = endpoint[7:].to_owned()
  let (authority_view, path) = match rest.split_once("/") {
    Some((authority, suffix)) => (authority, "/" + suffix.to_owned())
    None => (rest[:], "/")
  }
  let authority = authority_view.to_owned()
  let (host, port) = match authority.split_once(":") {
    Some((host_part, port_part)) => {
      let port = @string.parse_int(port_part.to_owned()) catch {
        _ => raise delivery_config_error("endpoint port is not an integer")
      }
      if port <= 0 || port > 65535 {
        raise delivery_config_error("endpoint port is out of range")
      }
      (host_part.to_owned(), port)
    }
    None => (authority, 80)
  }
  if host == "" {
    raise delivery_config_error("endpoint host is empty")
  }
  Some((host, port, path))
}

///|
async fn post_http_cloudevent(
  endpoint : String,
  branch : String,
  payload : String,
) -> DeliveryPushResult {
  try {
    match parse_http_endpoint(endpoint) {
      Some((host, port, path)) => {
        let body = @utf8.encode(payload)
        let request_text = "POST " +
          path +
          " HTTP/1.1\r\nHost: " +
          host +
          ":" +
          port.to_string() +
          "\r\nContent-Type: application/cloudevents+json; charset=utf-8\r\nx-emulator-branch: " +
          branch +
          "\r\nContent-Length: " +
          body.length().to_string() +
          "\r\nConnection: close\r\n\r\n"
        let conn = @tcp.dial(host, port~)
        conn.write(@utf8.encode(request_text))
        conn.write(body)
        let status_line = conn.read_until("\r\n")
        conn.close()
        match status_line {
          Some(line) => {
            let parts = line.split(" ").map(part => part.to_owned()).collect()
            if parts.length() >= 2 {
              let status = @string.parse_int(parts[1]) catch { _ => 0 }
              if status >= 200 && status < 300 {
                DeliveryPushResult::PushAck
              } else {
                DeliveryPushResult::PushNack
              }
            } else {
              DeliveryPushResult::PushTransportError
            }
          }
          None => DeliveryPushResult::PushTransportError
        }
      }
      None => DeliveryPushResult::PushTransportError
    }
  } catch {
    _ => DeliveryPushResult::PushTransportError
  }
}

///|
async fn push_delivery_payload(
  state : DeliveryState,
  subscription : DeliverySubscription,
  payload : String,
) -> DeliveryPushResult {
  if subscription.endpoint.has_prefix("record://") {
    state.delivered_payloads.push(payload)
    if subscription.endpoint == "record://nack" {
      DeliveryPushResult::PushNack
    } else {
      DeliveryPushResult::PushAck
    }
  } else {
    post_http_cloudevent(subscription.endpoint, state.branch, payload)
  }
}

///|
fn compare_message_schedule(
  messages : Array[DeliveryMessage],
  left_index : Int32,
  right_index : Int32,
) -> Int32 {
  let left = messages[left_index]
  let right = messages[right_index]
  if left.due_time_millis < right.due_time_millis {
    -1
  } else if left.due_time_millis > right.due_time_millis {
    1
  } else {
    // Message array order is enqueue sequence order, so keeping equality stable
    // preserves per-ordering-key sequence order without lexical ID ordering.
    0
  }
}

///|
fn due_message_indices(
  state : DeliveryState,
  now_millis : Int64,
) -> Array[Int32] {
  let indices : Array[Int32] = []
  for index, message in state.messages {
    if message.status is Pending && message.due_time_millis <= now_millis {
      indices.push(index)
    }
  }
  let mut outer = 1
  while outer < indices.length() {
    let value = indices[outer]
    let mut inner = outer
    while inner > 0 &&
          compare_message_schedule(state.messages, value, indices[inner - 1]) <
          0 {
      indices[inner] = indices[inner - 1]
      inner -= 1
    }
    indices[inner] = value
    outer += 1
  }
  indices
}

///|
fn reorder_indices_by_adjacent_swap(
  state : DeliveryState,
  indices : Array[Int32],
  start_seed : Int32,
) -> Array[Int32] {
  if indices.length() <= 1 {
    return indices
  }
  let pair_count = indices.length() - 1
  let start = start_seed % pair_count
  for offset in 0..<pair_count {
    let left_index = (start + offset) % pair_count
    let right_index = left_index + 1
    let left = state.messages[indices[left_index]]
    let right = state.messages[indices[right_index]]
    if left.ordering_key != right.ordering_key {
      let copy = indices.copy()
      let value = copy[left_index]
      copy[left_index] = copy[right_index]
      copy[right_index] = value
      return copy
    }
  }
  indices
}

///|
fn maybe_reorder_due_batch(
  state : DeliveryState,
  indices : Array[Int32],
) -> Array[Int32] {
  if indices.length() <= 1 {
    return indices
  }
  let mut reorder = false
  for index in indices {
    match find_subscription(state, state.messages[index]) {
      Some(subscription) =>
        if delivery_probability_hit(state, subscription.reorder_probability) {
          reorder = true
        }
      None => ()
    }
  }
  if reorder {
    reorder_indices_by_adjacent_swap(
      state,
      indices,
      next_delivery_random(state),
    )
  } else {
    indices
  }
}

///|
fn record_attempt(
  state : DeliveryState,
  message : DeliveryMessage,
  outcome : String,
  duplicate : Bool,
) -> Unit {
  state.attempts.push(DeliveryAttempt::{
    message_id: message.id,
    subscription_id: message.subscription_id,
    ordering_key: message.ordering_key,
    attempt: message.attempt_count,
    scheduled_at_millis: message.due_time_millis,
    outcome,
    duplicate,
  })
}

///|
async fn deliver_one(
  state : DeliveryState,
  message : DeliveryMessage,
  subscription : DeliverySubscription,
  now_millis : Int64,
) -> Unit {
  message.status = DeliveryMessageStatus::InFlight
  message.attempt_count += 1
  message.ack_deadline_time_millis = now_millis +
    subscription.ack_deadline_millis
  let push_result = push_delivery_payload(state, subscription, message.payload)
  let forced_timeout = delivery_probability_hit(
    state,
    subscription.ack_timeout_probability,
  )
  let forced_nack = delivery_probability_hit(
    state,
    subscription.nack_probability,
  )
  if forced_timeout {
    record_attempt(state, message, "ackDeadlineExceeded", false)
    schedule_retry(state, message, subscription, now_millis, true)
    return
  }
  if forced_nack || push_result is PushNack || push_result is PushTransportError {
    record_attempt(state, message, "nack", false)
    schedule_retry(state, message, subscription, now_millis, false)
    return
  }
  record_attempt(state, message, "ack", false)
  message.status = DeliveryMessageStatus::Acked
  if !message.duplicate_sent &&
    delivery_probability_hit(state, subscription.duplicate_probability) {
    message.duplicate_sent = true
    let duplicate_result = push_delivery_payload(
      state,
      subscription,
      message.payload,
    )
    if duplicate_result is PushAck {
      record_attempt(state, message, "duplicateAck", true)
    } else {
      record_attempt(state, message, "duplicateNack", true)
    }
  }
}

///|
/// Deliver every pending message due at `now_millis`. Retry backoff and ack
/// deadlines are virtual-time values; no wall-clock sleeping is performed.
pub async fn process_due_deliveries(
  state : DeliveryState,
  now_millis : Int64,
) -> Unit {
  let indices = maybe_reorder_due_batch(
    state,
    due_message_indices(state, now_millis),
  )
  for index in indices {
    let message = state.messages[index]
    if !(message.status is Pending) || message.due_time_millis > now_millis {
      continue
    }
    match find_subscription(state, message) {
      Some(subscription) =>
        deliver_one(state, message, subscription, now_millis)
      None => {
        message.status = DeliveryMessageStatus::DeadLettered
        state.dead_letters.push(message)
        record_attempt(state, message, "subscriptionMissing", false)
      }
    }
  }
}

///|
fn status_name(status : DeliveryMessageStatus) -> String {
  match status {
    Pending => "pending"
    InFlight => "inFlight"
    Acked => "acked"
    DeadLettered => "deadLettered"
  }
}

///|
fn encode_message_json(message : DeliveryMessage) -> @json.Json {
  let obj : Map[String, @json.Json] = Map([])
  obj["id"] = @json.Json::string(message.id)
  obj["subscriptionId"] = @json.Json::string(message.subscription_id)
  obj["eventType"] = @json.Json::string(message.event_type)
  obj["orderingKey"] = @json.Json::string(message.ordering_key)
  obj["document"] = @json.Json::string(message.document_name)
  obj["payload"] = @json.Json::string(message.payload)
  obj["enqueueTimeMs"] = @json.Json::number(
    message.enqueue_time_millis.to_double(),
  )
  obj["dueTimeMs"] = @json.Json::number(message.due_time_millis.to_double())
  obj["ackDeadlineTimeMs"] = @json.Json::number(
    message.ack_deadline_time_millis.to_double(),
  )
  obj["attemptCount"] = @json.Json::number(message.attempt_count.to_double())
  obj["status"] = @json.Json::string(status_name(message.status))
  obj["duplicateSent"] = @json.Json::boolean(message.duplicate_sent)
  @json.Json::object(obj)
}

///|
fn encode_attempt_json(attempt : DeliveryAttempt) -> @json.Json {
  let obj : Map[String, @json.Json] = Map([])
  obj["messageId"] = @json.Json::string(attempt.message_id)
  obj["subscriptionId"] = @json.Json::string(attempt.subscription_id)
  obj["orderingKey"] = @json.Json::string(attempt.ordering_key)
  obj["attempt"] = @json.Json::number(attempt.attempt.to_double())
  obj["scheduledAtMs"] = @json.Json::number(
    attempt.scheduled_at_millis.to_double(),
  )
  obj["outcome"] = @json.Json::string(attempt.outcome)
  obj["duplicate"] = @json.Json::boolean(attempt.duplicate)
  @json.Json::object(obj)
}

///|
pub fn encode_delivery_state_json(state : DeliveryState) -> String {
  let root : Map[String, @json.Json] = Map([])
  root["branch"] = @json.Json::string(state.branch)
  root["nextSequence"] = @json.Json::number(state.next_sequence.to_double())
  root["rngState"] = @json.Json::number(state.rng_state.to_double())
  let subscription_values : Array[@json.Json] = []
  for key in sorted_subscription_keys(state.subscriptions) {
    let subscription = state.subscriptions[key]
    let obj : Map[String, @json.Json] = Map([])
    obj["subscriptionId"] = @json.Json::string(subscription.id)
    obj["endpoint"] = @json.Json::string(subscription.endpoint)
    obj["orderingKey"] = @json.Json::string(subscription.ordering_key)
    obj["ackDeadlineMs"] = @json.Json::number(
      subscription.ack_deadline_millis.to_double(),
    )
    obj["retryInitialBackoffMs"] = @json.Json::number(
      subscription.retry_initial_backoff_millis.to_double(),
    )
    obj["retryMaxBackoffMs"] = @json.Json::number(
      subscription.retry_max_backoff_millis.to_double(),
    )
    obj["maxAttempts"] = @json.Json::number(
      subscription.max_attempts.to_double(),
    )
    obj["duplicateProbability"] = @json.Json::number(
      subscription.duplicate_probability,
    )
    obj["reorderProbability"] = @json.Json::number(
      subscription.reorder_probability,
    )
    obj["nackProbability"] = @json.Json::number(subscription.nack_probability)
    obj["ackTimeoutProbability"] = @json.Json::number(
      subscription.ack_timeout_probability,
    )
    obj["delayMs"] = @json.Json::number(subscription.delay_millis.to_double())
    subscription_values.push(@json.Json::object(obj))
  }
  root["subscriptions"] = @json.Json::array(subscription_values)
  let message_values : Array[@json.Json] = []
  for message in state.messages {
    message_values.push(encode_message_json(message))
  }
  root["messages"] = @json.Json::array(message_values)
  let attempt_values : Array[@json.Json] = []
  for attempt in state.attempts {
    attempt_values.push(encode_attempt_json(attempt))
  }
  root["attempts"] = @json.Json::array(attempt_values)
  let dead_values : Array[@json.Json] = []
  for message in state.dead_letters {
    dead_values.push(encode_message_json(message))
  }
  root["deadLetters"] = @json.Json::array(dead_values)
  let delivered_values : Array[@json.Json] = []
  for payload in state.delivered_payloads {
    delivered_values.push(@json.Json::string(payload))
  }
  root["deliveredPayloads"] = @json.Json::array(delivered_values)
  @json.Json::object(root).stringify(indent=2) + "\n"
}

///|
fn delivery_json_array(
  obj : Map[String, @json.Json],
  key : String,
) -> Array[@json.Json] raise {
  match obj.get(key) {
    None => []
    Some(Null) => []
    Some(Array(values)) => values
    Some(_) => raise delivery_config_error(key + " must be an array")
  }
}

///|
fn delivery_json_bool(
  obj : Map[String, @json.Json],
  key : String,
  default_value : Bool,
) -> Bool raise {
  match obj.get(key) {
    None => default_value
    Some(Null) => default_value
    Some(True) => true
    Some(False) => false
    Some(_) => raise delivery_config_error(key + " must be a boolean")
  }
}

///|
fn delivery_status_from_name(name : String) -> DeliveryMessageStatus raise {
  match name {
    "pending" => DeliveryMessageStatus::Pending
    "inFlight" => DeliveryMessageStatus::InFlight
    "acked" => DeliveryMessageStatus::Acked
    "deadLettered" => DeliveryMessageStatus::DeadLettered
    _ => raise delivery_config_error("unknown delivery message status: " + name)
  }
}

///|
fn decode_delivery_message_json(value : @json.Json) -> DeliveryMessage raise {
  let obj = delivery_json_object(value, "delivery message")
  let id = delivery_json_string(obj, "id", "")
  if id == "" {
    raise delivery_config_error("delivery message id is required")
  }
  DeliveryMessage::{
    id,
    subscription_id: delivery_json_string(obj, "subscriptionId", ""),
    event_type: delivery_json_string(obj, "eventType", ""),
    ordering_key: delivery_json_string(obj, "orderingKey", ""),
    document_name: delivery_json_string(obj, "document", ""),
    payload: delivery_json_string(obj, "payload", ""),
    enqueue_time_millis: delivery_json_int64(obj, "enqueueTimeMs", 0L),
    due_time_millis: delivery_json_int64(obj, "dueTimeMs", 0L),
    ack_deadline_time_millis: delivery_json_int64(obj, "ackDeadlineTimeMs", 0L),
    attempt_count: delivery_json_int32(obj, "attemptCount", 0),
    status: delivery_status_from_name(
      delivery_json_string(obj, "status", "pending"),
    ),
    duplicate_sent: delivery_json_bool(obj, "duplicateSent", false),
  }
}

///|
fn decode_delivery_attempt_json(value : @json.Json) -> DeliveryAttempt raise {
  let obj = delivery_json_object(value, "delivery attempt")
  DeliveryAttempt::{
    message_id: delivery_json_string(obj, "messageId", ""),
    subscription_id: delivery_json_string(obj, "subscriptionId", ""),
    ordering_key: delivery_json_string(obj, "orderingKey", ""),
    attempt: delivery_json_int32(obj, "attempt", 0),
    scheduled_at_millis: delivery_json_int64(obj, "scheduledAtMs", 0L),
    outcome: delivery_json_string(obj, "outcome", ""),
    duplicate: delivery_json_bool(obj, "duplicate", false),
  }
}

///|
/// Decode the JSON checkpoint emitted by `encode_delivery_state_json`. The
/// checkpoint is router-local recovery state, not part of the portable
/// operation-log format.
pub fn decode_delivery_state_json(text : String) -> DeliveryState raise {
  let json = @json.parse(text) catch {
    error =>
      raise delivery_config_error("checkpoint JSON parse failed: \{error}")
  }
  let obj = delivery_json_object(json, "delivery checkpoint")
  let branch = delivery_json_string(obj, "branch", "")
  if branch == "" {
    raise delivery_config_error("checkpoint branch is required")
  }
  let state = DeliveryState::new(branch, 1L)
  state.next_sequence = delivery_json_int64(obj, "nextSequence", 1L)
  state.rng_state = delivery_json_int64(obj, "rngState", state.rng_state)
  for value in delivery_json_array(obj, "subscriptions") {
    let subscription = parse_delivery_subscription(value.stringify())
    state.subscriptions[subscription.id] = subscription
  }
  for value in delivery_json_array(obj, "messages") {
    state.messages.push(decode_delivery_message_json(value))
  }
  for value in delivery_json_array(obj, "attempts") {
    state.attempts.push(decode_delivery_attempt_json(value))
  }
  for value in delivery_json_array(obj, "deadLetters") {
    state.dead_letters.push(decode_delivery_message_json(value))
  }
  for value in delivery_json_array(obj, "deliveredPayloads") {
    match value {
      String(payload) => state.delivered_payloads.push(payload)
      _ => raise delivery_config_error("deliveredPayloads must contain strings")
    }
  }
  state
}

///|
/// Merge a router-held checkpoint into the delivery queue reconstructed from
/// journaled inputs during automatic recovery. The checkpoint is authoritative
/// for messages and attempts whose outcome reached the router. Messages present
/// only in the reconstructed queue are crash-boundary/live-tail operations and
/// remain pending so they are delivered after recovery. Journaled subscription
/// inputs are overlaid because the operation journal is the control-plane
/// authority.
pub fn merge_delivery_recovery_checkpoint(
  state : DeliveryState,
  checkpoint : DeliveryState,
) -> Unit {
  let checkpoint_message_ids : Map[String, Bool] = Map([])
  for message in checkpoint.messages {
    checkpoint_message_ids[message.id] = true
  }
  let missing_messages : Array[DeliveryMessage] = []
  for message in state.messages {
    if checkpoint_message_ids.get(message.id) is None {
      missing_messages.push(message)
    }
  }
  let replayed_subscriptions : Map[String, DeliverySubscription] = Map([])
  for key, subscription in state.subscriptions {
    replayed_subscriptions[key] = subscription
  }
  let merged_subscriptions : Map[String, DeliverySubscription] = Map([])
  for key, subscription in checkpoint.subscriptions {
    merged_subscriptions[key] = subscription
  }
  for key, subscription in replayed_subscriptions {
    merged_subscriptions[key] = subscription
  }
  state.subscriptions = merged_subscriptions
  state.messages.clear()
  for message in checkpoint.messages {
    state.messages.push(message)
  }
  for message in missing_messages {
    state.messages.push(message)
  }
  state.attempts.clear()
  for attempt in checkpoint.attempts {
    state.attempts.push(attempt)
  }
  state.dead_letters.clear()
  for message in checkpoint.dead_letters {
    state.dead_letters.push(message)
  }
  state.delivered_payloads.clear()
  for payload in checkpoint.delivered_payloads {
    state.delivered_payloads.push(payload)
  }
  if state.next_sequence < checkpoint.next_sequence {
    state.next_sequence = checkpoint.next_sequence
  }
  state.rng_state = checkpoint.rng_state
}
