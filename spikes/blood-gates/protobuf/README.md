# Blood Firestore protobuf gate

対象 Issue: [#121 BLOOD-GATE-002 google.firestore.v1 protobufのBlood生成を実証する](https://github.com/ryota0624gh/firestore-emulator/issues/121)

## 結論

**判定: PASS（descriptor 前処理あり）。Blood 0.0.23 の bproto は、前処理した `google.firestore.v1` descriptor closure から 18 個の `.pb.blood` codec を生成でき、代表 message の encode/decode round-trip と Firestore service method metadata の生成が通る。**

canonical descriptor を前処理なしで入力すると失敗する。失敗の直接原因は custom option payload 自体ではなく、custom option 定義のために closure に入る `google/protobuf/descriptor.proto`（proto2）と `google/api/*.proto` だった。これらを落とす前処理で生成できた。Firestore message 内に残った custom option payload は bproto が unknown option field として読み飛ばし、生成を妨げなかった。

## 詰まる箇所

2026-12-26 に Blood 0.0.23 / bproto commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` で確認した。

```text
<descriptor-set>:1:2099: proto[E06] invalid_descriptor: explicit default values are not allowed in proto3
```

canonical FileDescriptorSet は 26 files / 52,397 bytes。先頭付近にある `google/protobuf/descriptor.proto` は proto2 で explicit default value を持つ。bproto / proto.gen は proto3 schema 生成を対象としており、descriptor reader が FieldDescriptorProto の explicit default value を proto3 非対応として拒否するため、この診断で停止する。custom option payload だけを削ってもこのファイルが残るため失敗する。一方、`google/protobuf/descriptor.proto` と `google/api/*.proto` を closure から落とせば、custom option payload を残したままでも生成できることを確認した。

## 採用した descriptor 前処理

`scripts/prune_descriptor.py` は Python 標準ライブラリだけで binary FileDescriptorSet を書き換える。

- `google/protobuf/descriptor.proto` と `google/api/*.proto` の FileDescriptorProto を落とす
- 残す file から、落とした schema への `dependency` エントリだけを取り除く
- message、field、oneof、enum、service、custom option payload、標準 option は書き換えない
- public/weak/option dependency index を伴う prune は、この spike では対象外として fail する

前処理後は 18 files / 29,061 bytes。落とすのは HTTP annotation、field behavior、resource、routing、client metadata などの定義側 schema であり、Firestore wire message 自体ではない。生成 codec はこれらの metadata を必要としない。

## 生成物と round-trip 範囲

`generated/` に bproto 生成物を commit している。`.grpc.blood` typed sidecar は生成していないが、`firestore.pb.blood` には `FIRESTORE_METHODS` と各 method の path/input/output/streaming flag が生成される。`Write` / `Listen` は client/server streaming 両方 `true`、unary `Commit` は両方 `false` であることを test で確認した。

round-trip は `roundtrip.blood` と `roundtrip_tests.blood` にある。

- `Document`: map field、`Value` oneof、string/integer/bytes/Timestamp/LatLng/ArrayValue/MapValue、`create_time` / `update_time`
- `Write` / `CommitRequest` / `CommitResponse`: update、DocumentMask、field transform、Precondition、transaction bytes、WriteResult、commit time
- `ListenRequest` / `ListenResponse`: DocumentsTarget、resume token、labels、TargetChange、google.rpc.Status、read time
- `WriteRequest` / `WriteResponse`: stream id/token、labels、Write、WriteResult、commit time

## 検証結果

`spikes/blood-gates/protobuf` で実行し、すべて green。

```text
./scripts/check.sh
direct_generation=failed as expected: <descriptor-set>:1:2099: proto[E06] invalid_descriptor: explicit default values are not allowed in proto3
kept_files=18 bytes=29061
generation: ok
ok: check
ok: 0 lint findings
ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0
ok: built blood_protobuf_gate.main -> .build/blood-protobuf-gate
blood firestore protobuf gate: pass
check: ok
```


## 再現手順

```sh
cd spikes/blood-gates/protobuf
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CC=/usr/bin/clang-18  # Clang 16+ なら path は環境に合わせる
./scripts/check.sh
```

初回は network から pinned protoc 37.0、googleapis `b3520728e7fe07c70c489edcafc3d93d3a2fc18a`、Blood upstream `v0.0.23` を取得し、upstream source から bproto を build する。bproto は release binary として配布されていないため、この spike では commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` を検証して build する。取得物と build 物は `.tools/` に入り、git 管理外。

`scripts/generate.sh` は canonical descriptor 生成、direct generation が失敗することの確認、前処理、bproto generate、bproto check まで行う。`scripts/check.sh` はさらに generated tree が git 管理上 clean であること、Blood check/lint/test、native binary build、round-trip binary の pass output を確認する。

## 限界と残リスク

- bproto v0.0.23 は canonical closure に混入する proto2 schema を扱えない。googleapis の現行レイアウトでは descriptor 前処理が必要。
- HTTP annotation、field behavior、OAuth scope、resource/routing metadata は generated code から使えない。Firestore emulator の protobuf wire codec には不要だが、metadata を使う codegen へ進む場合は別途扱う必要がある。
- typed `.grpc.blood` sidecar は生成していない。gRPC transport 自体は BLOOD-GATE-001/004 の spike が扱い、この gate は protobuf schema/message codec の可否に絞った。
- round-trip は bproto 生成 codec 同士の encode/decode であり、特定 client 言語や公式 emulator との互換検証ではない。
- generated `RunQueryResponse_ContinuationSelector` が upstream generator 由来の `unmarked_copy` advice を出すため、`blood-lint.json` にその 1 件だけの affine exception を置いている。
