# firestore-emulator

Firestore emulator with database branches and deterministic failure simulation,
implemented in MoonBit.

Status: core foundation. The repository has a MoonBit native build, tests,
CI, and a single-binary entry point with router/worker mode selection. The
Firestore API implementation is tracked in the CORE/BRANCH issues.

## Concept

Two headline features:

1. **Database branches for parallel tests.** Many test suites write to the
   same host and database name, initialize data per test, and therefore run
   fully serially. This emulator lets each test run against an isolated
   branch forked copy-on-write from a frozen `main` baseline, selected by the
   `x-emulator-branch` gRPC metadata header. Host, port, project, and
   database name stay identical for every test.
2. **Deterministic reproduction of Firestore failure modes.**
   Deterministic simulation (virtual clock, seeded randomness, operation-log
   replay), fault injection (ABORTED / UNAVAILABLE / delay / disconnect /
   failure immediately before or after commit), a production-strict mode
   (composite-index requirements, limits, optimistic transaction contention),
   and delivery integration (Eventarc-style at-least-once delivery with
   duplicate, reorder, and ack-deadline redelivery injection).

Compatibility with the official emulator is the entry ticket, not the
differentiator.

## Decisions (2026-12-15)

- Generic, publishable drop-in emulator (not framework-specific).
- First client path: server-side gRPC (Admin-style), with branch selection
  via gRPC metadata. Verifying compatibility with any specific client
  language is not the tool's responsibility.
- Implementation language: **MoonBit, single language**. Parallelism comes
  from a process pool, not threads (MoonBit's async runtime is
  single-threaded; branch-level parallelism is a core requirement).
- Architecture: one binary with router and worker modes.
  - Router: terminates gRPC via moonrpc, reads `x-emulator-branch`, forwards
    protobuf bytes without decoding to the assigned worker.
  - Workers: the binary re-executes itself, one worker per CPU core. Each
    worker is a single-threaded deterministic core serving its assigned
    branches serially. Branch-to-worker affinity is fixed at creation.
  - Router scaling path if needed: SO_REUSEPORT router processes with
    deterministic branch-to-worker hashing.
- Branches:
  - `main` is seed-only. Seed is loaded (SDK writes and/or file import),
    then frozen; writes to frozen `main` are errors.
  - Branch creation: both lazy (first use of a header value forks from the
    frozen `main` snapshot) and explicit via a control API (parent branch,
    fixed seed, fault rules, TTL). A strict mode can require explicit
    creation.
  - Virtual clock, seed, fault rules, listener delivery, and Eventarc
    delivery are scoped per branch.
  - No merge or promotion; branches are disposable.
- Determinism scope is per branch. Branches are independent, so workers run
  in parallel without breaking per-branch replay.

## Development

```sh
moon update
moon build --target native
moon test
```

The single binary entry point is `cmd/firestore-emulator`:

```sh
moon run cmd/firestore-emulator --target native -- router
moon run cmd/firestore-emulator --target native -- router --listen 127.0.0.1:8080 --workers 4
```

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
replay flow.

The freeze boundary is defined in the router's completed-RPC order. A main
seed transaction whose Commit completes before the boundary is included in the
baseline; a Commit ordered after the boundary is rejected with
FAILED_PRECONDITION even if its BeginTransaction completed before the boundary.
A lazily created branch waits for already accepted seed replication, then
shares that immutable baseline until its first write (coarse-grained
copy-on-write), after which it is independently mutable. Explicit branch
creation uses the same boundary. Listen and Write streaming RPCs are
implemented by LISTEN-001. For a main Write stream that is already open when
the boundary is reached, later stream messages are rejected with
FAILED_PRECONDITION; Listen target lifecycle messages do not mutate documents
or consume the simulation clock and are not seed replication operations.
Aggregation RPCs remain UNIMPLEMENTED until their respective CORE issues.
Branch-control RPCs are implemented by BRANCH-002.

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

