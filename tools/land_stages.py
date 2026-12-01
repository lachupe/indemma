#!/usr/bin/env python3
"""After a landing: the tickets the landed branches carry go to the pipeline stage `shots` (screenshot verification).

    python3 tools/land_stages.py --base=REV [--head=HEAD] [--stage=shots] [--dry-run]

land.sh runs it under the lock, after the gate passed and beside the CHANGELOG entry, with --base the main it merged
(so base..head are the landed branches' commits). A ticket is landed when
  - its record's `branch` field (name@sha, set by `task_index.py stage --branch`) names a branch merged in base..head
    (a merge commit's "Merge (remote-tracking) branch 'origin/NAME'") or the branch being landed, or a sha in base..head;
  - or a commit message in base..head names its id (subject, body or trailers: MAPEDIT.623, FIX.509).
Of those, the active ones that are fixed (status needs-verification) or were in a landing stage (gate, package, baking)
move to the stage; their status is not changed. Done, superseded and open-without-a-landing-stage records are left.
A move only goes forward in task_index.STAGES: a record already at the stage or past it (live, user: the user's page) stays,
so a landing that names a ticket on the user's page does not take it back to the screenshot check (FIX.585).
Prints one line `ID path` per moved record (nothing when none), so the caller can stage the paths.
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
MERGED = re.compile(r"^Merge (?:remote-tracking )?branch '(?:origin/)?([^']+)'", re.M)
LANDING_STAGES = {"gate", "package", "baking"}


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout


def landed_facts(root: Path, base: str, head: str) -> tuple[set[str], set[str], set[str]]:
    """(ids named in the commit messages, branch names merged, commit shas) of base..head."""
    log = git(root, "log", "--format=%x01%H%x02%B", f"{base}..{head}")
    ids, branches, shas = set(), set(), set()
    for entry in log.split("\x01")[1:]:
        sha, body = entry.split("\x02", 1)
        shas.add(sha)
        ids |= set(IDS.findall(body))
        branches |= set(MERGED.findall(body))
    current = subprocess.run(["git", "-C", str(root), "symbolic-ref", "--short", "-q", "HEAD"],
                             capture_output=True, text=True).stdout.strip()
    if current:
        branches.add(current)
    return ids, branches, shas


def branch_landed(field: str, branches: set[str], shas: set[str]) -> bool:
    name, _, sha = str(field or "").partition("@")
    if name and name.removeprefix("origin/") in branches:
        return True
    return len(sha) >= 7 and any(s.startswith(sha) for s in shas)


def before(current: str, stage: str) -> bool:
    """True when a record at stage `current` (empty: none) has not reached `stage` yet in the pipeline's order."""
    order = list(task_index.STAGES)
    return not current or current not in order or order.index(current) < order.index(stage)


def landed(rows: list[dict], ids: set[str], branches: set[str], shas: set[str], stage: str = "shots") -> list[dict]:
    """The records to move: named or carried by a landed branch, active, fixed or in a landing stage, and before `stage`."""
    out = []
    for row in rows:
        if row["status"] in task_index.FINAL or not before(row.get("stage", ""), stage):
            continue
        if row["id"] not in ids and not branch_landed(row.get("branch", ""), branches, shas):
            continue
        if row["status"] == "needs-verification" or row.get("stage") in LANDING_STAGES:
            out.append(row)
    return out


def move(root: Path, base: str, head: str = "HEAD", stage: str = "shots", dry: bool = False) -> list[dict]:
    rows = task_index.load(root)
    ids, branches, shas = landed_facts(root, base, head)
    chosen = landed(rows, ids, branches, shas, stage)
    if not dry:
        day = datetime.date.today().isoformat()
        note = f"landed {day}; next: tools/verify_tickets.py capture --stage={stage}, a verifier's verdicts, apply"
        for row in chosen:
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
