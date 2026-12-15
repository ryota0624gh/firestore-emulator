#!/bin/sh
set -eu

venv_dir=${1:-/tmp/gate003-official-client-venv}
if [ ! -x "$venv_dir/bin/python" ]; then
  python3 -m venv "$venv_dir"
fi
"$venv_dir/bin/pip" -q install -r "$(dirname "$0")/requirements.txt"
printf '%s\n' "$venv_dir/bin/python"
