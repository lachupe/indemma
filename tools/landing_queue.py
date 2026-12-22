#!/usr/bin/env python3
"""The landing queue, batched (the user, 2026-11-14: "collect a few changes and land them at once"; 2026-11-15: "always try to
bake batches of packages"; five one- to three-branch packages had each paid a 30-60 min bake that night).

    tools/landing_queue.py add NAME [--alone] [--changelog-file=F] [--spec-order=F] [--specs-applied=F] BRANCH...
    tools/landing_queue.py show
    tools/landing_queue.py absorb [--have=BRANCH]...        (tools/land_package.sh calls it as a package starts)
    tools/landing_queue.py start                           start the first line when no package runs
    tools/landing_queue.py resume NAME                     first in the queue: `--resume NAME` (tools/land_package.sh, FIX.791 9c)

`add` starts the queue too (FIX.789: a line added after a package had ended sat idle until started by hand): when no package
runs (tools/godot_slot.sh --package-status), the first line leaves the queue and tools/land_package.sh starts with it,
detached. `--no-start` only queues. LANDING_QUEUE_STATUS and LANDING_QUEUE_START (commands) stand in for the two (the tests).

The queue is <storage>/landing-queue.txt (--queue=FILE names another), one waiting package a line, the arguments of
tools/land_package.sh. Batching is the default, in both places a line could stay small:
- `add` puts the branches into the line that already waits (its name stays), unless that line or the new one is `--alone`;
- `absorb` takes every waiting line that is not `--alone` out of the queue and prints its branches (`branch X`), changelog
  files (`changelog F`), spec orders (`order F`) and lists of applied specs (`stated F`), which the starting package merges with its own: so a package started by
  hand, and the queue's first line when its turn comes, carry everything that waits, with one bake.
`--alone` is for a package that must not share a bake (a risky branch one wants to be able to drop by itself).
`resume NAME` puts the line `--resume NAME` FIRST: a failed package that dropped its red branches goes on before anything
else, alone (absorb never takes it, add never batches into it); land_package.sh calls it with --no-start, as it ends.
Exit 0; 2 for usage."""
from __future__ import annotations

import fcntl
import json
import os
import shlex
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import status_store  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OPTIONS = ("--changelog-file=", "--spec-order=", "--specs-applied=")


def default_queue() -> Path:
    done = subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "storage"], capture_output=True, text=True)
    return Path(done.stdout.strip().splitlines()[0]) / "landing-queue.txt"


def parse(line: str) -> dict:
    words = line.split()
    if words[0] == "--resume" and len(words) > 1:
        # the branches named after a resume are the ones whose new commits it merges (a bare resume reuses land/NAME as it
        # stands); they are kept when the queue is written back (2026-12-03: an `add` rewrote "--resume doors BRANCH" to
        # "--resume doors" twice, and the resume failed again on the fix it never merged)
        return {"name": words[1], "resume": True, "alone": True, "options": [],
                "branches": [w for w in dict.fromkeys(words[2:]) if not w.startswith("-")]}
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
    if entry.get("resume"):
        return " ".join(["--resume", entry["name"], *entry["branches"]])
    return " ".join([entry["name"], *(["--alone"] if entry["alone"] else []), *entry["options"], *entry["branches"]])


def merge(into: dict, other: dict) -> None:
    for key in ("options", "branches"):
        into[key] += [word for word in other[key] if word not in into[key]]


def entry_key(entry: dict) -> str:
    return f"resume:{entry['name']}" if entry.get("resume") else entry["name"]


def times_path(queue: Path) -> Path:
    return queue.with_name(queue.name + ".times.json")


def load_times(queue: Path) -> dict[str, int]:
    path = times_path(queue)
    try:
        data = json.loads(path.read_text())
    except (OSError, ValueError):
        return {}
    return {k: int(v) for k, v in data.items() if isinstance(k, str) and isinstance(v, int)}


def save_times(queue: Path, entries: list[dict], times: dict[str, int]) -> None:
    keep = {entry_key(entry) for entry in entries}
    pruned = {k: v for k, v in times.items() if k in keep}
    path = times_path(queue)
    if pruned:
        path.write_text(json.dumps(pruned, sort_keys=True) + "\n")
    elif path.exists():
        path.unlink()


def package_running() -> bool:
    """Whether a landing package runs now (tools/godot_slot.sh --package-status exits 0 when one does)."""
    command = shlex.split(os.environ.get("LANDING_QUEUE_STATUS", "")) or [str(ROOT / "tools/godot_slot.sh"), "--package-status"]
    return subprocess.run(command, capture_output=True).returncode == 0


