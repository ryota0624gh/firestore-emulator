///|
/// Minimal Unix-domain socket support for the router/worker IPC spike.
/// MoonBit's public socket package did not expose AF_UNIX at the time of this
/// spike. These sockets are nonblocking; temporary unavailability is handled by
/// cooperatively yielding rather than blocking the whole MoonBit runtime.

///|
#cfg(target="native")
extern "C" fn unix_socket() -> Int32 = "gate003_unix_socket"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_bind_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "gate003_unix_bind"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_connect_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "gate003_unix_connect"

///|
#cfg(target="native")
extern "C" fn connect_ready_ffi(fd : Int32) -> Int32 = "gate003_connect_ready"

///|
#cfg(target="native")
extern "C" fn unix_listen_ffi(fd : Int32, backlog : Int32) -> Int32 = "gate003_unix_listen"

///|
#cfg(target="native")
extern "C" fn unix_accept_ffi(fd : Int32) -> Int32 = "gate003_unix_accept"

///|
#cfg(target="native")
#borrow(buf)
extern "C" fn unix_read_ffi(
  fd : Int32,
  buf : FixedArray[Byte],
  offset~ : Int32,
  len~ : Int32,
) -> Int32 = "gate003_read"

///|
#cfg(target="native")
#borrow(buf)
extern "C" fn unix_write_ffi(
  fd : Int32,
  buf : Bytes,
  offset~ : Int32,
  len~ : Int32,
) -> Int32 = "gate003_write"

///|
#cfg(target="native")
extern "C" fn close_fd(fd : Int32) -> Int32 = "gate003_close"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unlink_path_ffi(
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "gate003_unlink_path"

///|
#cfg(target="native")
extern "C" fn monotonic_coop_now_ns() -> Int64 = "gate003_now_ns"

///|
let eagain : Int32 = 11

///|
let eintr : Int32 = 4

///|
let einprogress : Int32 = 115

///|
pub fn coop_now_ns() -> Int64 {
  monotonic_coop_now_ns()
}

///|
fn encode_path(path : String) -> Bytes {
  @utf8.encode(path)
}

///|
fn io_error(context : String, errno : Int32) -> Failure {
  Failure::Failure("\{context}: OS error \{-errno}")
}

///|
pub fn coop_unlink_unix_socket(path : String) -> Unit {
  ignore(unlink_path_ffi(encode_path(path)))
}

///|
async fn yield_for_io(spins : Int32) -> Unit {
  if spins < 128 {
    @async.pause()
  } else {
    @async.sleep(1)
  }
}

///|
pub struct CoopUnixConn {
  priv mut fd : Int32
}

///|
pub fn CoopUnixConn::close(self : CoopUnixConn) -> Unit {
  if self.fd >= 0 {
    ignore(close_fd(self.fd))
    self.fd = -1
  }
}

///|
/// Read one currently available chunk. `None` means EOF.
pub async fn CoopUnixConn::read_some(
  self : CoopUnixConn,
  max_len~ : Int32 = 16384,
) -> Bytes? {
  let buf = FixedArray::make(max_len.to_int(), b'\x00')
  let mut spins = 0
  for ;; {
    let n = unix_read_ffi(self.fd, buf, offset=0, len=max_len)
    if n >= 0 {
      if n == 0 {
        return None
      }
      return Some(buf.unsafe_reinterpret_as_bytes()[:n.to_int()].to_owned())
    }
    let errno = -n
    if errno != eagain && errno != eintr {
      raise io_error("CoopUnixConn::read()", n)
    }
    spins += 1
    yield_for_io(spins)
  }
  None
}

///|
pub async fn CoopUnixConn::write_once(
  self : CoopUnixConn,
  buf : Bytes,
  offset~ : Int32,
  len~ : Int32,
) -> Int32 {
  let mut spins = 0
  for ;; {
    let n = unix_write_ffi(self.fd, buf, offset~, len~)
    if n >= 0 {
      return n
    }
    let errno = -n
    if errno != eagain && errno != eintr {
      raise io_error("CoopUnixConn::write()", n)
    }
    spins += 1
    yield_for_io(spins)
  }
  0
}

///|
pub async fn CoopUnixConn::write(self : CoopUnixConn, buf : Bytes) -> Unit {
  let mut offset = 0
  while offset < buf.length() {
    let n = self.write_once(buf, offset~, len=buf.length() - offset)
    if n <= 0 {
      raise Failure::Failure("CoopUnixConn::write() made no progress")
    }
    offset += n.to_int()
  }
}

///|
/// Read exactly `len` bytes and discard them. This is enough for the echo
/// benchmark, where payload content is not validated on every iteration.
pub async fn CoopUnixConn::drop_exactly(
  self : CoopUnixConn,
  len : Int32,
) -> Unit {
  let mut remaining = len
  while remaining > 0 {
    match self.read_some(max_len=remaining) {
      Some(chunk) => remaining -= chunk.length()
      None =>
        raise Failure::Failure("CoopUnixConn::drop_exactly(): unexpected EOF")
    }
  }
}

///|
pub async fn CoopUnixConn::connect(path : String) -> CoopUnixConn {
  let context = "CoopUnixConn::connect(\{path})"
  let fd = unix_socket()
  if fd < 0 {
    raise io_error(context, fd)
  }
  let encoded = encode_path(path)
  let first = unix_connect_ffi(fd, encoded)
  if first < 0 {
    let errno = -first
    if errno != einprogress && errno != eagain && errno != eintr {
      ignore(close_fd(fd))
      raise io_error(context, first)
    }
    let mut spins = 0
    for ;; {
      let ready = connect_ready_ffi(fd)
      if ready == 0 {
        break
      }
      let ready_errno = -ready
      if ready_errno != eagain && ready_errno != eintr {
        ignore(close_fd(fd))
        raise io_error(context, ready)
      }
      spins += 1
      yield_for_io(spins)
    }
  }
  { fd, }
}

///|
pub struct CoopUnixListener {
  priv mut fd : Int32
  path : String
}

///|
pub fn CoopUnixListener::listen(
  path : String,
  backlog~ : Int32 = 128,
) -> CoopUnixListener raise {
  let context = "CoopUnixListener::listen(\{path})"
  coop_unlink_unix_socket(path)
  let fd = unix_socket()
  if fd < 0 {
    raise io_error(context, fd)
  }
  let encoded = encode_path(path)
  let bound = unix_bind_ffi(fd, encoded)
  if bound < 0 {
    ignore(close_fd(fd))
    raise io_error(context, bound)
  }
  let listened = unix_listen_ffi(fd, backlog)
  if listened < 0 {
    ignore(close_fd(fd))
    raise io_error(context, listened)
  }
  { fd, path, }
}

///|
pub async fn CoopUnixListener::accept(self : CoopUnixListener) -> CoopUnixConn {
  let mut spins = 0
  for ;; {
    let conn = unix_accept_ffi(self.fd)
    if conn >= 0 {
      return { fd: conn, }
    }
    let errno = -conn
    if errno != eagain && errno != eintr {
      raise io_error("CoopUnixListener::accept()", conn)
    }
    spins += 1
    yield_for_io(spins)
  }
  { fd: -1, }
}

///|
pub fn CoopUnixListener::close(self : CoopUnixListener) -> Unit {
  if self.fd >= 0 {
    ignore(close_fd(self.fd))
    self.fd = -1
  }
  coop_unlink_unix_socket(self.path)
}
