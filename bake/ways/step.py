from __future__ import annotations

from bake.ways import stairs

RULE = "placed_by"


def order(catalogue):
    return sorted(catalogue.rooms, key=int)


def ends(catalogue, front_stairs):
    """{room: {direction: record}} of every room this package decides so far, in the rooms' order: a room of the front stairs has their
    records and no rule is run for it."""
    result = {}
    for rid in order(catalogue):
        front = stairs.records_of(front_stairs, catalogue, rid)
        if front:
            result[rid] = front
    return result


def counts(made):
    found = {}
    for own in made.values():
        for end in own.values():
            rule = str(end.get(RULE, ""))
            found[rule] = found.get(rule, 0) + 1
    return found
