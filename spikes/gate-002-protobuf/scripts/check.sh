#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TOOLS=${GATE002_TOOLS_DIR:-$ROOT/.tools}
export PATH="$TOOLS/bin:$TOOLS/moon/bin:$PATH"

command -v moon >/dev/null || { echo "moon not found; run scripts/setup.sh" >&2; exit 1; }

cd "$ROOT"
moon update
moon fmt --check roundtrip

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
GATE002_OUTPUT_DIR="$tmp" "$ROOT/scripts/generate.sh" >/dev/null
diff -qr "$ROOT/generated/firestore_v1_proto" "$tmp/firestore_v1_proto" >/dev/null

echo "Generated protobuf output is reproducible."

moon check --target native
moon test --target native
