///|
/// Unix-domain socket support for router/worker IPC. The public socket package
/// does not expose AF_UNIX, so these nonblocking sockets use a small native FFI.
/// Temporary unavailability is handled by cooperatively yielding rather than
/// blocking the whole MoonBit runtime.

///|
#cfg(target="native")
extern "C" fn unix_socket() -> Int32 = "router_worker_unix_socket"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_bind_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "router_worker_unix_bind"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unix_connect_ffi(
  fd : Int32,
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "router_worker_unix_connect"

///|
#cfg(target="native")
extern "C" fn connect_ready_ffi(fd : Int32) -> Int32 = "router_worker_connect_ready"

///|
#cfg(target="native")
extern "C" fn unix_listen_ffi(fd : Int32, backlog : Int32) -> Int32 = "router_worker_unix_listen"

///|
#cfg(target="native")
extern "C" fn unix_accept_ffi(fd : Int32) -> Int32 = "router_worker_unix_accept"

///|
#cfg(target="native")
#borrow(buf)
extern "C" fn unix_read_ffi(
  fd : Int32,
  buf : FixedArray[Byte],
  offset~ : Int32,
  len~ : Int32,
) -> Int32 = "router_worker_read"

///|
#cfg(target="native")
#borrow(buf)
extern "C" fn unix_write_ffi(
  fd : Int32,
  buf : Bytes,
  offset~ : Int32,
  len~ : Int32,
) -> Int32 = "router_worker_write"

///|
#cfg(target="native")
extern "C" fn close_fd(fd : Int32) -> Int32 = "router_worker_close"

///|
#cfg(target="native")
#borrow(path)
extern "C" fn unlink_path_ffi(
  path : Bytes,
  path_len~ : Int32 = path.length(),
) -> Int32 = "router_worker_unlink_path"

///|
#cfg(target="native")
extern "C" fn monotonic_now_ns() -> Int64 = "router_worker_now_ns"

///|
#cfg(target="native")
extern "C" fn errno_eagain_ffi() -> Int32 = "router_worker_errno_eagain"

///|
#cfg(target="native")
extern "C" fn errno_eintr_ffi() -> Int32 = "router_worker_errno_eintr"

///|
#cfg(target="native")
extern "C" fn errno_einprogress_ffi() -> Int32 = "router_worker_errno_einprogress"

///|
fn errno_eagain() -> Int32 {
  errno_eagain_ffi()
}

///|
fn errno_eintr() -> Int32 {
  errno_eintr_ffi()
}

///|
fn errno_einprogress() -> Int32 {
  errno_einprogress_ffi()
}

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
  Failure::Failure("\{context}: OS error \{-errno}")
}

///|
pub fn unlink_unix_socket(path : String) -> Unit {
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
pub struct UnixConn {
  priv mut fd : Int32
}

///|
pub fn UnixConn::close(self : UnixConn) -> Unit {
  if self.fd >= 0 {
    ignore(close_fd(self.fd))
    self.fd = -1
  }
}

///|
/// Read one currently available chunk. `None` means EOF.
pub async fn UnixConn::read_some(
  self : UnixConn,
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
    if errno != errno_eagain() && errno != errno_eintr() {
      raise io_error("UnixConn::read()", n)
    }
    spins += 1
    yield_for_io(spins)
  }
  None
}

///|
pub async fn UnixConn::write_once(
  self : UnixConn,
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
    if errno != errno_eagain() && errno != errno_eintr() {
      raise io_error("UnixConn::write()", n)
    }
    spins += 1
    yield_for_io(spins)
  }
  0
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
/// Read exactly `len` bytes and discard them. This is enough for the echo
/// benchmark, where payload content is not validated on every iteration.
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
pub async fn UnixConn::connect(path : String) -> UnixConn {
  let context = "UnixConn::connect(\{path})"
  let fd = unix_socket()
  if fd < 0 {
    raise io_error(context, fd)
  }
  let encoded = encode_path(path)
  let first = unix_connect_ffi(fd, encoded)
  if first < 0 {
    let errno = -first
    if errno != errno_einprogress() &&
      errno != errno_eagain() &&
      errno != errno_eintr() {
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
      if ready_errno != errno_eagain() && ready_errno != errno_eintr() {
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
pub struct UnixListener {
  priv mut fd : Int32
  path : String
}

///|
pub fn UnixListener::listen(
  path : String,
  backlog~ : Int32 = 128,
) -> UnixListener raise {
  let context = "UnixListener::listen(\{path})"
  unlink_unix_socket(path)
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
pub async fn UnixListener::accept(self : UnixListener) -> UnixConn {
  let mut spins = 0
  for ;; {
    let conn = unix_accept_ffi(self.fd)
    if conn >= 0 {
      return { fd: conn, }
    }
    let errno = -conn
    if errno != errno_eagain() && errno != errno_eintr() {
      raise io_error("UnixListener::accept()", conn)
    }
    spins += 1
    yield_for_io(spins)
  }
  { fd: -1, }
}

///|
pub fn UnixListener::close(self : UnixListener) -> Unit {
  if self.fd >= 0 {
    ignore(close_fd(self.fd))
    self.fd = -1
  }
  unlink_unix_socket(self.path)
}

///|
#cfg(target="native")
extern "C" fn cpu_count_ffi() -> Int32 = "router_worker_cpu_count"

///|
#cfg(target="native")
extern "C" fn kill_pid_ffi(pid : Int32) -> Int32 = "router_worker_kill_pid"

///|
pub fn cpu_count() -> Int32 {
  cpu_count_ffi()
}

///|
pub fn kill_pid(pid : Int32) -> Unit raise {
  let result = kill_pid_ffi(pid)
  if result < 0 {
    raise io_error("kill_pid(\{pid})", result)
  }
}

///|
pub async fn UnixConn::read_exactly(self : UnixConn, len : Int32) -> Bytes {
  let out = @buffer.Buffer()
  while out.length() < len {
    match self.read_some(max_len=len - out.length()) {
      Some(chunk) => out.write_bytesview(chunk[:])
      None => raise Failure::Failure("UnixConn::read_exactly(): unexpected EOF")
    }
  }
  out.to_bytes()
}
