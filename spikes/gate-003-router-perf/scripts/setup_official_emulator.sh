#!/bin/sh
set -eu

version=1.19.9
sha256=72f3b8d251b8cde063dfd443d1b593784bc902257662d87a55c371241c479264
out_dir=${1:-/tmp/gate003-official-emulator}
jar="$out_dir/cloud-firestore-emulator-v$version.jar"

mkdir -p "$out_dir"
if [ ! -f "$jar" ]; then
  curl -fsSL -o "$jar" "https://storage.googleapis.com/firebase-preview-drop/emulator/cloud-firestore-emulator-v$version.jar"
fi
echo "$sha256  $jar" | sha256sum -c - >/dev/null
printf '%s\n' "$jar"
