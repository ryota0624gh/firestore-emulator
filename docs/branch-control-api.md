# Branch control API

[README overview](../README.md) | [Seed import and frozen-main export](seed-import-export.md) | [Deterministic simulation](deterministic-simulation.md) | [Production strict profile](production-strict-profile.md)

## Branch lifecycle and strict mode

The emulator exposes an emulator-local unary gRPC service,
`firestore.emulator.control.v1.BranchControl`; the canonical protobuf schema is
[proto/firestore/emulator/control/v1/branch_control.proto](../proto/firestore/emulator/control/v1/branch_control.proto).
It supports explicit create (parent branch, fixed seed, pre-registered
fault-rule metadata, idle TTL), delete, reset (re-fork from the recorded
parent), list, runtime branch strict-mode configuration, production-profile
configuration, database-wide PITR configuration, branch-scoped
composite-index administration, and branch-scoped TTL policy administration.
In branch strict mode, non-main branches that
were not explicitly created are rejected
with NOT_FOUND, which makes branch ID typos fail immediately. Idle branches
with a positive TTL are discarded automatically.

## Composite index administration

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

## TTL policy administration

`SetTtlPolicy`, `DeleteTtlPolicy`, `GetTtlPolicy`, and `ListTtlPolicies` are
proxied to the branch selected by the `x-emulator-branch` metadata header in
the same way as index-admin RPCs. A policy names the terminal collection ID
and a timestamp field path; nested document fields use dot-separated field
paths. `collection_id` must be a valid collection ID, `field_path` must be a
valid query field path, and `__name__` cannot be a TTL field. Setting an
existing collection ID replaces its field path, deleting a missing policy
returns NOT_FOUND, and list results are in canonical collection-ID order.
Policy creation and deletion consume one millisecond of the branch virtual
clock so their ordering is reproducible. Policies are copied with branch
baselines, restored by branch reset, encoded in canonical state fingerprints,
and replayed because TTL-admin operations are recorded in branch operation
logs. Main accepts TTL writes only before it is frozen; those writes are
replicated to every worker like main seed writes. Policies only take effect
in the strict production profile, where expired documents are removed after
the deterministic delayed-cleanup bound described in
[Production strict profile](production-strict-profile.md).

## Strict query index matching

For strict-query matching, the normalized field order is equality-like fields
(`==`, `IN`, `IS_NAN`, and `IS_NULL`) in lexical order, then the
array-contains field, then the effective non-`__name__` ordering including
implicit inequality ordering. A missing-index error embeds the canonical shape
so tests can pass the same fields to `CreateIndex`; matching is exact and does
not yet model broader production index coverage.

## Parent affinity and seeds

A branch created from a mutable parent inherits the parent's worker affinity so
the snapshot is consistent within the process-pool architecture. A positive
seed initializes that branch's deterministic random generator; the proto3 zero
default means derivation from the branch ID. Positive seeds must fit the
current 31-bit generator.

## Branch-scoped fault rules

`CreateBranch.fault_rules` is a repeated structured `FaultRule` message whose
fields mirror the fault-injection JSON object schema. `probability` is a
`google.protobuf.DoubleValue` because proto3 needs to distinguish an omitted
value (the JSON default, `1.0`) from an explicit zero. The rules are owned by
the created branch rather than inherited by later children: they are evaluated
only while executing that branch. Their optional `branch` selector must be
empty, `"*"`, or the owning branch ID; a contradictory selector is rejected
with INVALID_ARGUMENT. Reset re-applies the recorded rules and resets their hit
counters and probability stream. Delete and idle-TTL expiration discard both
rules and counters; recreating the branch installs the newly supplied rules
with fresh counters.

## Worker restart consistency

Workers hold branch document state only in memory, but the router keeps a
per-branch shadow operation journal while it lives. The journal starts from the
exact branch baseline captured by explicit creation, lazy materialization, or
reset. Workers emit a journal frame after executing an operation and before
emitting that operation's response. The router appends the frame before
forwarding the response, so every operation that receives a response is
covered. If the worker crashes after the journal frame reaches the router but
before the client receives the response, the operation is still replayed. If
the crash happens before that frame reaches the router, the operation is
discarded even when it committed inside the doomed worker; the client observes
UNAVAILABLE or a closed connection and must treat the result as unknown. The
`crashAfterCommit` fault action deterministically exercises that discarded
in-flight case.

When the supervisor restarts a worker, the router keeps the branch registry,
fixed worker affinity, parent/seed/fault-rule/TTL metadata, and shadow journal.
The next branch-scoped data operation, index-admin operation, TTL-admin
operation, virtual-clock operation, Listen stream, or operation-log/state
debug operation first reinstalls the metadata on the replacement worker and
replays the shadow journal. Successful-response operations, deterministic
virtual-clock state, seeded randomness, fault-rule counters, delivery
subscription input, and mutable-parent baseline snapshots are therefore
restored automatically. Delivery subscriptions are journaled deterministic
input rather than a separate router registry. Recovery suppresses delivery side
effects while replaying historical entries, reconstructs the deterministic
enqueue sequence, and then merges the router's newest post-RPC delivery
checkpoint. Checkpointed acked and dead-lettered messages are not pushed again;
pending messages keep their virtual backoff due times, attempt counts, and
history. Crash-boundary journal entries missing from that checkpoint remain
pending so they are delivered at least once. The stateless debug echo path
remains available without waiting for replay.
Shadow journals and delivery checkpoints are router-memory state;
router-process restart recovery is still the seed export/import plus explicit
operation replay flow.

Control operations keep the following meanings after a worker restart.
Router-owned control operations are serialized with each other and with
in-flight data operations for the affected branch, so registry and journal
updates do not interleave. `SetPitrConfig` is additionally serialized with
branch registration, every non-main branch data lock, and the replicated-main
baseline lock. A successful enable/disable transition is therefore a barrier:
it is journaled after already accepted operations and before later operations
in branch shadow journals and in the main seed journal. Worker-side
create/reset/delete operations are idempotent and retried across transient
worker IPC loss. If reset or delete still cannot be confirmed, the router marks
the worker-local branch state untrusted and a later data operation rolls it
back from the pre-control shadow journal; an unconfirmed create is not
registered at all:

- `ListBranches` is router-registry state and continues to return branch
  metadata independent of worker-local replay progress.
- `ResetBranch` has priority over automatic recovery. A successful reset
  replaces the shadow journal with a fresh empty journal captured at the reset
  baseline. If the reset outcome is lost before success is returned, recovery
  uses the pre-reset journal instead. Resetting a child of a mutable parent
  first restores that parent automatically and then uses its recovered current
  state.
- `DeleteBranch` discards the registry entry, TTL state, fixed affinity, and
  shadow journal even when the worker-local state is already gone. After
  deletion the branch ID can be created again; recreation starts a new empty
  journal rather than resurrecting the deleted one.
- `CreateBranch` for an existing branch still returns ALREADY_EXISTS, including
  while its worker state is being recovered. Creating a branch from a mutable
  parent first restores that parent automatically; creating a different or
  deleted branch is otherwise valid when its parent exists.

Branch data operations and lifecycle control operations use a router-local
per-branch serialization boundary. A long-lived Write stream can therefore
delay reset, deletion, or another data operation on that branch until the
stream closes; independent branches are unaffected.
