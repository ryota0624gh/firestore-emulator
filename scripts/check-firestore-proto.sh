#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
FIRESTORE_PROTO_OUTPUT_DIR="$tmp" "$ROOT/scripts/generate-firestore-proto.sh" >/dev/null
diff -qr "$ROOT/proto/firestore_v1_proto" "$tmp/firestore_v1_proto" >/dev/null

echo "Generated Firestore protobuf output is reproducible."
