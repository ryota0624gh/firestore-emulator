///|
/// Worker-restart recovery checks for journaled Eventarc delivery subscriptions.

///|
fn delivery_restart_recovery_expect(
  condition : Bool,
  message : String,
) -> Unit raise {
  if !condition {
    raise Failure::Failure("delivery restart recovery smoke: \{message}")
  }
}

///|
fn delivery_restart_recovery_create_request(
  document_id : String,
) -> @firestore.CreateDocumentRequest {
  let document : @firestore.Document = Default::default()
  document.fields["displayName"] = string_value(document_id)
  let request : @firestore.CreateDocumentRequest = Default::default()
  request.parent = document_crud_smoke_parent()
  request.collection_id = "users"
  request.document_id = document_id
  request.document = Some(document)
  request
}

///|
fn delivery_restart_recovery_single(
  result : (Int32, Array[Bytes], String),
  operation : String,
) -> Bytes raise {
  let (status, messages, grpc_message) = result
  delivery_restart_recovery_expect(
    status == 0,
    "\{operation} failed with status \{status}: \{grpc_message}",
  )
  delivery_restart_recovery_expect(
    messages.length() == 1,
    "\{operation} returned \{messages.length()} messages",
  )
  messages[0]
}

///|
async fn delivery_restart_recovery_configure(
  channel : @net.MuxChannel,
  branch : String,
  subscription_id : String,
  endpoint : String,
) -> Unit {
  let config = "{\"subscriptionId\":\"" +
    subscription_id +
    "\",\"endpoint\":\"" +
    endpoint +
    "\",\"ackDeadlineMs\":1000,\"retryInitialBackoffMs\":10,\"retryMaxBackoffMs\":20,\"maxAttempts\":2}"
  ignore(
    delivery_restart_recovery_single(
      document_crud_smoke_rpc(
        channel,
        branch,
        @simulation.configure_delivery_path,
        @utf8.encode(config),
      ),
      "ConfigureDelivery",
    ),
  )
}

///|
async fn delivery_restart_recovery_create(
  channel : @net.MuxChannel,
  branch : String,
  document_id : String,
) -> Unit {
  ignore(
    delivery_restart_recovery_single(
      document_crud_smoke_rpc(
        channel,
        branch,
        create_document_path,
        document_crud_smoke_encode(
          delivery_restart_recovery_create_request(document_id),
        ),
      ),
      "CreateDocument " + document_id,
    ),
  )
}

///|
async fn delivery_restart_recovery_advance(
  channel : @net.MuxChannel,
  branch : String,
  delta_millis : Int64,
) -> Unit {
  ignore(
    delivery_restart_recovery_single(
      document_crud_smoke_rpc(
        channel,
        branch,
        advance_virtual_clock_path,
        deterministic_simulation_clock_payload(delta_millis),
      ),
      "AdvanceVirtualClock",
    ),
  )
}

///|
async fn delivery_restart_recovery_state(
  channel : @net.MuxChannel,
  branch : String,
) -> String {
  let payload = delivery_restart_recovery_single(
    document_crud_smoke_rpc(
      channel, branch, @simulation.get_delivery_state_path, b"",
    ),
    "GetDeliveryState",
  )
  @utf8.decode(payload[:]) catch {
    _ =>
      raise Failure::Failure(
        "delivery restart recovery smoke: GetDeliveryState returned non-UTF-8 JSON",
      )
  }
}

///|
async fn delivery_restart_recovery_restart_worker(
  channel : @net.MuxChannel,
  socket_dir : String,
  branch : String,
  token : String,
) -> Unit {
  let (status, body) = echo_debug(channel, branch, token)
  delivery_restart_recovery_expect(
    status == 0,
    "echo before restart failed with status \{status}",
  )
  let worker_text = field_value(body, "worker").unwrap_or("")
  let worker_id = @string.parse_int(worker_text) catch {
    _ =>
      raise Failure::Failure(
        "delivery restart recovery smoke: worker was not numeric: \{worker_text}",
      )
  }
  let old_pid = read_worker_pid(socket_dir, worker_id)
  @ipc.kill_pid(old_pid)
  wait_worker_restart(socket_dir, worker_id, old_pid)
}

///|
fn delivery_restart_recovery_content_length(head : String) -> Int32 {
  match head.split_once("Content-Length: ") {
    Some((_before, suffix)) =>
      match suffix.split_once("\r\n") {
        Some((digits, _rest)) =>
          @string.parse_int(digits.to_owned()) catch {
            _ => 0
          }
        None => 0
      }
    None => 0
  }
}

