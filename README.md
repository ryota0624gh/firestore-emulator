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
replicates `main` RPCs to every worker so each worker has the baseline. A
lazily created branch shares that immutable baseline until its first write
(coarse-grained copy-on-write), after which it is independently mutable.
Listen and aggregation RPCs remain UNIMPLEMENTED until their respective CORE
issues. Branch-control RPCs are implemented by BRANCH-002.

## Branch control API

The emulator exposes an emulator-local unary gRPC service,
`firestore.emulator.control.v1.BranchControl`; the canonical protobuf schema is
[proto/firestore/emulator/control/v1/branch_control.proto](proto/firestore/emulator/control/v1/branch_control.proto).
It supports explicit create (parent branch, fixed seed metadata, pre-registered
fault-rule metadata, idle TTL), delete, reset (re-fork from the recorded
parent), list, and runtime strict-mode configuration. In strict mode, non-main
branches that were not explicitly created are rejected with NOT_FOUND, which
makes branch ID typos fail immediately. Idle branches with a positive TTL are
discarded automatically.

A branch created from a mutable parent inherits the parent's worker affinity so
the snapshot is consistent within the process-pool architecture. The seed and
fault-rule fields are persisted as branch metadata; deterministic seed use and
fault-rule evaluation are implemented by SIM-001 and FAULT-001 respectively.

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
