#!/bin/sh
set -eu

# Run from the repository root. This writes machine-readable results under
# spikes/gate-003-router-perf/results/. A full run takes roughly half a minute.

spike_dir=spikes/gate-003-router-perf
exe=_build/native/release/build/spikes/gate-003-router-perf/gate-003-router-perf.exe
clients=${CLIENTS:-32}
warmup=${WARMUP:-100}
requests=${REQUESTS:-2000}
payload_size=${PAYLOAD_SIZE:-512}
python_bin=${OFFICIAL_PYTHON:-}
emu_dir=${EMULATOR_DIR:-/tmp/gate003-official-emulator}

mkdir -p "$spike_dir/results"
moon build --target native --release "$spike_dir"

for workers in 1 2 4 8; do
  port=$((28700 + workers))
  "$exe" integrated "$workers" "$clients" "$warmup" "$requests" "$payload_size" "$port" \
    > "$spike_dir/results/moonbit-router-w$workers.json"
done

unix_path=/tmp/gate003-measure-direct.sock
unix_pid=
"$exe" direct 127.0.0.1:28799 >/tmp/gate003-direct.log 2>&1 &
direct_pid=$!
trap 'kill "$direct_pid" 2>/dev/null || true; if [ -n "$unix_pid" ]; then kill "$unix_pid" 2>/dev/null || true; fi; rm -f "$unix_path"' EXIT
sleep 0.3
"$exe" bench 127.0.0.1:28799 "$clients" "$warmup" "$requests" "$payload_size" \
  > "$spike_dir/results/moonbit-direct-echo.json"
kill "$direct_pid" 2>/dev/null || true

rm -f "$unix_path"
"$exe" worker "$unix_path" >/tmp/gate003-unix-direct.log 2>&1 &
unix_pid=$!
sleep 0.3
"$exe" bench-unix "$unix_path" "$clients" "$warmup" "$requests" "$payload_size" \
  > "$spike_dir/results/moonbit-unix-direct-echo.json"
kill "$unix_pid" 2>/dev/null || true
rm -f "$unix_path"
trap - EXIT

jar=$("$spike_dir/scripts/setup_official_emulator.sh" "$emu_dir" | tail -n 1)
if [ -z "$python_bin" ]; then
  python_bin=$("$spike_dir/scripts/setup_official_client.sh" | tail -n 1)
fi
"$python_bin" "$spike_dir/scripts/bench_official.py" \
  --jar "$jar" \
  --port 28606 \
  --clients "$clients" \
  --warmup "$warmup" \
  --requests "$requests" \
  --payload-size "$payload_size" \
  > "$spike_dir/results/official-emulator.json"
