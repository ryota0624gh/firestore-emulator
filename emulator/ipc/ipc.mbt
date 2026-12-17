///|
/// Wire frames for router/worker IPC. Every frame is length-prefixed with a
/// big-endian Int32 payload length. gRPC message payloads are opaque bytes in
/// Message and ResponseMessage; the router never interprets them as protobuf.
pub(all) enum IpcFrame {
  Open(
    path~ : String,
    branch~ : String,
    deadline_millis~ : Int32?,
    metadata~ : Array[(Bytes, Bytes)],
  )
  Message(Bytes)
  HalfClose
  Cancel
  ResponseMessage(Bytes)
  ResponseOperation(Bytes)
  ResponseDeliveryCheckpoint(Bytes)
  ResponseEnd(status~ : Int32, message~ : String)
}

///|
pub let max_ipc_frame_len : Int32 = 16777216

///|
fn write_len_bytes(buf : @buffer.Buffer, bytes : Bytes) -> Unit {
  buf.write_int_be(bytes.length())
  buf.write_bytesview(bytes[:])
}

///|
fn write_len_string(buf : @buffer.Buffer, value : String) -> Unit {
  write_len_bytes(buf, @utf8.encode(value))
}

///|
fn encode_payload(frame : IpcFrame) -> Bytes {
  let buf = @buffer.Buffer()
  match frame {
    Open(path~, branch~, deadline_millis~, metadata~) => {
      buf.write_byte(b'\x01')
      write_len_string(buf, path)
      write_len_string(buf, branch)
      match deadline_millis {
        Some(value) => buf.write_int_be(value)
        None => buf.write_int_be(-1)
      }
      buf.write_int_be(metadata.length())
      for pair in metadata {
        write_len_bytes(buf, pair.0)
        write_len_bytes(buf, pair.1)
      }
    }
    Message(payload) => {
      buf.write_byte(b'\x02')
      buf.write_bytesview(payload[:])
    }
    HalfClose => buf.write_byte(b'\x03')
    Cancel => buf.write_byte(b'\x04')
    ResponseMessage(payload) => {
      buf.write_byte(b'\x05')
      buf.write_bytesview(payload[:])
    }
    ResponseOperation(payload) => {
      buf.write_byte(b'\x07')
      buf.write_bytesview(payload[:])
    }
    ResponseDeliveryCheckpoint(payload) => {
      buf.write_byte(b'\x08')
      buf.write_bytesview(payload[:])
    }
    ResponseEnd(status~, message~) => {
      buf.write_byte(b'\x06')
      buf.write_int_be(status)
      write_len_string(buf, message)
    }
  }
  buf.to_bytes()
}

///|
pub fn encode_frame(frame : IpcFrame) -> Bytes {
  let payload = encode_payload(frame)
  let buf = @buffer.Buffer()
  buf.write_int_be(payload.length())
  buf.write_bytesview(payload[:])
  buf.to_bytes()
}

///|
pub fn parse_host_port(addr : String) -> (String, Int32) raise {
  let parts = addr.split(":").map(part => part.to_owned()).collect()
  if parts.length() != 2 {
    raise Failure::Failure("listen address must be host:port")
  }
  let port = @string.parse_int(parts[1]) catch {
    _ => raise Failure::Failure("listen port must be an integer")
  }
  (parts[0], port)
}

///|
pub async fn write_frame(conn : UnixConn, frame : IpcFrame) -> Unit {
  conn.write(encode_frame(frame))
}

///|
priv struct FrameReader {
  data : Bytes
  mut offset : Int32
}

///|
fn FrameReader::read_byte(self : FrameReader) -> Byte raise {
  if self.offset >= self.data.length() {
    raise Failure::Failure("truncated IPC frame")
  }
  let value = self.data[self.offset]
  self.offset += 1
  value
}

///|
fn read_be_int_at(data : Bytes, offset : Int32) -> Int32 {
  (data[offset].to_int() << 24) |
  (data[offset + 1].to_int() << 16) |
  (data[offset + 2].to_int() << 8) |
  data[offset + 3].to_int()
}

///|
fn FrameReader::read_int(self : FrameReader) -> Int32 raise {
  if self.offset + 4 > self.data.length() {
    raise Failure::Failure("truncated IPC frame")
  }
  let value = read_be_int_at(self.data, self.offset)
  self.offset += 4
  value
}

///|
fn FrameReader::read_len_bytes(self : FrameReader) -> Bytes raise {
  let len = self.read_int()
  if len < 0 || self.offset + len > self.data.length() {
    raise Failure::Failure("truncated IPC frame field")
  }
  let value = self.data[self.offset:self.offset + len].to_owned()
  self.offset += len
  value
}

///|
fn FrameReader::read_len_string(self : FrameReader) -> String raise {
  @utf8.decode_lossy(self.read_len_bytes()[:])
}

///|
fn FrameReader::read_rest(self : FrameReader) -> Bytes {
  let value = self.data[self.offset:self.data.length()].to_owned()
  self.offset = self.data.length()
  value
}

///|
pub fn decode_frame_payload(payload : Bytes) -> IpcFrame raise {
  if payload.length() == 0 {
    raise Failure::Failure("empty IPC frame")
  }
  let reader = FrameReader::{ data: payload, offset: 0, }
  match reader.read_byte() {
    b'\x01' => {
      let path = reader.read_len_string()
      let branch = reader.read_len_string()
      let deadline_raw = reader.read_int()
      let metadata_count = reader.read_int()
      if metadata_count < 0 || metadata_count > 1024 {
        raise Failure::Failure("invalid IPC metadata count")
      }
      let metadata : Array[(Bytes, Bytes)] = []
      for _ in 0..<metadata_count {
        let name = reader.read_len_bytes()
        let value = reader.read_len_bytes()
        metadata.push((name, value))
      }
      Open(
        path~,
        branch~,
        deadline_millis=if deadline_raw >= 0 {
          Some(deadline_raw)
        } else {
          None
        },
        metadata~,
      )
    }
    b'\x02' => Message(reader.read_rest())
    b'\x03' => HalfClose
    b'\x04' => Cancel
    b'\x05' => ResponseMessage(reader.read_rest())
    b'\x07' => ResponseOperation(reader.read_rest())
    b'\x08' => ResponseDeliveryCheckpoint(reader.read_rest())
    b'\x06' => {
      let status = reader.read_int()
      let message = reader.read_len_string()
      ResponseEnd(status~, message~)
    }
    tag => raise Failure::Failure("unknown IPC frame tag: \{tag.to_int()}")
  }
}

///|
pub async fn read_frame(conn : UnixConn) -> IpcFrame {
  let head = conn.read_exactly(4)
  let len = read_be_int_at(head, 0)
  if len < 0 || len > max_ipc_frame_len {
    raise Failure::Failure("invalid IPC frame length: \{len}")
  }
  decode_frame_payload(conn.read_exactly(len))
}
