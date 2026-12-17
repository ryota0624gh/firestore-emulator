# Deterministic simulation

[README overview](../README.md) | [Seed import and frozen-main export](seed-import-export.md) | [Fault injection](fault-injection.md) | [Eventarc delivery](eventarc-delivery.md) | [Production strict profile](production-strict-profile.md)

## Virtual clock and seeded randomness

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

## Operation log recording

Unary Firestore RPCs (including reads, because they advance virtual time and
fault randomness), normalized Write-stream messages, branch-scoped index-admin
RPCs, virtual-clock advances, and `ConfigureDelivery` subscription input are
recorded per branch in a length-prefixed `FSELOG03` operation log. Listen
streams are worker-local notification subscriptions and are not journaled.
BranchControl lifecycle and production-profile operations are control-plane
operations and are not recorded in that per-branch log. `GetDeliveryState` and
`ProcessDelivery` are delivery control-plane observation/trigger paths and are
not journaled. `SetPitrConfig` is also database-wide control-plane
state, but every accepted enable/disable transition is journaled as a
`SetPitrConfig` entry in every existing branch operation log. The entry does
not consume virtual time; it is a branch-local replay barrier. The ordering
specification is linearizability at execution boundaries: when a data-plane
operation finishes before `SetPitrConfig` starts, the transition is journaled
after it; when `SetPitrConfig` succeeds before a data-plane operation starts,
the transition is journaled before it. Overlapping control and data operations
have no additional client-visible ordering, but the router serializes their
actual execution and journals that same order. A branch created or reset while
PITR is already enabled starts its
journal with the same enable transition, so the log is self-contained even when
no client-visible transition happens after that branch is created. Branch RPC
execution is serialized so the log order is the state mutation order even when
query encoding yields inside the worker event loop; independent branches can
still interleave. Internal debug unary paths `GetOperationLog`,
`ReplayOperationLog`, and `GetBranchState` expose recording, replay, and a
deterministic state fingerprint as opaque binary payloads. The fingerprint
includes the branch's current earliest-version-time equivalent.

While the router lives it also shadows each non-main branch journal. Worker
IPC emits the executed operation entry before the corresponding response, and
the router appends it before forwarding that response. This router-side shadow
journal is the input used for automatic worker-restart recovery described in
[Branch control API](branch-control-api.md). It is authoritative only for
operations whose outcome frame entered the router; operations lost before that
boundary are not replayed even if they committed in the crashed worker.

## Baseline binding and fingerprints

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

## Portable replay

Portable replay across process restarts for a main-baseline branch is: seed
every worker from the original seed file (or from a frozen-`main` export whose
re-imported baseline fingerprint matches), send the saved `FSELOG03` bytes to
`ReplayOperationLog` on the same non-main branch, then compare `GetBranchState`.
Because `ConfigureDelivery` is journal input, portable replay also reconstructs
subscriptions plus delivery queues, attempt history, deterministic `record://`
results, and dead letters produced by journaled operations, without manually
configuring subscriptions again.
Automatic worker-restart recovery deliberately differs. It suppresses delivery
side effects while replaying journaled operations, reconstructs only the
deterministic subscription/enqueue inputs, and then merges the router's newest
post-RPC delivery checkpoint. That checkpoint restores queue positions, retry
backoff deadlines, attempt history, dead letters, duplicate flags, and delivery
randomness without re-executing checkpointed external HTTP pushes. Journal
entries missing from the checkpoint are crash-boundary/live-tail operations and
remain pending for at-least-once delivery. The checkpoint is router-local
recovery state, unlike portable `FSELOG03` replay, and does not survive a router
restart. Mutable-main recovery applies the same journal on every replica, but
only the primary worker installs delivery subscriptions and restores the
checkpoint. The detailed semantics are documented in
[Eventarc delivery](eventarc-delivery.md).
State fingerprints canonicalize document map ordering recursively, so seed
export/import does not make fingerprints depend on protobuf map insertion
order. Mutable-parent logs carry the worker-state snapshot needed for replay.
Router-owned shadow journals use those snapshots to recover children after a
worker restart without depending on later parent writes, but restoring
BranchControl registry metadata across a router restart remains control-plane
follow-up work. PITR transition entries are part of both portable branch logs
and router-owned shadow journals, so replay reconstructs the same retention
compaction and earliest-version-time gate without relying on the process-wide
current configuration. Replaying `main` itself remains out of scope.
Exact restart fingerprint equality is specified for file/imported seed
baselines; arbitrary pre-freeze SDK writes may have equivalent logical document
contents after export/import, but export cannot preserve their server
timestamps and revision metadata. The official export format likewise cannot
carry emulator-local composite-index definitions created on mutable main;
preserving those across export/import is follow-up issue #63.

## PITR, MVCC retention, and transaction metadata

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
control RPC succeeds. The router holds the affected branch registry locks and
the main baseline lock while broadcasting, making each transition a barrier at
data-plane execution boundaries; the same serialized entry is appended to
branch shadow journals and to the main seed journal used for replication
recovery. Worker IPC carries the current value only to initialize a fresh
worker before branch state exists. Once a branch exists, explicit transition
journal entries are authoritative and runtime metadata does not rewrite them.
MVCC history is compacted to the one-hour or seven-day retention window
selected at each write, preserving the boundary snapshot needed at the oldest
valid read time.
Stored document values are immutable, so branch, MVCC, and transaction
snapshots share them structurally instead of deep-copying document contents.
Closed transaction metadata is removed immediately, and at most 128 abandoned
active transactions are retained per branch; the oldest excess transaction is
invalidated deterministically.
