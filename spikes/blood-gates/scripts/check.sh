#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$PATH"

if ! command -v blood >/dev/null 2>&1; then
    echo "blood 0.0.23 is required" >&2
    exit 1
fi

if [ -z "${BLOOD_CC:-}" ] && [ -x /usr/bin/clang-18 ]; then
    export BLOOD_CC=/usr/bin/clang-18
fi

blood check
blood lint
blood test

mkdir -p .build
blood build blood_gates.main -o .build/blood-gates-release

echo "check: ok"
