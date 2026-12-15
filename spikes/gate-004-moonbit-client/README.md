# GATE-004: MoonBitクライアントから接続とブランチヘッダを確認する

対象 Issue: [#5 GATE-004 MoonBitクライアントから接続とブランチヘッダを確認する](https://github.com/ryota0624gh/firestore-emulator/issues/5)

## 結論

**判定: PASS。**

MoonBit の moonrpc `MuxChannel` から平文 h2c/gRPC で接続し、`x-emulator-branch` メタデータをサーバ側ハンドラで読めることを確認した。同一ホスト・同一ポート・同一 DB 名・同一キーに対して、ブランチヘッダだけを変えた `branch-a` / `branch-b` のデータが分離される最小形を実証した。

Dart は使っていない。検証クライアントと受け口はどちらも MoonBit である。

## 実証したこと

`gate004_wbtest.mbt` のネットワーク越しテストで確認した。クライアントとサーバは実際の TCP 上で h2c/gRPC framing を行い、in-memory mock は使っていない。

テスト: `plaintext MuxChannel metadata selects isolated branches for set get query transaction`

1. `MuxChannel` を TLS なしの `127.0.0.1:<ephemeral port>` へ接続する。
2. 同じ channel、同じ DB 名 `projects/spike/databases/(default)`、同じキー `users/1` を使う。
3. `x-emulator-branch: branch-a` で `users/1=alice`、`: branch-b` で `users/1=bob` を set する。
4. get で branch-a は `alice`、branch-b は `bob` を返す。
5. query で `users/` prefix を branch ごとに実行し、それぞれ自分の値だけを返す。
6. transaction 相当 RPC を branch-a で実行し、`users/1` を read して `tx/1=committed` を write/commit する。
7. branch-b から `tx/` prefix を query しても空で、transaction の write が branch を跨がない。
8. サーバ側ハンドラが記録した branch 値が、各 RPC に指定した `x-emulator-branch` と一致する。
9. メタデータなしは `main` として扱われ、seed baseline を読めるが write は `FAILED_PRECONDITION` (status 9) になる。

ローカル実行結果:

```text
Total tests: 1, passed: 1, failed: 0.
```

## 実装構成

- `client.mbt`
  - MoonBit/moonrpc クライアント側の最小コード。
  - `set_document` / `get_document` / `query_documents` / `run_transaction` が `x-emulator-branch` メタデータを付けて unary RPC を呼ぶ。
- `branch_server.mbt`
  - 最小の受け口。moonrpc `GrpcServer` に 4 件の unary RPC を登録する。
  - `RpcContext::metadata_get(b"x-emulator-branch")` でブランチを読み、DB+branch ごとの map にデータを置く。
  - 非 main branch は初回アクセス時に main baseline を copy する。main は seed-only/frozen として write を拒否する。
- `gate004_wbtest.mbt`
  - 実 TCP 上の接続、metadata 到達、set/get/query/transaction 相当、branch 分離を検証する。
- `moon.pkg`
  - native 専用の依存宣言。

## スパイク中に行った仕様判断

- このゲートは transport と branch routing の判定なので、Firestore protobuf や正式な Firestore RPC 仕様は使わず、改行区切りの byte-level protocol にした。パスも `/spike.branch.BranchStore/{Set,Get,Query,Transaction}` のスパイク専用である。
- transaction 相当は「1 unary RPC の中で 1 key read + 1 key write + commit する」最小形とした。Firestore の optimistic concurrency、retry、contention、複数 read/write、read-write ordering は対象外である。
- `x-emulator-branch` 未指定または空文字は `main` とみなした。これは本番仕様の確定ではなく、README の「main は seed-only」という決定に沿ったゲート用の最小判断である。
- main baseline は `seed=baseline` 固定とし、branch は lazy に copy した。copy-on-write の実装効率や page/share 単位はこのゲートの対象外である。

## 本番実装への示唆

- moonrpc のクライアント metadata は平文 gRPC でサーバ `RpcContext` まで届く。router で `x-emulator-branch` を読む方式に transport 上の blocker はない。
- 同一 host/database で branch だけを routing key に使えるため、クライアント側は接続先を変えずに branch ごとの独立データを扱える。
- 本番 router は metadata を読んだ後 protobuf bytes を decode せず worker へ forward する。今回の受け口は routing と状態分離の最小実証であり、正式な Firestore API surface ではない。

## 未確認・残リスク

- 実際の `google.firestore.v1` protobuf request/response、正式な `GetDocument` / `RunQuery` / `Commit` / `RunTransaction` の wire compatibility は未実装。
- 他言語クライアントや grpcurl との相互運用は未確認。今回のクライアントは moonrpc `MuxChannel` のみ。
- transaction の同時実行制御、atomicity、contention、retry は未検証。今回は RPC shape と branch 分離の確認に留める。
- 複数 database、複数 project、branch 間 copy-on-write の容量効率、branch 削除/TTL は未検証。
- 大きな metadata、binary metadata、deadline、TLS、proxy 経由、GOAWAY/reconnect 時の metadata 再送は未検証。
