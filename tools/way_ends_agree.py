#!/usr/bin/env python3
# ticket: FIX.1208
"""Do the found tool's GDScript way rules agree with the way records the bake wrote (ADR 0408)? Lists each end where they differ.

    # 1. the ends the shipped way records give, and the ends the GDScript rules give (headless Godot, one run after the other):
    ./run.sh --headless --script tools/way_ends_dump.gd -- --map=$(python3 tools/store_paths.py map) --out=$SCRATCH/ends_records.json
    ./run.sh --headless --script tools/way_ends_dump.gd -- --map=$(python3 tools/store_paths.py map) --out=$SCRATCH/ends_rules.json --rules
    # 2. the comparison (exit 1 when an end differs):
    python3 tools/way_ends_agree.py $SCRATCH/ends_records.json $SCRATCH/ends_rules.json

An end is a room and a direction ("12:down"); each field of its dump is compared, numbers within 0.011 (the dump snaps to 0.01).
"""
from __future__ import annotations

import argparse
import json
import sys

TOLERANCE = 0.011


def ends_of(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["ends"]


def alike(left, right):
    if isinstance(left, dict) and isinstance(right, dict):
        return left.keys() == right.keys() and all(alike(left[key], right[key]) for key in left)
    if isinstance(left, list) and isinstance(right, list):
        return len(left) == len(right) and all(alike(a, b) for a, b in zip(left, right, strict=True))
    if isinstance(left, (int, float)) and isinstance(right, (int, float)) and not isinstance(left, bool) and not isinstance(right, bool):
        return abs(float(left) - float(right)) <= TOLERANCE
    return left == right


def differences(records, rules):
    found = []
    for key in sorted(set(records) | set(rules), key=lambda k: (int(k.split(":")[0]), k)):
        if key not in rules or key not in records:
            found.append((key, "end", records.get(key), rules.get(key)))
            continue
        for field in sorted(set(records[key]) | set(rules[key])):
            if not alike(records[key].get(field), rules[key].get(field)):
                found.append((key, field, records[key].get(field), rules[key].get(field)))
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("records", help="the dump of the way records' ends")
    parser.add_argument("rules", help="the dump of the GDScript rules' ends (--rules)")
    args = parser.parse_args()
    records, rules = ends_of(args.records), ends_of(args.rules)
    found = differences(records, rules)
    for key, field, mine, theirs in found:
        print("%s %s: records %s, rules %s" % (key, field, json.dumps(mine), json.dumps(theirs)))
    ends = len(set(records) | set(rules))
    differing = len({key for key, *_ in found})
    print("%d ends, %d agree, %d differ (%d differences)" % (ends, ends - differing, differing, len(found)))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
