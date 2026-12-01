#!/usr/bin/env python3
"""The landing queue, batched (the user, 2026-11-14: "collect a few changes and land them at once"; 2026-11-15: "always try to
bake batches of packages"; five one- to three-branch packages had each paid a 30-60 min bake that night).

    tools/landing_queue.py add NAME [--alone] [--changelog-file=F] [--spec-order=F] BRANCH...
    tools/landing_queue.py show
    tools/landing_queue.py absorb [--have=BRANCH]...        (tools/land_package.sh calls it as a package starts)

The queue is <storage>/landing-queue.txt (--queue=FILE names another), one waiting package a line, the arguments of
tools/land_package.sh. Batching is the default, in both places a line could stay small:
- `add` puts the branches into the line that already waits (its name stays), unless that line or the new one is `--alone`;
- `absorb` takes every waiting line that is not `--alone` out of the queue and prints its branches (`branch X`), changelog
  files (`changelog F`) and spec orders (`order F`), which the starting package merges with its own: so a package started by
  hand, and the queue's first line when its turn comes, carry everything that waits, with one bake.
`--alone` is for a package that must not share a bake (a risky branch one wants to be able to drop by itself).
Exit 0; 2 for usage."""
from __future__ import annotations

import fcntl
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OPTIONS = ("--changelog-file=", "--spec-order=")


def default_queue() -> Path:
    done = subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "storage"], capture_output=True, text=True)
    return Path(done.stdout.strip().splitlines()[0]) / "landing-queue.txt"


def parse(line: str) -> dict:
    words = line.split()
    entry = {"name": words[0], "alone": False, "options": [], "branches": []}
    for word in words[1:]:
        if word == "--alone":
            entry["alone"] = True
        elif word.startswith("-"):
            entry["options"].append(word)
        elif word not in entry["branches"]:
            entry["branches"].append(word)
    return entry


def text(entry: dict) -> str:
    return " ".join([entry["name"], *(["--alone"] if entry["alone"] else []), *entry["options"], *entry["branches"]])


def merge(into: dict, other: dict) -> None:
    for key in ("options", "branches"):
        into[key] += [word for word in other[key] if word not in into[key]]


def main() -> int:
    args = sys.argv[1:]
    queue = None
    for word in list(args):
        if word.startswith("--queue="):
            queue = Path(word.split("=", 1)[1])
            args.remove(word)
    if not args or args[0] not in ("add", "show", "absorb"):
        print(__doc__, file=sys.stderr)
        return 2
    queue = queue or default_queue()
    queue.parent.mkdir(parents=True, exist_ok=True)
    with open(queue, "a+") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        handle.seek(0)
        entries = [parse(line) for line in handle.read().splitlines() if line.split()]
        command, rest = args[0], args[1:]
        if command == "show":
            for entry in entries:
                print(text(entry))
            waiting = [e for e in entries if not e["alone"]]
            if len(waiting) > 1:
                print(f"landing_queue: {len(waiting)} lines wait; the next package takes all of them as one "
                      f"({sum(len(e['branches']) for e in waiting)} branches, one bake)")
            return 0
        if command == "add":
            if len(rest) < 2:
                print("landing_queue: add NAME BRANCH...", file=sys.stderr)
                return 2
            new = parse(" ".join(rest))
            if not new["branches"]:
                print("landing_queue: name at least one branch", file=sys.stderr)
                return 2
            target = None if new["alone"] else next((e for e in entries if not e["alone"]), None)
            if target is None:
                entries.append(new)
                print(f"landing_queue: queued {text(new)}")
            else:
                merge(target, new)
                print(f"landing_queue: batched into the waiting package: {text(target)}")
        else:   # absorb
            have = [word.split("=", 1)[1] for word in rest if word.startswith("--have=")]
            for entry in [e for e in entries if not e["alone"]]:
                entries.remove(entry)
                print(f"from {entry['name']}")
                for option in entry["options"]:
                    for prefix, kind in zip(OPTIONS, ("changelog", "order")):
                        if option.startswith(prefix):
                            print(f"{kind} {option[len(prefix):]}")
                for branch in entry["branches"]:
                    if branch not in have:
                        have.append(branch)
                        print(f"branch {branch}")
        handle.seek(0)
        handle.truncate()
        handle.write("".join(text(entry) + "\n" for entry in entries))
    return 0


if __name__ == "__main__":
    sys.exit(main())
