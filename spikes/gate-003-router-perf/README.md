# GATE-003: ルータ転送＋ワーカプールの並列性能

対象 Issue: [#4 GATE-003 ルータ転送＋ワーカプールの並列性能を測る](https://github.com/ryota0624gh/firestore-emulator/issues/4)

## 結論

**判定: PASS（単一ルータ構成で v0.1 に進められる）。SO_REUSEPORT 複数ルータ化は現時点では不要と判定する。**

32並列クライアント、512 byte payload、64,000 request の echo 相当負荷で、MoonBit router + worker pool は中央値 **82.5k req/s, p99 0.495ms**（4 workers）だった。公式 emulator の実 Firestore mixed workload は **6.23k req/s, p99 10.22ms** で、今回の spike はスループット約 **13.2倍**、p99 は約 **20.7分の1** だった。

worker 数を 1 から 4 に増やしてもスループットはほぼ 82k req/s で頭打ちになり、Unix socket direct echo (215k req/s) や TCP direct echo (137k req/s) より低い。したがって echo 転送パスでは、worker 数ではなく共通の router forwarding path が scaling 上限を作っている。ただし、絶対性能が公式 emulator の実 workload を大きく上回るため、v0.1 の実装開始を止めるほどではない。複数 router化は、実際の Firestore worker 処理を載せた後で router が bottleneck になるかを再測定してから採用可否を決める。

## 測定条件

| 項目 | 値 |
| --- | --- |
| 実行環境 | Devin VM, Linux 6.8.0-1060-aws x86_64, 8 vCPU (Intel Xeon), 32GB RAM |
| MoonBit | moon 0.1.20261207, moonc v1.0.0-rc2+ca74ebe6d |
| 公式 emulator | cloud-firestore-emulator v1.19.9, SHA-256 `72f3b8d251b8cde063dfd443d1b593784bc902257662d87a55c371241c479264` |
| Java | OpenJDK 17.0.21.1 |
| 並列クライアント | 32 |
| warmup / measured | 100 / 2,000 requests per client |
| 総測定 request 数 | 64,000 |
| payload | 512 byte |
| MoonBit 測定日時 | 2026-12-15 JST |

MoonBit 側の client は 1 process 内の 32 async client、persistent TCP connection、各 client が sequential request-response を実行する。worker 数ごとの測定は 3 回実行し、中央値を判定に使った。生データは `results/repeats/` にある。

公式 emulator 側は `scripts/bench_official.py` が emulator process を起動し、32 logical client が `grpc.aio` channel から実 Firestore RPC を実行する。operation mix は 25% `Commit` (write), 25% `GetDocument`, 25% `RunQuery(limit=5)`, 25% `DeleteDocument` で、document あたり 512 byte の string field を持つ。branch 相当の分離として client ごとに `branch-XX` collection を使う。

## 結果

### MoonBit router + worker pool（3回中央値）

| 構成 | throughput (req/s) | p50 latency | p99 latency |
| --- | ---: | ---: | ---: |
| router + 1 worker | 81,729 | 342 us | 628 us |
| router + 2 workers | 82,407 | 344 us | 569 us |
| router + 4 workers | 82,512 | 352 us | 495 us |
| router + 6 workers | 79,386 | 348 us | 1,124 us |
| router + 8 workers | 41,256 | 497 us | 2,761 us |

補助測定:

| 構成 | throughput (req/s) | p50 latency | p99 latency |
| --- | ---: | ---: | ---: |
| MoonBit TCP direct echo | 137,120 | 210 us | 503 us |
| MoonBit Unix socket direct echo | 215,294 | 135 us | 232 us |
| 公式 emulator mixed workload | 6,228 | 3,709 us | 10,225 us |

machine-readable results:

- `results/moonbit-router-w1.json` 〜 `w8.json`（初回確認）
- `results/repeats/moonbit-router-w*-r*.json`（3回測定）
- `results/moonbit-direct-echo.json`
- `results/moonbit-unix-direct-echo.json`
- `results/official-emulator.json`
- `results/cpu-w4.txt`
- `results/official-emulator-cpu.txt`

## 実装した最小構成

`main.mbt` の単一 executable を mode 付きで再実行する。

- `worker <unix-path>`: Unix domain socket を listen し、受信 byte列を decode せず echo する。
- `router <tcp-addr> <unix-path>...`: client TCP connection を accept し、connection ごとに round-robin で worker を選び、worker の Unix domain socket へ byte列を双方向 forwarding する。protobuf や Firestore message は decode しない。
- `integrated <workers> <clients> <warmup> <requests> <payload-size> <port>`: `@process.spawn` で自分自身を worker/router として再実行し、32 client benchmark を行う。
- `bench` / `bench-unix` / `bench-unix-coop` / `direct`: TCP routed echo、evented Unix direct echo、cooperative polling Unix direct echo、TCP direct echo の比較用。
- `worker-coop <unix-path>`: CORE-006 比較用に残した cooperative polling echo worker。

この spike では 32 client を 32 branch の近似とし、branch ごとの worker affinity を connection round-robinで代用した。実アーキテクチャの HTTP/2 stream multiplexing、`x-emulator-branch` metadata、protobuf framing、branch作成、worker内の直列 deterministic core は実装していない。

## スパイク中に行った仕様判断

1. **Unix domain socket FFI**。`moonbitlang/async@0.22.11` の public API には AF_UNIX socket がない。GATE-003 では socket/bind/connect/accept/read/write の最小 C FFI shim (`unix_socket.c`) を追加し、routing/worker/benchmark の application logic は MoonBitに置いた。CORE-006 以降、production寄りの evented 実装は `ipc_unix` package に分離し、この shim は `CoopUnix*` として比較用に残っている。
2. **GATE-003 当時の AF_UNIX は nonblocking + cooperative polling**。async runtime の internal event loop は module 外から import できないため、EAGAIN 時は `@async.pause()`、長時間 idle では 1ms sleep で待っていた。この polling は epoll 統合より CPUを使うため、GATE-003 の CPU利用率は上限分析の参考にとどめる。遅延・スループットはこの不利な実装を含む値である。CORE-006 の再測定結果は後述する。
3. **echo 相当の wire format**。protobuf 非 decode の router を測るゲートなので、Firestore protocol や gRPC framing は実装せず、生 byte echo とした。公式 emulator との比較は「同じ 32並列・同じ request 数・同じ nominal payload size」だが、operation semantics は同じではない。

## 分析

### worker scaling

1 worker 時点で約 82k req/s に達し、2 / 4 workers でもほぼ同じだった。worker を増やしても伸びないため、この echo workload では worker process pool 自体は bottleneck ではない。8 workers では benchmark client + router + 8 workers が 8 vCPU を超過し、p99 と throughput が悪化した。6 workers は CPU 数には収まるが、scheduler 競合のためか p99 のばらつきが大きかった。

### router bottleneck

Unix socket direct echo は 215k req/s、TCP direct echo は 137k req/s だった。router + worker は 82k req/sで頭打ちなので、追加の forwarding hop（client TCP → router → worker UDS → router → client TCP）が主要な制約になっている。4 workers の補助測定では router と各 worker がいずれもほぼ1 coreを使ったが、AF_UNIX shim が cooperative polling のため、この CPU saturation だけから本番 epoll 実装のボトルネック位置は断定できない。それでも、worker 数を変えても伸びないことと direct echo との差から、現状 spike の共通 router path が scaling 上限であることは確認できた。

### SO_REUSEPORT 判定

SO_REUSEPORT 複数ルータ化は **v0.1 では不要** と判定する。理由は次のとおり。

- 単一 router で既に 82k echo req/s、p99 0.5ms 程度であり、公式 emulator の mixed workload (6.2k req/s, p99 10.2ms) に対して十分な余裕がある。
- 現状の spike は AF_UNIX event loop 統合がなく、forwarding/copy の実装効率が先に改善すべき bottleneck である。
- 実際の Firestore worker は protobuf decode、branch state、storage、deterministic scheduling を行うため、echo worker より重い。router を複数化する前に、実 worker 載荷後の end-to-end profile を取るべきである。

採用条件としては、「実 worker を実装した後も router process が 1 core saturated で、workers 側に idle capacity があり、connection数または forwarding bytes/s が原因で p99 が悪化する」ことを次の性能ゲートで確認できた場合に SO_REUSEPORT router を入れる。

## 公式 emulator との比較上の注意

公式 emulator 測定は実 Firestore RPC を使う一方、MoonBit spike は echo であるため、比較は機能等価な性能比較ではない。用途は「router+worker の transport overhead が実用性能を阻害するか」のゲート判定であり、公式 emulator との厳密な性能 ranking ではない。

また、公式 emulator benchmark の Python `grpc.aio` client は 1 process で約 106% CPU、Java emulator は約 440% CPU を使った（`results/official-emulator-cpu.txt`）。client processも saturated に近いため、公式 emulator 単体の上限は今回の値より高い可能性がある。ただし、Java 側も複数 coreを使っており、少なくともこの 32 client mixed workload は MoonBit echo spike より重いことが分かる。

## CORE-006: evented Unix domain socket への移行測定

対象 Issue: [#23 CORE-006 Unix domain socket のevented IO基盤](https://github.com/ryota0624gh/firestore-emulator/issues/23)

### upstream 調査と採用判断

`moonbitlang/async@0.22.11` および 2026-12-15 時点の upstream main には public な AF_UNIX `listen`/`accept`/`connect` API がない。upstream には既に [moonbitlang/async#652](https://github.com/moonbitlang/async/issues/652) が open であり、必要な最小 API は `UnixListener::listen(path)`、`UnixListener::accept()`、`UnixConn::connect(path)`、evented `read`/`write`/`close` である。

一方で `moonbitlang/async/raw_fd` は public APIとして存在し、nonblocking fd の read/write を runtime event loop に登録できる。そこで本リポジトリでは `ipc_unix` package を採用した。

- connected socket: nonblocking AF_UNIX fd を `RawFd` に渡し、read/write は runtime event loop で待つ。EAGAIN cooperative polling loop はない。
- listen/accept: public API から listener readiness を待つ方法がないため、native helper thread が epoll で待ち、socketpair 経由で MoonBit task を起こす。MoonBit task は socketpair read を runtime event loop で待ち、`accept4` 自体を実行する。helper thread は application work を実行せず、polling もしない。
- connect: 通常は nonblocking `connect` が即完了する。AF_UNIX では backlog full 時の `EAGAIN` は pending connection ではないため、その場合は fresh socket を detached helper thread 内の blocking `connect` で待ち、結果を socketpair 経由で runtime event loop へ返す。helper thread は polling しない。

これは upstream に AF_UNIX API が入るまでの限定実装である。accept/connect readiness が runtime に直接登録されず helper threadを介する点は upstream API不足による残課題である。また blocking connect を待つ helper 自体は cancellation で中断できず、client task が cancel されても connect 完了/失敗まで残り得る。upstream AF_UNIX API への移行は follow-up [#27](https://github.com/ryota0624gh/firestore-emulator/issues/27) で行う。

### round-trip benchmark: evented vs cooperative polling

GATE-003 と同じ 32 clients / warmup 100 / measured 2,000 requests per client / 512 byte payload（総 64,000 requests）、3回中央値。

| Unix direct echo | throughput (req/s) | p50 latency | p99 latency |
| --- | ---: | ---: | ---: |
| evented `ipc_unix` | 153,018 | 178 us | 517 us |
| cooperative polling shim | 205,433 | 143 us | 250 us |

raw data: `results/core006-evented-unix-direct-r*.json`, `results/core006-coop-unix-direct-r*.json`。evented 化で direct echo の peak throughput は下がるが、cooperative polling を除いても 153k req/s 程度は出る。

### router/worker 再測定

GATE-003 と同条件（32 clients, 64,000 requests, 512 byte payload）では worker scaling は依然として頭打ちだった。

| 構成 | throughput (req/s) | p50 latency | p99 latency |
| --- | ---: | ---: | ---: |
| evented router + 1 worker | 56,459 | 446 us | 1,635 us |
| evented router + 2 workers | 61,240 | 467 us | 668 us |
| evented router + 4 workers | 52,800 | 545 us | 875 us |
| evented router + 4 workers, 3回中央値 | 56,722 | 494 us | 1,217 us |

CPU 補助測定（320,000 requests, `/proc` utime+stime delta, `results/core006-cpu-w4.txt`）では benchmark client 61.5%、router 96.1%、各 worker 19.3〜20.6% だった。GATE-003 の cooperative polling では router/worker がいずれも約98%だったため worker CPU は大きく下がった一方、router だけが 1 core に近い。worker数を増やしても throughput が伸びず、clientも飽和していないため、evented IO では router forwarding path が実際の bottleneck と判定できる。

evented router の throughput は cooperative polling の 82.5k req/s より低い。低下分には event wakeup や `moonbitlang/async` の successful-I/O fairness yield（[moonbitlang/async#544](https://github.com/moonbitlang/async/issues/544)）が影響し得るが、今回は要因分離していない。それでも CPU を消費する EAGAIN spin を除去した測定として、router bottleneck をより明確に示している。p99 は短時間測定で 0.7〜1.6ms 程度のばらつきがある。

## 再現手順

repository root で実行する。

```sh
export PATH="$HOME/.moon/bin:$PATH"
moon check --target native --deny-warn
moon test --target native spikes/gate-003-router-perf
spikes/gate-003-router-perf/scripts/measure.sh
```

CORE-006 の evented/cooperative 比較と router 再測定だけを行う場合:

```sh
spikes/gate-003-router-perf/scripts/measure_core006.sh
python3 spikes/gate-003-router-perf/scripts/measure_core006_cpu.py
```

`measure.sh` は official emulator jar と Python dependencies を `/tmp` に用意する。client Python を固定済み環境にする場合は `OFFICIAL_PYTHON=/path/to/python` を指定する。

CI では性能測定は実行せず、compile と Unix socket round-trip test のみ行う。性能値は実行マシン依存なので CI gate にしない。

## 未確認・残リスク

- gRPC/HTTP2 framing、`x-emulator-branch` metadata、複数 branch の同一 connection multiplexing、router から worker への frame demux/remux は未実装。echo connection affinityによる近似である。
- Firestore protobuf、storage、transaction、query、Listen、fault injection を載せた実 worker の CPU cost は未測定。
- `ipc_unix` の accept/connect readiness は upstream public API 不足のため helper thread 経由である。moonbitlang/async に AF_UNIX API が入ったら、この native bridge を削除する。upstream 要望は [moonbitlang/async#652](https://github.com/moonbitlang/async/issues/652) に既にある。
- MoonBit benchmark client は 1 processで動く。direct echo は routed echo より高く、CORE-006 の CPU delta でも client は 61.5% で saturated ではないため、router+worker側の上限測定としては十分である。ただし client scheduling 自体が latency distributionへ与える影響は分離していない。
- 測定は single VM・短時間・3回程度である。公式 emulator の値は2回で 5.4k〜6.2k req/s の範囲だった。運用環境の CPU・kernel・Java versionで値は変わる。
- SO_REUSEPORT を実装して複数 router の実測をしたわけではない。今回の判定は scaling 結果と絶対性能からの要否判断である。