RunQuery constraint validation mirrors the official Firestore emulator
v1.22.0 for array-contains and negative-filter combinations. In particular,
`ARRAY_CONTAINS` and `ARRAY_CONTAINS_ANY` are both array-contains clauses for
the single-clause limit, OR branches are evaluated as separate query
alternatives, and `NOT_IN` cannot be combined with `IN`,
`ARRAY_CONTAINS_ANY`, `OR`, or another negative filter. Query responses are
still fully materialized before IPC delivery; the rationale and the incremental
streaming design direction are recorded in
[docs/runquery-streaming.md](docs/runquery-streaming.md).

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
the production-oriented optimistic concurrency decision from CORE-005: the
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

## Branch control API

The emulator exposes an emulator-local unary gRPC service,
`firestore.emulator.control.v1.BranchControl`; the canonical protobuf schema is
[proto/firestore/emulator/control/v1/branch_control.proto](proto/firestore/emulator/control/v1/branch_control.proto).
It supports explicit create (parent branch, fixed seed, pre-registered
fault-rule metadata, idle TTL), delete, reset (re-fork from the recorded
parent), list, runtime branch strict-mode configuration, production-profile
configuration, database-wide PITR configuration, and branch-scoped
composite-index administration. In branch strict mode, non-main branches that
were not explicitly created are rejected
with NOT_FOUND, which makes branch ID typos fail immediately. Idle branches
with a positive TTL are discarded automatically.

`CreateIndex`, `DeleteIndex`, and `ListIndexes` differ from the lifecycle
RPCs: they are proxied to the branch selected by the `x-emulator-branch`
metadata header. An index definition contains a collection ID, collection or
collection-group scope, and ordered fields (`ascending`, `descending`, or
`array_contains`). The emulator assigns a canonical opaque name from that
exact definition. Creating the same definition again is idempotent and does
not restart its build. Index creation and deletion consume one millisecond of
the branch virtual clock so their ordering is reproducible; new indexes become
ready after five virtual seconds. Index definitions and build readiness are
copied with branch baselines, restored by branch reset, encoded in canonical
state fingerprints, and replayed because index-admin operations are recorded
in branch operation logs. Branch inheritance is an emulator-local copy
operation, so creating or resetting a branch copies index definitions but
starts a fresh deterministic five-second build on the child branch clock. This
avoids depending on unrelated parent-clock advances during replay. Main
accepts index writes only before it is frozen;
those writes are replicated to every worker like main seed writes.

For strict-query matching, the normalized field order is equality-like fields
(`==`, `IN`, `IS_NAN`, and `IS_NULL`) in lexical order, then the
array-contains field, then the effective non-`__name__` ordering including
implicit inequality ordering. A missing-index error embeds the canonical shape
so tests can pass the same fields to `CreateIndex`; matching is exact and does
not yet model broader production index coverage.

A branch created from a mutable parent inherits the parent's worker affinity so
the snapshot is consistent within the process-pool architecture. A positive
seed initializes that branch's deterministic random generator; the proto3 zero
default means derivation from the branch ID. Positive seeds must fit the
current 31-bit generator.

`CreateBranch.fault_rules` is a repeated structured `FaultRule` message whose
fields mirror the FAULT-001 JSON object schema. `probability` is a
`google.protobuf.DoubleValue` because proto3 needs to distinguish an omitted
value (the JSON default, `1.0`) from an explicit zero. The rules are owned by
the created branch rather than inherited by later children: they are evaluated
only while executing that branch. Their optional `branch` selector must be
empty, `"*"`, or the owning branch ID; a contradictory selector is rejected
with INVALID_ARGUMENT. Reset re-applies the recorded rules and resets their hit
counters and probability stream. Delete and idle-TTL expiration discard both
rules and counters; recreating the branch installs the newly supplied rules
with fresh counters.

### Worker restart consistency

