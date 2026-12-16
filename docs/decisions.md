# Decisions (2026-12-15)

[README overview](../README.md) | [Architecture and implementation details](development.md)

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
