#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

export PATH="$HOME/.blood/bin:$PATH"
if [ -z "${BLOOD_CC:-}" ] && [ -x /usr/bin/clang-18 ]; then
    export BLOOD_CC=/usr/bin/clang-18
fi

./scripts/generate.sh
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git diff --exit-code -- generated
fi

blood check
blood lint
BLOOD_NO_VERDICT_CACHE=1 blood test

mkdir -p .build
blood build blood_protobuf_gate.main -o .build/blood-protobuf-gate
./.build/blood-protobuf-gate | grep -F "blood firestore protobuf gate: pass"

echo "check: ok"
