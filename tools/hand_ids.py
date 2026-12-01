#!/usr/bin/env python3
"""The hand layers' ids (HS.n of heights_hand.json, LH.n and LK.n of land_hand.json, RV.n, RH.n, ...): reserved through origin as
tools/task_index.py reserves a ticket's, so two branches never take the same number (2026-11-07: P1.8's Weathertop statements and
batch B2's Glanduin took HS.160-163 on two branches; the bake stops on a duplicate id).

    python3 tools/hand_ids.py new HS [--count=4] [--above=165]   # reserves and prints the next free ids (refs/tickets/HS.<n> on origin)
    python3 tools/hand_ids.py check                              # every id of data/overlays once; exit 1 with the duplicates

`new` takes the next number above every id of the working tree's overlays, origin/main's and the ones reserved on origin; --above
for numbers a branch not yet landed is known to hold. An entry that only points at another ({"kind": "uses", "id": ...}) is no id."""
from __future__ import annotations

import argparse
import collections
import glob
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import task_index  # noqa: E402

ID = re.compile(r"[A-Z]{2,3}\.\d+")


def ids_of(doc) -> list[str]:
    """Every hand id an overlay document holds (not a `uses` reference)."""
    out = []
    if isinstance(doc, dict):
        if isinstance(doc.get("id"), str) and ID.fullmatch(doc["id"]) and doc.get("kind") != "uses":
            out.append(doc["id"])
        for v in doc.values():
            out += ids_of(v)
    elif isinstance(doc, list):
        for v in doc:
            out += ids_of(v)
    return out


def local_ids(root: Path = ROOT) -> collections.Counter:
    found = collections.Counter()
    for path in sorted(glob.glob(str(root / "data" / "overlays" / "*.json"))):
        with open(path, encoding="utf-8") as handle:
            found.update(ids_of(json.load(handle)))
    return found


def origin_ids(root: Path = ROOT) -> list[str]:
    """The ids of origin/main's overlays (as last fetched); [] without git."""
    out = subprocess.run(["git", "ls-tree", "--name-only", "origin/main", "data/overlays/"], cwd=root, capture_output=True, text=True)
    ids = []
    for name in out.stdout.split() if out.returncode == 0 else ():
        if name.endswith(".json"):
            shown = subprocess.run(["git", "show", "origin/main:" + name], cwd=root, capture_output=True, text=True)
            try:
                ids += ids_of(json.loads(shown.stdout)) if shown.returncode == 0 else []
            except ValueError:
                pass
    return ids


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    new = sub.add_parser("new")
    new.add_argument("prefix")
    new.add_argument("--count", type=int, default=1)
    new.add_argument("--above", type=int, default=0)
    sub.add_parser("check")
    args = parser.parse_args(argv)
    if args.command == "check":
        twice = sorted(i for i, n in local_ids().items() if n > 1)
        print("hand ids: %d, twice: %s" % (len(local_ids()), twice or "none"))
        return 1 if twice else 0
    subprocess.run(["git", "fetch", "-q", "origin", "main"], cwd=ROOT, capture_output=True, timeout=60)
    rows = [{"id": i} for i in list(local_ids()) + origin_ids()] + [{"id": "%s.%d" % (args.prefix, args.above)}]
    for _ in range(args.count):
        number = task_index.reserve(args.prefix, rows, ROOT)
        rows.append({"id": "%s.%d" % (args.prefix, number)})
        print("%s.%d" % (args.prefix, number))
    return 0


if __name__ == "__main__":
    sys.exit(main())
