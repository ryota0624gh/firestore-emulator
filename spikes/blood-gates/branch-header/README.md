# Blood branch header gate

対象 Issue: [#123 BLOOD-GATE-004 Bloodクライアントでbranchヘッダ分離を確認する](https://github.com/ryota0624gh/firestore-emulator/issues/123)

## 結論

**判定: PASS。`x-emulator-branch` metadata を server 側で読み、branch 名を key にした状態へ unary RPC を routing する最小構成は Blood で組める。**

2026-12-26 に Ubuntu x86_64、Blood 0.0.23、Clang 18 で、branch ヘッダ付き `branch-a` / `branch-b` とヘッダなし request が互いに独立した値を読めることを確認した。

## Implementation

`main.blood` は BLOOD-GATE-001 の h2c loopback server/client 構成を元に、最小の unary API を持つ server を立てる。

- `/emulator.v1.BranchGate/Write`: request metadata `x-emulator-branch` を読み、その branch の state slot に request payload を保存する。ヘッダなしは `main` として扱う。
- `/emulator.v1.BranchGate/Read`: 同じ branch 解決規則で state slot を読み、保存済み payload または空 payloadを返す。

client は同じ server に対して次を順に検証する。

1. `branch-a` は初期状態では空
2. `branch-a` に `alpha` を書くと `branch-a` からだけ読める
3. `branch-b` からは `alpha` が見えない
4. `branch-b` に `beta` を書いても `branch-a` は `alpha` のまま
5. ヘッダなし request は初期状態では空
6. ヘッダなし request に `main-value` を書いても `branch-a` / `branch-b` の値は変わらない

`package.lock` は Blood `v0.0.23` の `pkg/grpc` / `pkg/http` を upstream commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` に固定する。

## Result

```text
BLOOD_CC=/usr/bin/clang-18 blood check
ok: check

BLOOD_CC=/usr/bin/clang-18 blood lint
ok: 0 lint findings

BLOOD_CC=/usr/bin/clang-18 blood test
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0

BLOOD_CC=/usr/bin/clang-18 blood build -o /tmp/blood-branch-header
ok: built blood_branch_header.main -> /tmp/blood-branch-header

BLOOD_CC=/usr/bin/clang-18 blood run
blood branch header gate: pass
```

再現手順:

```sh
cd spikes/blood-gates/branch-header
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CC=/usr/bin/clang-18  # Clang 16+ なら path は環境に合わせる
blood check
blood lint
blood test
blood build -o /tmp/blood-branch-header
blood run
```

## 限界

- この spike は branch 分離の最小構成を確認するもので、Firestore protobuf、document model、transaction、query、Listen には触れない。
- 検証は同一 h2c connection 上の複数 unary RPC で行った。複数 TCP connection 間で branch state を共有する server 全体の state ownership 設計は、この gate の結論には必要ないが、実装へ進む前に決める必要がある。
- `pkg/grpc` の event-driven server streaming の制約は [#124](https://github.com/ryota0624gh/firestore-emulator/issues/124) で扱う。branch 分離の可否とは独立した残リスクである。

## Out of scope

- worker pool、branch 並列性能、deterministic replay
- Firestore API 互換性や特定 client 言語との互換検証
- TLS。BLOOD-GATE-001 と同じく h2c loopback のみ
