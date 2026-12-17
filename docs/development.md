# Development

[README overview](../README.md) | [Decisions](decisions.md) | [Branch control API](branch-control-api.md) | [Deterministic simulation](deterministic-simulation.md)

## Build and test

```sh
moon update
moon build --target native
moon test
```

## Firestore protobuf generation

The generated MoonBit protobuf module lives in `proto/firestore_v1_proto` and
is a workspace member. It is generated code; do not edit or reformat it by
hand. Regenerate it with the pinned toolchain and inputs:

```sh
scripts/setup-firestore-proto-tools.sh
scripts/generate-firestore-proto.sh
scripts/check-firestore-proto.sh
```

`check-firestore-proto.sh` regenerates the module into a temporary directory
and compares it with the committed output.

The single binary entry point is `cmd/firestore-emulator`:

```sh
moon run cmd/firestore-emulator --target native -- router
moon run cmd/firestore-emulator --target native -- router --listen 127.0.0.1:8080 --workers 4
```


## Package layout

The emulator implementation lives under `emulator/` and is split by transport
and lifecycle boundaries:

- `emulator/ipc`: Unix-domain IPC framing and worker process helpers.
- `emulator/launch`: command-line launch configuration.
- `emulator/branch`: branch-to-worker affinity.
- `emulator/router`: router/worker process orchestration and RPC proxying.
- `emulator/store`: worker-local document storage plus the control-plane
  implementation for branch lifecycle, deterministic simulation, fault
  injection, seed import/export, strict profile, and listen/write streams.
- `emulator/delivery`: Eventarc-style CloudEvents encoding, local HTTP push,
  deterministic delivery fault injection, retry, ordering, and dead letters.
- `tests/smoke`: end-to-end smoke clients and their whitebox test helpers.
  This test-only package is not part of the production executable.
- `proto/firestore_v1_proto`: generated Firestore protobuf module.
- `spikes`: historical feasibility-gate artifacts. `spikes/moon.mod` makes
  the directory a separate module outside the production workspace, so the
  root build and test commands do not include spike packages.

Package dependencies are one-way: `emulator/router` depends on the lower
implementation packages, while `emulator/store` depends on `emulator/ipc` and
must not depend on `emulator/router`. The production executable in
`cmd/firestore-emulator` composes `emulator/launch`, `emulator/router`, and
`emulator/store`. The separate test utility in
`tests/firestore-emulator-smoke` composes `tests/smoke`.

## Router and worker architecture

The router terminates plaintext gRPC with moonrpc, selects a fixed worker for
each `x-emulator-branch` value, and forwards opaque protobuf message bytes over
Unix domain sockets with length-prefixed framing. Workers are re-executions of
the same binary and are restarted after abnormal exits. Firestore document
dispatch for document CRUD, preconditions, update masks, transforms, BatchGet,
ListDocuments, Commit, optimistic read-write/read-only transactions, and
StructuredQuery RunQuery are implemented in the worker. Seed writes to `main`
are accepted until the first non-main Firestore access, which freezes `main`;
later `main` writes fail with FAILED_PRECONDITION. While seeding, the router
replicates completed unary `main` Firestore RPCs, normalized `main` Write
stream messages, and main virtual-clock advances to every worker so each
worker has the baseline. The router is the sequencing authority: it journals
an accepted main operation before dispatch, serializes journal order with a
router-local lock, and requires byte-identical worker outcomes before
responding. Before branch materialization and after failure recovery it also
compares canonical replicated main state. A crashed or diverged replica is not
rolled back locally; instead every worker is rebuilt from its captured
post-import baseline by replaying the authoritative journal, then verified
before the client response or first branch use proceeds. If recovery cannot
complete, the RPC fails with UNAVAILABLE. The journal is
router-memory state, so worker restarts are covered while the router lives;
router-process restart recovery remains the seed export/import plus operation
replay flow. Non-main branch operations are likewise shadow-journaled through
worker IPC outcome frames and replayed onto replacement workers as described
in [Branch control API](branch-control-api.md). Primary workers also emit
router-memory delivery checkpoints after each RPC so worker-restart
recovery can restore Eventarc queue, retry, and dead-letter state without
replaying checkpointed external pushes; see
[Eventarc delivery](eventarc-delivery.md).

## Freeze boundary and branch materialization

