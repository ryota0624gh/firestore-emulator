# Release checklist

[README overview](../README.md) | [Decisions](decisions.md) | [Quickstart](quickstart.md)

This checklist consolidates the verification performed for making the
repository public and creating the first release. [#109 RELEASE-005](https://github.com/ryota0624gh/firestore-emulator/issues/109)
completed on 2026-12-17: the repository is public and the [`v0.1.0` GitHub Release](https://github.com/ryota0624gh/firestore-emulator/releases/tag/v0.1.0)
is published. The checklist is retained as the release status record and as a
template for later releases.

Status legend:

- **Done**: verified for `v0.1.0`; no further action is needed unless the
  corresponding implementation changes.
- **Follow-up**: tracked non-blocking work after the first public release.

## Release verification status

| Area | Status | Verification | Remaining action |
| --- | --- | --- | --- |
| License | Done | Root `LICENSE` is Apache License 2.0 and matches `license = "Apache-2.0"` in `moon.mod`. The licensing decision is recorded in [Decisions](decisions.md). | None. |
| Versioning and platform policy | Done | Semantic Versioning, `vX.Y.Z` tags, the initial `v0.1.0` version, archive names without a leading `v` in the version component, archive layout, checksum manifest, and supported targets (`linux-x86_64` and `linux-arm64`) are recorded in [Decisions](decisions.md). `moon.mod` is `0.1.0`. | None. |
| README status | Done | [README](../README.md) states the implementation is at initial public release `v0.1.0`, lists implemented features, and discloses the current aggregation and RunQuery buffering limitations. | Keep the status accurate when those limitations change. |
| Documentation consistency | Done | Detailed documentation is linked from the README. Quickstart, seed import/export, branch control, deterministic simulation, Eventarc delivery, strict profile, fault injection, architecture, feasibility gates, and release policy use the current single-binary router/worker implementation. Release documentation uses the same archive naming as the published assets. | None. |
| Quickstart | Done | RELEASE-003 verified startup, seed import, direct gRPC branch write, and branch isolation using the documented release archive layout. The published `v0.1.0` Linux x86_64 archive matches the [Quickstart](quickstart.md) download command and passes `SHA256SUMS` verification. | None. |
| Binary artifacts | Done | Manual workflow run [50043159687](https://github.com/ryota0624gh/firestore-emulator/actions/runs/50043159687) succeeded for `linux-x86_64` and `linux-arm64`. Each matrix job startup-smoke-tested its packaged archive. The combined `firestore-emulator-release` artifact contained both `.tar.gz` files and `SHA256SUMS`; download inspection confirmed the archive layout and checksum manifest. The published `v0.1.0` GitHub Release contains `firestore-emulator-0.1.0-linux-x86_64.tar.gz`, `firestore-emulator-0.1.0-linux-arm64.tar.gz`, and `SHA256SUMS`. | None. |
| Release publishing path | Done | `.github/workflows/release-binaries.yml` creates or updates GitHub Releases assets only for a pushed `v*` tag. The original `v0.1.0` tag run built and startup-smoke-tested both Linux targets, but its assemble/publish job was canceled because the then-included macOS job could not start; #116 subsequently removed the macOS target, so later tag runs use the verified Linux-only matrix. The published `v0.1.0` assets are present and checksum-verified. | None for v0.1.0. Validate the next tag run end to end when it is created. |
| `spikes/` disposition | Done | `spikes/` is retained as small historical feasibility-gate evidence, not as a supported product surface. `spikes/moon.mod` keeps it outside the production workspace, so root build and test commands do not include spike packages. This is documented in [Development](development.md), and results are indexed in [Feasibility gates](feasibility-gates.md). | None. |
| `examples/` disposition | Done | Examples are small fixtures with documented consumers: `typed-values-seed.json` for seed import/quickstart-style startup, `restart-replay-seed.json` for restart/replay CI, `fault-injection-ci.json` for fault-injection CI, and `official-export-fixture/` for official-export import coverage. The only binary data is the intentional small protobuf export fixture; no credentials are present. | None. |
| Tracking issue | Done | [#1](https://github.com/ryota0624gh/firestore-emulator/issues/1) reflects the closed initial plan and release issues, with open follow-up limited to non-blocking post-release work. | Keep it current as follow-up issues close. |
| Known functional limitations | Done | Aggregation queries are intentionally unimplemented and RunQuery responses are fully buffered. Both are documented in README/design docs. Delivery subscriptions, queues, retry state, and dead letters are restored by automatic worker-restart recovery while the router lives. The `v0.1.0` release notes disclose the accepted known limitations and the `0.x` breaking-change policy. | None. |
| Internal implementation follow-up | Follow-up | [#27](https://github.com/ryota0624gh/firestore-emulator/issues/27) tracks replacing the Unix-domain socket helper-thread workaround when upstream MoonBit exposes the required API. It does not change the supported external behavior. | Keep it visible as follow-up work. |
| Repository visibility and actual release | Done | The repository is public. The immutable `v0.1.0` tag and GitHub Release exist, and the release assets are downloadable. | None. |

## Explicit unfinished items

1. [#27](https://github.com/ryota0624gh/firestore-emulator/issues/27): upstream
   AF_UNIX API migration. This is non-blocking internal maintainability work.

No other release-blocking items are currently tracked.
