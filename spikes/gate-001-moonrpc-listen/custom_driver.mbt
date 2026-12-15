///|
/// The paths used by the spike. The Listen path intentionally matches the real
/// Firestore RPC; the write path is only a trigger for the external write.
let listen_path : String = "/google.firestore.v1.Firestore/Listen"

///|
let write_path : String = "/spike.Write/Write"

///|
/// Read exactly one HTTP/2 frame from a byte stream.
async fn read_frame(conn : &@io.Reader) -> @http2.Frame {
  let head = conn.read_exactly(9)
  let hdr = @http2.FrameHeader::decode(head)
  let payload = if hdr.length > 0 { conn.read_exactly(hdr.length) } else { b"" }
  let buf = @buffer.Buffer()
  buf.write_bytesview(head[:])
  buf.write_bytesview(payload[:])
  let (frame, _) = @http2.decode(buf.to_bytes())
  frame
}

///|
/// Write each frame's exact wire bytes to the socket.
async fn write_frames(conn : &@io.Writer, frames : Array[@http2.Frame]) -> Unit {
  for frame in frames {
    conn.write(frame.encode())
  }
}

///|
/// One accepted connection: socket, pure HTTP/2/gRPC engine, and the lock that
/// serializes writes back to that socket.
priv struct Live {
  id : Int32
  conn : @tcp.Conn
  engine : @moonrpc.H2Server
  writes : @async.Mutex
}

///|
/// Write frames under the connection's write lock.
async fn send_frames(live : Live, frames : Array[@http2.Frame]) -> Unit {
  if frames.length() == 0 {
    return
  }
  live.writes.acquire()
  defer live.writes.release()
  write_frames(live.conn, frames)
}

///|
/// A registered Listen target. In this spike there is one logical target, so the
/// request payload is only the control verb (`addTarget` / `removeTarget`).
priv struct Listener {
  conn_id : Int32
  stream_id : Int32
  live : Live
}

///|
/// A minimal server driven directly by `H2Server`. Unlike the built-in driver,
/// it inspects request messages as they arrive instead of waiting for the
/// client's half-close, and can call `push` / `end` from another connection's
/// write path.
pub struct SpikeServer {
  priv live : Map[Int32, Live]
  priv listeners : Map[String, Listener]
  priv mut listener : @tcp.Listener?
  priv mut next_conn : Int32
  priv mut writes_seen : Int32
  priv mut pushes_sent : Int32
  priv mut disconnect_cleanups : Int32
}

///|
pub fn SpikeServer::new() -> SpikeServer {
  {
    live: Map([]),
    listeners: Map([]),
    listener: None,
    next_conn: 0,
    writes_seen: 0,
    pushes_sent: 0,
    disconnect_cleanups: 0,
  }
}

///|
fn listener_key(conn_id : Int32, stream_id : Int32) -> String {
  conn_id.to_string() + ":" + stream_id.to_string()
}

///|
pub fn SpikeServer::active_listener_count(self : SpikeServer) -> Int32 {
  self.listeners.length()
}

///|
pub fn SpikeServer::write_count(self : SpikeServer) -> Int32 {
  self.writes_seen
}

///|
pub fn SpikeServer::push_count(self : SpikeServer) -> Int32 {
  self.pushes_sent
}

///|
pub fn SpikeServer::disconnect_cleanup_count(self : SpikeServer) -> Int32 {
  self.disconnect_cleanups
}

///|
fn SpikeServer::remove_listener(
  self : SpikeServer,
  conn_id : Int32,
  stream_id : Int32,
  disconnected~ : Bool,
) -> Unit {
  let key = listener_key(conn_id, stream_id)
  if self.listeners.get(key) is Some(_) {
    self.listeners.remove(key)
    if disconnected {
      self.disconnect_cleanups += 1
    }
  }
}

///|
fn SpikeServer::cleanup_connection(self : SpikeServer, conn_id : Int32) -> Unit {
  let keys : Array[String] = []
  for key, listener in self.listeners {
    if listener.conn_id == conn_id {
      keys.push(key)
    }
  }
  for key in keys {
    self.listeners.remove(key)
    self.disconnect_cleanups += 1
  }
}

///|
/// Bind now so a test can learn the ephemeral port before `serve` starts.
pub async fn SpikeServer::bind(
  self : SpikeServer,
  host~ : String = "127.0.0.1",
  port~ : Int32 = 0,
) -> @socket.Addr {
  let listener = @tcp.listen(host~, port~)
  self.listener = Some(listener)
  listener.addr()
}

