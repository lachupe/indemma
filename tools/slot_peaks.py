#!/usr/bin/env python3
"""What the commands run through tools/godot_slot.sh really took in memory (PERF.51 slot rule B).

    tools/slot_peaks.py [--log=PATH] [--since=YYYY-MM-DD] [--top=N]

Reads godot-slots/runs.log (beside the git common dir, or --log) and prints, per command (the script a Godot ran, or the
command's first words), how many runs had a peak= figure and their median, 95th percentile and largest peak in MB, then
the same over every --script run. HEADLESS_GB in machine.conf is set from this table (a little over the 95th percentile
of the test scripts), never from a guess. Lines older than the peak= column carry none and are skipped.
"""
from __future__ import annotations

import argparse
import re
import statistics
import subprocess
from pathlib import Path

LINE = re.compile(r"^(?P<at>\S+) .* peak=(?P<peak>\d+)\b.* cmd=(?P<cmd>.*)$")


def default_log() -> Path:
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], capture_output=True,
                            text=True, check=True).stdout.strip()
    return Path(common) / "godot-slots" / "runs.log"


def percentile(values: list[int], share: float) -> int:
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(round(share * (len(ordered) - 1))))]


def peaks(lines: list[str], since: str = "") -> dict[str, list[int]]:
    """Command -> its runs' peaks in MB, from runs.log lines (lines without a peak figure are skipped)."""
    found: dict[str, list[int]] = {}
    for line in lines:
        match = LINE.match(line)
        if not match or match["at"] < since:
            continue
        found.setdefault(match["cmd"].strip(), []).append(int(match["peak"]))
    return found


def table(found: dict[str, list[int]], top: int) -> list[str]:
    rows = [f"{'runs':>5} {'median':>7} {'p95':>7} {'max':>7}  command (MB)"]
    ordered = sorted(found.items(), key=lambda item: -percentile(item[1], 0.95))
    for command, values in ordered[:top]:
        rows.append(f"{len(values):>5} {int(statistics.median(values)):>7} {percentile(values, 0.95):>7} {max(values):>7}  {command}")
    scripts = [v for command, values in found.items() if command.endswith(".gd") for v in values]
    if scripts:
        rows.append(f"{len(scripts):>5} {int(statistics.median(scripts)):>7} {percentile(scripts, 0.95):>7} {max(scripts):>7}  "
                    "every --script run")
    return rows


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--log", type=Path)
    parser.add_argument("--since", default="")
    parser.add_argument("--top", type=int, default=30)
    args = parser.parse_args()
    log = args.log or default_log()
    found = peaks(log.read_text(errors="replace").splitlines() if log.exists() else [], args.since)
    if not found:
        print(f"no run with a peak= figure in {log} yet")
        return 0
    print("\n".join(table(found, args.top)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