The freeze boundary is defined in the router's completed-RPC order. A main
seed transaction whose Commit completes before the boundary is included in the
baseline; a Commit ordered after the boundary is rejected with
FAILED_PRECONDITION even if its BeginTransaction completed before the boundary.
A lazily created branch waits for already accepted seed replication, then
shares that immutable baseline until its first write (coarse-grained
copy-on-write), after which it is independently mutable. Explicit branch
creation uses the same boundary. Listen and Write streaming RPCs use the
branch-aware worker path. For a main Write stream that is already open when
the boundary is reached, later stream messages are rejected with
FAILED_PRECONDITION; Listen target lifecycle messages do not mutate documents
or consume the simulation clock and are not seed replication operations.
Aggregation RPCs currently return UNIMPLEMENTED. Branch-control RPCs use the
emulator-local control service documented in the branch control API.

## Timestamp precision

Document-field Timestamp values written through CreateDocument, UpdateDocument,
Commit writes, transforms, and seed import are truncated to microsecond
precision, recursively inside arrays and maps, matching the official emulator.
Write fields and array transform operands are normalized before transform
evaluation, so repeating an arrayUnion or issuing an arrayRemove with the
original sub-microsecond operand behaves the same as using the truncated value.
Query filter and cursor operands intentionally keep their original nanosecond
precision rather than being normalized. Document `create_time` / `update_time`
metadata comes from the branch virtual clock at millisecond precision and is
therefore already microsecond-aligned; `Precondition.update_time` must be
microsecond-aligned and is compared exactly with that metadata.

## Query validation and consistency

RunQuery constraint validation mirrors the official Firestore emulator
v1.22.0 for array-contains and negative-filter combinations. In particular,
`ARRAY_CONTAINS` and `ARRAY_CONTAINS_ANY` are both array-contains clauses for
the single-clause limit, OR branches are evaluated as separate query
alternatives, and `NOT_IN` cannot be combined with `IN`,
`ARRAY_CONTAINS_ANY`, `OR`, or another negative filter. Query responses are
still fully materialized before IPC delivery; the rationale and the incremental
streaming design direction are recorded in
[RunQuery streaming design note](runquery-streaming.md).

RunQuery supports the `read_time`, `transaction`, and `new_transaction`
consistency selectors. `read_time` reads the branch MVCC history at the
requested microsecond-aligned timestamp. Transactional queries read the
transaction snapshot and report the transaction snapshot time as response
`read_time`; `new_transaction` starts a transaction (defaulting to read-only)
and returns it in a leading transaction-only response. Query conflict tracking
uses the query's result-relevant ordered scan window rather than the entire
collection scan. Collection membership, filters, order-key presence, and
`startAt`/`endAt` cursor bounds define that window. Documents returned by the
query are tracked as ordinary document reads. In addition, a full positive
`limit` page validates the ordered prefix through the end of the returned page,
including rows skipped by `offset`, because inserts, deletes, or ordering-key
changes in that prefix can change the page. Writes that remain wholly after
that boundary in every retained revision do not conflict. A short page, a
query without `limit`, and a zero `limit` conservatively validate the whole
cursor/filter window because the end boundary is absent or not semantically
useful. This is still a deterministic emulator-local optimistic-concurrency
approximation: it validates the retained post-snapshot MVCC revisions, uses
snapshot/current endpoints as a fallback when retention compaction has
discarded old history, and does not attempt to reproduce production Firestore's internal predicate
locking granularity. The official emulator v1.22.0 serializes conflicting
transactions in a lock-like manner, so it is not a precise oracle for this
production-style optimistic phantom boundary.

## Read-write transactions

Read-write transactions use a first-read snapshot rather than a
BeginTransaction snapshot. BeginTransaction allocates the token, and the first
transactional GetDocument, BatchGetDocuments, ListDocuments, or RunQuery
materializes the branch snapshot at that read. A write committed after Begin
but before the first read is visible; a write committed after the first read
is invisible to later reads in the same transaction. Conflict tracking moves
to the first-read revision when the snapshot is materialized. A transaction
that performs no reads keeps its Begin revision, so blind write-write
conflicts still abort. The official emulator v1.22.0 additionally shows
pessimistic lock-like behavior after the first read, while this emulator keeps
the production-oriented optimistic concurrency decision: the
outside write succeeds and the conflicting transaction fails at Commit with
ABORTED. Production documentation describes serializable isolation by commit
time. The first-read snapshot is the emulator's implementation of that rule
for raw transactions: optimistic validation rejects changes to read documents
and query shapes before Commit, so a successful transaction's first-read
contents are the versions still current at its logical commit position; it is
not a BeginTransaction snapshot. Transactional ListDocuments treats the scanned
collection shape as read and conservatively ignores page boundaries and ordering
for phantom conflict detection: a post-snapshot create, update, or delete that
could affect that scanned shape aborts Commit. BatchGetDocuments and
GetDocument track their explicitly requested document names, including missing
reads. BatchGetDocuments response `read_time` is the requested timestamp for a
direct `read_time` read and the transaction snapshot time for a transactional
read; strong reads use the RPC's virtual-clock time.
