#!/usr/bin/env python3
"""Measure instantaneous CPU utilization of the CORE-006 integrated benchmark."""

import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SPIKE_DIR = ROOT / "spikes/gate-003-router-perf"
EXE = ROOT / "_build/native/release/build/spikes/gate-003-router-perf/gate-003-router-perf.exe"
RESULTS = SPIKE_DIR / "results"
PORT = int(os.environ.get("PORT", "30130"))
REQUESTS = int(os.environ.get("REQUESTS", "10000"))


def snapshot():
    rows = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            cmd = (
                Path(f"/proc/{pid}/cmdline")
                .read_bytes()
                .decode(errors="replace")
                .replace("\0", " ")
                .strip()
            )
            if str(EXE) not in cmd:
                continue
            stat = Path(f"/proc/{pid}/stat").read_text()
            rest = stat.rsplit(")", 1)[1].split()
            rows[int(pid)] = {
                "mode": cmd.split()[1] if len(cmd.split()) > 1 else "?",
                "ticks": int(rest[11]) + int(rest[12]),
            }
        except (FileNotFoundError, IndexError, ValueError):
            pass
    return rows


def main():
    if not EXE.exists():
        print(f"missing executable: {EXE}; run scripts/measure_core006.sh first", file=sys.stderr)
        return 2
    RESULTS.mkdir(parents=True, exist_ok=True)
    result_path = RESULTS / "core006-cpu-w4-result.json"
    with result_path.open("w") as result_file:
        proc = subprocess.Popen(
            [
                str(EXE),
                "integrated",
                "4",
                "32",
                "100",
                str(REQUESTS),
                "512",
                str(PORT),
            ],
            stdout=result_file,
            stderr=subprocess.PIPE,
        )
    time.sleep(1.5)
    clock_ticks = os.sysconf("SC_CLK_TCK")
    first = snapshot()
    first_time = time.monotonic()
    time.sleep(3.0)
    second = snapshot()
    second_time = time.monotonic()
    lines = []
    lines.append(
        "benchmark: CORE-006 evented moonbit router + 4 workers, 32 clients, "
        f"{32 * REQUESTS} requests, 512-byte payload"
    )
    lines.append(
        "cpu measurement: /proc utime+stime delta over "
        f"{second_time - first_time:.1f} seconds after warmup"
    )
    for pid, end in sorted(second.items(), key=lambda item: item[1]["mode"]):
        start = first.get(pid)
        if start is None:
            continue
        percent = 100 * (end["ticks"] - start["ticks"]) / clock_ticks / (second_time - first_time)
        if end["mode"] == "router":
            ident = "router"
        elif end["mode"] == "worker":
            ident = "worker"
        else:
            ident = "benchmark client"
        lines.append(f"{ident} pid={pid} cpu_percent={percent:.1f}")
    proc.wait()
    result = result_path.read_text().strip()
    lines.insert(0, f"result: {result}")
    lines.append(
        "note: CPU is instantaneous delta, not lifetime ps average. "
        "worker rows are the four worker processes."
    )
    output = "\n".join(lines) + "\n"
    (RESULTS / "core006-cpu-w4.txt").write_text(output)
    print(output, end="")
    return proc.returncode


if __name__ == "__main__":
    raise SystemExit(main())
