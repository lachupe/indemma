#!/usr/bin/env python3
"""After a landing: the tickets the landed commits FIX go to the pipeline stage `shots` (screenshot verification).

    python3 tools/land_stages.py --base=REV [--head=HEAD] [--stage=shots] [--dry-run]

land.sh runs it under the lock, after the gate passed and beside the CHANGELOG entry, with --base the main it merged
(so base..head are the landed commits). FIX.791: the ONE source of "landed" is a `Fixes:` trailer in a landed commit,

    Fixes: MAPEDIT.1119, MAPEDIT.795

(the last paragraph of the message, like `Changelog:`; several ids by commas or spaces, several trailers allowed). A ticket
named only in a subject or a body, a branch field or a file name is NOT landed: an intake, verdict, acceptance or triage
commit carries no `Fixes:` and so can never land a ticket (on 2026-12-01, 32 tickets reached the user's page as "landed"
because the commit that FILED them, or a spec named by a date, matched their number).

Each active record a trailer names gets `landed: "<sha> <day>"` (the commit carrying the trailer, an ancestor of main once
pushed; the latest landing wins) and, when it has not reached the stage yet, the stage (task_index.STAGES order: a record
already at or past it, live or user, keeps its stage, FIX.585). An open record becomes needs-verification. Done and
superseded records are left. Prints one line `ID path` per changed record (nothing when none), so the caller can stage them.
"""
from __future__ import annotations

import argparse
import datetime
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import task_index  # noqa: E402

IDS = re.compile(r"(?<![\w.-])((?:MAPEDIT|FIX|FEAT|PERF)\.\d+)\b")


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout


def fixes(root: Path, base: str, head: str = "HEAD") -> dict[str, str]:
    """Per ticket id: the newest commit of base..head whose `Fixes:` trailer names it (git's own trailer parsing)."""
    log = git(root, "log", "--format=%x01%H%x02%(trailers:key=Fixes,valueonly,unfold)", f"{base}..{head}")
    found: dict[str, str] = {}
    for entry in log.split("\x01")[1:]:
        sha, values = entry.split("\x02", 1)
        for ident in IDS.findall(values):
            found.setdefault(ident, sha)  # the log runs newest first
    return found


def before(current: str, stage: str) -> bool:
    """True when a record at stage `current` (empty: none) has not reached `stage` yet in the pipeline's order."""
    order = list(task_index.STAGES)
    return not current or current not in order or order.index(current) < order.index(stage)


def landed(rows: list[dict], fixed: dict[str, str]) -> list[dict]:
    """The records a `Fixes:` trailer names that are still active."""
    return [row for row in rows if row["id"] in fixed and row["status"] not in task_index.FINAL]


def move(root: Path, base: str, head: str = "HEAD", stage: str = "shots", dry: bool = False,
         day: str | None = None) -> list[dict]:
    rows = task_index.load(root)
    fixed = fixes(root, base, head)
    chosen = landed(rows, fixed)
    if not dry:
        day = day or datetime.date.today().isoformat()
        note = f"landed {day}; next: tools/verify_tickets.py capture --stage={stage}, a verifier's verdicts, apply"
        for row in chosen:
            task_index.set_landed(root, row, f"{fixed[row['id']][:12]} {day}")
            row = next(r for r in task_index.load(root) if r["id"] == row["id"])
            if row["status"] == "open":
                task_index.set_status(root, row, "needs-verification")
            if before(row.get("stage", ""), stage):
                task_index.set_stage(root, row, stage, note=note)
    return chosen


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", required=True, help="the main that was merged (base..head are the landed commits)")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--stage", default="shots", choices=list(task_index.STAGES))
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    for row in move(Path(args.root), args.base, args.head, args.stage, args.dry_run):
        print(row["id"], row["path"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
