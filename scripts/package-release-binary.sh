#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "usage: $0 <binary-path> <target> <version> <output-dir>" >&2
  exit 2
fi

binary_path=$1
target=$2
version=$3
output_dir=$4

case "$target" in
  linux-x86_64 | linux-arm64 | macos-arm64) ;;
  *)
    echo "unsupported release target: $target" >&2
    exit 2
    ;;
esac

if [ ! -x "$binary_path" ]; then
  echo "binary is not executable: $binary_path" >&2
  exit 1
fi

version="${version#v}"
if [ -z "$version" ]; then
  echo "version must not be empty" >&2
  exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
archive_basename="firestore-emulator-$version-$target"
staging_dir=$(mktemp -d "${TMPDIR:-/tmp}/firestore-emulator-package.XXXXXX")

cleanup() {
  rm -rf "$staging_dir"
}
trap cleanup EXIT

package_dir="$staging_dir/$archive_basename"
mkdir -p "$package_dir" "$output_dir"
cp "$binary_path" "$package_dir/firestore-emulator"
chmod 755 "$package_dir/firestore-emulator"
cp "$repo_root/LICENSE" "$repo_root/README.md" "$package_dir/"

archive_path="$output_dir/$archive_basename.tar.gz"
tar -czf "$archive_path" -C "$staging_dir" "$archive_basename"
(
  cd "$output_dir"
  shasum -a 256 "$archive_basename.tar.gz" > "$archive_basename.tar.gz.sha256"
)

printf '%s\n' "$archive_path"
