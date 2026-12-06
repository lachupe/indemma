#!/usr/bin/env python3
"""What tools/godot_slot.sh charges a command against the machine's memory budget: its own measured peak.

    python3 -I tools/lib/slot_charge.py charge RECORD KEY DEFAULT_GB    prints the GB to charge KEY
    python3 -I tools/lib/slot_charge.py note RECORD KEY PEAK_MB         keeps a passed run's peak
    python3 -I tools/lib/slot_charge.py seed RECORD RUNS_LOG            fills RECORD from godot-slots/runs.log's passed runs

RECORD (godot-slots/peaks.json beside the git common dir) holds, per command KEY (the script a Godot ran, else the command's
first words, as runs.log's cmd= column), the peaks in MB of its last KEPT passed runs. The charge is the largest of them times
MARGIN, in GB rounded up to a tenth; a command with none is charged DEFAULT_GB (the machine's GODOT_SLOT_GB). Only a run that
passed is kept: a run that stopped early took less than the command needs. godot_slot.sh is the one writer (note, after each
run); seed is the same writer over runs.log's history.
"""
from __future__ import annotations

import fcntl
import json
import math
import os
import re
import sys
import tempfile

KEPT = 5
MARGIN = 1.15
RUN = re.compile(r"^\S+ .*\bcode=0 peak=(?P<peak>\d+)\b.* cmd=(?P<cmd>.*)$")


def load(record: str) -> dict[str, list[int]]:
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return {k: [int(v) for v in vs] for k, vs in data.items() if isinstance(vs, list)} if isinstance(data, dict) else {}


def charge(peaks: dict[str, list[int]], key: str, default_gb: float) -> float:
    kept = peaks.get(key)
    if not kept:
        return default_gb
    return math.ceil(max(kept) * MARGIN / 1024 * 10) / 10


def kept_after(peaks: dict[str, list[int]], key: str, peak_mb: int) -> dict[str, list[int]]:
    out = dict(peaks)
    out[key] = (out.get(key, []) + [peak_mb])[-KEPT:]
    return out


def update(record: str, change) -> None:
    folder = os.path.dirname(os.path.abspath(record))
    os.makedirs(folder, exist_ok=True)
    with open(record + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        peaks = change(load(record))
        handle, temporary = tempfile.mkstemp(dir=folder, prefix=".peaks.")
        with os.fdopen(handle, "w", encoding="utf-8") as out:
            json.dump(peaks, out, indent=0, sort_keys=True)
        os.replace(temporary, record)


def from_runs(lines: list[str]) -> dict[str, list[int]]:
    peaks: dict[str, list[int]] = {}
    for line in lines:
        match = RUN.match(line)
        if match:
            peaks = kept_after(peaks, match["cmd"].strip(), int(match["peak"]))
    return peaks


def main(argv: list[str]) -> int:
    if len(argv) == 5 and argv[1] == "charge":
        print(charge(load(argv[2]), argv[3], float(argv[4])))
        return 0
    if len(argv) == 5 and argv[1] == "note" and argv[4].isdigit():
        update(argv[2], lambda peaks: kept_after(peaks, argv[3], int(argv[4])))
        return 0
    if len(argv) == 4 and argv[1] == "seed":
        with open(argv[3], encoding="utf-8", errors="replace") as handle:
            history = from_runs(handle.read().splitlines())
        update(argv[2], lambda peaks: {**history, **peaks})
        print(f"slot_charge.py: {len(history)} commands with a passed run's peak from {argv[3]}")
        return 0
    sys.stderr.write(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