Workers hold branch document state only in memory. When the supervisor restarts
a worker, the router does not guess whether operations in flight during the
crash committed. Every registered branch whose fixed affinity names that
worker is explicitly invalidated; the same guard applies to lazily created
branches because silently re-forking them would discard writes. The router
retains the branch registry entries, their parent/seed/fault-rule/TTL metadata,
and their fixed worker affinity.

An RPC already in flight during the kill can fail with UNAVAILABLE or a closed
worker connection; its outcome is not reapplied. After the replacement worker
starts, branch-scoped data operations, index administration, virtual-clock
operations, and operation-log/state debug operations on an invalidated branch
fail with FAILED_PRECONDITION until the branch is reset or deleted and
recreated. The stateless debug echo path remains available so tests can verify
that affinity did not move.

Control operations keep the following meanings after a worker restart.
Router-owned control operations are serialized so registry updates do not
interleave with each other:

- `ListBranches` is router-registry state and continues to return the retained
  branch metadata. It does not imply that the worker-local document state is
  still valid.
- `ResetBranch` is the recovery operation. It first restores the replicated
  main baseline when needed, then re-forks from the recorded parent and
  redistributes the recorded seed and fault rules with fresh hit counters. If
  a mutable parent is itself invalidated, the parent must be reset first;
  resetting the child before its parent is rejected with FAILED_PRECONDITION.
- `DeleteBranch` discards the registry entry, TTL state, and fixed affinity
  even when the worker-local state is already gone. After deletion the branch
  ID can be created again.
- `CreateBranch` for an invalidated existing branch still returns
  ALREADY_EXISTS. Creating a different branch, or recreating a deleted one, is
  valid when its parent is valid; an invalidated non-main parent is rejected.

## Seed import and frozen-main export

The router accepts `--seed-import <file-or-directory>`. The file is validated
once in the router and then loaded deterministically by every worker before the
worker starts serving, so all workers have the same initial `main` baseline:

```sh
moon run cmd/firestore-emulator --target native -- \
  router --listen 127.0.0.1:8080 --seed-import examples/import001-seed.json
```

Two input shapes are supported:

- an emulator-local JSON fixture;
- an official emulator export directory containing
  `firestore_export/firestore_export.overall_export_metadata`, or a direct path
  to a `.overall_export_metadata` file.

The official reader/writer implements the Datastore-v3 EntityProto payloads in
LevelDB log framing used by the Firestore emulator export format, including the
overall/kind metadata files and `firebase-export-metadata.json`. Firestore
values outside the Firestore data model (Datastore namespaces, numeric IDs, and
unknown property meanings) are rejected instead of being silently changed.
Official exports store timestamps at microsecond precision; finer nanosecond
fractions are rounded down when exporting, matching the export format.

JSON fixture version 1 has a top-level `project`, optional `database`
(defaulting to `(default)`), and a `documents` array. Seed documents are a set
and are imported in canonical document-name order rather than fixture order, so
their revision metadata remains reproducible across export/import. Each
document uses either `path` relative to
`projects/<project>/databases/<database>/documents/` or a full resource `name`,
plus a `fields` object. Plain JSON values map to Firestore null, boolean,
integer/double number, string, array, and map values. Integers outside the
exactly representable JSON-number range and intentional doubles can be forced
with tagged objects. Typed values use:

```json
{
  "version": 1,
  "project": "e2e",
  "database": "(default)",
  "documents": [
    {
      "path": "items/imported",
      "fields": {
        "score": 42,
        "ratio": { "$double": "1.25" },
        "preciseInt": { "$integer": "9223372036854775807" },
        "when": { "$timestamp": { "seconds": "1700000000", "nanos": 123456000 } },
        "location": { "$geoPoint": { "latitude": 35.681236, "longitude": 139.767125 } },
        "owner": { "$reference": "users/owner" },
        "payload": { "$bytes": "AAEC/w==" }
      }
    }
  ]
}
```

