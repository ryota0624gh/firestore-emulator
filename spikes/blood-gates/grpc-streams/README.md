# Blood gRPC streams gate

## Purpose

Blood 版へ置き換える前提で、`pkg/grpc` の標準機能だけで Firestore emulator に必要な
gRPC 形状を組めるかを判定するスパイク。対象は h2c（平文 HTTP/2）上の unary、
server streaming、双方向 streaming、および `x-emulator-branch` 相当の request metadata
読み取り。本番コードではなく、特定クライアント言語との互換検証も行わない。

## Implementation

`main.blood` は loopback TCP listener 上に `http.H2Socket.accept` と
`grpc.ServerConnection` で h2c gRPC server を立て、同じプロセス内で `grpc.Channel`
client を接続する。検証内容は次のとおり。

- unary: request payload を返し、metadata `x-emulator-branch: branch-a` を server 側で
  読んで response headers と payload に反映する
- server streaming: 1 request に対して server 側から 3 件の response messageを push する
- bidi streaming: client が `write-1` / `write-2` を順に送り、half-close 前にそれぞれの
  echo を受け取る
- channel close まで含めて server/client が正常終了する

`package.lock` は Blood `v0.0.23` の `pkg/grpc` / `pkg/http` を
upstream commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` に固定する。

## Result

**基本形状は pass。** 2026-12-26 に Ubuntu x86_64、Blood 0.0.23、Clang 18 で次を確認した。

```text
BLOOD_CC=/usr/bin/clang-18 blood check
ok: check

BLOOD_CC=/usr/bin/clang-18 blood lint
ok: 0 lint findings

BLOOD_CC=/usr/bin/clang-18 blood test
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0

BLOOD_CC=/usr/bin/clang-18 blood build -o /tmp/blood-grpc-streams
ok: built blood_grpc_streams.main -> /tmp/blood-grpc-streams

BLOOD_CC=/usr/bin/clang-18 blood run
blood grpc h2c streams gate: pass
```

再現手順:

```sh
cd spikes/blood-gates/grpc-streams
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CC=/usr/bin/clang-18  # Clang 16+ なら path は環境に合わせる
blood check
blood lint
blood test
blood build -o /tmp/blood-grpc-streams
blood run
```

## Firestore Listen push に対する限界

基本の server streaming は動くが、**Firestore Listen の「他 client の write を契機に pending
stream へ event を push する」用途は、現行 `pkg/grpc` の公開モデルだけでは組めない**と判定する。

根拠は upstream `pkg/grpc` の公開仕様。

- server hook は connection event loop 上で synchronous に実行され、blocking してはいけない
- response action は hook return 後に flush され、mid-hook yielding や handler parallelism はない
- pending call には hook 外から response message を enqueue する public API がない
- `ServerCall` は hook への mutable borrow として渡され、application が後で push するための
  owning handle として保持できない

つまり「1 request に対して hook 内で既知の複数 response を送る」server streaming は標準機能で
動く一方、外部 event 駆動の長期 lived Listen stream には、event 発生時に pending stream へ
message を差し込む手段がない。今回の pass は Firestore Listen の完全な置き換え可能性を示すものではない。

## 回避策とコスト感

- **`pkg/grpc` fork への拡張（中コスト、有力）**: pending call を安全に参照する stream handle、
  application event による enqueue/wake、cancel/deadline/flow-control との整合、 regression test を
  `server.blood` / typed dispatcher 周辺に追加する。変更面は比較的限定されるが、upstream は外部 PR を
  受け付けない方針なので fork 保守が必要。
- **blocking hook を使う強行策（低初期コスト、非推奨）**: Listen hook 内で共有状態を spin/block し、
  別 connection の write を待つ方法は理論上考えられるが、公開仕様の synchronous non-blocking 前提に反し、
  connection loop を占有する。Listen ごとの専用 task/process が必要になり、同じ connection 上の
  他 RPC を阻害するため production 設計には使えない。
- **自前 HTTP/2/gRPC driver（高コスト）**: HPACK、flow control、stream lifecycle、cancellation、
  deadline、metadata/status framing、異常系を自前で持つ。MoonBit 版 custom driver と同じ重さの
  問題へ戻るため、まず `pkg/grpc` 拡張の方を評価すべき。

## Follow-up

イベント駆動 Listen push の実現方式は
[#124 BLOOD-FOLLOWUP event-driven Listen pushの実現方式を決める](https://github.com/ryota0624gh/firestore-emulator/issues/124)
で扱い、`pkg/grpc` fork に pending stream enqueue/wake API を追加する方式を選択した。
結果は [listen-push](../listen-push/README.md)、後続実装は
[#129 BLOOD-IMPL pkg/grpc forkにevent-driven Listen push APIを実装する](https://github.com/ryota0624gh/firestore-emulator/issues/129)
を参照。

## Out of scope

- protobuf / Firestore 型の生成と encode/decode（BLOOD-GATE-002 で扱う）
- branch 並列性能、worker pool との統合
- 特定 client 言語や Firestore client SDK との互換性
- TLS。今回は issue の範囲どおり h2c のみ
