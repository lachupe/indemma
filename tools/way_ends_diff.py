#!/usr/bin/env python3
"""Two dumps of every way end (tools/way_ends_dump.gd) compared: FIX.795's gate ("a diff of every way end's spot (at, facing, size,
footprint, opening) before and after, from the same inputs"). Prints the counts of ends that differ, by the rule that placed them before
and after and by the field that moved, then each differing end (--list, or the first --show of them). Exit 0 when every end is equal
within --tol, 1 otherwise. Read-only.

    python3 tools/way_ends_diff.py BEFORE.json AFTER.json [--tol 0.02] [--list] [--show 40] [--json OUT]

`placed_by` "bake" (before: the cave shell's header) and "shell" (after: the rules' shell branch) are the same rule.
"""
from __future__ import annotations

import argparse
import collections
import json
import sys

FIELDS = ("way", "at", "facing", "size", "footprint", "opening", "facing_way", "drawn_here", "reach", "h", "ground")
SAME_RULE = {"bake": "shell"}


def differs(a, b, tol):
    if isinstance(a, list) and isinstance(b, list):
        return len(a) != len(b) or any(differs(x, y, tol) for x, y in zip(a, b))
    if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool):
        return abs(float(a) - float(b)) > tol
    return a != b


def compare(before, after, tol):
    """{end: {field: (before, after)}} of the ends that differ, ends present on one side only under the field "end"."""
    out = {}
    for key in sorted(set(before) | set(after)):
        a, b = before.get(key), after.get(key)
        if a is None or b is None:
            out[key] = {"end": (a is not None, b is not None)}
            continue
        moved = {}
        for f in FIELDS:
            x, y = a.get(f), b.get(f)
            if f == "facing" and isinstance(x, (int, float)) and isinstance(y, (int, float)):
                d = abs((float(x) - float(y) + 180.0) % 360.0 - 180.0)
                if d > tol:
                    moved[f] = (x, y)
                continue
            if differs(x, y, tol):
                moved[f] = (x, y)
        if SAME_RULE.get(a.get("placed_by"), a.get("placed_by")) != SAME_RULE.get(b.get("placed_by"), b.get("placed_by")):
            moved["placed_by"] = (a.get("placed_by"), b.get("placed_by"))
        if moved:
            out[key] = moved
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("before")
    ap.add_argument("after")
    ap.add_argument("--tol", type=float, default=0.02)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--show", type=int, default=40)
    ap.add_argument("--json", default=None)
    args = ap.parse_args(argv)
    before = json.load(open(args.before))["ends"]
    after = json.load(open(args.after))["ends"]
    diff = compare(before, after, args.tol)
    print("%d ends before, %d after; %d differ (tolerance %.2f)" % (len(before), len(after), len(diff), args.tol))
    by_rule = collections.Counter()
    by_field = collections.Counter()
    for key, moved in diff.items():
        rule = (before.get(key) or {}).get("placed_by", "-"), (after.get(key) or {}).get("placed_by", "-")
        by_rule["%s -> %s" % rule] += 1
        by_field[",".join(sorted(moved))] += 1
    for name, counts in (("by rule (before -> after)", by_rule), ("by what moved", by_field)):
        print(name + ":")
        for k, n in counts.most_common():
            print("  %5d  %s" % (n, k))
    for key in list(diff)[: (len(diff) if args.list else args.show)]:
        print("%s %s" % (key, json.dumps(diff[key])))
    if args.json:
        with open(args.json, "w") as handle:
            json.dump(diff, handle, indent=1, sort_keys=True)
    return 0 if not diff else 1


if __name__ == "__main__":
    sys.exit(main())