`$timestamp.seconds` may be a JSON number or decimal string; `nanos` must be in
`[0, 999999999]`. `$reference` accepts either a document path relative to the
fixture project/database or a full `projects/.../documents/...` resource name.
`$bytes` is standard base64. `$integer` and `$double` accept numbers or decimal
strings. `examples/import001-official-export` is a small synthetic export
captured from the official emulator and is used by CI as an import oracle.

Frozen `main` can be exported through the emulator-local unary debug path
`/firestore.emulator.Debug/ExportMain`. Its request payload is a UTF-8 output
directory path and its response payload is a short text summary. The output is a
canonical firebase-tools-shaped export directory. Export is deliberately
available only after `main` is frozen, whether freezing happened implicitly or
through explicit BranchControl creation. `create_time` and
`update_time` metadata are not part of the export format, so documents exported
and re-imported receive fresh deterministic virtual-clock timestamps.

ExportMain also writes the emulator-local sidecar
`firestore_export/firestore-emulator-indexes.json` without changing the official
export payload files. Version 1 of that JSON sidecar records the export virtual
time plus each composite index's canonical name, collection/scope, ordered field
modes, and ready virtual time in canonical name order. Seed import reads the
sidecar either from an export directory or beside a directly supplied
`.overall_export_metadata` file. A missing sidecar remains valid for existing
official exports; malformed JSON, an unsupported kind/version, invalid index
definitions, duplicate entries, or names that do not match their canonical
definitions fail the import explicitly. Because the official export does not
carry the main virtual clock, imported build state is normalized onto the fresh
baseline clock: an index already READY at export is ready immediately, while a
BUILDING index keeps only its remaining build duration. Branch inheritance
still restarts a deterministic five-second build on the child branch clock, so
canonical baseline fingerprints and operation-log replay depend on the portable
index definitions rather than the parent-side absolute ready timestamp.

## Deterministic simulation

Each branch owns a virtual clock starting at a fixed epoch. Every Firestore RPC
executed through the worker consumes exactly 1 ms of that clock, so document
`create_time` / `update_time`, server-timestamp transforms, commit times, query
and BatchGet `read_time` values are reproducible rather than wall-clock based.
Internal unary debug path `/firestore.emulator.Debug/AdvanceVirtualClock`
accepts an 8-byte big-endian millisecond delta and advances the branch clock;
it is an emulator control surface, not a Firestore protobuf API. Real time is
still used for client deadlines and process supervision.

Branch randomness is derived from the branch ID by default, so using the test
name as the branch ID is the reproduction key. An explicitly created branch can
override that initial seed through BranchControl. Auto-generated document IDs
are 20-character alphanumeric IDs drawn from that seeded generator.

Mutating Firestore RPCs, branch-scoped index-admin RPCs, and virtual-clock
advances are recorded per branch in a length-prefixed `FSELOG03` operation
log. BranchControl lifecycle, production-profile, and PITR operations are
control-plane operations and are not recorded in that per-branch log;
replay/restart fidelity for PITR transitions is follow-up issue #72. Branch
RPC execution is serialized so the log order is the state mutation order even
when query encoding yields inside the worker event loop; independent branches
can still interleave. Internal debug unary paths `GetOperationLog`,
`ReplayOperationLog`, and `GetBranchState` expose recording, replay, and a
deterministic state fingerprint as opaque binary payloads.

`FSELOG03` binds the operation sequence to a baseline kind and a versioned
baseline fingerprint. A `main` baseline uses the canonical `FSEBASE01`
fingerprint: document names, Firestore field values, server timestamps,
revision history, auto-ID state, and composite-index state in sorted order. It
is validated against the current frozen `main` state and is not embedded in
the log. A mutable-parent baseline embeds the exact explicit-create/reset-time
parent snapshot as `FSEBRB02`; its `v1e` fingerprint is a digest of those exact
snapshot bytes. Replay decodes that snapshot, validates its fingerprint, and
therefore does not observe later parent writes. The snapshot preserves protobuf
map insertion order so replayed read responses remain byte-identical, while
state fingerprints continue to compare logical map contents canonically.
`ReplayOperationLog` rejects a log with `INVALID_ARGUMENT` when the required
and actual baseline fingerprints do not match, when a mutable-parent snapshot
is missing, or when an invalid main baseline embeds a snapshot. Legacy
`FSELOG02` bytes are still decodable as main-baseline logs; legacy `FSELOG01`
bytes are rejected explicitly because they have no baseline binding.

