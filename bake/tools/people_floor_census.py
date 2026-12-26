"""Read only: what bake/people_floor.py gives the outdoor land rooms of a baked world, against the game's circle and strips.

    python3 -m bake.tools.people_floor_census WORLD_DIR [--every=N] [--off=F] [--slope=F] [--step=F] [--margin=F] [--json=FILE]

The stand point is the hand's `spot:player`, else the room's middle (the game's road point is not computed here).
"Off level rooms" are those with a height point more than 1.5 off the floor within today's radius of the middle.
"Small indoor rooms" are the indoor rooms without a measured zone whose laid size (layout.var, layout/rects `sizes`, in cells) is
under nine tenths of a cell along a side: of those with an INDOORS floor the game's active area is nine tenths of the cell.
"""
import collections
import gzip
import json
import math
import os
import sys
import time

import numpy as np

from bake import people_floor, play_zones
from bake.inputs import pandora_survey
from bake.layout_py import world_surface
from bake.shared import game_file, keys, land_samples, paths
from bake.side_plan import closed_sides

WATER = ("WATER", "SHALLOW", "RAPIDS", "UNDERWATER")
NORMALS = ((-1, 0), (0, -1), (1, 0), (0, 1))
RADIUS, WAY_HALF, GRID = play_zones.DISC_RADIUS, 1.0, 0.5
LOST_BEYOND = 0.5


def loaded(world, name):
    path = os.path.join(world, name)
    with (gzip.open if name.endswith(".gz") else open)(path, "rt") as handle:
        return json.load(handle)


def within(zone, xs, zs):
    out = np.zeros(xs.shape, bool)
    near = np.full(xs.shape, np.inf)
    for (ax, az), (bx, bz) in zip(zone, zone[1:] + zone[:1]):
        if az != bz:
            out ^= ((az > zs) != (bz > zs)) & (xs < ax + (zs - az) / (bz - az) * (bx - ax))
        near = np.minimum(near, from_segment(xs, zs, (ax, az), (bx, bz)))
    return out, near


def from_segment(xs, zs, a, b):
    ux, uz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((xs - a[0]) * ux + (zs - a[1]) * uz) / max(ux * ux + uz * uz, 1e-12), 0.0, 1.0)
    return np.hypot(xs - a[0] - t * ux, zs - a[1] - t * uz)


def ways_of(entry, centre, size):
    ways, seen = [], set()
    for known in ("found", "hidden"):
        for side, facts in enumerate(entry.get("sides", {}).get(known, [])):
            if not facts.get("targets") or side in seen:
                continue
            seen.add(side)
            nx, nz = NORMALS[side]
            east, north = centre
            x, z = nx * size[0] / 2, nz * size[1] / 2
            if side % 2 == 0:
                z = -(facts.get("along", north) - north) * 16
            else:
                x = (facts.get("along", east) - east) * 16
            ways.append((x, z))
    return ways


def shares(values, points=(10, 50, 90, 99, 100)):
    if not values:
        return {}
    return {f"p{p}": round(float(np.percentile(values, p)), 2) for p in points}


def off_level(fine, box, east, north, floor):
    fx, fy = (east - box["west"] + 0.5) * 8 - 0.5, (box["north"] + 0.5 - north) * 8 - 0.5
    i, j = max(int(round(fx)) - 3, 0), max(int(round(fy)) - 3, 0)
    near = np.asarray(fine[j:j + 7, i:i + 7], np.float64)
    jj, ii = np.mgrid[j:j + near.shape[0], i:i + near.shape[1]]
    return bool(np.abs(near - floor)[np.hypot(ii - fx, jj - fy) * 2 <= RADIUS].max() > 1.5)


def laid_sizes(world):
    path = os.path.join(world, "layout.var")
    rows = world_surface.WorldRows.from_doc(game_file.read_file(path), path, ("fields", "objects"))
    return rows.row("objects", str(rows.row("fields", "layout/rects")["value"]["@"]))["sizes"]


