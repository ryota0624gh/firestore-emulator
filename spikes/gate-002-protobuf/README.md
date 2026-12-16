# GATE-002: google.firestore.v1 protobuf の MoonBit 生成実証

> 歴史記録。生成済み `firestore_v1_proto` は本番配置の
> `proto/firestore_v1_proto/` に移動した。現在の生成・再現手順はリポジトリ
> ルートの `scripts/setup-firestore-proto-tools.sh`、`scripts/generate-firestore-proto.sh`、
> `scripts/check-firestore-proto.sh` を使う。以下は spike 当時の記録である。

Issue: https://github.com/ryota0624gh/firestore-emulator/issues/3

## 結論

**合格（GO）**。`google.firestore.v1` の protobuf 定義から `protoc-gen-mbt` で MoonBit コードを生成でき、生成コードは native target でコンパイルできる。`Document` / `Value` / `StructuredQuery` / `CommitRequest` を対象に、oneof・map・wrapper 型を含む encode/decode round-trip が通ることを確認した。

したがって、「protobuf メッセージ表現」を理由に MoonBit 単一言語方針を止める必要はない。次のゲートでは、生成コードを router/worker 実装へ組み込む際のパッケージ配置と、生成警告の扱いを前提条件として扱えばよい。

## 固定した入力

| 入力 | 固定値 |
| --- | --- |
| googleapis | commit `b3520728e7fe07c70c489edcafc3d93d3a2fc18a` |
| googleapis archive SHA-256 | `3a97713debe894b4da4c44951acd3fde38852619e52b13097ce9d1a207e6e275` |
| protoc | `37.0` |
| protoc release archive SHA-256 | `afa8f4004b4c8f446c03359258f6819d57bf061e6a92d5d52b42949a28c6ba88` |
| protoc-gen-mbt | `0.3.0` |
| moonbitlang/protobuf | `0.2.0` |
| MoonBit moon | `0.1.20261119 738607b` |
| MoonBit moonc | `v0.10.22+124d61d05` |
| MoonBit archive SHA-256 | `aeb78ded1d5e25185ed788328cacef5e843a9ab923145523b7652e8d082f74fb` |
| MoonBit core SHA-256 | `a22977f3d346e4a189fe521b2d265b2fbb6c00e3ff80342246fb6f8f26c9f156` |

これらは `tool-versions.env` に集約している。`googleapis` とツール配布物は SHA-256 を検証する。MoonBit パッケージ (`moonbitlang/protoc-gen-mbt`, `moonbitlang/protobuf`) は mooncakes のバージョン番号で固定している。

## 再現手順

Linux x86_64 で実行する。

```sh
cd spikes/gate-002-protobuf
scripts/setup.sh
scripts/generate.sh
scripts/check.sh
```

- `scripts/setup.sh`: 固定バージョンの MoonBit / protoc / protoc-gen-mbt を `.tools` に用意し、バージョンを検証する。
- `scripts/generate.sh`: 固定 commit・固定 SHA-256 の googleapis archive を取得し、`google.firestore.v1` と必要な `google/api` / `google/type` / `google/rpc` 定義から MoonBit コードを生成する。
- `scripts/check.sh`: 手書き MoonBit コードの format check、生成再現性 check、`moon check --target native`、`moon test --target native` を実行する。

生成物は `generated/firestore_v1_proto/` にコミットする。生成コードは手編集しない。変更するときは `scripts/generate.sh` で再生成する。

## 生成対象の判断

`document.proto` / `query.proto` / `write.proto` などの data message だけでなく、service 定義を含む `firestore.proto` も生成対象に入れた。Firestore API の request/response 型（例: `CommitRequest`）が service proto 側にあるためである。

`firestore.proto` が import する `google/api` / `google/type` / `google/rpc` のうち、生成コードのコンパイルに必要な proto を明示的に列挙した。`google/protobuf/*` の well-known types は protoc-gen-mbt の runtime package `moonbitlang/protobuf` が提供するものを使う。

## 検証内容

`roundtrip/roundtrip_wbtest.mbt` で次を検証した。

1. `Document`
   - `fields` の `map<string, Value>`
   - `create_time` / `update_time` の optional message
   - nested `ArrayValue` / `MapValue` / `TimestampValue`
2. `Value`
   - oneof variant として `BytesValue` / `DoubleValue` / `ReferenceValue`
3. `StructuredQuery`
   - `where` の oneof (`FieldFilter`)
   - enum (`GREATER_THAN_OR_EQUAL`, `DESCENDING`)
   - `limit` の `google.protobuf.Int32Value` wrapper
4. `CommitRequest`
   - repeated `Write`
   - `Write.operation` oneof (`Update`, `Delete`)
   - `transaction` bytes
   - optional `RequestOptions`

## ローカル検証結果

2026-12-15 に Linux x86_64 で実施した。

| 検証 | 結果 |
| --- | --- |
| `scripts/setup.sh` の固定バージョン検証 | PASS |
| 生成再現性 (`scripts/check.sh` 内の再生成 + `diff -qr`) | PASS |
| `moon fmt --check roundtrip` | PASS |
| `moon check --target native` | PASS（0 errors） |
| `moon test --target native` | PASS（4 tests passed, 0 failed） |

`moon check` / `moon test` では、protoc-gen-mbt 0.3.0 の生成コードが使う旧 `derive(...)` 構文に対する deprecated warning が 156 件出る。生成コードには trailing whitespace もある。コンパイルとテストは成功するが、生成コードを手で整形・修正しない方針なので、これらは spike では許容する。長期的には protoc-gen-mbt 側の出力更新で解消するのが望ましい。

## 未確認事項・制限

- gRPC サービスメソッドの通信は検証していない。ここで確認したのは protobuf message の型生成と encode/decode のみである。
- すべての Firestore メッセージ・全 oneof variant を網羅したわけではない。代表メッセージによる実証である。
- MoonBit パッケージの取得は mooncakes のバージョン固定に依存し、配布物 SHA-256 までは固定していない。
- セットアップスクリプトは Linux x86_64 向けの配布物 URL を使う。
