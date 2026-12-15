#!/usr/bin/env python3
"""Resolves the merge conflicts that are only task bookkeeping (tools/land_package.sh, AGENTS principle 5).

    python3 tools/merge_task_views.py is-view PATH       # exit 0 when PATH is a generated task view (take either side, rebuild)
    python3 tools/merge_task_views.py record PATH        # mid-merge: resolve a ticket record's conflicts

Generated views (TODO.md, docs/tasks/pipeline.md, the category READMEs under docs/tasks/backlog) are replaced by
`tools/task_index.py rebuild` after the merge, so their conflicts carry no information (2026-11-14: a package dropped a branch
twice for pipeline.md alone).

A ticket record (FIX.791; three branches were dropped on 2026-12-02 for ticket text alone) is resolved hunk by hunk, the
first side being the package's (main and the branches merged before), the second the branch's:
- in the frontmatter, the keys of both sides are kept (one line each): `status:`, `stage:`, `branch:` and `stage_note:` from
  the side whose status is further along (done and superseded beat needs-verification, which beats needs-review, which beats
  the rest; a tie keeps the first side, main), every other key from the first side where it has it (main's `landed:`, its
  evidence fields), else from the second; a record that ends done or superseded loses its stale stage lines;
- in the body, both sides are kept, the first side's lines, then the second's (sections appended on both sides: an
  Unstaged note, Findings, a Slice block); a side equal to the other is kept once.
A hunk whose frontmatter lines are not one `key: value` each, or markers that do not close, is NOT resolved: exit 1, the
file untouched, and the caller drops the branch.
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

VIEWS = ("TODO.md", "docs/tasks/pipeline.md")
STAGE_KEYS = ("stage", "branch", "stage_note", "assignment")
KEYS = ("status", *STAGE_KEYS)
FINAL = {"done", "superseded"}


def is_view(path: str) -> bool:
    return path in VIEWS or bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/README\.md", path))


def is_record(path: str) -> bool:
    """A ticket record, whose conflicts `record` resolves."""
    return bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/[^/]+\.md", path)) and not is_view(path)


def rank(status: str) -> int:
    if status in FINAL:
        return 3
    return {"needs-verification": 2, "needs-review": 1}.get(status, 0)


def status_of(text: str) -> str:
    m = re.search(r'^status:\s*"?([a-z-]+)"?\s*$', text.split("\n---", 1)[0], re.M)
    return m.group(1) if m else ""


KEY_LINE = re.compile(r"^([A-Za-z_][\w-]*):")


def merged_frontmatter(side_a: list[str], side_b: list[str], pick_theirs: bool) -> list[str] | None:
    """One frontmatter hunk: the keys of both sides, KEYS from the further status, the rest from the first side first."""
    keyed_a, keyed_b = {}, {}
    for side, keyed in ((side_a, keyed_a), (side_b, keyed_b)):
        for line in side:
            match = KEY_LINE.match(line)
            if not match:
                return None
            keyed[match.group(1)] = line
    out = []
    for key in list(keyed_a) + [k for k in keyed_b if k not in keyed_a]:
        if key in KEYS:
            line = (keyed_b if pick_theirs else keyed_a).get(key)
        else:
            line = keyed_a.get(key, keyed_b.get(key))
        if line is not None:
            out.append(line)
    return out


def resolve_text(text: str, ours: str, theirs: str) -> str | None:
    """The conflicted record `text` with every hunk settled, or None when it must not be resolved.
    `ours` and `theirs` are the two sides' whole records (their statuses decide)."""
    lines = text.split("\n")
    if lines[0] != "---":
        return None
    close = next((i for i, l in enumerate(lines[1:], 1) if l == "---"), None)
    if close is None:
        return None
    pick_theirs = rank(status_of(theirs)) > rank(status_of(ours))
    out, i = [], 0
    while i < len(lines):
        if not lines[i].startswith("<<<<<<< "):
            out.append(lines[i]); i += 1; continue
        mid = next((j for j in range(i + 1, len(lines)) if lines[j] == "=======" or lines[j].startswith("======= ")), None)
        end = next((j for j in range(mid or i, len(lines)) if lines[j].startswith(">>>>>>> ")), None)
        if mid is None or end is None:
            return None
        side_a, side_b = lines[i + 1:mid], lines[mid + 1:end]
        base = next((k for k, l in enumerate(side_a) if l.startswith("|||||||")), None)
        if base is not None:
            side_a = side_a[:base]  # diff3 style: the common base is neither side
        if i < close:
            if end > close:
                return None   # a hunk across the frontmatter's end
            merged = merged_frontmatter(side_a, side_b, pick_theirs)
            if merged is None:
                return None
            out += merged
        else:
            out += side_a if side_a == side_b else side_a + side_b
        i = end + 1
    if any(l.startswith(("<<<<<<< ", ">>>>>>> ")) or l == "=======" for l in out):
        return None
    head_end = next(k for k, l in enumerate(out[1:], 1) if l == "---")
    if status_of("\n".join(out)) in FINAL:
        stale = re.compile(rf"({'|'.join(STAGE_KEYS)}):")
        out = [l for k, l in enumerate(out) if k > head_end or not stale.match(l)]
    return "\n".join(out)


def git_show(stage: int, path: str) -> str:
    done = subprocess.run(["git", "show", f":{stage}:{path}"], capture_output=True, text=True)
    return done.stdout if done.returncode == 0 else ""


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1] not in ("is-view", "record"):
        print(__doc__); return 5
    command, path = sys.argv[1:]
    if command == "is-view":
        return 0 if is_view(path) else 1
    if not is_record(path):
        return 1
    file = Path(path)
    resolved = resolve_text(file.read_text(), git_show(2, path), git_show(3, path))
    if resolved is None:
        return 1
    file.write_text(resolved)
    return 0


if __name__ == "__main__":
    sys.exit(main())
