"""The seat census on a world folder (bake/seat_census.py, which says what each class counts): every model on the land at a way, flagged
where its sill, size, footing or door is off. Read-only.

    python3 tools/seat_census.py WORLD_DIR [--json=FILE] [--top=15] [--rooms=ID:side,...]
"""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.seat_census import CLASSES, census, counts  # noqa: E402


def main(argv):
    import argparse
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world")
    ap.add_argument("--json", default=None, help="write every row to this file")
    ap.add_argument("--top", type=int, default=15)
    ap.add_argument("--rooms", default="", help="print every row of these room:side keys (or room ids)")
    args = ap.parse_args(argv[1:])
    rows, unmeasured = census(args.world)
    got = counts(rows)
    print("seat census: %d rows, %d not measured; flagged: %s" % (len(rows), unmeasured, ", ".join("%s %d" % (c, got[c]) for c in CLASSES)))
    want = {w for w in args.rooms.split(",") if w}
    for c in CLASSES:
        flagged = [r for r in rows if r["class"] == c and r["flag"]]
        print("\n%s (%d):" % (c, len(flagged)))
        for r in flagged[:args.top]:
            print("  %s %s %s: %s" % (r["key"], r["model"], r["value"], r["note"]))
    if want:
        print("\nasked:")
        for r in rows:
            if r["key"] in want or r["room"] in want:
                print("  %-8s %s %s %s %s %s" % (r["class"], r["key"], "FLAG" if r["flag"] else "ok", r["model"], r["value"], r["note"]))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(rows, handle, indent=0)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
