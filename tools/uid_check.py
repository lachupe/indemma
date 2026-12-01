#!/usr/bin/env python3
"""A new or renamed script must come with its .uid (2026-11-28: two landing packages failed before the bake on a
tests/*.gd and a tools/*.gd added without NAME.gd.uid; the branch's gate had passed, because no import had run in its
worktree, so the .uid did not exist there to be seen untracked).

    tools/uid_check.py [--base=REV] [--committed] [--root=DIR]   prints one line per script whose .uid is not tracked;
                                                                  --list-absent prints those whose .uid is not on disk
Used by tools/quick_gate.sh (step 6, which imports once when a .uid is absent on disk) and tools/handover_check.py.
Exit 0 when every new or renamed *.gd / *.gdshader has its .uid tracked, 1 when not.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

SUFFIXES = (".gd", ".gdshader")


def _git(root: Path, *args: str) -> list[str]:
    done = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True)
    return done.stdout.splitlines() if done.returncode == 0 else []


def merge_base(root: Path) -> str:
    done = subprocess.run(["git", "merge-base", "origin/main", "HEAD"], cwd=root, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else "origin/main"


def new_scripts(root: Path, base: str, committed: bool = False) -> list[str]:
    """Scripts added or renamed against base: committed only (base..HEAD), or the working tree and untracked too."""
    if committed:
        found = _git(root, "diff", "--name-only", "--diff-filter=AR", base, "HEAD", "--")
    else:
        found = _git(root, "diff", "--name-only", "--diff-filter=AR", base, "--") + \
            _git(root, "ls-files", "--others", "--exclude-standard")
    return sorted({p for p in found if p.endswith(SUFFIXES)})


def tracked(root: Path, committed: bool) -> set[str]:
    return set(_git(root, "ls-tree", "-r", "--name-only", "HEAD") if committed else _git(root, "ls-files"))


def untracked_uids(root: Path, base: str, committed: bool = False) -> list[str]:
    """The .uid files (of new or renamed scripts) that are not tracked."""
    have = tracked(root, committed)
    return [p + ".uid" for p in new_scripts(root, base, committed) if p + ".uid" not in have]


def absent_on_disk(root: Path, uids: list[str]) -> list[str]:
    return [u for u in uids if not (root / u).is_file()]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--base", default="")
    parser.add_argument("--committed", action="store_true")
    parser.add_argument("--list-absent", action="store_true")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    args = parser.parse_args()
    root = Path(args.root)
    missing = untracked_uids(root, args.base or merge_base(root), args.committed)
    if args.list_absent:
        missing = absent_on_disk(root, missing)
    if missing:
        print("\n".join(missing))
    return 1 if missing and not args.list_absent else 0


if __name__ == "__main__":
    sys.exit(main())
