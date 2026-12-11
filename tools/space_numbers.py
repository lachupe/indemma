#!/usr/bin/env python3
"""A space's stored number (FEAT.106): what settles a tie of the placing order (LayoutPlacement.placing_order(),
LocalSpaceRoot's claims) and what every look a space seeds is seeded with (SpaceSchema.number_of(), seed_of()).
data/overlays/found.json stores it for the rules' spaces (the found tool carries it and mints one for a new find),
data/overlays/layout_hand.json for a hand's own (tools/place_by_hand.py mints one for a new space of a spec).

    python3 tools/space_numbers.py next            the number a new space takes (one past the highest stored)
    python3 tools/space_numbers.py check           every stored space has one, none twice

The numbers were minted once, 2026-10-24, in the sort order of the ids before FEAT.83's rekey (the `was` table of
data/overlays/space_ids.json, which SpaceSchema.order_key() compared as strings), so that every tie the placing order
and the claims settled then they settle alike now; `was` went with it (docs/tasks/backlog/features/FEAT.106.md).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
FOUND = os.path.join(ROOT, "data", "overlays", "found.json")
HAND = os.path.join(ROOT, "data", "overlays", "layout_hand.json")


def stored(found=FOUND, hand=HAND):
    """{space id: number} of every space the two files number (the hand's over found's)."""
    numbers = {}
    for path in (found, hand):
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as handle:
            for id, entry in (json.load(handle).get("spaces") or {}).items():
                if isinstance(entry, dict) and isinstance(entry.get("number"), (int, float)):
                    numbers[id] = int(entry["number"])
    return numbers


def next_number(found=FOUND, hand=HAND):
    """The number a new space takes: one past the highest stored."""
    return max(stored(found, hand).values(), default=0) + 1


def check(found=FOUND, hand=HAND):
    problems = []
    with open(found, encoding="utf-8") as handle:
        rules = json.load(handle).get("spaces") or {}
    with open(hand, encoding="utf-8") as handle:
        own = json.load(handle).get("spaces") or {}
    for id in sorted(set(rules) | set(own)):
        if "number" not in rules.get(id, {}) and "number" not in own.get(id, {}):
            problems.append("%s has no number" % id)
    seen = {}
    for id, number in stored(found, hand).items():
        if number in seen:
            problems.append("%s and %s both have %d" % (seen[number], id, number))
        seen[number] = id
    return problems


def main(argv):
    if argv[1:] == ["next"]:
        print(next_number())
        return 0
    if argv[1:] == ["check"]:
        problems = check()
        for line in problems:
            print(line)
        print("space_numbers: %s" % ("ok" if not problems else "%d problems" % len(problems)))
        return 1 if problems else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
