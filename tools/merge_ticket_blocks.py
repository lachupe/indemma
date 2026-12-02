#!/usr/bin/env python3
"""Resolve a merge's conflicts in ticket records (docs/tasks/**/*.md) the one way they arise: two branches each appended a
block (a "Slice N" or an item line) to the same Handoff, or each changed a front-matter field. In the body both sides'
blocks are kept, the branch's (ours) first, then main's (theirs); inside the YAML front matter (between the first two
`---` lines) main's side is taken. tools/land.sh calls it from finish_conflicted_merge (FIX.789 follow-up, the coordinator
2026-12-02: its land-generic.sh did this with keep_both.py and retried; any other conflict stays the session's).

    tools/merge_ticket_blocks.py FILE...

Exit 0 when every file is free of conflict markers afterwards, 1 (naming the file) when one is not, 2 for usage."""
from __future__ import annotations

import re
import sys

MARK = re.compile(r"^(<<<<<<<|=======|>>>>>>>|\|\|\|\|\|\|\|)( |$)")


def resolve(text: str) -> str:
    out: list[str] = []
    dashes = 0
    state = None
    ours: list[str] = []
    theirs: list[str] = []
    in_front = False
    for line in text.split("\n"):
        if state is None:
            if line.startswith("<<<<<<< "):
                state, ours, theirs, in_front = "ours", [], [], dashes < 2
                continue
            if line == "---":
                dashes += 1
            out.append(line)
        elif state == "ours":
            if line.startswith("||||||| "):
                state = "base"
            elif line == "=======":
                state = "theirs"
            else:
                ours.append(line)
        elif state == "base":
            if line == "=======":
                state = "theirs"
        elif line.startswith(">>>>>>> "):
            out += theirs if in_front else ours + theirs
            state = None
        else:
            theirs.append(line)
    if state is not None:
        return text   # a conflict that never closes: left as it was, its markers say so
    return "\n".join(out)


def main(paths: list[str]) -> int:
    if not paths:
        print(__doc__, file=sys.stderr)
        return 2
    left = []
    for path in paths:
        with open(path, encoding="utf-8") as f:
            text = resolve(f.read())
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        if any(MARK.match(line) for line in text.split("\n")):
            left.append(path)
    for path in left:
        print(f"merge_ticket_blocks: conflict markers left in {path}", file=sys.stderr)
    return 1 if left else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
