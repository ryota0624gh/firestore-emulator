#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=firestore-proto-tool-versions.env
source "$ROOT/scripts/firestore-proto-tool-versions.env"

TOOLS=${FIRESTORE_PROTO_TOOLS_DIR:-$ROOT/.tools/firestore-proto}
BIN="$TOOLS/bin"
mkdir -p "$BIN" "$TOOLS/downloads"

log() {
  printf '\n== %s ==\n' "$1"
}

download() {
  local url=$1 output=$2 sha256=$3
  if [ ! -f "$output" ] || ! printf '%s  %s\n' "$sha256" "$output" | sha256sum -c - >/dev/null 2>&1; then
    curl -fsSL --retry 3 --retry-delay 2 "$url" -o "$output.tmp"
    printf '%s  %s\n' "$sha256" "$output.tmp" | sha256sum -c - >/dev/null
    mv "$output.tmp" "$output"
  fi
}

install_moonbit() {
  local actual=''
  if [ -x "$TOOLS/moon/bin/moonc" ]; then
    actual=$("$TOOLS/moon/bin/moonc" -v 2>/dev/null | awk 'NR == 1 {print $1}' || true)
  fi
  if [ "$actual" = "$MOONBIT_MOONC_VERSION" ] && [ -f "$TOOLS/moon/.complete" ]; then
    return
  fi

  log "MoonBit $MOONBIT_MOONC_VERSION"
  rm -rf "$TOOLS/moon"
  mkdir -p "$TOOLS/moon/lib"
  local archive="$TOOLS/downloads/moonbit-linux-x86_64.tar.gz"
  local core="$TOOLS/downloads/moonbit-core.tar.gz"
  download "https://cli.moonbitlang.com/binaries/$MOONBIT_ARCHIVE_VERSION/moonbit-linux-x86_64.tar.gz" "$archive" "$MOONBIT_ARCHIVE_SHA256"
  download "https://cli.moonbitlang.com/cores/core-$MOONBIT_ARCHIVE_VERSION.tar.gz" "$core" "$MOONBIT_CORE_SHA256"
  tar -xzf "$archive" -C "$TOOLS/moon"
  ln -sf moon "$TOOLS/moon/bin/moonx"
  chmod +x "$TOOLS/moon/bin/"* "$TOOLS/moon/bin/internal/tcc"
  tar -xzf "$core" -C "$TOOLS/moon/lib"
  "$TOOLS/moon/bin/moon" -C "$TOOLS/moon/lib/core" bundle --warn-list -a --all
  "$TOOLS/moon/bin/moon" -C "$TOOLS/moon/lib/core" bundle --warn-list -a --target wasm-gc --quiet
  touch "$TOOLS/moon/.complete"
}

install_protoc() {
  if [ -x "$BIN/protoc" ] && [ "$("$BIN/protoc" --version 2>/dev/null || true)" = "libprotoc $PROTOC_VERSION" ]; then
    return
  fi
  log "protoc $PROTOC_VERSION"
  rm -rf "$TOOLS/protoc"
  mkdir -p "$TOOLS/protoc"
  local archive="$TOOLS/downloads/protoc.zip"
  download "https://github.com/protocolbuffers/protobuf/releases/download/v$PROTOC_VERSION/protoc-$PROTOC_VERSION-linux-x86_64.zip" "$archive" "$PROTOC_SHA256"
  unzip -q "$archive" -d "$TOOLS/protoc"
  ln -sf ../protoc/bin/protoc "$BIN/protoc"
}

install_protoc_gen_mbt() {
  log "protoc-gen-mbt $PROTOC_GEN_MBT_VERSION"
  cat > "$BIN/protoc-gen-mbt" <<EOF2
#!/bin/sh
script_dir=\$(CDPATH= cd -- "\$(dirname -- "\$0")" && pwd)
exec "\$script_dir/../moon/bin/moonx" moonbitlang/protoc-gen-mbt@$PROTOC_GEN_MBT_VERSION "\$@"
EOF2
  chmod +x "$BIN/protoc-gen-mbt"
}

verify_exact() {
  local name=$1 actual=$2 expected=$3
  if [ "$actual" != "$expected" ]; then
    echo "$name: expected '$expected', got '$actual'" >&2
    exit 1
  fi
  printf '%-18s %s\n' "$name" "$actual"
}

install_moonbit
install_protoc
install_protoc_gen_mbt

export PATH="$BIN:$TOOLS/moon/bin:$PATH"
verify_exact moon "$(moon version | awk 'NR == 1 {print $2, substr($3, 2)}')" "$MOONBIT_MOON_VERSION"
verify_exact moonc "$(moonc -v | awk 'NR == 1 {print $1}')" "$MOONBIT_MOONC_VERSION"
verify_exact protoc "$(protoc --version)" "libprotoc $PROTOC_VERSION"
grep -q "protoc-gen-mbt@$PROTOC_GEN_MBT_VERSION" "$BIN/protoc-gen-mbt" || {
  echo "protoc-gen-mbt: expected pin $PROTOC_GEN_MBT_VERSION" >&2
  exit 1
}
printf '%-18s %s\n' protoc-gen-mbt "$PROTOC_GEN_MBT_VERSION"
printf '%-18s %s\n' googleapis "$GOOGLEAPIS_COMMIT"
