#!/usr/bin/env python3
"""Does every branch's work survive the integration merge? Run on the merged integration branch before a landing package.

    python3 tools/merge_survival.py [--into=HEAD] [--base=origin/main] BRANCH [BRANCH ...]     exit 0 all kept, 1 lines lost

For each BRANCH: the lines it adds against its merge base with --base (`git diff -U0`), each looked up (stripped) in the
same file at --into. A line a branch added that the merged tree no longer has is printed with its file. Ticket notes
(*.md) are skipped: their merges keep both notes and reflow them. Lines under 4 characters (braces, `fi`) are skipped.

Why (2026-11-22, landing s1122c): a hand-resolved conflict in heights_hand.json kept only the new statement ids, so the
ground-bumps branch's CHANGED HS.685-687 were lost and MAPEDIT.951 failed after a 25-minute bake. A conflicted hand layer
goes through tools/hand_merge.py; this check catches what any merge, by hand or by tool, dropped.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from collections import defaultdict


def git(*args: str) -> str:
    return subprocess.run(["git", *args], capture_output=True, text=True, check=False).stdout


def lost_lines(branch: str, into: str, base: str) -> dict[str, list[str]]:
    """{file: [added line, ...]} for the lines BRANCH adds against its merge base with BASE that INTO does not hold."""
    fork = git("merge-base", branch, base).strip() or base
    lost: dict[str, list[str]] = defaultdict(list)
    have: dict[str, set[str]] = {}
    path = None
    for line in git("diff", "-U0", "--no-renames", fork, branch).splitlines():
        if line.startswith("+++ "):
            path = None if line == "+++ /dev/null" else line[6:]
            continue
        if path is None or not line.startswith("+") or path.endswith(".md"):
            continue
        text = line[1:].strip()
        if len(text) < 4:
            continue
        if path not in have:
            have[path] = {row.strip() for row in git("show", f"{into}:{path}").splitlines()}
        if text not in have[path]:
            lost[path].append(text)
    return dict(lost)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("branches", nargs="+")
    parser.add_argument("--into", default="HEAD")
    parser.add_argument("--base", default="origin/main")
    a = parser.parse_args(argv)
    bad = 0
    for branch in a.branches:
        lost = lost_lines(branch, a.into, a.base)
        count = sum(len(rows) for rows in lost.values())
        bad += count
        print(f"{branch}: {'all added lines kept' if not count else f'{count} added line(s) LOST'}")
        for path, rows in lost.items():
            print(f"    {path}: {len(rows)}")
            for row in rows[:5]:
                print(f"        {row[:120]}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
