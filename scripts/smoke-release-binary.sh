#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 <packaged-emulator-binary> <smoke-test-binary>" >&2
  exit 2
fi

emulator_binary=$1
smoke_binary=$2

if [ ! -x "$emulator_binary" ]; then
  echo "emulator binary is not executable: $emulator_binary" >&2
  exit 1
fi
if [ ! -x "$smoke_binary" ]; then
  echo "smoke test binary is not executable: $smoke_binary" >&2
  exit 1
fi

# Unix socket paths are short on some platforms (104 bytes on macOS), so do not
# use TMPDIR: GitHub's macOS runners set it to a long per-user path.
work_dir=$(mktemp -d "/tmp/firestore-emulator-release-smoke.XXXXXX")
socket_dir="$work_dir/sockets"
mkdir -p "$socket_dir"
router_pid=""

cleanup() {
  if [ -n "$router_pid" ]; then
    kill "$router_pid" 2>/dev/null || true
    wait "$router_pid" 2>/dev/null || true
  fi
  for pid_file in "$socket_dir"/worker-*.pid; do
    [ -f "$pid_file" ] || continue
    kill "$(cat "$pid_file")" 2>/dev/null || true
  done
  rm -rf "$work_dir"
}
trap cleanup EXIT

port=$(python3 - <<'PY'
import socket
with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    print(sock.getsockname()[1])
PY
)

"$emulator_binary" router --listen "127.0.0.1:$port" --workers 2 --socket-dir "$socket_dir" >"$work_dir/router.log" 2>&1 &
router_pid=$!

ready=0
for _ in $(seq 1 100); do
  if ! kill -0 "$router_pid" 2>/dev/null; then
    echo "router exited before accepting connections" >&2
    cat "$work_dir/router.log" >&2 || true
    exit 1
  fi
  if python3 - "$port" <<'PY' >/dev/null 2>&1
import socket
import sys
with socket.create_connection(("127.0.0.1", int(sys.argv[1])), timeout=0.2):
    pass
PY
  then
    ready=1
    break
  fi
  sleep 0.1
done

if [ "$ready" != "1" ]; then
  echo "router did not accept connections within 10 seconds" >&2
  cat "$work_dir/router.log" >&2 || true
  exit 1
fi

workers_ready=0
for _ in $(seq 1 100); do
  worker_count=0
  for pid_file in "$socket_dir"/worker-*.pid; do
    if [ -f "$pid_file" ]; then
      worker_count=$((worker_count + 1))
    fi
  done
  if [ "$worker_count" -ge 2 ]; then
    workers_ready=1
    break
  fi
  if ! kill -0 "$router_pid" 2>/dev/null; then
    echo "router exited before workers started" >&2
    cat "$work_dir/router.log" >&2 || true
    exit 1
  fi
  sleep 0.1
done

if [ "$workers_ready" != "1" ]; then
  echo "workers did not start within 10 seconds" >&2
  cat "$work_dir/router.log" >&2 || true
  exit 1
fi

"$smoke_binary" router-worker-smoke "127.0.0.1:$port" "$socket_dir"
"$emulator_binary" --help | grep -F "router [--listen host:port]" >/dev/null

echo "release binary startup smoke passed"
