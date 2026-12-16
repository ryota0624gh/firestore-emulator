# Branch control API

[README overview](../README.md) | [Seed import and frozen-main export](seed-import-export.md) | [Deterministic simulation](deterministic-simulation.md) | [Production strict profile](production-strict-profile.md)

## Branch lifecycle and strict mode

The emulator exposes an emulator-local unary gRPC service,
`firestore.emulator.control.v1.BranchControl`; the canonical protobuf schema is
[proto/firestore/emulator/control/v1/branch_control.proto](../proto/firestore/emulator/control/v1/branch_control.proto).
It supports explicit create (parent branch, fixed seed, pre-registered
fault-rule metadata, idle TTL), delete, reset (re-fork from the recorded
parent), list, runtime branch strict-mode configuration, production-profile
configuration, database-wide PITR configuration, and branch-scoped
composite-index administration. In branch strict mode, non-main branches that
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

## Worker restart consistency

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
