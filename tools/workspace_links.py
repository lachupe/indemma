#!/usr/bin/env python3
"""The workspace folder's links to the workflow checkout (FEAT.656): a session started in the folder that holds the
checkouts finds the skills and the worker types of every harness there, read from one clean clone of main.

    tools/workspace_links.py [--workspace=DIR] [--checkout=DIR] [--advance]

WORKSPACE defaults to the folder above this checkout, CHECKOUT to WORKSPACE/.indemma-workflow. Each of LINKS in the
workspace becomes a relative link to the same path in the checkout; a link already right is left, a link elsewhere is
moved, a real file or folder in the way is reported and kept (exit 1). --advance first brings the checkout to
origin/main (fetch, detached checkout), refusing a checkout with changes. Each change is one `workspace_links:` line.
"""
import argparse
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINKS = (".claude/skills", ".claude/agents", ".agents/skills", ".agents/agents", ".codex/agents")


def say(line: str) -> None:
    print(f"workspace_links: {line}")


def git(checkout: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(checkout), *args], capture_output=True, text=True, check=True).stdout.strip()


def advance(checkout: Path) -> bool:
    if git(checkout, "status", "--porcelain"):
        say(f"{checkout.name} has changes: not moved")
        return False
    before = git(checkout, "rev-parse", "--short", "HEAD")
    git(checkout, "fetch", "-q", "origin")
    target = git(checkout, "rev-parse", "--short", "origin/main")
    if target == before:
        say(f"{checkout.name} already at {target}")
        return True
    git(checkout, "checkout", "-q", "--detach", "origin/main")
    say(f"{checkout.name} at {target} (from {before})")
    return True


def link(workspace: Path, checkout: Path, name: str) -> bool:
    place = workspace / name
    target = os.path.relpath(checkout / name, place.parent)
    if place.is_symlink():
        if os.readlink(place) == target:
            return True
        place.unlink()
        place.symlink_to(target)
        say(f"{name} -> {target} (moved)")
        return True
    if place.exists():
        say(f"{name} is a real file or folder: kept, not linked (move it away and run again)")
        return False
    place.parent.mkdir(parents=True, exist_ok=True)
    place.symlink_to(target)
    say(f"{name} -> {target} (made)")
    return True


def run(workspace: Path, checkout: Path, move: bool) -> int:
    if not (checkout / ".git").exists():
        say(f"no workflow checkout at {checkout.name}")
        return 1
    done = advance(checkout) if move else True
    done = all([link(workspace, checkout, name) for name in LINKS]) and done
    return 0 if done else 1


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--workspace", type=Path, default=ROOT.parent)
    parser.add_argument("--checkout", type=Path)
    parser.add_argument("--advance", action="store_true")
    args = parser.parse_args(argv)
    workspace = args.workspace.resolve()
    try:
        return run(workspace, (args.checkout or workspace / ".indemma-workflow").resolve(), args.advance)
    except subprocess.CalledProcessError as error:
        say(f"git {' '.join(error.cmd[3:])} failed: {error.stderr.strip()}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