Portable replay across process restarts for a main-baseline branch is: seed
every worker from the original seed file (or from a frozen-`main` export whose
re-imported baseline fingerprint matches), send the saved `FSELOG03` bytes to
`ReplayOperationLog` on the same non-main branch, then compare `GetBranchState`.
State fingerprints canonicalize document map ordering recursively, so seed
export/import does not make fingerprints depend on protobuf map insertion
order. Mutable-parent logs carry the worker-state snapshot needed for replay,
but restoring BranchControl registry metadata across a router restart remains
control-plane follow-up work. Replaying `main` itself remains out of scope.
Exact restart fingerprint equality is specified for file/imported seed
baselines; arbitrary pre-freeze SDK writes may have equivalent logical document
contents after export/import, but export cannot preserve their server
timestamps and revision metadata. The official export format likewise cannot
carry emulator-local composite-index definitions created on mutable main;
preserving those across export/import is follow-up issue #63.

`read_time` validation is controlled by the database-wide BranchControl
`SetPitrConfig` / `GetPitrConfig` runtime configuration. PITR is disabled by
default. With PITR disabled, timestamps must be microsecond-aligned, not in
the branch virtual clock's future, and within the past hour. With PITR
enabled, timestamps must additionally be whole-minute timestamps, must not
precede the earliest-version-time equivalent, and are accepted up to seven
days in the past. The emulator records that earliest version on each branch's
virtual clock when the enabled configuration reaches the worker because
branch virtual clocks are the deterministic time base; branches created or
reset while PITR is already enabled use their initial branch clock as the
earliest version. Runtime switches are broadcast to workers before the
control RPC succeeds, and worker IPC also carries the current value so
restarted workers apply it before replay or serving. MVCC history is
compacted to the currently selected one-hour or seven-day retention window
while preserving the boundary snapshot needed at the oldest valid read time.
Stored document values are immutable, so branch, MVCC, and transaction
snapshots share them structurally instead of deep-copying document contents.
Closed transaction metadata is removed immediately, and at most 128 abandoned
active transactions are retained per branch; the oldest excess transaction is
invalidated deterministically.

## Production strict profile

Firestore behavior is controlled by the runtime production profile. The
default `compat` profile keeps the permissive emulator behavior; `strict`
enforces production-oriented constraints and delays. The router can start in a
profile with `--production-profile compat|strict`, and tests can switch it at
runtime through the BranchControl unary endpoints `SetProductionProfile` and
`GetProductionProfile` using profiles `"compat"` or `"strict"`. Runtime
switches are broadcast to workers before the control RPC succeeds.

In `strict` profile:

- encoded document sizes over 1 MiB are rejected with
  `RESOURCE_EXHAUSTED`; production document-name, field-name, reserved-field,
  and 20-level nesting constraints are rejected with `INVALID_ARGUMENT`;
- more than five writes to the same document within one virtual second are
  rejected with `RESOURCE_EXHAUSTED`. The exact production burst allowance is
  not public, so this is a deterministic emulator-local approximation of the
  documented hot-document sustained-write limit;
- queries whose shape cannot be served by the emulator-local automatic
  single-field index model require an explicit branch-scoped index. Equality
  on multiple fields without array-contains, range, or ordering uses the
  modeled single-field index merge and does not require one. A range on one
  field, one array-contains clause, or one order-by field also does not
  require one. Combining array-contains/range/ordering components with other
  indexed fields, ordering by multiple fields, or applying any field
  constraint/ordering in a collection-group query does require one. OR
  branches are conservatively combined into one required shape rather than
  planned as independent production query alternatives. Strict queries never
  create indexes on demand: a missing exact normalized shape fails with
  `FAILED_PRECONDITION`, a created index fails while BUILDING, and the query
  succeeds once five virtual seconds have elapsed. The exact-shape rule is an
  intentional emulator-local simplification, not a complete reproduction of
  Firestore index-plan coverage;
