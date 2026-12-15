///|
fn text(bytes : Bytes) -> String {
  @utf8.decode_lossy(bytes[:])
}

///|
async test "plaintext MuxChannel metadata selects isolated branches for set get query transaction" {
  @async.with_task_group(group => {
    let server = Gate004Server::new()
    let addr = server.bind(port=0)
    let server_task = group.spawn(() => server.serve())
    let channel = @net.MuxChannel::connect("127.0.0.1", addr.port())
    let pump = group.spawn(() => channel.read_pump())

    // One plaintext h2c channel, one database name, the same document key, and
    // two branch metadata values. The value returned depends only on the branch.
    let set_a = set_document(
      channel,
      branch="branch-a",
      key="users/1",
      value="alice",
    )
    assert_eq(set_a.grpc_status, 0)
    assert_eq(text(set_a.messages[0]), "ok")

    let set_b = set_document(
      channel,
      branch="branch-b",
      key="users/1",
      value="bob",
    )
    assert_eq(set_b.grpc_status, 0)
    assert_eq(text(set_b.messages[0]), "ok")

    let get_a = get_document(channel, branch="branch-a", key="users/1")
    assert_eq(get_a.grpc_status, 0)
    assert_eq(text(get_a.messages[0]), "alice")

    let get_b = get_document(channel, branch="branch-b", key="users/1")
    assert_eq(get_b.grpc_status, 0)
    assert_eq(text(get_b.messages[0]), "bob")

    let query_a = query_documents(channel, branch="branch-a", prefix="users/")
    assert_eq(query_a.grpc_status, 0)
    assert_eq(text(query_a.messages[0]), "users/1=alice")

    let query_b = query_documents(channel, branch="branch-b", prefix="users/")
    assert_eq(query_b.grpc_status, 0)
    assert_eq(text(query_b.messages[0]), "users/1=bob")

    // Transaction-equivalent shape: one RPC reads users/1, writes tx/1, and commits.
    let transaction = run_transaction(
      channel,
      branch="branch-a",
      read_key="users/1",
      write_key="tx/1",
      write_value="committed",
    )
    assert_eq(transaction.grpc_status, 0)
    assert_eq(text(transaction.messages[0]), "read=alice\ncommitted")

    // The transaction write did not cross into branch-b.
    let branch_b_tx = query_documents(channel, branch="branch-b", prefix="tx/")
    assert_eq(branch_b_tx.grpc_status, 0)
    assert_eq(branch_b_tx.messages[0], b"")

    // Missing metadata is the spike's default main branch. It carries the seed
    // baseline and remains read-only, matching the repository's branch decision.
    let main_seed = channel.unary(
      get_path,
      encode_lines([database_name, "seed"]),
    )
    assert_eq(main_seed.grpc_status, 0)
    assert_eq(text(main_seed.messages[0]), "baseline")

    let main_write = channel.unary(
      set_path,
      encode_lines([database_name, "users/main", "rejected"]),
    )
    assert_eq(main_write.grpc_status, 9)

    // These values were recorded inside server handlers, proving that the custom
    // metadata arrived on the server side rather than only being client-local state.
    assert_eq(server.observed_branches(), [
      "set:branch-a", "set:branch-b", "get:branch-a", "get:branch-b", "query:branch-a",
      "query:branch-b", "transaction:branch-a", "query:branch-b", "get:main", "set:main",
    ])

    channel.close()
    server_task.cancel()
    let _ = pump.wait()
  })
}
