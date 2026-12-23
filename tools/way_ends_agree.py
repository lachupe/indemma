#!/usr/bin/env python3
# ticket: FIX.1208
"""Do the found tool's GDScript way rules agree with the way records the bake wrote (ADR 0408)? Lists each end where they differ.

    # 1. the ends the shipped way records give, and the ends the GDScript rules give (headless Godot, one run after the other):
    ./run.sh --headless --script tools/way_ends_dump.gd -- --map=$(python3 tools/store_paths.py map) --out=$SCRATCH/ends_records.json
    ./run.sh --headless --script tools/way_ends_dump.gd -- --map=$(python3 tools/store_paths.py map) --out=$SCRATCH/ends_rules.json --rules
    # 2. the comparison (exit 1 when an end differs):
    python3 tools/way_ends_agree.py $SCRATCH/ends_records.json $SCRATCH/ends_rules.json

An end is a room and a direction ("12:down"); each field of its dump is compared, numbers within 0.011 (the dump snaps to 0.01), among them
`support` (what a climb leans on) and `branch`. Each dump names its `source` (records, or rules: what WayRules.records_apply() said
when it was written); two dumps of one source, or a dump with none, are refused (exit 3), as the comparison would prove nothing.
Each end that differs is counted under a cause, derived from the dump alone: an open deathtrap (the bake draws the end as an arrow,
FIX.1249; the bake's record says `no_opening`) and a plate fit over a channel (the dump says the room's plate has one) are older differences
the rules never had; a deck ladder or a free climb is a fault, asked first; an end left unexplained is OTHER. A fault and OTHER end print both
sides' rows whole (exit 1).
"""
from __future__ import annotations

import argparse
import json
import sys

REFUSED = 3

TOLERANCE = 0.011


DEATHTRAP = "open deathtrap end (FIX.1249, not in the rules)"
PLATE = "channel plate fit (not in the rules)"
DECK = "deck ladder (a fault)"
FREE = "free climb (a fault)"
LEAN = "what a climb leans on (a fault)"
OTHER = "other (unexplained)"
FAULTS = (DECK, FREE, LEAN)


def read(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def ends_of(path):
    return read(path)["ends"]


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


def _kinds(*rows):
    support = {str((row or {}).get("support", {}).get("kind", "")) for row in rows}
    branch = {str((row or {}).get("branch", "")) for row in rows}
    return support, branch


def cause_of(records, rules, fields):
    """Why one end differs, from what both dumps say of it."""
    mine, theirs = records or {}, rules or {}
    if mine and theirs and mine.get("no_opening") is True and mine.get("facing_way") == "arrow" and not mine.get("drawn_here", True) \
            and theirs.get("drawn_here", True):
        return DEATHTRAP
    support, branch = _kinds(mine, theirs)
    deck = "deck" in support or "deck ladder" in branch or bool(mine.get("beside_deck") or theirs.get("beside_deck"))
    free = "none" in support or "free" in branch
    if {"support", "branch"} & set(fields):
        return DECK if deck else FREE if free else LEAN
    if deck:
        return DECK
    if free:
        return FREE
    if ("plate_fit" in mine or "plate_fit" in theirs) and (mine.get("plate_channel") is True or theirs.get("plate_channel") is True):
        return PLATE
    return OTHER


def causes(records, rules, found):
    fields = {}
    for key, field, _, _ in found:
        fields.setdefault(key, []).append(field)
    return {key: cause_of(records.get(key), rules.get(key), listed) for key, listed in fields.items()}


def refusal(records, rules):
    mine, theirs = records.get("source"), rules.get("source")
    if mine not in ("records", "rules") or theirs not in ("records", "rules"):
        return "a dump names no source (records or rules): write it again with the tool as it is now"
    if mine == theirs:
        return "both dumps are from the %s: the comparison would prove nothing (the first from the records, the second with --rules)" % mine
    return ""


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("records", help="the dump of the way records' ends")
    parser.add_argument("rules", help="the dump of the GDScript rules' ends (--rules)")
    args = parser.parse_args()
    first, second = read(args.records), read(args.rules)
    why = refusal(first, second)
    if why:
        print("way_ends_agree: " + why)
        return REFUSED
    records, rules = first["ends"], second["ends"]
    found = differences(records, rules)
    cause = causes(records, rules, found)
    for key, field, mine, theirs in found:
        print("%s %s [%s]: records %s, rules %s" % (key, field, cause[key], json.dumps(mine), json.dumps(theirs)))
    ends = len(set(records) | set(rules))
    print("%d ends, %d agree, %d differ (%d differences)" % (ends, ends - len(cause), len(cause), len(found)))
    for name in sorted(set(cause.values())):
        print("  %4d ends: %s" % (sum(1 for value in cause.values() if value == name), name))
    for key, name in cause.items():
        if name == OTHER or name in FAULTS:
            room, direction = key.split(":")
            print("%s: room %s, direction %s\n  records %s\n  rules   %s" % (name, room, direction, json.dumps(records.get(key), sort_keys=True), json.dumps(rules.get(key), sort_keys=True)))
    return 1 if any(name in FAULTS for name in cause.values()) or OTHER in cause.values() else 0


if __name__ == "__main__":
    sys.exit(main())
