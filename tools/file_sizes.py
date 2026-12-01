#!/usr/bin/env python3
"""The file-size ratchet's list (AGT.8, FEAT.135): tests/size_allowlist.json holds each tracked src/**/*.gd,
bake/**/*.py, tools/**/*.py and tests/**/*.gd over 800 lines with its line count; tests/test_file_sizes.py fails when a listed file
grows, when an entry is above the file's size (lower it) or when an unlisted file passes 1200 lines.

    tools/file_sizes.py --write [--order-from FILE]   rewrite the list from today's tree. Entries keep the order they
        have; new ones go after, by size. --order-from takes the output of
        `tools/agent_cost.py --reads --order --min-lines=1000` (tab separated, path in the first column): its paths come
        first in its order. The test never reads transcripts; only this one-time ordering did.
    tools/file_sizes.py --lower                       lower every entry to its file's size; drop entries at or below the list floor
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIST = ROOT / "tests/size_allowlist.json"
GLOBS = (("src/", ".gd"), ("bake/", ".py"), ("tools/", ".py"), ("tests/", ".gd"))
FLOOR = 800     # a file above this is listed
LIMIT = 1200    # an unlisted file above this fails


def tracked(root: Path = ROOT) -> list[str]:
    out = subprocess.run(["git", "ls-files", "-z"], cwd=root, capture_output=True, check=True).stdout
    return [p for p in out.decode().split("\0") if p and any(p.startswith(d) and p.endswith(s) for d, s in GLOBS)]


def line_counts(root: Path = ROOT) -> dict[str, int]:
    counts = {}
    for rel in tracked(root):
        file = root / rel
        if file.is_file() and not file.is_symlink():
            counts[rel] = len(file.read_bytes().splitlines())
    return counts


def load(path: Path = LIST) -> dict[str, int]:
    return json.loads(path.read_text())["files"]


def write(files: dict[str, int], path: Path = LIST) -> None:
    doc = {
        "about": ("File-size ratchet (AGT.8): every src/**/*.gd, bake/**/*.py, tools/**/*.py, tests/**/*.gd over %d lines with its "
                  "count. A listed file may not grow, an entry may not exceed the file (lower it: tools/file_sizes.py "
                  "--lower), an unlisted file may not pass %d lines. Order: most-read first "
                  "(tools/agent_cost.py --reads --order, 2026-10-30). Checked by tests/test_file_sizes.py.") % (FLOOR, LIMIT),
        "files": files,
    }
    path.write_text(json.dumps(doc, indent=1) + "\n")


def main(argv: list[str]) -> int:
    counts = line_counts()
    if "--lower" in argv:
        old = load()
        write({p: counts[p] for p in old if p in counts and counts[p] > FLOOR})
        return 0
    if "--write" in argv:
        order: list[str] = []
        if "--order-from" in argv:
            for line in Path(argv[argv.index("--order-from") + 1]).read_text().splitlines()[1:]:
                order.append(line.split("\t", 1)[0])
        elif LIST.is_file():
            order = list(load())
        big = {p: n for p, n in counts.items() if n > FLOOR}
        ranked = [p for p in dict.fromkeys(order) if p in big]
        ranked += sorted((p for p in big if p not in ranked), key=lambda p: (-big[p], p))
        write({p: big[p] for p in ranked})
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
