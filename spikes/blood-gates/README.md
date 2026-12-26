# Blood gates: branch 並列性能と並行モデル

対象 Issue: [#122 BLOOD-GATE-003 branch並列性能と並行モデルを測る](https://github.com/ryota0624gh/firestore-emulator/issues/122)

## 結論

**判定: PASS。Blood の `std.tasks.PoolTasks` / `par_map` は独立 branch の状態遷移を OS スレッドで並列実行でき、Blood 置き換え時に MoonBit 版のような branch 並列化専用ワーカプロセスプールは不要と判定する。**

8 vCPU 環境で、8 branch の同時書き込みは中央値 **33.35M writes/s**、平均 **7.21 cores** を使った。16 branch では **36.98M writes/s**、**7.41 cores** だった。branch 数を pool width (`8`) より増やしても throughput が大きく落ちないため、branch 並列性は Blood の in-process task pool で確保できる。

ただし、この spike は protobuf decode、gRPC transport、永続化を持たない CPU-bound な branch state transition の測定である。実 emulator の network/storage path まで同じ構成でよいかは、後続の Blood protobuf/gRPC gate の結果に依存する。

## 実装した最小構成

- `core.blood`
  - `BranchState` と `WriteOp` を定義する。
  - `apply_write(state, op)` は `needs {}` の純関数で、仮想時計と乱数を `WriteOp.effect` として受け取る。時計・乱数・ファイル・ネットワークの service には直接触れない。
  - `deterministic_effect(seed, sequence)` は benchmark 用の決定的な effect 入力を作る。実 emulator ではこの境界を branch virtual clock / seeded randomness provider に差し替える形を想定する。
  - write 処理は Firestore write validation/storage cost の近似として、整数 mixing を `rounds_per_write` 回実行する。
- `main.blood`
  - `main` で `std.tasks.PoolTasks` を provide し、branch workload ごとの `run_branch_workload` を `std.tasks.par_map` で実行する。
  - pool width、wall time、throughput、checksum を JSON で出力する。
- `core_tests.blood`
  - 固定した仮想時計・乱数を注入した `apply_write` の exact checksum を確認する。
  - 同一入力 workload の determinism と、parallel map の branch ordering/result を確認する。

## 測定条件

| 項目 | 値 |
| --- | --- |
| 実行環境 | Devin VM, Linux 6.8.0-1060-aws x86_64 |
| CPU | 8 vCPU (Intel Xeon, 1 thread/core, 8 cores/socket) |
| memory | 31 GiB |
| Blood | 0.0.23 (#304e45c1, store vintage #ce5d0f30) |
| build | `blood build blood_gates.main`（release / optimized build） |
| total writes per run | 8,000,000（branch 数で均等分割） |
| rounds per write | 64 |
| branch 数 | 1, 2, 4, 8, 16, 32 |
| 繰り返し | 3 回、中央値 |
| 測定日時 | 2026-12-26 UTC |

`wall_ns` は Blood program 内で measured parallel section だけを計測した。core utilization は GNU time の user+system CPU seconds を elapsed seconds で割り、`average_cores_used` として raw result に記録した。測定前に別 process で short warmup を実行し、process 内でも small parallel warmup で task poolを初期化している。

## 結果

| branches | median throughput (writes/s) | median wall | median cores used | speedup vs 1 branch |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 4,578,831 | 1747.2 ms | 1.00 | 1.00x |
| 2 | 7,326,392 | 1091.9 ms | 1.96 | 1.60x |
| 4 | 13,891,930 | 575.9 ms | 3.44 | 3.03x |
| 8 | 33,352,194 | 239.9 ms | 7.21 | 7.28x |
| 16 | 36,982,163 | 216.3 ms | 7.41 | 8.08x |
| 32 | 28,267,711 | 283.0 ms | 6.72 | 6.17x |

raw data:

- `results/summary.json`
- `results/branch-b*-r*.json`
- `results/branch-b*-r*.time`

単回実行には cloud VM 由来と思われるばらつきがある。例えば 1 branch は 3.95M〜5.58M writes/s、8 branch は 23.08M〜38.88M writes/s だった。このため speedup は参考値であり、16 branch で 1 branch median baseline に対して 8x を少し超えるのは superlinear な言語効果ではなく、baseline 側の変動を含む測定誤差として扱う。

## 並行モデルの所見

Blood 0.0.23 の concurrency guide と signature 上、`std.tasks.PoolTasks` は OS threads 上の work-stealing poolで、`width()` は利用可能 CPU parallelism を返す。今回の環境では JSON output の `task_width` が常に 8 だった。`par_map` は input を pool width 向けの run に分割し、calling thread も自分の share を実行する。`fork`/`scope` を直接書かなくても、branch workload 単位の並列化は `par_map` で足りる。

測定でも、branch 数に応じて平均 core 使用が 1.00 → 1.96 → 3.44 → 7.21 と増えた。32 branch でも 6.72 cores を使えており、Blood task が単一スレッドの cooperative fiber に留まるわけではないことを確認した。

32 branch の throughput が 16 branch より下がった原因は、今回の `par_map` が静的分割であり、OS scheduling による tail が出やすいことと、cloud VM の short-run variance が考えられる。Blood には work-stealing する `par_map_dynamic` もある。実 emulator の branch workload が不均等なら、静的 `par_map` だけでなく `par_map_dynamic` または explicit worker shard を比較する余地がある。ただし、今回の gate が問う「並列に出るか」には静的手法でも十分肯定できた。

## 純関数コア + effect 境界の判定

**判定: 書ける。**

`apply_write` は `needs {}` でコンパイルされ、仮想時計 (`virtual_clock_ns`) と乱数 (`random_draw`) を `EffectFrame` として入力に持つ。したがって branch state transition 自体は deterministic replay しやすい純関数に保てる。wall clock、seeded randomness、network、storage、operation log などの effect は、branch runner の境界で `EffectFrame` や immutable input に変換して渡す設計にできる。

`core_tests.blood` の "pure branch transition accepts injected clock and randomness" は固定値 `(clock=42, random=99)` に対する exact checksum を確認する。また、同一 workload を 2 回実行した checksum一致を確認している。これは最小実証であり、実 emulator の operation log / replay format までは実装していない。

## MoonBit router + worker pool との関係

既存 MoonBit spike では、evented router + 4 workers の echo forwarding が 56.7k req/s 程度で、router がほぼ 1 core、各 worker が約 0.2 core という結果だった。つまり MoonBit版では process boundary と forwarding path が bottleneck になり得る。

Blood では少なくとも branch state transition の CPU parallelism は in-process task poolで得られるため、並列化のためだけに worker process pool と Unix socket forwarding を再現する必要はない。Blood 置き換えでも network entrypoint や gRPC dispatch 層は必要だが、それは branch parallelism のための worker process pool とは分けて設計できる。

## 再現手順

```sh
cd spikes/blood-gates
./scripts/check.sh
./scripts/measure.py
```

`check.sh` は `blood check`、`blood lint`、`blood test`、release binary build を実行する。`measure.py` は raw JSON/time output と `results/summary.json` を再生成する。性能値は実行マシン依存なので CI gate にしない。

## 未確認・残リスク

- Firestore protobuf、gRPC/HTTP2、metadata、storage、transaction、Listen、fault injection を載せた実 workload は未測定。
- `par_map` の静的分割と `par_map_dynamic` の比較は未実施。branch ごとの処理時間が大きく偏る場合は要検討。
- 今回の effect 境界は deterministic input による最小実証であり、実 emulator の operation log replay、PITR、seed export/import との統合は未実装。
- 測定は単一 VM・短時間・3 回である。特に 1 branch baseline の変動が speedup 計算に効くため、 throughput と core utilization の中央値を主な判定材料にした。
