///|
/// Unix-domain stream sockets integrated with the MoonBit async event loop.
///
/// Connected sockets use `moonbitlang/async/raw_fd`, so reads and writes wait
/// in the runtime event loop instead of using cooperative EAGAIN polling.
/// `moonbitlang/async` does not expose a public async accept operation for
/// arbitrary raw sockets, so listener readiness is bridged by a small native helper thread:
/// the thread blocks in epoll and writes to a socketpair, while the MoonBit task
/// waits on that socketpair through the runtime event loop and performs `accept4`
/// itself. The thread performs no application work and never polls.

///|
#cfg(target="native")
extern "C" fn unix_socket() -> Int32 = "fse_uds_socket"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_bind_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "fse_uds_bind"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_connect_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "fse_uds_connect"

///|
#cfg(target="native")
extern "C" fn unix_listen_ffi(fd : Int32, backlog : Int32) -> Int32 = "fse_uds_listen"

///|
#cfg(target="native")
extern "C" fn unix_accept_ffi(fd : Int32) -> Int32 = "fse_uds_accept"

///|
#cfg(target="native")
extern "C" fn close_fd(fd : Int32) -> Int32 = "fse_uds_close"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unlink_path_ffi(
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "fse_uds_unlink_path"

///|
#cfg(target="native")
extern "C" fn monotonic_now_ns() -> Int64 = "fse_uds_now_ns"

///|
#cfg(target="native")
extern "C" fn acceptor_start(fd : Int32) -> Int64 = "fse_uds_acceptor_start"

///|
#cfg(target="native")
extern "C" fn acceptor_event_read(acceptor : Int64) -> Int32 = "fse_uds_acceptor_event_read"

///|
#cfg(target="native")
extern "C" fn acceptor_close(acceptor : Int64) -> Int32 = "fse_uds_acceptor_close"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn connect_start(
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "fse_uds_connect_start"

///|
let eagain : Int32 = 11

///|
let eintr : Int32 = 4

///|
let einprogress : Int32 = 115

///|
pub fn now_ns() -> Int64 {
  monotonic_now_ns()
}

///|
fn encode_path(path : String) -> Bytes {
  @utf8.encode(path)
}

///|
fn io_error(context : String, errno : Int32) -> Failure {
  Failure::Failure("\{context}: OS error \{errno}")
}

///|
fn result_io_error(context : String, ret : Int32) -> Failure {
  io_error(context, -ret)
}

///|
pub fn unlink_unix_socket(path : String) -> Unit {
  ignore(unlink_path_ffi(encode_path(path)))
}

///|
async fn wrap_connection(fd : Int32) -> UnixConn {
  { raw: @raw_fd.RawFd::RawFd(fd), }
}

///|
pub struct UnixConn {
  priv raw : @raw_fd.RawFd
}

///|
pub fn UnixConn::close(self : UnixConn) -> Unit {
  self.raw.close()
}

///|
/// Read one currently available chunk. `None` means EOF. When no data is
/// available this waits in the MoonBit event loop.
pub async fn UnixConn::read_some(
  self : UnixConn,
  max_len~ : Int32 = 16384,
) -> Bytes? {
  let buf = FixedArray::make(max_len.to_int(), b'\x00')
  let n = self.raw.read(buf, offset=0, max_len~)
  if n == 0 {
    None
  } else {
    Some(buf.unsafe_reinterpret_as_bytes()[:n.to_int()].to_owned())
  }
}

///|
pub async fn UnixConn::write_once(
  self : UnixConn,
  buf : Bytes,
  offset~ : Int32,
  len~ : Int32,
) -> Int32 {
  self.raw.write(buf, offset~, len~)
}

///|
pub async fn UnixConn::write(self : UnixConn, buf : Bytes) -> Unit {
  let mut offset = 0
  while offset < buf.length() {
    let n = self.write_once(buf, offset~, len=buf.length() - offset)
    if n <= 0 {
      raise Failure::Failure("UnixConn::write() made no progress")
    }
    offset += n.to_int()
  }
}

///|
/// Read exactly `len` bytes and discard them.
pub async fn UnixConn::drop_exactly(self : UnixConn, len : Int32) -> Unit {
  let mut remaining = len
  while remaining > 0 {
    match self.read_some(max_len=remaining) {
      Some(chunk) => remaining -= chunk.length()
      None => raise Failure::Failure("UnixConn::drop_exactly(): unexpected EOF")
    }
  }
}

///|
fn decode_u32_le(buf : Bytes) -> Int32 {
  buf[0].to_int() |
  (buf[1].to_int() << 8) |
  (buf[2].to_int() << 16) |
  (buf[3].to_int() << 24)
}

///|
fn decode_u32_le_at_4(buf : Bytes) -> Int32 {
  buf[4].to_int() |
  (buf[5].to_int() << 8) |
  (buf[6].to_int() << 16) |
  (buf[7].to_int() << 24)
}

///|
/// AF_UNIX `connect` can fail with `EAGAIN` when the listener backlog is full.
/// That socket is not a pending connection, so waiting for writability is not
/// sufficient. The fallback performs a blocking connect on a detached native
/// helper thread and reports completion through a socketpair; the MoonBit task
/// waits for that socketpair in the runtime event loop. The helper never polls.
async fn connect_in_helper(path : Bytes, context : String) -> UnixConn {
  let event_fd = connect_start(path)
  if event_fd < 0 {
    raise result_io_error(context, event_fd)
  }
  let event_reader = @raw_fd.RawFdStream::RawFdStream(event_fd)
  let encoded = {
    errdefer event_reader.close()
    event_reader.read_exactly(8)
  }
  event_reader.close()
  let result = decode_u32_le(encoded)
  let conn = decode_u32_le_at_4(encoded)
  if result != 0 {
    if conn >= 0 {
      ignore(close_fd(conn))
    }
    raise io_error(context, result)
  }
  if conn < 0 {
    raise Failure::Failure("\{context}: helper completed without a socket")
  }
  wrap_connection(conn)
}

///|
pub async fn UnixConn::connect(path : String) -> UnixConn {
  let context = "UnixConn::connect(\{path})"
  let fd = unix_socket()
  if fd < 0 {
    raise result_io_error(context, fd)
  }
  let encoded = encode_path(path)
  let first = unix_connect_ffi(fd, encoded)
  if first == 0 {
    return wrap_connection(fd)
  }
  let errno = -first
  if errno != einprogress && errno != eagain && errno != eintr {
    ignore(close_fd(fd))
    raise result_io_error(context, first)
  }
  ignore(close_fd(fd))
  connect_in_helper(encoded, context)
}

///|
pub struct UnixListener {
  priv mut fd : Int32
  path : String
  priv mut acceptor : Int64
  priv event_reader : @raw_fd.RawFdStream
}

///|
pub async fn UnixListener::listen(
  path : String,
  backlog~ : Int32 = 128,
) -> UnixListener {
  let context = "UnixListener::listen(\{path})"
  unlink_unix_socket(path)
  let fd = unix_socket()
  if fd < 0 {
    raise result_io_error(context, fd)
  }
  let encoded = encode_path(path)
  let bound = unix_bind_ffi(fd, encoded)
  if bound < 0 {
    ignore(close_fd(fd))
    raise result_io_error(context, bound)
  }
  let listened = unix_listen_ffi(fd, backlog)
  if listened < 0 {
    ignore(close_fd(fd))
    raise result_io_error(context, listened)
  }
  let acceptor = acceptor_start(fd)
  if acceptor < 0 {
    ignore(close_fd(fd))
    raise Failure::Failure("\{context}: failed to start acceptor: \{-acceptor}")
  }
  let event_fd = acceptor_event_read(acceptor)
  if event_fd < 0 {
    ignore(acceptor_close(acceptor))
    ignore(close_fd(fd))
    raise result_io_error(context, event_fd)
  }
  errdefer {
    ignore(acceptor_close(acceptor))
    ignore(close_fd(fd))
  }
  let event_reader = @raw_fd.RawFdStream::RawFdStream(event_fd)
  { fd, path, acceptor, event_reader, }
}

///|
pub async fn UnixListener::accept(self : UnixListener) -> UnixConn {
  for ;; {
    let conn = unix_accept_ffi(self.fd)
    if conn >= 0 {
      {
        errdefer ignore(close_fd(conn))
        @async.pause()
      }
      return wrap_connection(conn)
    }
    let errno = -conn
    if errno == eintr {
      continue
    }
    if errno != eagain {
      raise result_io_error("UnixListener::accept()", conn)
    }
    match self.event_reader.read_some(max_len=1024) {
      Some(_) => ()
      None =>
        raise Failure::Failure(
          "UnixListener::accept(): listener readiness notification closed",
        )
    }
  }
  panic()
}

///|
pub fn UnixListener::close(self : UnixListener) -> Unit {
  if self.acceptor != 0 {
    ignore(acceptor_close(self.acceptor))
    self.acceptor = 0
  }
  self.event_reader.close()
  if self.fd >= 0 {
    ignore(close_fd(self.fd))
    self.fd = -1
  }
  unlink_unix_socket(self.path)
}
