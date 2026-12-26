# Blood event-driven Listen push 方式決定

対象 Issue: [#124 BLOOD-FOLLOWUP event-driven Listen pushの実現方式を決める](https://github.com/ryota0624gh/firestore-emulator/issues/124)

後続実装 Issue: [#129 BLOOD-IMPL pkg/grpc forkにevent-driven Listen push APIを実装する](https://github.com/ryota0624gh/firestore-emulator/issues/129)

## 結論

**`pkg/grpc` fork に pending stream への enqueue/wake API を追加する方式を選択する。**

`pkg/grpc` 非拡張では Firestore Listen の event-driven push は実現できないと判断する。blocking hook や connection 分離は production design として成立せず、自前 HTTP/2/gRPC driver は fork 拡張より明らかに高コストである。したがって、upstream `anomalyco/blood` v0.0.23 (`f3fc22cb0beab5bef698feaf274a7d472deb61af`) を fork し、差分を `pkg/grpc` とその test に限定して実装する。

今回は追加の最小 spike を作らない。#120 の executable spike が unary/server streaming/bidi/metadata の基本形状を実証済みで、event push 不足は pinned upstream source の public API 調査で確定している。選択方式そのものの spike は fork 実装とほぼ同じ作業になるため、#129 の実装 test に fold する。

## 根拠

BLOOD-GATE-001 の spike は [grpc-streams](../grpc-streams/README.md) で pass したが、そこで確認できたのは「hook 内で既知の response を送る」server streaming である。Firestore Listen に必要なのは、別 client の write など hook 外 event を契機に、長期 lived pending stream へ message を差し込むことである。

pinned upstream source から確認した制約:

- `ServerHandler` hook は connection event loop 上で synchronous に実行され、blocking できない。
- response action は hook return 後に queue から transport へ flush される。
- `ServerCall` は hook への mutable borrow として渡され、application が後で使う owning handle として保持できない。
- `ServerConnection` / reactor worker は pending call table を private に持ち、外部 event から call を検索して action を enqueue する public API がない。
- reactor server は worker ごとの poller/waker/inbox を内部に持つが、accepted fd 配送用であり、application event を pending stream へ routing する public API はない。
- stream id は connection 内で一意なだけなので、複数 connection を扱う production server では `(worker, connection, stream)` を識別する opaque key が必要である。

upstream は外部 pull request を受け付けない方針なので、修正は upstream への PR ではなく fork 保守になる。

## 選択した設計

### fork / pin 方針

- `anomalyco/blood` を fork し、`pkg/grpc` のみを変更する。
- firestore-emulator 側は `.Git { url: <fork>, rev: <pinned commit>, path: "pkg/grpc" }` で pin する。
- full repo fork を使う。`pkg/grpc` だけを vendoring すると upstream の `http` / `proto` dependency resolution と upstream diff 追跡を手作業化するため、upstream merge/rebase の単位を明確にする full fork を推奨する。
- upstream 追従は「upstream tag を merge/rebase → `pkg/grpc` 差分が限定的であることを確認 → test → firestore-emulator 側 pin 更新」の手順にする。

### public API 形状

実装詳細の命名は変わり得るが、必要な public contract は次のとおり。

1. `ServerStreamKey`
   - Copy/Portable な opaque key。
   - worker id、connection generation/id、HTTP/2 stream id を内部に持ち、connection をまたいで一意。
   - server handler/context から取得し、application が Listen subscription state に保存する。
2. `ReactorPusher` / push bus
   - application の write path や branch event publisher が cross-thread に使える thread-safe handle。
   - `push_message(key, payload)` は raw protobuf bytes を対象 stream へ enqueue する。
   - 初期実装は message push のみに限定する。server-initiated finish/error push は write-triggered Listen の必須要件ではないため scope 外とし、fault injection 側で必要になった時点で別 issue に分ける。
   - push 結果は少なくとも `NotFound`/closed、`QueueFull`、`MessageTooLarge` を区別できる。
3. reactor worker integration
   - `serve_reactor` に push bus を渡す拡張入口を追加する。
   - push bus は worker ごとの bounded inbox と waker registry を持つ。既存の accepted fd inbox/waker パターンを再利用する。
   - producer は target worker の inboxへ enqueue し、その worker の waker を起こす。worker 起動前の event は inbox に残り、worker start 時に drain される。
   - worker は network event、deadline、accepted fd inbox と同じ event loop turn で push inbox を drain する。

### enqueue/flush セマンティクス

- worker は push を drain した時点で key を検証し、対象 connection slot と stream id から `ServerCall` を見つける。
- message enqueue は直接 HTTP/2 frame を書かず、既存 `ServerCall.send_message` に通す。これにより 64 actions / 8 MiB queued payload、message size limit、gzip/identity negotiation、初期 headers ordering を既存実装に揃える。
- enqueue 後は handler hook return 後と同じ apply/flush path を使う。HTTP/2 flow control、socket writable interest、high-water mark による read pause は既存 reactor pathに任せる。
- per-stream FIFO は worker inbox の serialization order に従う。複数 producer 間の全順序は保証しない。Firestore の ordering が必要な場合は branch operation log/version によって application 側で順序付ける。
- external push queue 自体も bounded にする。full の場合は block せず `QueueFull` を返し、application が retry/drop/close policy を決める。

### cancel/deadline/flow-control 整合

- cancel/reset/deadline/connection close と push の race は owner worker の event loop上で linearize する。
- deadline scan を push drain より先に行い、push 適用時にも deadline を再確認する。expired call には enqueue しない。
- cancel/close が先に処理されていれば stale key は `NotFound`/closed を返す。push が先に適用されていれば、その message は cancel 前の queued response として既存 semantics に従う。
- connection generation/id を key に含めるため、connection close 後の stream id や slot再利用を別 stream と混同しない。
- close/cancel hook は引き続き application subscription cleanup の唯一の canonical point にする。
- flow control は bypass しない。transport が詰まっている間は queued output と high-water mark が既存どおり read/write interest を制御する。

## 比較

| 方式 | 判定 | コスト | 理由 |
| --- | --- | --- | --- |
| `pkg/grpc` fork 拡張 | **採用** | 中。初回 3〜5 日程度、400〜800 行級の runtime 変更 + test。upstream 追従は version upgrade ごとに 0.5 日程度を見込むが、reactor 変更が大きい場合は増える | 必要な missing piece は pending call lookup、cross-thread routing/wake、既存 action queue への入口に限定できる。HPACK、HTTP/2 framing、flow control、deadline/cancel、compression は既存実装を再利用できる |
| blocking hook | 不採用 | 初期は低いが production 化不能 | hook が connection loop を占有し、同じ connection 上の unary/Write/Listen を全て阻害する。Firestore client が Listen と write を同じ channel に multiplex するため connection 分離を application 側で強制できない。Listen ごとの専用 task/process を増やしても wake 手段と cancel 整合が残り、公開仕様の non-blocking 前提に反する |
| connection 分離 | 不採用 | 低〜中 | client channel 利用を制約できず、複数 connection を使っても server 側の pending stream へ外部 event を入れる API がない。問題の本質である enqueue/wake を解決しない |
| 自前 HTTP/2/gRPC driver | 不採用 | 高。最小実装でも数週間級、異常系/性能/互換性の hardening を含めるとさらに増える | HPACK、flow control、stream lifecycle、RST/cancel、deadline、metadata/status framing、compression、backpressure を再実装することになる。MoonBit 版で custom driver が必要だった問題へ戻り、fork で再利用できる資産を捨てる |
| `pkg/grpc` 非拡張 | 不可 | - | public API に pending call への enqueue、handler/call table への access、worker wake のいずれもない。timeout で polling しても hook 外 event を処理する callback は呼ばれない |

## 自前 driver が必要になる条件

次のいずれかが発生した場合に限り、自前 HTTP/2/gRPC driver を再評価する。

- fork diff が upstream reactor/server internals の大規模変更により複数 version で維持不能になる。
- Blood の ownership/concurrency model と `pkg/grpc` の synchronous hook model が、Listen 以外の要件も含めて根本的に incompatible と判明する。
- license/governance 上、必要な fork を repository/dependency として保持できない。
- Firestore emulator が upstream `pkg/grpc` が意図しない transport semantics（独自 interceptor、frame-level制御、non-standard lifecycle）を必須要件として持つようになる。

現時点ではいずれも成立していない。

## 後続実装 Issue の定義

#129 に次を定義済み。

- 目的: fork `pkg/grpc` に event-driven pending stream push API を実装する。
- 範囲: opaque stream key、cross-thread push、worker routing/wake、cancel/deadline/flow-control 整合、loopback h2c 検証、fork 更新手順。
- 完了条件: enqueue/wake API、key reuse 混同防止、cancel/deadline/queue full/message size/flow control regression、同 connection 上の他 RPC 非阻害、`blood check`/`lint`/`test` green、採用 pin と未検証事項の記録。

## 残リスク

- upstream reactor internals は performance 最適化で変更が入りやすく、fork patch の rebase cost が見積もりより増える可能性がある。
- `ServerStreamKey` を public にする設計は upstream の ownership/visibility 方針と衝突する可能性がある。fork 内では pre-alpha 方針に従って破壊的変更を許容できるが、upstream 追従時に再設計が必要になる場合がある。
- typed dispatcher 経由の API は今回の scope 外である。最初は raw bytes push で Firestore protobuf encoder と接続し、必要になれば typed API を別 issue で設計する。

## 実装結果と採用 pin

### 採用 pin

- upstream base: `anomalyco/blood` v0.0.23 (`f3fc22cb0beab5bef698feaf274a7d472deb61af`)
- 差分: [`pkg-grpc-push.patch`](pkg-grpc-push.patch)（`pkg/grpc` とその test のみ）
- fork: https://github.com/ryota0624gh/blood （作成済み）
- 予定 `rev`: `445fcf384d82e13b60bc904c7ef1b3c07249d908`（**fork へは未 push**。`git push` が `fatal: unable to access 'https://git-manager.devin.ai/proxy/github.com/ryota0624gh/blood/': The requested URL returned error: 403` で失敗し、integration の権限は `push: false`）

fork への push（書き込み権限を持つ環境で実行する。committer を patch の author に揃えると同じ `rev` になる）:

```sh
git clone https://github.com/ryota0624gh/blood && cd blood
git checkout -b listen-push-api f3fc22cb0beab5bef698feaf274a7d472deb61af
P=/path/to/pkg-grpc-push.patch
export GIT_COMMITTER_NAME="$(sed -n 's/^From: \(.*\) <.*>$/\1/p' "$P" | head -1)"
export GIT_COMMITTER_EMAIL="$(sed -n 's/^From: .* <\(.*\)>$/\1/p' "$P" | head -1)"
git am --committer-date-is-author-date "$P"
git rev-parse HEAD   # 445fcf384d82e13b60bc904c7ef1b3c07249d908
git push origin listen-push-api
```

依存の指定（push 後に有効になる）:

```
Dep { name: "grpc", source: .Git { url: "https://github.com/ryota0624gh/blood", rev: "445fcf384d82e13b60bc904c7ef1b3c07249d908", path: "pkg/grpc" }, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
```

利用側には `grpc -> http`、`grpc -> http -> schedule`、`grpc -> http -> tls`、`grpc -> http -> tls.io` の `grants` も必要（`blood pkg add` が必要な値を表示する）。

### API

- `serve_reactor_push(addr, port, workers, bus.share(), make_handler)`
- `ServerCall.stream_key()` / `ServerCall.publish(data)`
- `ServerPushBus.push_message(key, payload)`（`NotFound` / `QueueFull` / `MessageTooLarge`）
- `ServerPushBus.take_events()`（`Published` / `Closed`）/ `ServerPushBus.wake_on_events(waker)`

詳細は patch 内の `pkg/grpc/README.md`「Pushing from outside the server」を参照。

方式決定からの差分:

- handler は bus（linear 値）を保持できないため、購読登録は `publish` と `Published` event で application に渡す。
- publish した stream は終了理由を問わず `Closed` event を出す。購読 cleanup は close hook ではなくこの event で行う。
- 外部 push の上限は worker inbox ではなく stream ごと（64 messages / 8 MiB）。transport が詰まっている間は bus 側に保持する。

### fork 更新手順

1. `git fetch upstream --tags` で新しい tag を取得する。
2. `listen-push-api` を新しい tag へ rebase（fork 上で共有済みなら tag を merge）する。
3. `git diff --stat <tag>..HEAD` で差分が `pkg/grpc` 配下だけであることを確認する。
4. 下記の検証を実行する。
5. patch を `git format-patch <tag>..HEAD --stdout` で再生成し（fork がある場合は `rev` を更新し）、本節の pin を更新する。

### 検証

`BLOOD_STD_STORE=0 BLOOD_CALLS=off BLOOD_CC=/usr/bin/clang-18`、`--db target/grpc-verify/db`:

| コマンド | 結果 |
| --- | --- |
| `blood check pkg/grpc/ pkg/proto/gen/ apps/bproto/` | ok |
| `blood test --engine native pkg/grpc/ pkg/proto/gen/ apps/bproto/` | 411/411 pass |
| 上記 test を `pkg/grpc/` に対し `BLOOD_RT_SCRUB=1 BLOOD_RT_NOCACHE=1` | 203/203 pass |
| `BASE_REF=f3fc22cb tools/kaizen-check --strict` | exit 0 |
| `blood lint pkg/grpc/` | exit 1（未変更の upstream も exit 1。新規の指摘なし） |

`.Git` 依存の確認: 別 package から `file://` の local clone を上記 `rev`、`path: "pkg/grpc"` で参照し（`BLOOD_PKG_ALLOW_LOCAL=1`）、`blood pkg lock` が commit `445fcf38...`（`grpc` の hash `blake3:cefa44902a90fee9fbbc7f5c117132b5d7462be99c3ade9526581ec8b2a44aed`）を固定し、`blood build` が成功した。その binary は `serve_reactor_push`（workers=2）で起動し、`curl --http2-prior-knowledge` の pending stream が外部 push された 2 message を受信した。

### 未検証事項

- GitHub の fork URL からの `.Git` 依存解決（未 push のため。下記はローカル clone を使った確認）。
- `serve_reactor_push` の repository 内 test（test は内部の `serve_reactor_shards_push` を使う）。
- `blood-dev ci ratchet-diff`（対象が `std` / `compiler` のみ）。
- Linux x86_64 以外の platform。
- 高負荷時の性能。新規 request と call 終了のたびに bus の lock を 1 回取る。
- `take_events` の event queue は上限が無い。application が取り出し続ける必要がある。
- typed dispatcher / `ServerConnection` からの push、server-initiated finish/error push（scope 外）。
