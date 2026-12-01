#!/usr/bin/env python3
"""Adds up the parts tools/model_usage.gd wrote with --from and --limit (one map in several runs).

    tools/model_usage_merge.py PART.json [PART.json ...] > usage.json

Room counts and instance counts add (a room is in one part only); the entrances and the spaces' models are the same
in every part (they are read from the whole layout) and are taken from the first.
"""
import json
import sys


def main():
    total = None
    for path in sys.argv[1:]:
        part = json.load(open(path, encoding="utf-8"))
        if total is None:
            total = part
            continue
        total["rooms"] += part["rooms"]
        for table in ("pieces", "cave", "ways", "files", "kinds"):
            for name, row in part[table].items():
                have = total[table].setdefault(name, {"rooms": 0, "count": 0})
                have["rooms"] += row["rooms"]
                have["count"] += row["count"]
        for kit, rooms in part["wall_kits"].items():
            total["wall_kits"][kit] = total["wall_kits"].get(kit, 0) + rooms
    json.dump(total, sys.stdout, indent=1, sort_keys=True)
    sys.stdout.write("\n")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main()
