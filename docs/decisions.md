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

## Release and distribution policy (2026-12-17)

- License: **Apache License 2.0**. The repository root contains the full
  `LICENSE`, matching the existing `license = "Apache-2.0"` declaration in
  `moon.mod`. Apache-2.0 keeps adoption simple while providing an explicit
  patent grant; the emulator, documentation, and release binaries use the
  same license.
- Versioning follows [Semantic Versioning](https://semver.org/). The first
  public release is `v0.1.0`; Git tags use the `vX.Y.Z` form while
  `moon.mod` stores `X.Y.Z` without the leading `v`. Tags are created only
  from verified `main` commits and are immutable once pushed. During the
  `0.x` series, minor releases may contain breaking changes, which must be
  called out in release notes; patch releases are for backwards-compatible
  fixes.
- GitHub Releases are the canonical binary distribution channel. Each
  release contains platform-specific `.tar.gz` archives plus a SHA-256
  checksum manifest. The release workflow also uploads the same files as
  GitHub Actions artifacts so manual runs can be inspected before tagging,
  but Actions artifacts are a short-lived validation/debug channel rather
  than the supported distribution mechanism.
- Release archive names use `firestore-emulator-X.Y.Z-<target>.tar.gz` and
  the checksum manifest is `SHA256SUMS`. The archive version omits the
  leading `v` used by Git tags, matching both `moon.mod` and the published
  `v0.1.0` assets. Release automation may receive the Git tag as input, but
  normalizes it by stripping that leading `v` before naming artifacts. Each
  archive extracts to a directory of the same base name containing the
  executable as `firestore-emulator`, plus `LICENSE` and `README.md`. The
  quickstart depends on that stable layout, so release automation must
  preserve it unless the quickstart is updated in the same change.
- Initial release targets are `linux-x86_64` and `linux-arm64`. macOS is not
  a release target; Windows is not a release target because router/worker IPC
  currently uses Unix domain sockets. musl and additional platforms are out
  of scope until they have the same automated build and startup validation.
- Build each target on a matching native GitHub Actions runner (currently
  `ubuntu-24.04` for Linux x64 and `ubuntu-24.04-arm` for Linux arm64) and
  run at least a startup smoke check on that runner. MoonBit native
  cross-compilation is possible through the global `MOON_CC`/`MOON_AR`
  mechanism, but the upstream documentation describes it as best-effort;
  cross builds use generated C, omit host-only prebuilt runtime objects,
  and cannot run native tests for a different OS. Cross-compilation is
  therefore not the primary release build path and must not be used to add
  an unverified supported target.
