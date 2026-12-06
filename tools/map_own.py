#!/usr/bin/env python3
"""Which map tests run in a Godot of their own (PERF.57): the ones the machine's own record says do not fit a shared one.

    tools/map_own.py [--log=PATH] [--since=YYYY-MM-DD] [--peak-mb=8500] [--seconds=200] [--apply]

Reads godot-slots/runs.log (beside the git common directory, or --log: a machine's copy), the passed runs of each
tests/NAME.gd that carry a peak= figure, and names every map-tier test whose median peak is over --peak-mb or whose
median run is longer than --seconds and that is not `own`, `serial` or `idle` yet. A shared map Godot holds a world
(about 5 GB) and lives under godot_slot.sh's light-job cap; a test that alone needs more than the first or longer than
the second would hold its group up or end it. A pooled run logs only `tests/shared_runner.gd@map`, so a test's own peak comes from runs alone or from the OUT/rss.txt of pooled runs (--rss, the process's resident size after the test, a lower bound of its peak). --apply adds `own` to each one's `# tier:` header and runs tools/tiers.py
--write; without it the names are only printed, with the median peak and seconds that put each there.
"""
from __future__ import annotations

import argparse
import re
import statistics
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUN = re.compile(r"^(?P<at>\S+) .*\bran=(?P<ran>[\d.]+) code=0 peak=(?P<peak>\d+)\b.* cmd=tests/(?P<name>\w+)\.gd\s*$")
BARE = {"own", "serial", "idle"}


def default_log() -> Path:
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], capture_output=True,
                            text=True, check=True).stdout.strip()
    return Path(common) / "godot-slots" / "runs.log"


def runs(lines: list[str], since: str = "") -> dict[str, list[tuple[float, int]]]:
    """Test name -> its passed runs as (seconds, peak MB)."""
    found: dict[str, list[tuple[float, int]]] = {}
    for line in lines:
        match = RUN.match(line)
        if match and match["at"] >= since:
            found.setdefault(match["name"], []).append((float(match["ran"]), int(match["peak"])))
    return found


def declared(path: Path) -> list[str] | None:
    try:
        first = path.read_text(encoding="utf-8").split("\n", 1)[0]
    except OSError:
        return None
    match = re.match(r"^# tier:[ \t]*(.*?)\s*$", first)
    return match.group(1).split() if match else None


def chosen(found: dict[str, list[tuple[float, int]]], tests: Path, peak_mb: int, seconds: float) -> list[tuple[str, float, int]]:
    """The map tests to run alone: (name, median seconds, median peak MB), the biggest peak first."""
    picked = []
    for name, values in found.items():
        words = declared(tests / f"{name}.gd")
        if not words or words[0] != "map" or BARE & set(words[1:]):
            continue
        timed = [v[0] for v in values if v[0] == v[0]]
        median_s = statistics.median(timed) if timed else 0.0
        median_mb = int(statistics.median(v[1] for v in values))
        if median_mb > peak_mb or median_s > seconds:
            picked.append((name, median_s, median_mb))
    return sorted(picked, key=lambda row: -row[2])


def apply(names: list[str], tests: Path) -> None:
    for name in names:
        path = tests / f"{name}.gd"
        text = path.read_text(encoding="utf-8")
        first, rest = text.split("\n", 1)
        path.write_text(f"{first.replace('# tier: map', '# tier: map own', 1)}\n{rest}", encoding="utf-8")
    subprocess.run([sys.executable, str(ROOT / "tools" / "tiers.py"), "--write"], check=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--log", type=Path)
    parser.add_argument("--since", default="")
    parser.add_argument("--peak-mb", type=int, default=8500)
    parser.add_argument("--seconds", type=float, default=200.0)
    parser.add_argument("--rss", type=Path, nargs="*", default=[], help="OUT/rss.txt files of pooled runs (NAME MB a line)")
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    log = args.log or default_log()
    found = runs(log.read_text(errors="replace").splitlines() if log.exists() else [], args.since)
    for rss_file in args.rss:
        for entry in rss_file.read_text().splitlines():
            words = entry.split()
            if len(words) == 2 and words[1].isdigit():
                found.setdefault(words[0], []).append((float("nan"), int(words[1])))
    picked = chosen(found, ROOT / "tests", args.peak_mb, args.seconds)
    for name, seconds, megabytes in picked:
        print(f"{name} median {seconds:.0f} s, {megabytes} MB")
    if args.apply and picked:
        apply([row[0] for row in picked], ROOT / "tests")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
