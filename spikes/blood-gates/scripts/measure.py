#!/usr/bin/env python3
import json
import statistics
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BINARY = ROOT / ".build" / "blood-gates-release"
RESULTS = ROOT / "results"
BRANCH_COUNTS = [1, 2, 4, 8, 16, 32]
REPEATS = 3
TOTAL_WRITES = 8_000_000
ROUNDS = 64


def run_one(branches: int, repeat: int) -> dict:
    out_path = RESULTS / f"branch-b{branches}-r{repeat}.json"
    time_path = RESULTS / f"branch-b{branches}-r{repeat}.time"
    writes = TOTAL_WRITES // branches
    cmd = [
        "/usr/bin/time",
        "-f",
        "TIME\t%e\t%U\t%S\t%P",
        str(BINARY),
        "--branches",
        str(branches),
        "--writes",
        str(writes),
        "--rounds",
        str(ROUNDS),
    ]
    proc = subprocess.run(cmd, cwd=ROOT, text=True, capture_output=True)
    if proc.returncode != 0:
        sys.stderr.write(proc.stdout)
        sys.stderr.write(proc.stderr)
        raise SystemExit(proc.returncode)
    report_text = proc.stdout.strip()
    report = json.loads(report_text)
    time_line = proc.stderr.strip().splitlines()[-1]
    parts = time_line.split("\t")
    if len(parts) != 5 or parts[0] != "TIME":
        raise RuntimeError(f"unexpected time output: {proc.stderr!r}")
    elapsed = float(parts[1])
    user = float(parts[2])
    system = float(parts[3])
    report["elapsed_seconds_time"] = elapsed
    report["user_cpu_seconds"] = user
    report["system_cpu_seconds"] = system
    report["gnu_time_cpu_percent"] = parts[4]
    report["average_cores_used"] = (user + system) / elapsed if elapsed else 0.0
    out_path.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    time_path.write_text(proc.stderr)
    return report


def main() -> int:
    RESULTS.mkdir(exist_ok=True)
    if not BINARY.exists():
        raise SystemExit(f"missing {BINARY}; run scripts/check.sh first")

    started = time.strftime("%Y-%m-%dT%H:%M:%S%z")
    print("warming up", flush=True)
    subprocess.run(
        [str(BINARY), "--branches", "8", "--writes", "1000000", "--rounds", str(ROUNDS)],
        cwd=ROOT,
        stdout=subprocess.DEVNULL,
        check=True,
    )
    runs = []
    for repeat in range(1, REPEATS + 1):
        for branches in BRANCH_COUNTS:
            print(f"measuring branches={branches} repeat={repeat}", flush=True)
            runs.append(run_one(branches, repeat))

    by_branches = {}
    for branches in BRANCH_COUNTS:
        rows = [row for row in runs if row["branches"] == branches]
        median_throughput = statistics.median(row["writes_per_second"] for row in rows)
        median_wall = statistics.median(row["wall_ns"] for row in rows)
        median_cores = statistics.median(row["average_cores_used"] for row in rows)
        by_branches[branches] = {
            "branches": branches,
            "repeats": REPEATS,
            "median_writes_per_second": median_throughput,
            "median_wall_ns": median_wall,
            "median_average_cores_used": median_cores,
            "task_width": rows[0]["task_width"],
            "writes_per_branch": TOTAL_WRITES // branches,
            "rounds_per_write": ROUNDS,
        }

    single = by_branches[1]["median_writes_per_second"]
    summary_rows = []
    for branches in BRANCH_COUNTS:
        row = by_branches[branches]
        width = row["task_width"]
        parallel_units = min(branches, width)
        row["speedup_vs_one_branch"] = row["median_writes_per_second"] / single
        row["parallel_efficiency"] = row["speedup_vs_one_branch"] / parallel_units
        row["machine_core_utilization"] = row["median_average_cores_used"] / width
        summary_rows.append(row)

    summary = {
        "started_at": started,
        "branch_counts": BRANCH_COUNTS,
        "repeats": REPEATS,
        "total_writes_per_run": TOTAL_WRITES,
        "rounds_per_write": ROUNDS,
        "rows": summary_rows,
    }
    (RESULTS / "summary.json").write_text(json.dumps(summary, indent=2, sort_keys=True) + "\n")
    print(json.dumps(summary, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