def small_indoors(rooms, zoned, sizes):
    counts = collections.Counter()
    for rid, entry in rooms.items():
        if not entry.get("indoor"):
            continue
        counts["indoor"] += 1
        if rid in zoned:
            counts["with a measured zone"] += 1
            continue
        kind = "interior (nine tenths)" if entry.get("floor_terrain") == "INDOORS" else "other floor (circle and strips)"
        counts[kind] += 1
        size = sizes.get(rid, (1.0, 1.0))
        if min(size) < 0.9:
            counts[kind + ", under nine tenths of a cell along a side"] += 1
            counts[kind + ", at most half a cell along a side"] += min(size) <= 0.5
            counts[kind + ", under nine tenths along both"] += max(size) < 0.9
    return dict(counts)


def census(world, limits, every):
    began = time.time()
    rooms = loaded(world, "rooms.json.gz")
    rooms = rooms.get("rooms", rooms)
    heights = loaded(world, "heights.json")["rooms"]
    zoned = loaded(world, "play_zones.json")["rooms"]
    box = loaded(world, "world.json")["box"]
    fine, cuts = land_samples.load_fine(world), land_samples.load_cuts(world)
    survey = pandora_survey.load_mmapper(paths.map_path())
    with open(os.path.join(paths.ROOT, "data", "overlays", "layout_hand.json")) as handle:
        by_key = json.load(handle)["rooms"]
    index = keys.room_index(survey)
    hand = {str(index[key]): entry for key, entry in by_key.items() if key in index}
    blocks = closed_sides.blocks_of(heights, box)

    def of_survey(rid, field):
        row = survey.get(rid) or survey.get(int(rid))
        return "" if row is None else str(row.get(field, "") if isinstance(row, dict) else getattr(row, field, ""))

    counts = collections.Counter()
    land = []
    for rid, entry in rooms.items():
        if entry.get("indoor"):
            continue
        counts["outdoor"] += 1
        if rid in zoned:
            counts["outdoor with a measured zone"] += 1
        elif rid not in blocks or "floor" not in heights.get(rid, {}):
            counts["no floor on the ground grid"] += 1
        elif of_survey(rid, "terrain").upper().split(".")[-1] in WATER:
            counts["water"] += 1
        elif entry.get("bridge"):
            counts["bridge"] += 1
        else:
            land.append(rid)
    counts["land"] = len(land)

    nones = collections.Counter()
    records, areas, today_areas, ratios, points, climbs = {}, [], [], [], [], []
    exits = collections.Counter()
    worst, deep = [], []
    lost_rooms = collections.Counter()
    open_rooms = collections.Counter()
    off_shares = []
    spent = 0.0
    for rid in sorted(land, key=int)[::every]:
        east, north, wide, deep_cells = blocks[rid][:4]
        floor = float(heights[rid]["floor"])
        size = (wide * 16.0, deep_cells * 16.0)

        def height(xs, zs):
            return land_samples.sample_drawn_many(fine, cuts, box, east + xs / 16.0, north - zs / 16.0)

        placed = hand.get(rid, {}).get("place", {}).get("spot:player")
        counts["land with a stand point by hand"] += bool(placed)
        counts["land with a road, whose stand point the game moves onto it"] += bool(rooms[rid].get("roads"))
        stand = tuple(placed["at"][:2]) if placed else (0.0, 0.0)
        ways = ways_of(rooms[rid], (east, north), size)
        before = time.perf_counter()
        found = people_floor.floor_of(height, size, floor, stand, ways, limits)
        spent += time.perf_counter() - before

        nx, nz = round(size[0] / GRID), round(size[1] / GRID)
        xs, zs = np.meshgrid((np.arange(nx) + 0.5) * GRID - size[0] / 2, (np.arange(nz) + 0.5) * GRID - size[1] / 2)
        today = np.hypot(xs - stand[0], zs - stand[1]) <= RADIUS
        for door in ways:
            today |= from_segment(xs, zs, stand, door) < WAY_HALF
        ground = height(xs, zs)
        steep = np.hypot(people_floor._rise(ground, 1), people_floor._rise(ground, 0)) / GRID > limits.slope
        flat = ~steep & (np.abs(ground - floor) <= limits.off)
        middle = np.hypot(xs - stand[0], zs - stand[1]) <= RADIUS
        is_deep = off_level(fine, box, east, north, floor)
        today_areas.append(float(today.sum()) * GRID * GRID)
        exits["all"] += len(ways)
        if "none" in found:
            nones[found["none"]] += 1
            worst.append((2.0 + float((today & ~flat).sum()) / today.sum(), rid, found["none"]))
            continue
        zone = found["zone"]
        records[rid] = {"zone": zone}
        area = play_zones.area2(zone) / 2.0
        areas.append(area)
        ratios.append(area / today_areas[-1])
        points.append(len(zone))
        exits["unreached"] += len(found["unreached"])
        exits["climbing"] += len(found["climbing"])
        exits["rooms with an unreached exit"] += bool(found["unreached"])
        exits["rooms with a climbing way"] += bool(found["climbing"])
        for k in found["climbing"]:
            door = ways[k]
            climbs.append(float(np.abs(ground - floor)[np.hypot(xs - door[0], zs - door[1]) <= 1.5].max()))
        taken, edge = within(zone, xs, zs)
        start = np.unravel_index(np.argmin(np.hypot(xs - stand[0], zs - stand[1])), xs.shape)
        if flat[start]:
            joined = people_floor.piece_of(flat & people_floor._clear(xs, zs, size, ways, limits), start)
            lost = float((today & joined & ~taken & (edge > LOST_BEYOND)).sum()) * GRID * GRID
            for bar in (1, 4, 16):
                lost_rooms[f"over {bar}"] += lost > bar
        if flat.all():
            open_rooms["flat over the whole cell"] += 1
            open_rooms["of these, smaller than today"] += area < today_areas[-1]
        off_today = float((today & ~taken).sum()) / today.sum()
        off_new = float((taken & ~flat).sum()) / max(1, taken.sum())
        off_shares.append(off_new)
        worst.append((off_today, rid, f"{len(found['unreached'])} exits unreached, floor {area:.0f} units2"))
        if is_deep:
            deep.append((off_today, float((today & ~flat).sum()) / today.sum(), off_new))

    text = json.dumps(records, separators=(",", ":"), sort_keys=True).encode()
    worst.sort(reverse=True)
    out = {
        "limits": limits._asdict(), "every": every, "rooms": dict(counts), "measured": len(land[::every]),
        "floor": len(records), "none": dict(nones),
        "area units2": shares(areas, (1, 10, 50, 90)), "today area units2": shares(today_areas, (10, 50, 90)),
        "area over today's": shares(ratios, (1, 10, 50, 90)), "smaller than today": sum(r < 1 for r in ratios),
        "under half of today": sum(r < 0.5 for r in ratios),
        "rooms losing flat today floor, units2": dict(lost_rooms), "open flat rooms": dict(open_rooms),
        "exits": dict(exits), "climb at a climbing exit": shares(climbs, (50, 90, 100)),
        "share of new floor off level or steep": shares(off_shares, (50, 90, 99, 100)),
        "points": shares(points, (50, 90, 99, 100)), "bytes": len(text), "bytes gzip": len(gzip.compress(text)),
        "seconds in floor_of": round(spent, 1), "seconds all": round(time.time() - began, 1),
        "small indoor rooms": small_indoors(rooms, zoned, laid_sizes(world)),
        "off level rooms": {
            "rooms with a floor": len(deep),
            "today's area off the new floor": shares([d[0] for d in deep], (50, 90, 100)),
            "today's area off level or steep": shares([d[1] for d in deep], (50, 90, 100)),
            "new floor off level or steep": shares([d[2] for d in deep], (50, 90, 100)),
            "mean today off new floor": round(float(np.mean([d[0] for d in deep])), 3) if deep else 0,
        },
        "worst": [{"id": rid, "name": of_survey(rid, "name"), "terrain": of_survey(rid, "terrain"), "why": why,
                   "today off new floor": None if share >= 2 else round(share, 2)} for share, rid, why in worst[:10]],
        "worst with a floor": [{"id": rid, "name": of_survey(rid, "name"), "terrain": of_survey(rid, "terrain"), "why": why,
                                "today off new floor": round(share, 2)} for share, rid, why in [w for w in worst if w[0] < 2][:10]],
    }
    return out


def main(argv):
    options = dict(a[2:].split("=", 1) for a in argv if a.startswith("--"))
    world = next(a for a in argv if not a.startswith("--"))
    limits = people_floor.LIMITS._replace(**{k: float(v) for k, v in options.items() if k in people_floor.LIMITS._fields})
    out = census(world, limits, int(options.get("every", 1)))
    if "json" in options:
        with open(options["json"], "w") as handle:
            json.dump(out, handle, indent=1)
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main(sys.argv[1:])
