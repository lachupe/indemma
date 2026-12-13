"""Proof of the ground reads: at B6's state, ask the port every question the Godot run answered in the ground dump (tools/layout_dump.gd
--ground: SpaceElevation.ground_at for every standing space, TerrainFacts.relief_of with and without hills, MapElevation.controls and
across on four sides for every room) and count the answers that differ, exactly (float32 bits, dictionary order).

    python3 -m bake.layout_py.prove_ground DUMPS_FOLDER GROUND_DUMP [--limit=N]"""
from __future__ import annotations

import collections
import math
import sys
import time

from bake.layout_py import boundary_dump, map_elevation, space_elevation, terrain_facts


def same(a, b):
    if isinstance(a, float) and isinstance(b, float):
        return a == b and math.copysign(1.0, a) == math.copysign(1.0, b) or (math.isnan(a) and math.isnan(b))
    if isinstance(a, dict) and isinstance(b, dict):
        return list(a) == list(b) and all(same(a[k], b[k]) for k in a)
    if isinstance(a, (list, tuple)) and isinstance(b, (list, tuple)):
        return len(a) == len(b) and all(same(p, q) for p, q in zip(a, b))
    return a == b and type(a) is type(b) if not isinstance(a, (int, float)) else float(a) == float(b)


def asked(state, answers):
    solver = space_elevation.Solver(state.catalogue, state.overlay, state.layout)
    view, layout = solver.reads.catalogue, state.layout
    differ = collections.Counter()
    shown = []

    def check(kind, key, mine, theirs):
        if not same(mine, theirs):
            differ[kind] += 1
            if len(shown) < LIMIT:
                shown.append("%s %s: port %r, godot %r" % (kind, key, mine, theirs))

    for space, room, at, ground, relief in answers["asks"]:
        mine = solver.ground_at(room, at)
        check("ground_at", space, mine, ground)
        check("ground_at_vs_stand", space, mine, relief)
    for rid, (hills, plain, lift, sides) in answers["rooms"].items():
        check("relief_of", rid, terrain_facts.relief_of(view, layout, rid, True), list(hills))
        check("relief_of_plain", rid, terrain_facts.relief_of(view, layout, rid, False), list(plain))
        check("controls", rid, map_elevation.controls(view, layout, rid), list(lift))
        for side in range(4):
            check("across", "%s/%d" % (rid, side), map_elevation.across(view, layout, rid, side), sides[side])
    return differ, shown


LIMIT = 40


def main(argv=None):
    global LIMIT
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("dumps")
    parser.add_argument("ground")
    parser.add_argument("--limit", type=int, default=40)
    a = parser.parse_args(argv)
    LIMIT = a.limit
    started = time.time()
    state = boundary_dump.load(boundary_dump.path_of(a.dumps, "B6"))
    answers = boundary_dump.load(a.ground).parts["ground"]
    print("loaded in %.1f s: %d asks, %d rooms" % (time.time() - started, len(answers["asks"]), len(answers["rooms"])), flush=True)
    started = time.time()
    differ, shown = asked(state, answers)
    print("asked in %.1f s" % (time.time() - started))
    for line in shown:
        print(line)
    print("B6g: %d differences %s" % (sum(differ.values()), dict(differ)))
    return 1 if differ else 0


if __name__ == "__main__":
    sys.exit(main())
