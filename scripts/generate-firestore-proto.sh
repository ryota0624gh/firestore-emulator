#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=firestore-proto-tool-versions.env
source "$ROOT/scripts/firestore-proto-tool-versions.env"

TOOLS=${FIRESTORE_PROTO_TOOLS_DIR:-$ROOT/.tools/firestore-proto}
OUTPUT_DIR=${FIRESTORE_PROTO_OUTPUT_DIR:-$ROOT/proto}
export PATH="$TOOLS/bin:$TOOLS/moon/bin:$PATH"

command -v protoc >/dev/null || { echo "protoc not found; run scripts/setup-firestore-proto-tools.sh" >&2; exit 1; }
command -v protoc-gen-mbt >/dev/null || { echo "protoc-gen-mbt not found; run scripts/setup-firestore-proto-tools.sh" >&2; exit 1; }

mkdir -p "$TOOLS/downloads"
archive="$TOOLS/downloads/googleapis-$GOOGLEAPIS_COMMIT.tar.gz"
if [ ! -f "$archive" ] || ! printf '%s  %s\n' "$GOOGLEAPIS_ARCHIVE_SHA256" "$archive" | sha256sum -c - >/dev/null 2>&1; then
  curl -fsSL --retry 3 --retry-delay 2 \
    "https://github.com/googleapis/googleapis/archive/$GOOGLEAPIS_COMMIT.tar.gz" \
    -o "$archive.tmp"
  printf '%s  %s\n' "$GOOGLEAPIS_ARCHIVE_SHA256" "$archive.tmp" | sha256sum -c - >/dev/null
  mv "$archive.tmp" "$archive"
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/googleapis" "$tmp/out"
tar -xzf "$archive" -C "$tmp/googleapis" --strip-components=1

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

protoc \
  -I "$tmp/googleapis" \
  -I "$TOOLS/protoc/include" \
  --plugin=protoc-gen-mbt="$(command -v protoc-gen-mbt)" \
  --mbt_out="$tmp/out" \
  --mbt_opt="project_name=firestore_v1_proto,username=ryota0624gh" \
  "${protos[@]}"

mkdir -p "$OUTPUT_DIR"
rm -rf "$OUTPUT_DIR/firestore_v1_proto"
mv "$tmp/out/firestore_v1_proto" "$OUTPUT_DIR/firestore_v1_proto"

echo "Generated MoonBit protobuf code into $OUTPUT_DIR/firestore_v1_proto"
echo "Inputs: protoc $PROTOC_VERSION, protoc-gen-mbt $PROTOC_GEN_MBT_VERSION, googleapis $GOOGLEAPIS_COMMIT"
