///|
fn branch_metadata(branch : String) -> Array[@header.Header] {
  [{ name: b"x-emulator-branch", value: @utf8.encode(branch), }]
}

///|
fn encode_lines(lines : Array[String]) -> Bytes {
  @utf8.encode(lines.join("\n"))
}

///|
/// Set one key in `branch` over the shared plaintext gRPC channel.
pub async fn set_document(
  channel : @net.MuxChannel,
  branch~ : String,
  key~ : String,
  value~ : String,
) -> @moonrpc.CallReply {
  channel.unary(
    set_path,
    encode_lines([database_name, key, value]),
    metadata=branch_metadata(branch),
  )
}

///|
/// Get one key from `branch`. The empty reply means a missing key in this
/// spike's byte-level protocol.
pub async fn get_document(
  channel : @net.MuxChannel,
  branch~ : String,
  key~ : String,
) -> @moonrpc.CallReply {
  channel.unary(
    get_path,
    encode_lines([database_name, key]),
    metadata=branch_metadata(branch),
  )
}

///|
/// Query keys by prefix inside `branch`.
pub async fn query_documents(
  channel : @net.MuxChannel,
  branch~ : String,
  prefix~ : String,
) -> @moonrpc.CallReply {
  channel.unary(
    query_path,
    encode_lines([database_name, prefix]),
    metadata=branch_metadata(branch),
  )
}

///|
/// Run the spike's transaction-equivalent RPC in `branch`: read one key, write
/// one key, and commit in one unary call.
pub async fn run_transaction(
  channel : @net.MuxChannel,
  branch~ : String,
  read_key~ : String,
  write_key~ : String,
  write_value~ : String,
) -> @moonrpc.CallReply {
  channel.unary(
    transaction_path,
    encode_lines([database_name, read_key, write_key, write_value]),
    metadata=branch_metadata(branch),
  )
}
