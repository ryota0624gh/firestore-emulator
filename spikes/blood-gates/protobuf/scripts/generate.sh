#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
"$ROOT/scripts/setup-tools.sh" >/dev/null

TOOLS=${BLOOD_PROTOBUF_GATE_TOOLS_DIR:-$ROOT/.tools}
BIN="$TOOLS/bin"
WORK="$TOOLS/work"
rm -rf "$WORK"
mkdir -p "$WORK/direct-out"

protos=(
  google/firestore/v1/document.proto
  google/firestore/v1/common.proto
  google/firestore/v1/query.proto
  google/firestore/v1/write.proto
  google/firestore/v1/aggregation_result.proto
  google/firestore/v1/bloom_filter.proto
  google/firestore/v1/explain_stats.proto
  google/firestore/v1/pipeline.proto
  google/firestore/v1/query_profile.proto
  google/firestore/v1/firestore.proto
  google/api/annotations.proto
  google/api/client.proto
  google/api/field_behavior.proto
  google/api/http.proto
  google/api/launch_stage.proto
  google/api/resource.proto
  google/api/routing.proto
  google/type/latlng.proto
  google/rpc/status.proto
)

"$BIN/protoc" \
  -I "$TOOLS/googleapis" \
  -I "$TOOLS/protoc/include" \
  --include_imports \
  --descriptor_set_out="$WORK/canonical.pb" \
  "${protos[@]}"

set +e
"$BIN/bproto" generate --out "$WORK/direct-out" --descriptor-set "$WORK/canonical.pb" \
  >"$WORK/direct.stdout" 2>"$WORK/direct.stderr"
direct_code=$?
set -e
if [ "$direct_code" -eq 0 ]; then
    echo "unexpected: canonical descriptor generation succeeded without preprocessing" >&2
    exit 1
fi
printf 'direct_generation=failed as expected: %s\n' "$(head -n 1 "$WORK/direct.stderr")"

python3 "$ROOT/scripts/prune_descriptor.py" "$WORK/canonical.pb" "$WORK/pruned.pb"
"$BIN/bproto" generate --out "$ROOT/generated" --prune --descriptor-set "$WORK/pruned.pb"
"$BIN/bproto" check --out "$ROOT/generated" --descriptor-set "$WORK/pruned.pb"
echo "generation: ok"
