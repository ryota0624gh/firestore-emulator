#!/bin/sh
set -eu

# Run from the repository root. Writes CORE-006 comparison measurements under
# spikes/gate-003-router-perf/results/.

spike_dir=spikes/gate-003-router-perf
exe=_build/native/release/build/spikes/gate-003-router-perf/gate-003-router-perf.exe
clients=${CLIENTS:-32}
warmup=${WARMUP:-100}
requests=${REQUESTS:-2000}
payload_size=${PAYLOAD_SIZE:-512}

mkdir -p "$spike_dir/results"
moon build --target native --release "$spike_dir"

evented_path=/tmp/core006-evented-measure.sock
coop_path=/tmp/core006-coop-measure.sock
evented_pid=
coop_pid=
cleanup() {
  if [ -n "$evented_pid" ]; then kill "$evented_pid" 2>/dev/null || true; fi
  if [ -n "$coop_pid" ]; then kill "$coop_pid" 2>/dev/null || true; fi
  rm -f "$evented_path" "$coop_path"
}
trap cleanup EXIT

rm -f "$evented_path" "$coop_path"
"$exe" worker "$evented_path" >/tmp/core006-evented-worker.log 2>&1 &
evented_pid=$!
"$exe" worker-coop "$coop_path" >/tmp/core006-coop-worker.log 2>&1 &
coop_pid=$!
sleep 0.3

for r in 1 2 3; do
  "$exe" bench-unix "$evented_path" "$clients" "$warmup" "$requests" "$payload_size" \
    > "$spike_dir/results/core006-evented-unix-direct-r$r.json"
  "$exe" bench-unix-coop "$coop_path" "$clients" "$warmup" "$requests" "$payload_size" \
    > "$spike_dir/results/core006-coop-unix-direct-r$r.json"
done

kill "$evented_pid" "$coop_pid" 2>/dev/null || true
evented_pid=
coop_pid=
rm -f "$evented_path" "$coop_path"

for workers in 1 2 4; do
  port=$((30100 + workers))
  "$exe" integrated "$workers" "$clients" "$warmup" "$requests" "$payload_size" "$port" \
    > "$spike_dir/results/core006-evented-router-w$workers.json"
done

for r in 1 2 3; do
  port=$((30110 + r))
  "$exe" integrated 4 "$clients" "$warmup" "$requests" "$payload_size" "$port" \
    > "$spike_dir/results/core006-evented-router-w4-r$r.json"
done

trap - EXIT
