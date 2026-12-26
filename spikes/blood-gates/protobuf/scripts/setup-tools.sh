#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
REPO_ROOT=$(CDPATH= cd -- "$ROOT/../../.." && pwd)
# shellcheck source=../../../scripts/firestore-proto-tool-versions.env
source "$REPO_ROOT/scripts/firestore-proto-tool-versions.env"

TOOLS=${BLOOD_PROTOBUF_GATE_TOOLS_DIR:-$ROOT/.tools}
BIN="$TOOLS/bin"
BLOOD_COMMIT=f3fc22cb0beab5bef698feaf274a7d472deb61af
mkdir -p "$BIN" "$TOOLS/downloads"

export PATH="$HOME/.blood/bin:$PATH"
if [ -z "${BLOOD_CC:-}" ] && [ -x /usr/bin/clang-18 ]; then
    export BLOOD_CC=/usr/bin/clang-18
fi

download() {
    local url=$1 output=$2 sha256=$3
    if [ ! -f "$output" ] || ! printf '%s  %s\n' "$sha256" "$output" | sha256sum -c - >/dev/null 2>&1; then
        curl -fsSL --retry 3 --retry-delay 2 "$url" -o "$output.tmp"
        printf '%s  %s\n' "$sha256" "$output.tmp" | sha256sum -c - >/dev/null
        mv "$output.tmp" "$output"
    fi
}

install_protoc() {
    if [ -x "$BIN/protoc" ] && [ "$("$BIN/protoc" --version 2>/dev/null || true)" = "libprotoc $PROTOC_VERSION" ]; then
        return
    fi
    rm -rf "$TOOLS/protoc"
    mkdir -p "$TOOLS/protoc"
    local archive="$TOOLS/downloads/protoc.zip"
    download "https://github.com/protocolbuffers/protobuf/releases/download/v$PROTOC_VERSION/protoc-$PROTOC_VERSION-linux-x86_64.zip" "$archive" "$PROTOC_SHA256"
    unzip -q "$archive" -d "$TOOLS/protoc"
    ln -sf ../protoc/bin/protoc "$BIN/protoc"
}

install_googleapis() {
    local archive="$TOOLS/downloads/googleapis.tar.gz"
    download "https://github.com/googleapis/googleapis/archive/$GOOGLEAPIS_COMMIT.tar.gz" "$archive" "$GOOGLEAPIS_ARCHIVE_SHA256"
    if [ ! -f "$TOOLS/googleapis/google/firestore/v1/firestore.proto" ]; then
        rm -rf "$TOOLS/googleapis"
        mkdir -p "$TOOLS/googleapis"
        tar -xzf "$archive" -C "$TOOLS/googleapis" --strip-components=1
    fi
}

install_bproto() {
    if [ -x "$BIN/bproto" ] && [ -f "$TOOLS/bproto.commit" ] && [ "$(cat "$TOOLS/bproto.commit")" = "$BLOOD_COMMIT" ]; then
        return
    fi
    if [ ! -d "$TOOLS/blood-src/.git" ]; then
        rm -rf "$TOOLS/blood-src"
        git clone --depth 1 --branch v0.0.23 https://github.com/anomalyco/blood.git "$TOOLS/blood-src"
    fi
    local actual
    actual=$(git -C "$TOOLS/blood-src" rev-parse HEAD)
    if [ "$actual" != "$BLOOD_COMMIT" ]; then
        echo "blood upstream commit mismatch: expected $BLOOD_COMMIT, got $actual" >&2
        exit 1
    fi
    (cd "$TOOLS/blood-src" && blood build bproto.main -o "$BIN/bproto")
    printf '%s\n' "$BLOOD_COMMIT" > "$TOOLS/bproto.commit"
}

install_protoc
install_googleapis
install_bproto
printf 'protoc=%s\n' "$("$BIN/protoc" --version)"
printf 'googleapis=%s\n' "$GOOGLEAPIS_COMMIT"
printf 'bproto_commit=%s\n' "$BLOOD_COMMIT"
