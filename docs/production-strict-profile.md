# Production strict profile

[README overview](../README.md) | [Branch control API](branch-control-api.md) | [Deterministic simulation](deterministic-simulation.md)

## Profile selection

Firestore behavior is controlled by the runtime production profile. The
default `compat` profile keeps the permissive emulator behavior; `strict`
enforces production-oriented constraints and delays. The router can start in a
profile with `--production-profile compat|strict`, and tests can switch it at
runtime through the BranchControl unary endpoints `SetProductionProfile` and
`GetProductionProfile` using profiles `"compat"` or `"strict"`. Runtime
switches are broadcast to workers before the control RPC succeeds.

## Strict behavior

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
- TTL deletion is delayed instead of immediate. TTL cleanup is driven only by
  explicit branch-scoped TTL policies configured through BranchControl
  (`SetTtlPolicy`, `DeleteTtlPolicy`, `GetTtlPolicy`, and `ListTtlPolicies`).
  A policy names the terminal collection ID and a timestamp field path, which
  may be nested (for example `metadata.expiresAt`). Expired documents are
  removed only after the documented 24 hour production upper bound has elapsed
  on the branch virtual clock. Documents without the configured timestamp
  field, or with a non-timestamp value there, are ignored; there is no
  implicit top-level `ttl` convention.

## Determinism and scope

Both profile switching and enforcement are deterministic. Composite-index
build state is branch-scoped and copied with branch baselines. The production
profile is separate from BranchControl's branch strict mode, which controls
whether lazy non-main branches may be created.