///|
/// End-to-end restart recovery smoke for delivery subscriptions. It expects a
/// router started with two workers and uses a real local HTTP receiver.
pub async fn run_delivery_restart_recovery_smoke(
  listen_addr : String,
  socket_dir : String,
) -> Unit {
  let (host, port) = @ipc.parse_host_port(listen_addr)
  let received_bodies : Ref[Array[String]] = Ref([])
  let handler = async fn(conn : @tcp.Conn, _peer : @socket.Addr) {
    let head = conn.read_until("\r\n\r\n").unwrap_or("")
    let body = conn.read_exactly(delivery_restart_recovery_content_length(head))
    received_bodies.val.push(@utf8.decode(body[:]) catch { _ => "" })
    conn.write(
      "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
    )
  }
  @async.with_timeout(15000, () => {
    @async.with_task_group(group => {
      let listener = @tcp.listen(host="127.0.0.1", port=0)
      let receiver = group.spawn(() => listener.serve(handler))
      let channel = connect_smoke_channel(host, port)
      let pump = group.spawn(allow_failure=true, () => channel.read_pump())
      let endpoint = "http://127.0.0.1:" +
        listener.addr().port().to_string() +
        "/events"

      // Mutable main recovery: the subscription itself is replicated through
      // the authoritative seed journal, but only the primary worker installs it.
      delivery_restart_recovery_configure(
        channel, "main", "main-events", endpoint,
      )
      delivery_restart_recovery_create(channel, "main", "main-before-restart")
      delivery_restart_recovery_advance(channel, "main", 1L)
      delivery_restart_recovery_expect(
        received_bodies.val.length() == 1,
        "mutable main receiver got \{received_bodies.val.length()} pre-restart pushes, expected exactly one",
      )
      delivery_restart_recovery_expect(
        received_bodies.val[0].contains("main-before-restart"),
        "mutable main push did not contain the pre-recovery document",
      )
      delivery_restart_recovery_create(
        channel, "main", "main-queued-before-restart",
      )
      delivery_restart_recovery_restart_worker(
        channel, socket_dir, "main", "main-before-restart",
      )
      delivery_restart_recovery_create(channel, "main", "main-after-restart")
      delivery_restart_recovery_advance(channel, "main", 0L)
      delivery_restart_recovery_expect(
        received_bodies.val.length() == 3,
        "mutable main receiver got \{received_bodies.val.length()} pushes, expected the queued and post-recovery pushes",
      )
      delivery_restart_recovery_expect(
        received_bodies.val[1].contains("main-queued-before-restart"),
        "mutable main recovery did not deliver the pre-restart queued document exactly once",
      )
      delivery_restart_recovery_expect(
        received_bodies.val[2].contains("main-after-restart"),
        "mutable main push did not contain the post-recovery document",
      )

      // Non-main recovery: the branch shadow journal carries ConfigureDelivery,
      // and the router-held delivery checkpoint restores queue/attempt state.
      let branch = "delivery-restart-branch"
      delivery_restart_recovery_configure(
        channel, branch, "branch-events", endpoint,
      )
      delivery_restart_recovery_create(
        channel, branch, "branch-queued-before-restart",
      )
      delivery_restart_recovery_restart_worker(
        channel, socket_dir, branch, "branch-before-restart",
      )
      delivery_restart_recovery_create(channel, branch, "branch-after-restart")
      delivery_restart_recovery_advance(channel, branch, 0L)
      delivery_restart_recovery_expect(
        received_bodies.val.length() == 5,
        "non-main branch receiver got \{received_bodies.val.length()} total pushes, expected the queued and post-recovery pushes",
      )
      delivery_restart_recovery_expect(
        received_bodies.val[3].contains("branch-queued-before-restart"),
        "non-main branch recovery did not deliver the pre-restart queued document exactly once",
      )
      delivery_restart_recovery_expect(
        received_bodies.val[4].contains("branch-after-restart"),
        "non-main branch push did not contain the post-recovery document",
      )
      let state_text = delivery_restart_recovery_state(channel, branch)
      delivery_restart_recovery_expect(
        state_text.contains("branch-events"),
        "recovered branch delivery state does not contain the branch subscription",
      )

      channel.close()
      pump.cancel()
      receiver.cancel()
      println("delivery-restart-recovery-smoke status=ok")
    })
  })
}
