"""Read only: what bake/people_floor.py gives the outdoor land rooms of a piece store, against the game's circle and strips.

    python3 -m bake.tools.people_floor_census --store=P [--every=N] [--off=F] [--slope=F] [--step=F] [--margin=F] [--json=FILE]

The game's circle (bake/play_zones.py DISC_RADIUS) and its strips are in room units, 16 across the room as it is drawn, so they shrink
and grow with it; the floor and both of these are compared on the same samples of the drawn room in map units. The stand point is the
hand's `spot:player`, else the room's middle (the game's road point is not computed here). "Off level rooms" are those with a height
point of the ground grid more than 1.5 off the floor inside today's circle.
"""
import collections
import io
import json
import sys
import time

import numpy as np

from bake import people_floor, play_zones
from bake.shared import grid, land_samples, land_surface_pieces
from bake.shared.gzip_io import gzip_writer
from bake.shared.store import Store
from bake.shared.world_io import WorldFolder

RADIUS, WAY_HALF, GRID = play_zones.DISC_RADIUS, 1.0, 0.5
LOST_BEYOND = 0.5


def within(zone, xs, zs):
    out = np.zeros(xs.shape, bool)
    near = np.full(xs.shape, np.inf)
    for (ax, az), (bx, bz) in zip(zone, zone[1:] + zone[:1], strict=True):
        if az != bz:
            out ^= ((az > zs) != (bz > zs)) & (xs < ax + (zs - az) / (bz - az) * (bx - ax))
        near = np.minimum(near, from_segment(xs, zs, (ax, az), (bx, bz)))
    return out, near


def from_segment(xs, zs, a, b):
    ux, uz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((xs - a[0]) * ux + (zs - a[1]) * uz) / max(ux * ux + uz * uz, 1e-12), 0.0, 1.0)
    return np.hypot(xs - a[0] - t * ux, zs - a[1] - t * uz)


def shares(values, points=(10, 50, 90, 99, 100)):
    if not values:
        return {}
    return {f"p{p}": round(float(np.percentile(values, p)), 2) for p in points}