def start(entry: dict, queued_at: int | None = None) -> None:
    """tools/land_package.sh with the line's arguments, detached: it outlives this call and the shell that made it."""
    command = shlex.split(os.environ.get("LANDING_QUEUE_START", "")) or [str(ROOT / "tools/land_package.sh")]
    env = {**os.environ, "LAND_PACKAGE_QUEUED_AT": str(queued_at)} if queued_at is not None else None
    subprocess.Popen([*command, *text(entry).split()], cwd=ROOT, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL, start_new_session=True, env=env)
    print(f"landing_queue: no package ran: started {entry['name']} (tools/land_package.sh {text(entry)})")


def main() -> int:
    args = sys.argv[1:]
    queue = None
    for word in list(args):
        if word.startswith("--queue="):
            queue = Path(word.split("=", 1)[1])
            args.remove(word)
    no_start = "--no-start" in args
    args = [word for word in args if word != "--no-start"]
    if not args or args[0] not in ("add", "show", "absorb", "start", "resume", "pop"):
        print(__doc__, file=sys.stderr)
        return 2
    queue = queue or default_queue()
    queue.parent.mkdir(parents=True, exist_ok=True)
    with open(queue, "a+") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        handle.seek(0)
        entries = [parse(line) for line in handle.read().splitlines() if line.split()]
        times = load_times(queue)
        command, rest = args[0], args[1:]
        starting = None
        starting_at = None
        if command == "start":
            if entries and not package_running():
                starting = entries.pop(0)
                starting_at = times.pop(entry_key(starting), time.time_ns())
            elif not entries:
                print("landing_queue: the queue is empty")
            else:
                print("landing_queue: a package runs; it starts the next line when it ends")
        elif command == "pop":
            if entries:
                popped = entries.pop(0)
                queued_at = times.pop(entry_key(popped), time.time_ns())
                print(f"{queued_at} {text(popped)}")
        elif command == "show":
            for entry in entries:
                print(text(entry))
            waiting = [e for e in entries if not e["alone"]]
            if len(waiting) > 1:
                print(f"landing_queue: {len(waiting)} lines wait; the next package takes all of them as one "
                      f"({sum(len(e['branches']) for e in waiting)} branches, one bake)")
            return 0
        if command == "resume":
            if len(rest) != 1 or rest[0].startswith("-"):
                print("landing_queue: resume NAME", file=sys.stderr)
                return 2
            entries = [e for e in entries if not (e.get("resume") and e["name"] == rest[0])]
            resumed = parse(f"--resume {rest[0]}")
            entries.insert(0, resumed)
            times[entry_key(resumed)] = time.time_ns()
            print(f"landing_queue: first in the queue: --resume {rest[0]}")
            if not no_start and not package_running():
                starting = entries.pop(0)
                starting_at = times.pop(entry_key(starting), time.time_ns())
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
                times[entry_key(new)] = time.time_ns()
                print(f"landing_queue: queued {text(new)}")
            else:
                merge(target, new)
                times.setdefault(entry_key(target), time.time_ns())
                print(f"landing_queue: batched into the waiting package: {text(target)}")
            if not no_start and not package_running():
                starting = entries.pop(0)
                starting_at = times.pop(entry_key(starting), time.time_ns())
        elif command == "absorb":
            have = [word.split("=", 1)[1] for word in rest if word.startswith("--have=")]
            for entry in [e for e in entries if not e["alone"]]:
                entries.remove(entry)
                print(f"from {entry['name']}")
                for option in entry["options"]:
                    for prefix, kind in zip(OPTIONS, ("changelog", "order", "stated")):
                        if option.startswith(prefix):
                            print(f"{kind} {option[len(prefix):]}")
                for branch in entry["branches"]:
                    if branch not in have:
                        have.append(branch)
                        print(f"branch {branch}")
        handle.seek(0)
        handle.truncate()
        handle.write("".join(text(entry) + "\n" for entry in entries))
        save_times(queue, entries, times)
    if command == "add" and queue == default_queue():
        status_store.append("queue", {"package": new["name"], "line": text(target or new), "branches": new["branches"]}, root=ROOT)
    if starting is not None and queue == default_queue():
        status_store.append("queue", {"package": starting["name"], "line": text(starting), "branches": starting["branches"],
                                      "started": "yes"}, root=ROOT)
    if starting is not None:
        start(starting, starting_at)
    return 0


if __name__ == "__main__":
    sys.exit(main())
