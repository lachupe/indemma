#!/usr/bin/env python3
"""Which merged branch of a failed package a gate red belongs to (FIX.791 step 9c: a fix that passed its own gate lands).

    python3 tools/package_culprit.py --base=REV --reds=a_smoke,tests.test_x BRANCH [BRANCH ...]
    python3 tools/package_culprit.py --base=REV --woken=bake/a.py,data/x/ BRANCH [BRANCH ...]

tools/land_package.sh asks it when the package's quick gate is red: the reds are the gate record's `new_reds` (not shared
with main), the branches the ones the package merged (origin/NAME), REV the main the package started from. A red belongs to
a branch that edits the test itself; where no branch does, to every branch whose own change (REV...origin/NAME) picks
that test (tools/pick_tests.py: the fast and the suggested map-tier tests, the Python modules). Prints the branches to drop, one a line, and exits 0 when
every red belongs to at least one branch and at least one branch is left; else prints why and exits 1 (the package fails
as before: a red no branch reaches is the package's whole, or main's).

On 2026-12-02 one room of one branch stopped six packages in a row, each carrying the hand-layer fixes (FIX.774, FIX.767):
now that branch goes back to its session and the rest lands.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parent.parent


def git(*args: str, root: Path = ROOT) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout


def name_of(test: str) -> str:
    """One spelling for a test: `tests.test_x`, `tests/test_x.py`, `test_x` -> test_x; `a_smoke.gd` -> a_smoke."""
    test = test.strip().removeprefix("tests.").removeprefix("tests/")
    for suffix in (".py", ".gd"):
        test = test.removesuffix(suffix)
    return test


def picked_by(base: str, branch: str, root: Path = ROOT) -> tuple[set[str], set[str]]:
    """(the tests the branch edits itself, the tests its change picks: tools/pick_tests.py's fast and suggested map-tier
    tests and Python modules)."""
    files = [f for f in git("diff", "--name-only", f"{base}...origin/{branch}", root=root).split() if f]
    if not files:
        return set(), set()
    edited = {name_of(f) for f in files if f.startswith("tests/")}
    listed = ",".join(files)
    tool = [sys.executable, str(root / "tools/pick_tests.py"), f"--files={listed}"]
    found: set[str] = set()
    names = subprocess.run([*tool, "--format=names"], cwd=root, capture_output=True, text=True).stdout
    for line in names.splitlines():
        if line.startswith("# suggested (map tier): "):
            found |= {name_of(t) for t in line.split(": ", 1)[1].replace(",", " ").split()}
        elif line and not line.startswith("#"):
            found.add(name_of(line))
    selection = [sys.executable, str(root / "tools/gate_lists.py"), "--mode=land", "--kind=python", f"--files={listed}"]
    modules = subprocess.run(selection, cwd=root, capture_output=True, text=True).stdout
    found |= {name_of(m) for m in modules.split()}
    return edited, found | edited


def culprits(base: str, reds: list[str], branches: list[str],
             picker: Callable[[str, str], tuple[set[str], set[str]]] | None = None) -> tuple[list[str], dict[str, list[str]]]:
    """(branches to drop, per red the branches that reach it). A branch that edits the red test itself owns it first; only
    when none does, every branch whose change picks it (a change to the tests' machinery picks nearly all of them)."""
    picker = picker or picked_by
    reach = {branch: picker(base, branch) for branch in branches}
    owners = {}
    for red in reds:
        edited = [b for b in branches if name_of(red) in reach[b][0]]
        owners[red] = edited or [b for b in branches if name_of(red) in reach[b][1]]
    drop = [b for b in branches if any(b in owners[red] for red in reds)]
    return drop, owners


def woke(base: str, woken: list[str], branches: list[str], root: Path = ROOT) -> list[str]:
    """The branches whose own change (REV...origin/NAME) touches a file of `woken` (bake/needs.py waking_files(); a name ending in a slash is a
    folder): the culprits of a bake step that failed on what woke it."""
    def hit(path: str) -> bool:
        return any(path == name or (name.endswith("/") and path.startswith(name)) for name in woken)
    return [b for b in branches if any(hit(f) for f in git("diff", "--name-only", f"{base}...origin/{b}", root=root).split())]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", required=True)
    parser.add_argument("--reds", help="comma-separated: the gate record's new_reds")
    parser.add_argument("--woken", help="comma-separated: the files that woke the failed bake step (python3 -m bake.needs --wakes=STEP)")
    parser.add_argument("branches", nargs="+")
    args = parser.parse_args(argv)
    if args.woken is not None:
        found = woke(args.base, [w for w in args.woken.split(",") if w.strip()], args.branches)
        print("\n".join(found))
        return 0 if found else 1
    if args.reds is None:
        parser.error("--reds or --woken")
    reds = [r for r in args.reds.split(",") if r.strip()]
    if not reds:
        print("package_culprit: no red named: nothing to attribute", file=sys.stderr)
        return 1
    drop, owners = culprits(args.base, reds, args.branches)
    alone = [red for red, who in owners.items() if not who]
    if alone:
        print("package_culprit: no merged branch reaches " + ", ".join(alone) + ": the package fails whole", file=sys.stderr)
        return 1
    if len(drop) == len(args.branches):
        print("package_culprit: every branch reaches a red: nothing would be left", file=sys.stderr)
        return 1
    for red, who in owners.items():
        print(f"package_culprit: {red} <- {', '.join(who)}", file=sys.stderr)
    print("\n".join(drop))
    return 0


if __name__ == "__main__":
    sys.exit(main())