///|
/// Serve h2c connections until the surrounding task is cancelled.
pub async fn SpikeServer::serve(self : SpikeServer) -> Unit {
  let listener = match self.listener {
    Some(listener) => listener
    None => @tcp.listen(host="127.0.0.1", port=0)
  }
  self.listener = Some(listener)
  defer listener.close()
  @async.with_task_group(group => {
    for ;; {
      let (conn, _addr) = listener.accept() catch { _ => continue }
      let engine = @moonrpc.H2Server::new()
      engine.set_clock(() => @async.now())
      engine.concurrent()
      // Registration only opts the path out of the engine's UNIMPLEMENTED fast path,
      // so it keeps decoding request messages. The Listen behavior itself is the
      // custom driver's scan below, not this built-in server-streaming shape.
      engine.register_server_streaming(listen_path, (_ctx, _req) => [])
      engine.register(write_path, _req => b"written")
      let id = self.next_conn
      self.next_conn = id + 1
      let live = Live::{ id, conn, engine, writes: @async.Mutex::Mutex(), }
      self.live[id] = live
      group.spawn_bg(allow_failure=true, () => {
        defer conn.close()
        defer self.live.remove(id)
        defer self.cleanup_connection(id)
        drive(self, live) catch {
          _ => ()
        }
      })
    }
  })
}

///|
/// Run one ordinarily registered call that the concurrent engine handed to this
/// driver. This is the same responder shape as moonrpc's socket driver: replies
/// re-enter the pure engine through `push` and the stream is closed with `end`.
async fn run_call(live : Live, call : @moonrpc.Call) -> Unit {
  let responder : @moonrpc.Responder = {
    send: messages => send_frames(live, live.engine.push(call.id, messages)),
    finish: () => send_frames(live, live.engine.end(call.id)),
  }
  (call.run)(call.ctx, call.requests, responder) catch {
    _ => {
      call.ctx.fail(@moonrpc.Status::code(Internal), "handler failed")
      ()
    }
  }
  send_frames(live, live.engine.end(call.id)) catch {
    _ => ()
  }
}

///|
/// Drive one connection. The important difference from moonrpc's built-in driver
/// is `scan_inbound`: complete gRPC messages are observed immediately after every
/// DATA frame, while the stream is still open.
async fn drive(server : SpikeServer, live : Live) -> Unit {
  let engine = live.engine
  let preface = live.conn.read_exactly(@http2.preface.length())
  if !@http2.has_preface(preface) {
    return
  }
  send_frames(live, engine.preface())
  let processed : Map[Int32, Int32] = Map([])
  @async.with_task_group(group => {
    for ;; {
      let frame = read_frame(live.conn) catch { _ => break }
      let outbound = engine.feed(frame)
      scan_inbound(server, live, processed)
      send_frames(live, outbound) catch {
        _ => break
      }
      for call in engine.take_calls() {
        group.spawn_bg(allow_failure=true, () => run_call(live, call))
      }
      for stream_id in engine.ended_streams() {
        server.remove_listener(live.id, stream_id, disconnected=true)
      }
      if engine.closing() || engine.goaway_received() {
        break
      }
    }
  })
}

///|
/// Inspect newly completed request messages on every stream of this connection.
async fn scan_inbound(
  server : SpikeServer,
  live : Live,
  processed : Map[Int32, Int32],
) -> Unit {
  let stream_ids : Array[Int32] = []
  for stream_id, _stream in live.engine.streams {
    stream_ids.push(stream_id)
  }
  for stream_id in stream_ids {
    match live.engine.streams.get(stream_id) {
      Some(stream) => {
        let start = processed.get(stream_id).unwrap_or(0)
        let end = stream.req_msgs.length()
        if end > start {
          for index in start..<end {
            handle_message(
              server,
              live,
              stream_id,
              stream.path,
              stream.req_msgs[index],
            )
          }
          processed[stream_id] = end
        }
      }
      None => ()
    }
  }
}

///|
/// Apply the spike's byte-level control protocol.
async fn handle_message(
  server : SpikeServer,
  live : Live,
  stream_id : Int32,
  path : String,
  message : Bytes,
) -> Unit {
  if path == listen_path {
    if message == b"addTarget" {
      let key = listener_key(live.id, stream_id)
      if server.listeners.get(key) is None {
        server.listeners[key] = Listener::{ conn_id: live.id, stream_id, live, }
        send_frames(live, live.engine.push(stream_id, [b"target-added"]))
      }
    } else if message == b"removeTarget" {
      server.remove_listener(live.id, stream_id, disconnected=false)
      send_frames(live, live.engine.end(stream_id))
    }
  } else if path == write_path && message == b"write" {
    server.writes_seen += 1
    let keys : Array[String] = []
    for key, _listener in server.listeners {
      keys.push(key)
    }
    for key in keys {
      match server.listeners.get(key) {
        Some(listener) => {
          send_frames(
            listener.live,
            listener.live.engine.push(listener.stream_id, [b"document-change"]),
          )
          server.pushes_sent += 1
        }
        None => ()
      }
    }
    // The write reply itself is produced by the ordinary unary handler registered
    // on this path; the custom part is only the fan-out above.
  }
}
