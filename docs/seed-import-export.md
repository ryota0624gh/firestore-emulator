# Seed import and frozen-main export

[README overview](../README.md) | [Branch control API](branch-control-api.md) | [Deterministic simulation](deterministic-simulation.md)

## Seed import

The router accepts `--seed-import <file-or-directory>`. The file is validated
once in the router and then loaded deterministically by every worker before the
worker starts serving, so all workers have the same initial `main` baseline:

```sh
moon run cmd/firestore-emulator --target native -- \
  router --listen 127.0.0.1:8080 --seed-import examples/typed-values-seed.json
```

Two input shapes are supported:

- an emulator-local JSON fixture;
- an official emulator export directory containing
  `firestore_export/firestore_export.overall_export_metadata`, or a direct path
  to a `.overall_export_metadata` file.

The official reader/writer implements the Datastore-v3 EntityProto payloads in
LevelDB log framing used by the Firestore emulator export format, including the
overall/kind metadata files and `firebase-export-metadata.json`. Firestore
values outside the Firestore data model (Datastore namespaces, numeric IDs, and
unknown property meanings) are rejected instead of being silently changed.
Official exports store timestamps at microsecond precision; finer nanosecond
fractions are rounded down when exporting, matching the export format.

## JSON fixture version 1

JSON fixture version 1 has a top-level `project`, optional `database`
(defaulting to `(default)`), and a `documents` array. Seed documents are a set
and are imported in canonical document-name order rather than fixture order, so
their revision metadata remains reproducible across export/import. Each
document uses either `path` relative to
`projects/<project>/databases/<database>/documents/` or a full resource `name`,
plus a `fields` object. Plain JSON values map to Firestore null, boolean,
integer/double number, string, array, and map values. Integers outside the
exactly representable JSON-number range and intentional doubles can be forced
with tagged objects. Typed values use:

```json
{
  "version": 1,
  "project": "e2e",
  "database": "(default)",
  "documents": [
    {
      "path": "items/imported",
      "fields": {
        "score": 42,
        "ratio": { "$double": "1.25" },
        "preciseInt": { "$integer": "9223372036854775807" },
        "when": { "$timestamp": { "seconds": "1700000000", "nanos": 123456000 } },
        "location": { "$geoPoint": { "latitude": 35.681236, "longitude": 139.767125 } },
        "owner": { "$reference": "users/owner" },
        "payload": { "$bytes": "AAEC/w==" }
      }
    }
  ]
}
```

`$timestamp.seconds` may be a JSON number or decimal string; `nanos` must be in
`[0, 999999999]`. `$reference` accepts either a document path relative to the
fixture project/database or a full `projects/.../documents/...` resource name.
`$bytes` is standard base64. `$integer` and `$double` accept numbers or decimal
strings. `examples/official-export-fixture` is a small synthetic export
captured from the official emulator and is used by CI as an import oracle.

## Frozen-main export

Frozen `main` can be exported through the emulator-local unary debug path
`/firestore.emulator.Debug/ExportMain`. Its request payload is a UTF-8 output
directory path and its response payload is a short text summary. The output is a
canonical firebase-tools-shaped export directory. Export is deliberately
available only after `main` is frozen, whether freezing happened implicitly or
through explicit BranchControl creation. `create_time` and
`update_time` metadata are not part of the export format, so documents exported
and re-imported receive fresh deterministic virtual-clock timestamps.

## Composite-index export sidecar

ExportMain also writes the emulator-local sidecar
`firestore_export/firestore-emulator-indexes.json` without changing the official
export payload files. Version 1 of that JSON sidecar records the export virtual
time plus each composite index's canonical name, collection/scope, ordered field
modes, and ready virtual time in canonical name order. Seed import reads the
sidecar either from an export directory or beside a directly supplied
`.overall_export_metadata` file. A missing sidecar remains valid for existing
official exports; malformed JSON, an unsupported kind/version, invalid index
definitions, duplicate entries, or names that do not match their canonical
definitions fail the import explicitly. Because the official export does not
carry the main virtual clock, imported build state is normalized onto the fresh
baseline clock: an index already READY at export is ready immediately, while a
BUILDING index keeps only its remaining build duration. Branch inheritance
still restarts a deterministic five-second build on the child branch clock, so
canonical baseline fingerprints and operation-log replay depend on the portable
index definitions rather than the parent-side absolute ready timestamp.

## TTL-policy export sidecar

ExportMain also writes the emulator-local sidecar
`firestore_export/firestore-emulator-ttl-policies.json` without changing the
official export payload files. Version 1 uses the same outer metadata
convention as the composite-index sidecar: a `kind` string, numeric `version`,
decimal-string `exportedAtVirtualMillis`, and a canonical-order `policies`
array. Each policy entry contains `collectionId` and `fieldPath`; unknown
additional top-level keys are ignored so later compatible metadata can be
added. Seed import reads the sidecar either from an export directory or beside
a directly supplied `.overall_export_metadata` file. A missing sidecar remains
valid for existing official exports and imports no TTL policies. Malformed
JSON, an unsupported kind/version, a missing or negative export time, invalid
TTL definitions, or duplicate collection IDs fail the import explicitly.
Because TTL policy definitions are portable branch configuration rather than
clock-dependent build state, imported policies are restored unchanged on the
fresh deterministic baseline. Canonical baseline fingerprints and
operation-log replay therefore reproduce delayed strict TTL cleanup after a
process restart when the export is used as the new seed.