def off_level(fine, box, room, unit):
    east, north = room.centre
    fx = (east - box["west"] + 0.5) * land_samples.PER - 0.5
    fy = (box["north"] + 0.5 - north) * land_samples.PER - 0.5
    reach = int(max(room.size) // 2) + 1
    i, j = max(int(round(fx)) - reach, 0), max(int(round(fy)) - reach, 0)
    near = np.asarray(fine[j:j + 2 * reach + 1, i:i + 2 * reach + 1], np.float64)
    jj, ii = np.mgrid[j:j + near.shape[0], i:i + near.shape[1]]
    step = grid.CELL_UNITS / land_samples.PER
    inside = np.hypot((ii - fx) * step / unit[0], (jj - fy) * step / unit[1]) <= RADIUS
    return bool(np.abs(near - room.floor)[inside].max(initial=0.0) > 1.5)


def packed_size(data):
    out = io.BytesIO()
    with gzip_writer(out) as packed:
        packed.write(data)
    return len(out.getvalue())


def census(reader, limits, every):
    began = time.time()
    rooms = sorted(people_floor.land_rooms(reader), key=lambda room: int(room.id))
    counts = collections.Counter({"land": len(rooms)})
    world = WorldFolder(".", surface=land_surface_pieces.of_reader(reader, "land"))
    box, fine = world.load("world.json")["box"], land_samples.load_fine(world)
    nones = collections.Counter()
    records, areas, today_areas, ratios, points, climbs = {}, [], [], [], [], []
    exits = collections.Counter()
    worst, deep = [], []
    lost_rooms = collections.Counter()
    open_rooms = collections.Counter()
    sizes = collections.Counter()
    off_shares = []
    spent = 0.0
    for room in rooms[::every]:
        rid, size, floor, ways = room.id, room.size, room.floor, room.ways
        unit = (size[0] / people_floor.ROOM_ACROSS, size[1] / people_floor.ROOM_ACROSS)
        counts["land with a stand point by hand"] += room.by_hand
        before = time.perf_counter()
        found = people_floor.floor_of(room.height, size, floor, room.stand, ways, limits, room.deep)
        spent += time.perf_counter() - before

        nx, nz = max(2, round(size[0] / GRID)), max(2, round(size[1] / GRID))
        dx, dz = size[0] / nx, size[1] / nz
        xs, zs = np.meshgrid((np.arange(nx) + 0.5) * dx - size[0] / 2, (np.arange(nz) + 0.5) * dz - size[1] / 2)
        rx, rz = xs / unit[0], zs / unit[1]
        circle = np.hypot(rx - room.stand[0], rz - room.stand[1]) <= RADIUS
        today = circle.copy()
        for door in ways:
            today |= from_segment(rx, rz, room.stand, door) < WAY_HALF
        ground = room.height(xs, zs)
        steep = np.hypot(people_floor._rise(ground, 1) / dx, people_floor._rise(ground, 0) / dz) > limits.slope
        flat = ~steep & (np.abs(ground - floor) <= limits.off) & ~room.deep(xs, zs)
        is_deep = off_level(fine, box, room, unit)
        today_areas.append(float(today.sum()) * dx * dz)
        exits["all"] += len(ways)
        if "none" in found:
            nones[found["none"]] += 1
            worst.append((2.0 + float((today & ~flat).sum()) / max(1, today.sum()), rid, found["none"]))
            continue
        records[rid] = {"zone": found["zone"]}
        zone = [(x * unit[0], z * unit[1]) for x, z in found["zone"]]
        area = play_zones.area2(zone) / 2.0
        areas.append(area)
        ratios.append(area / today_areas[-1])
        smaller = area < today_areas[-1]
        sizes["a cell" if all(abs(s - 16.0) < 1e-6 for s in size) else "not a cell"] += 1
        sizes["smaller than today, " + ("a cell" if all(abs(s - 16.0) < 1e-6 for s in size) else "not a cell")] += smaller
        points.append(len(zone))
        exits["unreached"] += len(found["unreached"])
        exits["climbing"] += len(found["climbing"])
        exits["rooms with an unreached exit"] += bool(found["unreached"])
        exits["rooms with a climbing way"] += bool(found["climbing"])
        for k in found["climbing"]:
            door = (ways[k][0] * unit[0], ways[k][1] * unit[1])
            climbs.append(float(np.abs(ground - floor)[np.hypot(xs - door[0], zs - door[1]) <= 1.5].max(initial=0.0)))
        taken, edge = within(zone, xs, zs)
        at = (room.stand[0] * unit[0], room.stand[1] * unit[1])
        start = np.unravel_index(np.argmin(np.hypot(xs - at[0], zs - at[1])), xs.shape)
        if flat[start]:
            doors = [(x * unit[0], z * unit[1]) for x, z in ways]
            joined = people_floor.piece_of(flat & people_floor._clear(xs, zs, size, doors, limits), start)
            lost = float((today & joined & ~taken & (edge > LOST_BEYOND)).sum()) * dx * dz
            for bar in (1, 4, 16):
                lost_rooms[f"over {bar}"] += lost > bar
        if flat.all():
            open_rooms["flat over the whole room"] += 1
            open_rooms["of these, smaller than today"] += smaller
        off_today = float((today & ~taken).sum()) / max(1, today.sum())
        off_new = float((taken & ~flat).sum()) / max(1, taken.sum())
        off_shares.append(off_new)
        worst.append((off_today, rid, f"{len(found['unreached'])} exits unreached, floor {area:.0f} units2"))
        if is_deep:
            deep.append((off_today, float((today & ~flat).sum()) / max(1, today.sum()), off_new))

    text = json.dumps(records, separators=(",", ":"), sort_keys=True).encode()
    worst.sort(reverse=True)
    seen = {room.id: room.seen for room in rooms}

    def named(rows):
        return [{"id": rid, "name": seen[rid].get("name", ""), "terrain": seen[rid].get("terrain", ""), "why": why,
                 "today off new floor": None if share >= 2 else round(share, 2)} for share, rid, why in rows]

    return {
        "limits": limits._asdict(), "every": every, "rooms": dict(counts), "measured": len(rooms[::every]),
        "floor": len(records), "none": dict(nones),
        "area units2": shares(areas, (1, 10, 50, 90)), "today area units2": shares(today_areas, (10, 50, 90)),
        "area over today's": shares(ratios, (1, 10, 50, 90)), "smaller than today": sum(r < 1 for r in ratios),
        "under half of today": sum(r < 0.5 for r in ratios), "by size": dict(sizes),
        "rooms losing flat today floor, units2": dict(lost_rooms), "open flat rooms": dict(open_rooms),
        "exits": dict(exits), "climb at a climbing exit": shares(climbs, (50, 90, 100)),
        "share of new floor off level or steep": shares(off_shares, (50, 90, 99, 100)),
        "points": shares(points, (50, 90, 99, 100)), "bytes": len(text), "bytes gzip": packed_size(text),
        "seconds in floor_of": round(spent, 1), "seconds all": round(time.time() - began, 1),
        "off level rooms": {
            "rooms with a floor": len(deep),
            "today's area off the new floor": shares([d[0] for d in deep], (50, 90, 100)),
            "today's area off level or steep": shares([d[1] for d in deep], (50, 90, 100)),
            "new floor off level or steep": shares([d[2] for d in deep], (50, 90, 100)),
            "mean today off new floor": round(float(np.mean([d[0] for d in deep])), 3) if deep else 0,
        },
        "worst": named(worst[:10]), "worst with a floor": named([w for w in worst if w[0] < 2][:10]),
    }


def main(argv):
    options = dict(a[2:].split("=", 1) for a in argv if a.startswith("--"))
    limits = people_floor.LIMITS._replace(**{k: float(v) for k, v in options.items() if k in people_floor.LIMITS._fields})
    store = Store(options["store"], create=False)
    try:
        out = census(store.reader(), limits, int(options.get("every", 1)))
    finally:
        store.close()
    if "json" in options:
        with open(options["json"], "w") as handle:
            json.dump(out, handle, indent=1)
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main(sys.argv[1:])
