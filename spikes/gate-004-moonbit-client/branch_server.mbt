///|
/// The fixed database name used by this spike. Every RPC uses the same host,
/// port, project, and database; only `x-emulator-branch` changes.
let database_name : String = "projects/spike/databases/(default)"

///|
let set_path : String = "/spike.branch.BranchStore/Set"

///|
let get_path : String = "/spike.branch.BranchStore/Get"

///|
let query_path : String = "/spike.branch.BranchStore/Query"

///|
let transaction_path : String = "/spike.branch.BranchStore/Transaction"

///|
priv struct BranchStore {
  branches : Map[String, Array[(String, String)]]
  observed : Array[String]
}

///|
pub struct Gate004Server {
  priv inner : @net.GrpcServer
  priv store : BranchStore
}

///|
fn store_key(database : String, branch : String) -> String {
  database + "|" + branch
}

///|
fn ensure_main(
  branches : Map[String, Array[(String, String)]],
  database : String,
) -> Unit {
  let key = store_key(database, "main")
  if branches.get(key) is None {
    branches[key] = [("seed", "baseline")]
  }
}

///|
/// Return the branch's entries, lazily forking a non-main branch from the
/// frozen main baseline on first use.
fn ensure_branch(
  branches : Map[String, Array[(String, String)]],
  database : String,
  branch : String,
) -> Array[(String, String)] {
  ensure_main(branches, database)
  let key = store_key(database, branch)
  match branches.get(key) {
    Some(entries) => entries
    None => {
      let parent = branches.get(store_key(database, "main")).unwrap_or([])
      let entries = parent.copy()
      branches[key] = entries
      entries
    }
  }
}

///|
fn put_entry(
  entries : Array[(String, String)],
  key : String,
  value : String,
) -> Unit {
  for i in 0..<entries.length() {
    if entries[i].0 == key {
      entries[i] = (key, value)
      return
    }
  }
  entries.push((key, value))
}

///|
fn get_entry(entries : Array[(String, String)], key : String) -> String? {
  for pair in entries {
    if pair.0 == key {
      return Some(pair.1)
    }
  }
  None
}

///|
fn request_lines(request : Bytes) -> Array[String] {
  @utf8.decode_lossy(request[:])
  .split("\n")
  .map(line => line.to_owned())
  .collect()
}

///|
fn request_branch(ctx : @moonrpc.RpcContext) -> String {
  match ctx.metadata_get(b"x-emulator-branch") {
    Some(value) => {
      let branch = @utf8.decode_lossy(value[:])
      if branch == "" {
        "main"
      } else {
        branch
      }
    }
    None => "main"
  }
}

///|
fn invalid(ctx : @moonrpc.RpcContext, message : String) -> Bytes {
  ctx.fail(@moonrpc.Status::code(InvalidArgument), message)
  b""
}

///|
fn frozen_main(ctx : @moonrpc.RpcContext) -> Bytes {
  ctx.fail(@moonrpc.Status::code(FailedPrecondition), "main is frozen")
  b""
}

///|
fn valid_request(lines : Array[String], arity : Int32) -> Bool {
  lines.length() == arity && lines[0] == database_name
}

///|
fn handle_set(
  store : BranchStore,
  ctx : @moonrpc.RpcContext,
  request : Bytes,
) -> Bytes {
  let lines = request_lines(request)
  if !valid_request(lines, 3) {
    return invalid(ctx, "set expects database, key, value")
  }
  let branch = request_branch(ctx)
  store.observed.push("set:" + branch)
  if branch == "main" {
    return frozen_main(ctx)
  }
  let entries = ensure_branch(store.branches, lines[0], branch)
  put_entry(entries, lines[1], lines[2])
  b"ok"
}

///|
fn handle_get(
  store : BranchStore,
  ctx : @moonrpc.RpcContext,
  request : Bytes,
) -> Bytes {
  let lines = request_lines(request)
  if !valid_request(lines, 2) {
    return invalid(ctx, "get expects database and key")
  }
  let branch = request_branch(ctx)
  store.observed.push("get:" + branch)
  let entries = ensure_branch(store.branches, lines[0], branch)
  match get_entry(entries, lines[1]) {
    Some(value) => @utf8.encode(value)
    None => b""
  }
}

///|
fn handle_query(
  store : BranchStore,
  ctx : @moonrpc.RpcContext,
  request : Bytes,
) -> Bytes {
  let lines = request_lines(request)
  if !valid_request(lines, 2) {
    return invalid(ctx, "query expects database and key prefix")
  }
  let branch = request_branch(ctx)
  store.observed.push("query:" + branch)
  let entries = ensure_branch(store.branches, lines[0], branch)
  let mut out = ""
  let mut first = true
  for pair in entries {
    if pair.0.has_prefix(lines[1]) {
      if first {
        first = false
      } else {
        out = out + "\n"
      }
      out = out + pair.0 + "=" + pair.1
    }
  }
  @utf8.encode(out)
}

///|
/// A deliberately small transaction shape: read one key, write one key, and
/// commit as one unary RPC. It exercises the transaction RPC shape without
/// implementing Firestore contention semantics in this gate.
fn handle_transaction(
  store : BranchStore,
  ctx : @moonrpc.RpcContext,
  request : Bytes,
) -> Bytes {
  let lines = request_lines(request)
  if !valid_request(lines, 4) {
    return invalid(
      ctx, "transaction expects database, read key, write key, value",
    )
  }
  let branch = request_branch(ctx)
  store.observed.push("transaction:" + branch)
  if branch == "main" {
    return frozen_main(ctx)
  }
  let entries = ensure_branch(store.branches, lines[0], branch)
  let read = get_entry(entries, lines[1]).unwrap_or("<missing>")
  put_entry(entries, lines[2], lines[3])
  @utf8.encode("read=" + read + "\ncommitted")
}

///|
pub fn Gate004Server::new() -> Gate004Server {
  let store = BranchStore::{ branches: Map([]), observed: [], }
  let inner = @net.GrpcServer::new()
  inner.register_unary(set_path, (ctx, request) => {
    handle_set(store, ctx, request)
  })
  inner.register_unary(get_path, (ctx, request) => {
    handle_get(store, ctx, request)
  })
  inner.register_unary(query_path, (ctx, request) => {
    handle_query(store, ctx, request)
  })
  inner.register_unary(transaction_path, (ctx, request) => {
    handle_transaction(store, ctx, request)
  })
  Gate004Server::{ inner, store, }
}

///|
pub async fn Gate004Server::bind(
  self : Gate004Server,
  host~ : String = "127.0.0.1",
  port~ : Int32 = 0,
) -> @socket.Addr {
  self.inner.bind(host~, port~)
}

///|
pub async fn Gate004Server::serve(self : Gate004Server) -> Unit {
  self.inner.serve()
}

///|
pub fn Gate004Server::observed_branches(self : Gate004Server) -> Array[String] {
  self.store.observed.copy()
}
