#!/usr/bin/env python3
"""Which bound of planes_region.core_may_become() refuses the core placements that would hold a room's front stairs (FIX.969).

For each room the planes stage left with its front stairs off its plate (planes_faces.json `front_stairs_unheld`), the stage's own search
(planes_region.core_holding_stairs()) is run over every placement it tries, each bound of core_may_become() asked alone: the room's own
block, a side that carries a face, another room's core, more than a step of land. A room no placement of any grown size holds the stairs
of is counted apart. A room whose front stair leans on a support with a point of its own (way_records.at_a_face()) is asked from the core
that reaches it (planes_region.core_reaching()), its block widened to it, as the stage asks; "reaches another core" where that core
would lie on another room's. Read on a landed world: the land is the world's final land, not the land the stage read, so the land bound is near.

    python3 bake/tools/stair_bounds_census.py data/world [--json OUT]
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes import planes_region  # noqa: E402
from bake.shared import land_samples  # noqa: E402
from bake.ways import way_records  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402

BOUNDS = ("block", "face", "core", "land")
TERRAINS = ("field", "forest", "hills", "mountains", "rock", "city")
MAY_BECOME = planes_region.core_may_become


def point_of(box, east, north):
    return (east - box["west"] + 0.5) * FINE - 0.5, (box["north"] + 0.5 - north) * FINE - 0.5


def level_of(fine, plate, ci, cj):
    rows, columns = fine.shape

    def level(points):
        if not points:
            return 0.0
        at = np.asarray(points)
        gi, gj = at[:, 0], at[:, 1]
        if gj.min() < 0 or gi.min() < 0 or gj.max() >= rows or gi.max() >= columns:
            return None
        floor = plate["f"] + plate["tilt"][0] * (gi - ci) * pf.UNIT - plate["tilt"][1] * (gj - cj) * pf.UNIT
        return float(np.abs(fine[gj, gi].astype(np.float64) - floor).max())
    return level


def flat(points):
    return 0.0


def refusals(box, held, points, level, within, faces, others):
    may = MAY_BECOME
    out = []
    if may(box, held, [], level, within=within) is None:
        out.append("block")
    if may(box, held, [], level, faces=faces) is None:
        out.append("face")
    if may(box, held, points, flat, others=others) is None:
        out.append("core")
    if may(box, held, points, level) is None:
        out.append("land")
    return out


def census_room(rid, entry, plate, stairs, cores, faces, fine, wbox, margin, at_face=()):
    ci, cj = point_of(wbox, *plate["middle"])
    core = tuple(int(v) for v in entry["core"])
    within = land_samples.block_of(entry)
    reach = planes_region.STAIR_GROW_MOST + max(core[1] - core[0], core[3] - core[2]) + 2 * FINE
    others = [b for o, b in cores.items() if o != rid and b[0] < core[1] + reach and b[1] > core[0] - reach and b[2] < core[3] + reach
              and b[3] > core[2] - reach]
    level = level_of(fine, plate, ci, cj)
    if at_face:
        reached = planes_region.core_reaching(core, ci, cj, at_face, margin, others)
        if reached is None:
            return "reaches another core", {}
        within = (min(within[0], reached[0]), max(within[1], reached[1]), min(within[2], reached[2]), max(within[3], reached[3]))
        core = reached
    if planes_region.core_holds(core, ci, cj, stairs, margin):
        return "held where it reaches its stair", {}
    seen = []

    def record(box, held, points, level_, within_=None, faces_=frozenset(), others_=()):
        seen.append(refusals(box, held, points, level_, within_, faces_, others_))
        return None
    planes_region.core_may_become = record
    try:
        planes_region.core_holding_stairs(core, ci, cj, stairs, margin, level, within, faces, others)
    finally:
        planes_region.core_may_become = MAY_BECOME
    if not seen:
        return "no placement reaches", {}
    least = min(seen, key=len)
    tally = collections.Counter(b for s in seen for b in s)
    if not least:
        return "held on the landed world", tally
    return "+".join(least), tally


def stairs_outside_block(entry, plate, stairs, wbox, margin):
    ci, cj = point_of(wbox, *plate["middle"])
    i0, i1, j0, j1 = land_samples.block_of(entry)
    west, east = (i0 - 0.5 - ci) * pf.UNIT, (i1 - 0.5 - ci) * pf.UNIT
    north, south = -(j0 - 0.5 - cj) * pf.UNIT, -(j1 - 0.5 - cj) * pf.UNIT
    return any(s[0] - margin < west or s[2] + margin > east or s[1] - margin < south or s[3] + margin > north for s in stairs)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world")
    ap.add_argument("--margin", type=float, default=0.5, help="the game's footing margin (RoomGround.HOLE_MARGIN, settle_input.py way_hole_margin)")
    ap.add_argument("--json", default=None, help="write the per-room rows here")
    ap.add_argument("--rooms", default=None, help="only these rooms of the unheld, comma separated")
    a = ap.parse_args(argv)
    world = a.world
    unheld = json.load(open(os.path.join(world, "planes_faces.json"))).get("front_stairs_unheld") or []
    if a.rooms:
        unheld = [r for r in unheld if r in set(a.rooms.split(","))]
    faced = json.load(open(os.path.join(world, "planes_faces.json"))).get("faced") or {}
    rooms = json.load(open(os.path.join(world, "heights.json")))["rooms"]
    plates = json.load(open(os.path.join(world, "surface.json")))["plates"]
    wbox = json.load(open(os.path.join(world, "world.json")))["box"]
    with open(os.path.join(world, way_records.FRONT_STAIRS), encoding="utf-8") as handle:
        front = json.load(handle).get("rooms") or {}
    stairs_of = way_records.front_stair_boxes(world, front)
    at_face = way_records.front_stair_boxes(world, front, at_face=True)
    fine = land_samples.load_fine(world)
    cores = {k: tuple(int(v) for v in e["core"]) for k, e in rooms.items() if e.get("core")}
    rows, table, outside = {}, collections.defaultdict(collections.Counter), collections.Counter()
    for rid in unheld:
        entry, plate, stairs = rooms.get(rid), plates.get(rid), stairs_of.get(rid)
        terrain = (plate or {}).get("class", "?")
        terrain = terrain if terrain in TERRAINS else "other"
        if not entry or not entry.get("core") or not plate or "middle" not in plate or not stairs:
            table["not read"][terrain] += 1
            continue
        faces = frozenset(faced.get(rid) or ())
        why, tally = census_room(rid, entry, plate, stairs, cores, faces, fine, wbox, a.margin, at_face.get(rid) or ())
        out = stairs_outside_block(entry, plate, stairs, wbox, a.margin)
        outside[terrain] += out
        table[why][terrain] += 1
        rows[rid] = {"terrain": terrain, "why": why, "refused": dict(tally), "stairs_outside_block": out}
    columns = list(TERRAINS) + ["other"]
    print("why | " + " | ".join(columns) + " | all")
    for why in sorted(table, key=lambda w: -sum(table[w].values())):
        print(why + " | " + " | ".join(str(table[why][c]) for c in columns) + " | %d" % sum(table[why].values()))
    print("stairs past the block | " + " | ".join(str(outside[c]) for c in columns) + " | %d" % sum(outside.values()))
    print("%d unheld rooms" % len(unheld))
    if a.json:
        with open(a.json, "w", encoding="utf-8") as handle:
            json.dump(rows, handle, indent=1, sort_keys=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
