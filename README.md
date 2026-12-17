# firestore-emulator

Firestore emulator with database branches and deterministic failure simulation,
implemented in MoonBit.

Status: working implementation, pre-release. The emulator implements document
CRUD, preconditions, transforms, BatchGet, ListDocuments, Commit, optimistic
read-write/read-only transactions, StructuredQuery RunQuery, Listen/Write
streams, database branch control, deterministic simulation, fault injection,
production-strict validation, seed import/export, and Eventarc-style HTTP push
delivery with retry simulation. Aggregation queries are not implemented.
RunQuery responses are currently fully buffered before streaming, and delivery
subscriptions are not yet restored by automatic worker-restart recovery.

## Concept

Two headline features:

1. **Database branches for parallel tests.** Many test suites write to the same
   host and database name, initialize data per test, and therefore run fully
   serially. This emulator lets each test run against an isolated branch forked
   copy-on-write from a frozen `main` baseline, selected by the
   `x-emulator-branch` gRPC metadata header. Host, port, project, and database
   name stay identical for every test.
2. **Deterministic reproduction of Firestore failure modes.** Deterministic
   simulation (virtual clock, seeded randomness, operation-log replay), fault
   injection (ABORTED / UNAVAILABLE / delay / disconnect / failure immediately
   before or after commit), a production-strict mode (composite-index
   requirements, limits, optimistic transaction contention), and delivery
   integration (Eventarc-style at-least-once delivery with duplicate, reorder,
   and ack-deadline redelivery injection).

Compatibility with the official emulator is the entry ticket, not the
differentiator.

## Minimal usage

The verified end-to-end quickstart covers release-binary acquisition, startup,
seed import, a direct gRPC write with `x-emulator-branch`, and branch-isolation
checks: [Quickstart](docs/quickstart.md).

For source development, start the router and worker processes as one binary:

```sh
moon run cmd/firestore-emulator --target native -- router --listen 127.0.0.1:8080 --workers 4
```

For a reproducible baseline, import a seed when starting the emulator:

```sh
moon run cmd/firestore-emulator --target native -- \
  router --listen 127.0.0.1:8080 --seed-import examples/typed-values-seed.json
```

Use the normal server-side Firestore gRPC endpoint and select a test branch with
the `x-emulator-branch` metadata header, for example the test name. Writes to
`main` are accepted as seed data until the first non-main Firestore access;
that access freezes `main`. Each non-main branch then shares the frozen
baseline copy-on-write and can mutate independently. Writes to frozen `main`
fail with `FAILED_PRECONDITION`.

Branches can be created lazily from the header or explicitly through the
emulator-local BranchControl API. Explicit creation can fix the branch seed,
fault rules, parent branch, and idle TTL.

## Features and detailed documentation

- [Quickstart](docs/quickstart.md): binary acquisition, startup, seed import,
  direct gRPC branch write, and isolation verification.
- [Architecture, development, and current implementation details](docs/development.md):
  router/worker process-pool design, seed replication, freeze boundary,
  transactions, queries, and validation behavior.
- [Decisions](docs/decisions.md): public drop-in emulator scope, MoonBit
  single-language implementation, branch model, and determinism boundaries.
- [Branch control API](docs/branch-control-api.md): explicit branch lifecycle,
  strict branch creation, TTL, index administration, and worker-restart
  recovery semantics.
- [Seed import and frozen-main export](docs/seed-import-export.md): JSON seed
  fixtures, official emulator export import, and canonical frozen-`main`
  export.
- [Deterministic simulation](docs/deterministic-simulation.md): branch virtual
  clocks, seeded randomness, operation logs, replay, fingerprints, MVCC, and
  PITR validation.
- [Eventarc delivery](docs/eventarc-delivery.md): CloudEvents push delivery,
  virtual-time retry/backoff, ordering keys, dead letters, and deterministic
  duplicate/reorder/ack-deadline injection.
- [Production strict profile](docs/production-strict-profile.md): document
  limits, hot-document write limits, composite-index requirements, and delayed
  TTL deletion.
- [Fault injection](docs/fault-injection.md): deterministic branch-scoped
  failures, virtual delays, disconnects, and commit-boundary ambiguity.
- [RunQuery streaming design note](docs/runquery-streaming.md): why responses
  are currently fully buffered and the incremental streaming direction.
- [Feasibility gates](docs/feasibility-gates.md): architecture validation
  spikes and their current results.
- [Release checklist](docs/release-checklist.md): pre-public-release verification
  status, evidence, and explicitly unfinished items.

## Non-goals for v0.1

- Security Rules evaluation (Admin-style path bypasses rules).
- Web SDK / WebChannel.
- Aggregation queries, Enterprise edition features.
- Billing/cost visibility.

## Development

```sh
moon update
moon build --target native
moon test
```

The single binary entry point is `cmd/firestore-emulator`. Generated Firestore
protobuf code lives in `proto/firestore_v1_proto`. See
[docs/development.md](docs/development.md) for implementation details and the
regeneration procedure, and [docs/decisions.md](docs/decisions.md) for the
architectural decisions behind them. Operating rules for coding agents are in
[AGENTS.md](AGENTS.md).
