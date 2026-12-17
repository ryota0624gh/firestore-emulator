# Release checklist

[README overview](../README.md) | [Decisions](decisions.md) | [Quickstart](quickstart.md)

This checklist consolidates the verification needed before making the
repository public and creating the first release. It does not perform either
operation; the final user-approved execution is tracked in
[#109 RELEASE-005](https://github.com/ryota0624gh/firestore-emulator/issues/109).

Status legend:

- **Done**: verified for the current `main`; no further action is needed unless
  the corresponding implementation changes.
- **Ready**: the automation or procedure exists, but the intentionally deferred
  release operation has not run yet.
- **Pending**: must be completed or explicitly accepted before the first
  public release.

## Pre-release verification

| Area | Status | Verification | Remaining action |
| --- | --- | --- | --- |
| License | Done | Root `LICENSE` is Apache License 2.0 and matches `license = "Apache-2.0"` in `moon.mod`. The licensing decision is recorded in [Decisions](decisions.md). | None. |
| Versioning and platform policy | Done | Semantic Versioning, `vX.Y.Z` tags, the initial `v0.1.0` version, archive layout, checksum manifest, and supported targets (`linux-x86_64`, `linux-arm64`, `macos-arm64`) are recorded in [Decisions](decisions.md). `moon.mod` is `0.1.0`. | None. |
| README status | Done | [README](../README.md) states the implementation is pre-release, lists implemented features, and discloses the current aggregation, RunQuery buffering, and delivery recovery limitations. | Keep the status accurate when those limitations change. |
| Documentation consistency | Done | Detailed documentation is linked from the README. Quickstart, seed import/export, branch control, deterministic simulation, Eventarc delivery, strict profile, fault injection, architecture, feasibility gates, and release policy use the current single-binary router/worker implementation. | None for pre-release documentation. |
| Quickstart | Done for the validated package layout | RELEASE-003 verified startup, seed import, direct gRPC branch write, and branch isolation using the documented release archive layout. [Quickstart](quickstart.md) also gives the source-build fallback until the first release asset exists. | Verify the real GitHub Releases download URL in #109 after tagging. |
| Binary artifacts | Done | Manual workflow run [49947652011](https://github.com/ryota0624gh/firestore-emulator/actions/runs/49947652011) succeeded for `linux-x86_64`, `linux-arm64`, and `macos-arm64`. Each matrix job startup-smoke-tested its packaged archive. The combined `firestore-emulator-release` artifact contains all three `.tar.gz` files and `SHA256SUMS`; download inspection confirmed the archive layout and checksum manifest. | None. |
| Release publishing path | Ready | `.github/workflows/release-binaries.yml` creates or updates GitHub Releases assets only for a pushed `v*` tag. No release tag has been pushed. | Execute and verify as part of #109. |
| `spikes/` disposition | Done | `spikes/` is retained as small historical feasibility-gate evidence, not as a supported product surface. `spikes/moon.mod` keeps it outside the production workspace, so root build and test commands do not include spike packages. This is documented in [Development](development.md), and results are indexed in [Feasibility gates](feasibility-gates.md). | None. |
| `examples/` disposition | Done | Examples are small fixtures with documented consumers: `typed-values-seed.json` for seed import/quickstart-style startup, `restart-replay-seed.json` for restart/replay CI, `fault-injection-ci.json` for fault-injection CI, and `official-export-fixture/` for official-export import coverage. The only binary data is the intentional small protobuf export fixture; no credentials are present. | None. |
| Tracking issue | Done | [#1](https://github.com/ryota0624gh/firestore-emulator/issues/1) now reflects the closed initial plan, release issue status, and open follow-ups. | Update it again when #97 and #109 complete. |
| Known functional limitations | Pending acceptance | Aggregation queries are intentionally unimplemented, RunQuery responses are fully buffered, and delivery subscriptions are not restored by automatic worker-restart recovery. The first two are documented in README/design docs; the recovery gap is tracked in [#99](https://github.com/ryota0624gh/firestore-emulator/issues/99). | In #109, either fix #99 first or explicitly accept it in the release notes. |
| Internal implementation follow-up | Pending acceptance | [#27](https://github.com/ryota0624gh/firestore-emulator/issues/27) tracks replacing the Unix-domain socket helper-thread workaround when upstream MoonBit exposes the required API. It does not change the supported external behavior. | No release blocker; keep it visible as follow-up work. |
| Repository visibility and actual release | Pending | The repository is still private and no `v0.1.0` tag or GitHub Release has been created. | Execute only after user approval in #109. |

## Explicit unfinished items

1. [#109 RELEASE-005](https://github.com/ryota0624gh/firestore-emulator/issues/109):
   public visibility, immutable `v0.1.0` tag creation, real GitHub Releases
   asset verification, release notes, and final quickstart download validation.
   This is the required final operation and is intentionally outside RELEASE-004.
2. [#99](https://github.com/ryota0624gh/firestore-emulator/issues/99): delivery
   subscription worker-restart recovery. This may remain unfixed for `v0.1.0`
   only if the user accepts it as a documented known limitation in the release
   notes.
3. [#27](https://github.com/ryota0624gh/firestore-emulator/issues/27): upstream
   AF_UNIX API migration. This is non-blocking internal maintainability work.

No additional untracked release gaps were found while preparing this checklist.
