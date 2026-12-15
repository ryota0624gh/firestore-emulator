# GATE-001: moonrpcでListen pushが組めるか

対象 Issue: [#2 GATE-001 moonrpcでListen pushが組めるか実証する](https://github.com/ryota0624gh/firestore-emulator/issues/2)

## 結論

**判定: PASS（カスタムドライバ方式で実現可能）。**

moonrpc `0.22.11` の組み込みハンドラだけでは Firestore Listen の形には乗らない。ただし、純粋エンジン `H2Server` を保持したまま socket 側の駆動をカスタムドライバに置き換えれば、forkなしで必要な形を組めることを実証した。

- **組み込みハンドラ: 不足する。** `Pushed` は request half-close まで起動しない。Firestore Listen は `removeTarget` を後から同じストリームへ送るため、half-close 済みを前提にできない。
- **fork: 不要。** `H2Server::push` / `H2Server::end` / `H2Server::take_calls` を外部ドライバから呼べるため、エンジンをforkせずにpushと終了を制御できた。
- **上流貢献: 必須ではないが推奨。** このスパイクは half-close 前のrequest messageを観察するため、`H2Server.streams` / `SrvStream.req_msgs` という公開されているが内部構造に近い状態を読んでいる。本番実装に進めるなら、moonrpc側に「half-closeを待たないrequest message到着フック」または「incremental request stream abstraction」を入れる上流貢献が望ましい。上流に入らない場合の代替はforkではなく、このリポジトリ内の薄いカスタムドライバで十分と判断する。

## 実証したこと

`spike_wbtest.mbt` の2件のネットワーク越しテストで確認した。クライアントとサーバは実際のTCP上でh2c/gRPC framingを行い、in-memory mockは使っていない。

### 1. 組み込み `Pushed` の制限

テスト: `built-in Pushed starts only after the client half-closes`

1. `GrpcServer` に `Pushed` ハンドラを登録する。
2. クライアントが `addTarget` を送るが、request側はhalf-closeしない。
3. 250ms待っても応答が来ないことを確認する。
4. half-closeすると同じハンドラが起動し、応答が来ることを確認する。

これは、組み込み `Pushed` が健康チェックWatchのような「1 requestを送ってhalf-closeし、その後はserver streamingを受ける」形には合うが、Firestore Listenの「streamを開いたまま後続のcontrol messageを送る」形には合わないことを示している。

### 2. カスタムドライバによるListen push

テスト: `custom driver pushes another client's write then ends on removeTarget and disconnect`

1. クライアントAが `/google.firestore.v1.Firestore/Listen` を開き、half-closeせずに `addTarget` を送る。
2. カスタムドライバがhalf-close前のmessage到着を検出し、listener登録して `target-added` をAへpushする。
3. 独立した接続のクライアントBが `/spike.Write/Write` に `write` を送る。
4. Bへの通常のunary応答 `written` に加えて、Aの開いたままのListen streamへサーバ主導で `document-change` が届く。
5. Aが `removeTarget` を送ると、listener登録が外れ、Aのstreamが `grpc-status: 0` で終了する。
6. 別のListenを開いてクライアント接続自体を切断すると、サーバ側のlistener登録も削除される。

ローカル実行結果:

```text
Total tests: 2, passed: 2, failed: 0.
```

## 実装構成

- `custom_driver.mbt`
  - TCP accept/read/writeを行う最小カスタムドライバ。
  - 接続ごとに `H2Server` を作り、HTTP/2 frameを `feed` する。
  - `engine.concurrent()` で通常RPCを `take_calls` 経由にし、unary writeはmoonrpcの通常のhandler/responderモデルで返す。
  - 各DATA frame処理後に、half-close前の新着request messageをscanする。
  - `addTarget` / `removeTarget` / write検知時に `H2Server::push` / `H2Server::end` を呼ぶ。
- `spike_wbtest.mbt`
  - 組み込み `Pushed` のhalf-close依存を示す否定テスト。
  - 2クライアント間push、removeTarget終了、接続切断cleanupの肯定テスト。
- `moon.pkg`
  - native専用の依存宣言。

## スパイク中に行った仕様判断

- 対象はtransport形状のゲートなので、Firestore protobufは使わず、メッセージ内容は `addTarget` / `removeTarget` / `write` / `document-change` の固定byte列とした。Listen RPC pathだけ実際の `google.firestore.v1.Firestore/Listen` に合わせた。
- `removeTarget` では、単一targetだけの最小モデルとしてresponse streamを終了する判断にした。実Firestoreでは複数targetやtargetChangeの意味論があるため、この終了条件は本番仕様ではなくゲート用の簡約である。
- writeトリガーは `/spike.Write/Write` の1 request/1 responseで代替した。Commit API互換性はこのゲートの対象外である。

## 本番実装への示唆

アーキテクチャ上は、router/workerのどちらもmoonrpcの組み込み `GrpcServer` をそのままListenに使わず、次の責務を持つ薄いカスタムドライバを挟む形が必要になる。

1. `H2Server` のframe/HPack/flow control処理を再利用する。
2. request half-close前のmessage到着をアプリケーションへ通知する。
3. target registryとstream/connection lifetimeを対応付ける。
4. 他クライアントや他workerからのイベントを `H2Server::push` で該当streamへ流す。
5. `removeTarget`、RST_STREAM、接続切断でregistryを確実に解放する。

worker間またはprocess poolを跨ぐ場合でも、必要なのは「対象connectionの `H2Server` を持つdriver taskへeventを届ける」ことであり、moonrpc本体のforkは必要ない。

## 未確認・残リスク

- 実際のFirestore protobuf (`ListenRequest` / `ListenResponse`)、複数target、targetChange、documentChange、filtering、resume tokenは未実装。
- real Dart clientやgrpcurlなど、moonrpc以外のクライアントとの相互運用は未確認。今回のクライアントはmoonrpc `MuxChannel`。
- 高負荷時のordering/backpressureは未検証。特に複数writer taskから同一 `H2Server` へpushする場合、HPACK encoder状態とsocket write順を一貫させる必要がある。本番ドライバではconnectionごとのengine操作とwriteを単一のserialized owner taskに寄せる設計を推奨する。
- RST_STREAM単体、GOAWAY、deadline、keepalive、TLS、大きなmessage分割、flow-control枯渇時のpushは未検証。
- 現在のscanは `SrvStream.req_msgs` を読むため、moonrpcがこの内部構造を変更すると追従が必要。上流に正式なhookを作れるかは未確認。