- TTL deletion is delayed instead of immediate. The emulator-local convention
  is a top-level `ttl` timestamp field; expired documents are removed only
  after the documented 24 hour production upper bound has elapsed on the
  branch virtual clock.

Both profile switching and enforcement are deterministic. Composite-index
build state is branch-scoped and copied with branch baselines. The production
profile is separate from BranchControl's branch strict mode, which controls
whether lazy non-main branches may be created.

## Fault injection

The router accepts `--fault-scenario <file>` and loads the same JSON scenario
in every worker before serving RPCs:

```sh
moon run cmd/firestore-emulator --target native -- \
  router --listen 127.0.0.1:8080 --fault-scenario fault-scenario.json
```

`examples/fault001-ci.json` is the scenario used by the CI smoke test.
Scenario shape:

```json
{
  "rules": [
    {
      "branch": "test-create-user",
      "rpc": "Commit",
      "collection": "users",
      "documentPath": "users/alice",
      "first": 4,
      "every": 2,
      "probability": 0.5,
      "action": "failAfterCommit",
      "delayMs": 25,
      "message": "commit response lost"
    }
  ]
}
```

All selectors are optional and empty or `"*"` means wildcard. `branch` is the
`x-emulator-branch` value. `rpc` accepts either a short RPC name such as
`GetDocument` or the full gRPC path. `collection` matches a collection ID;
`documentPath` matches either a full Firestore resource name or its relative
`collection/document` suffix. Scenario-file rules are evaluated in file order,
then rules pre-registered through CreateBranch are evaluated in CreateBranch
order; the first triggered rule wins. Specified conditions are conjunctive:
`first` limits the number of matching invocations, `every` fires on each k-th
matching invocation, and `probability` is a seeded branch-local draw in
`[0, 1]`. Hit counters and probability draws are reset and reproduced by
operation-log replay, using the branch rules currently registered for that
branch. Like scenario files, those rules are deterministic execution input
rather than part of the serialized operation log.

Actions are `aborted`, `unavailable`, `deadlineExceeded`, `virtualDelay`,
`disconnect`, `failBeforeCommit`, and `failAfterCommit`. `delayMs` is virtual
clock time, not wall-clock latency, and is added after the normal 1 ms RPC
clock tick; it can be combined with another action.
`failBeforeCommit` returns `ABORTED` before mutation, while `failAfterCommit`
applies a successful commit and then returns `UNAVAILABLE`. `disconnect` closes
the client connection without a gRPC status.

## Feasibility gates (before committing to the architecture)

1. moonrpc can push Listen stream messages triggered by other clients'
   writes (custom driver if built-in handler shapes do not fit).
   **Passed** by GATE-001 with a custom driver; see
   [spikes/gate-001-moonrpc-listen](spikes/gate-001-moonrpc-listen/README.md).
2. `google.firestore.v1` protobuf definitions generate usable MoonBit code
   (oneof, map, wrapper types), e.g. via protoc-gen-mbt.
   Result: [GATE-002 passed](spikes/gate-002-protobuf/README.md).
3. Router forwarding + worker pool throughput under 32 parallel branches
   (mixed CRUD/query, p99 latency), compared with the official emulator.
4. A MoonBit client connects over plaintext gRPC and branch selection via
   metadata header works end to end.
   Result: [GATE-004 passed](spikes/gate-004-moonbit-client/README.md).

## Non-goals for v0.1

- Security Rules evaluation (Admin-style path bypasses rules).
- Web SDK / WebChannel.
- Aggregation queries, Enterprise edition features.
- Billing/cost visibility.
