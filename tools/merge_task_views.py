#!/usr/bin/env python3
"""Resolves the merge conflicts that are only task bookkeeping (tools/land_package.sh, AGENTS principle 5).

    python3 tools/merge_task_views.py is-view PATH       # exit 0 when PATH is a generated task view (take either side, rebuild)
    python3 tools/merge_task_views.py record PATH        # mid-merge: resolve a ticket record whose conflict is frontmatter only

Generated views (TODO.md, docs/tasks/pipeline.md, the category READMEs under docs/tasks/backlog) are replaced by
`tools/task_index.py rebuild` after the merge, so their conflicts carry no information (2026-11-14: a package dropped a branch
twice for pipeline.md alone). A ticket record conflicts legitimately when one branch moved `stage:`/`branch:`/`stage_note:` and
the other changed `status:`; every hunk inside the frontmatter that touches only those four keys is settled by taking the side
whose status is further along (done and superseded beat needs-verification, which beats needs-review, which beats the rest; a tie
keeps the first side, main), and a record that ends done or superseded loses its stale stage lines. A hunk in the body or on
any other key is NOT resolved: exit 1, the file untouched, and the caller drops the branch.
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

VIEWS = ("TODO.md", "docs/tasks/pipeline.md")
STAGE_KEYS = ("stage", "branch", "stage_note")
KEYS = ("status", *STAGE_KEYS)
FINAL = {"done", "superseded"}


def is_view(path: str) -> bool:
    return path in VIEWS or bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/README\.md", path))


def rank(status: str) -> int:
    if status in FINAL:
        return 3
    return {"needs-verification": 2, "needs-review": 1}.get(status, 0)


def status_of(text: str) -> str:
    m = re.search(r'^status:\s*"?([a-z-]+)"?\s*$', text.split("\n---", 1)[0], re.M)
    return m.group(1) if m else ""


def resolve_text(text: str, ours: str, theirs: str) -> str | None:
    """The conflicted record `text` with each frontmatter-only hunk settled, or None when it must not be resolved.
    `ours` and `theirs` are the two sides' whole records (their statuses decide)."""
    lines = text.split("\n")
    if lines[0] != "---":
        return None
    close = next((i for i, l in enumerate(lines[1:], 1) if l == "---"), None)
    if close is None:
        return None
    pick_theirs = rank(status_of(theirs)) > rank(status_of(ours))
    keys = re.compile(rf"({'|'.join(KEYS)}):")
    out, i = [], 0
    while i < len(lines):
        if not lines[i].startswith("<<<<<<< "):
            out.append(lines[i]); i += 1; continue
        mid = next((j for j in range(i + 1, len(lines)) if lines[j].startswith("=======")), None)
        end = next((j for j in range(mid or i, len(lines)) if lines[j].startswith(">>>>>>> ")), None)
        if mid is None or end is None or end > close:
            return None
        side_a, side_b = lines[i + 1:mid], lines[mid + 1:end]
        if any(not keys.match(l) for l in side_a + side_b):
            return None
        out += side_b if pick_theirs else side_a
        i = end + 1
    head_end = next(k for k, l in enumerate(out[1:], 1) if l == "---")
    if any(l.startswith(("<<<<<<< ", "=======", ">>>>>>> ")) for l in out):
        return None   # a conflict outside the frontmatter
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
    if not re.fullmatch(r"docs/tasks/backlog/[^/]+/[^/]+\.md", path):
        return 1
    file = Path(path)
    resolved = resolve_text(file.read_text(), git_show(2, path), git_show(3, path))
    if resolved is None:
        return 1
    file.write_text(resolved)
    return 0


if __name__ == "__main__":
    sys.exit(main())
