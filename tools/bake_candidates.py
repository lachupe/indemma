#!/usr/bin/env python3
"""The branches meant for the next bake, and whether each was tested at exactly its commit (BAKE.189).

    tools/bake_candidates.py add BRANCH...     remember the pushed branch at its tip; the line says what its gate record holds
    tools/bake_candidates.py list              every candidate
    tools/bake_candidates.py drop BRANCH...
    tools/bake_candidates.py warn BRANCH...    only the named candidates that are not green (tools/land_package.sh prints them)

green; waits for the bake: red only in tests the gate itself says need the new world; red; not tested: no whole landing gate of that commit, or the
branch moved since it was added. It starts nothing: it names the command that tests the branch on the rented machine. It refuses nothing.
"""
from __future__ import annotations

import argparse
import fcntl
import json
import os
import sys
from contextlib import contextmanager
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402
from tools import gate_results  # noqa: E402

GREEN, WAITS, RED, UNTESTED = "green", "waits for the bake", "red", "not tested"


@contextmanager
def opened():
    path = Path(paths.storage()) / "bake-candidates.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        before = path.read_text() if path.exists() else ""
        held = json.loads(before or "{}")
        yield held
        after = json.dumps(held, indent=1) + "\n"
        if after != before:
            fresh = path.with_suffix(".new")
            fresh.write_text(after)
            fresh.replace(path)


def plain(branch: str) -> str:
    return branch.removeprefix("refs/remotes/").removeprefix("origin/")


def tip(branch: str) -> str:
    return gate_results.git("rev-parse", "--verify", "-q", f"refs/remotes/origin/{branch}")


def judge(record: dict) -> tuple[str, str]:
    if record.get("dirty"):
        return UNTESTED, "its gate ran on a dirty tree"
    if record.get("full_gate") is not True:
        return UNTESTED, "its gate was not a whole landing gate"
    if record.get("status") not in (0, 1) or record.get("not_run"):
        return UNTESTED, "its gate did not run every test"
    waiting = set(record.get("bake_reds") or [])
    shared = set(record.get("shared_reds") or []) if record.get("main_known") else set()
    reds = set(record.get("reds") or []) - waiting - shared
    passed, reasons = gate_results.accepted(record)
    if not passed and (reds or record.get("checks_failed") or not waiting):
        return RED, "; ".join(reasons)
    return (WAITS, " ".join(sorted(waiting))) if waiting else (GREEN, "")


def state(branch: str, sha: str) -> tuple[str, str]:
    now = tip(branch)
    if now != sha:
        return UNTESTED, f"the branch moved to {now[:10]}: add it again" if now else "origin has no such branch"
    try:
        record = json.loads(gate_results.record_path(sha).read_text())
    except FileNotFoundError:
        return UNTESTED, "no gate record of this commit"
    except (OSError, ValueError):
        return UNTESTED, "its gate record cannot be read"
    return judge(record)


def line(branch: str, sha: str) -> str:
    verdict, why = state(branch, sha)
    test = f"; test it: {paths.storage()}/rented/rented.sh gate {branch} --landing" if verdict == UNTESTED and tip(branch) else ""
    return f"{verdict}: {branch} @ {sha[:10]}{f' ({why})' if why else ''}{test}"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("add", "list", "drop", "warn"))
    parser.add_argument("branches", nargs="*")
    args = parser.parse_args()
    if bool(args.branches) == (args.command == "list"):
        parser.error("list takes no branch" if args.branches else f"{args.command} BRANCH...")
    branches, code = [plain(branch) for branch in args.branches], 0
    if args.command != "drop":
        gate_results.git("fetch", "-q", "origin")
    with opened() as held:
        for branch in branches:
            if args.command == "add" and tip(branch):
                held[branch] = tip(branch)
                print(line(branch, held[branch]))
            elif args.command == "add":
                print(f"bake_candidates: origin has no branch {branch}: push it first", file=sys.stderr)
                code = 1
            elif args.command == "drop" and held.pop(branch, None) is None:
                print(f"bake_candidates: {branch} is no candidate")
        if args.command in ("list", "warn"):
            for branch, sha in held.items():
                if args.command == "list" or (branch in branches and state(branch, sha)[0] != GREEN):
                    print(line(branch, sha))
    return code


if __name__ == "__main__":
    sys.exit(main())
