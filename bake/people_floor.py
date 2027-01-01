"""The floor of each outdoor land room that people can stand on (FEAT.768), measured from the ground's heights.

    python3 -m bake.people_floor --out=DIR [--store=FILE]    release step 8p: people_floors.json and its twin, from the piece store
    floor_of(height, size, floor, stand, ways, limits, deep) -> {"zone", "stand", "unreached", "climbing"} or {"none": why}

The step reads pieces only (the laid land of step 5, the rooms' facts, the map's rooms, the game's layout of step 8, the hand's
layout) and the hand's play zones. A room with a play zone, a bridge and a room of water get no record.

A room of the hand's `open_floors` (bake/open_floors.py) gets the row's outline and "open": true instead of a measured one, whatever
kind of room it is: the game holds people and Shift to it. Those rows are checked here against the rooms as they are drawn and step
7k's play_zones.json; one that cannot stand stops the step.

The record is in the room's own units as bake/play_zones.py's: x east, z south of the room's middle, 16 across the room as it is drawn,
whatever its size. The ground is measured in map units over that drawn room (its rectangle times its relief scale). `height(xs, zs)`
gives the ground at arrays of places in map units from the middle, `size` is the drawn room's (width, depth) in map units, `floor` its
floor height; `stand`, the point the figure stands on, `ways`, the door points of its exits on the room's sides, and the zone returned
are in room units.

The room is sampled `step` apart. A sample is walkable where the ground's slope is at most `slope` and it is not `deep` (under more
water than a figure wades, bake/shared/wading.py), and floor where it is also within `off` of the room's floor; a side no exit leaves
by keeps `margin` clear, at most an eighth of the room's size across it. The floor is the piece of it the stand point is
on. An exit it does not come within `way_half` of gets the shortest walkable way there, `way_half` to each side, however high it
climbs (`climbing` lists these exits, `unreached` those no walkable way leads to). The result is one simple outline, counter-
clockwise: a hole in the floor is opened to the outside by a slit one sample wide. A room gets none where the stand point is not
on floor or has no room for one figure round it; it then keeps the game's active area.
"""
from __future__ import annotations

import argparse
import collections
import json
import math
import os
import zlib

import numpy as np

from bake import open_floors, play_zones
from bake.inputs import hand_layers, hand_receipts, input_view
from bake.layout import baked_layout
from bake.layout.drawn_rooms import LAYOUT_FIELDS, Laid
from bake.play_zones import FIGURE_ROOM, HALF, area2, edge_distance, hand_records, inside, mask_outline, simple
from bake.shared import game_rows, grid, land_codecs, land_samples, land_surface_pieces, piece_runner, vocab, wading
from bake.shared.store import Store, store_path
from bake.shared.world_io import WorldFolder
from bake.side_plan import closed_sides

FILE = "people_floors.json"
STEP = "people_floor"
ROOM_ACROSS = 2 * HALF

Limits = collections.namedtuple("Limits", "off slope step margin way_half tolerance")
LIMITS = Limits(off=1.5, slope=0.75, step=0.5, margin=1.0, way_half=1.0, tolerance=0.4)
LandRoom = collections.namedtuple("LandRoom", "id seen centre height size floor stand ways deep by_hand")

STEEP_STAND = "the stand point is on a slope"
OFF_STAND = "the stand point is off the floor's height"
DEEP_STAND = "the stand point is in deep water"
CRAMPED = "no room for a figure round the stand point"
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))
NORMALS = ((-1, 0), (0, -1), (1, 0), (0, 1))


def floor_of(height, size, floor, stand, ways, limits=LIMITS, deep=None):
    width, depth = size
    unit = (width / ROOM_ACROSS, depth / ROOM_ACROSS)
    at = (stand[0] * unit[0], stand[1] * unit[1])
    ways = [(x * unit[0], z * unit[1]) for x, z in ways]
    nx, nz = max(2, round(width / limits.step)), max(2, round(depth / limits.step))
    dx, dz = width / nx, depth / nz
    xs, zs = np.meshgrid((np.arange(nx) + 0.5) * dx - width / 2, (np.arange(nz) + 0.5) * dz - depth / 2)
    ground = np.asarray(height(xs, zs), np.float64)
    wet = np.zeros(xs.shape, bool) if deep is None else deep(xs, zs)
    walkable = (np.hypot(_rise(ground, 1) / dx, _rise(ground, 0) / dz) <= limits.slope) & _clear(xs, zs, size, ways, limits) & ~wet
    level = walkable & (np.abs(ground - floor) <= limits.off)
    from_stand = np.hypot(xs - at[0], zs - at[1])
    start = np.unravel_index(np.argmin(from_stand), from_stand.shape)
    if not level[start]:
        return {"none": DEEP_STAND if wet[start] else OFF_STAND if walkable[start] else STEEP_STAND}
    piece = piece_of(level, start)
    climbing = []
    for k, (x, z) in enumerate(ways):
        at_door = np.hypot(xs - x, zs - z) <= limits.way_half
        if (piece & at_door).any():
            continue
        path = _path(piece, walkable, walkable & at_door)
        if path:
            climbing.append(k)
            for j, i in path:
                piece |= walkable & (np.hypot(xs - xs[j, i], zs - zs[j, i]) <= limits.way_half)
    keep = from_stand <= max(FIGURE_ROOM, float(from_stand[start]))
    mask = _one_outline(piece_of(piece, start), start, keep)
    outline = None if mask is None else _traced(mask, (dx, dz), size, unit, stand, limits.tolerance)
    if outline is None:
        return {"none": CRAMPED}
    unreached = [k for k, door in enumerate(ways) if not (inside(outline, door) or edge_distance(outline, door) <= limits.way_half)]
    return {"zone": [(round(x / unit[0], 3), round(z / unit[1], 3)) for x, z in outline], "stand": (float(stand[0]), float(stand[1])),
            "unreached": unreached, "climbing": [k for k in climbing if k not in unreached]}


def _rise(ground, axis):
    step = np.abs(np.diff(ground, axis=axis))
    none = np.zeros_like(np.take(ground, [0], axis=axis))
    return np.maximum(np.concatenate((step, none), axis), np.concatenate((none, step), axis))


def _clear(xs, zs, size, ways, limits):
    half = (size[0] / 2, size[1] / 2)
    out = np.ones(xs.shape, bool)
    for axis, places in enumerate((xs, zs)):
        for sign in (-1, 1):
            if not any(abs(way[axis] - sign * half[axis]) < limits.step for way in ways):
                out &= sign * places <= half[axis] - min(limits.margin, size[axis] / 8)
    return out


def _beside(shape, j, i):
    for dj, di in AROUND:
        if 0 <= j + dj < shape[0] and 0 <= i + di < shape[1]:
            yield j + dj, i + di


def _search(shape, sources, open_, done):
    came = {s: None for s in sources}
    queue = collections.deque(sources)
    while queue:
        at = queue.popleft()
        if done(at):
            path = []
            while at is not None:
                path.append(at)
                at = came[at]
            return path
        for nxt in _beside(shape, *at):
            if nxt not in came and open_[nxt]:
                came[nxt] = at
                queue.append(nxt)
    return []


def _path(piece, open_, goal):
    if not goal.any():
        return []
    return _search(piece.shape, [(int(j), int(i)) for j, i in zip(*np.nonzero(piece), strict=True)], open_, lambda at: goal[at])


def piece_of(mask, start):
    out = np.zeros(mask.shape, bool)
    start = (int(start[0]), int(start[1]))
    out[start] = True
    stack = [start]
    while stack:
        for nxt in _beside(mask.shape, *stack.pop()):
            if mask[nxt] and not out[nxt]:
                out[nxt] = True
                stack.append(nxt)
    return out


def _unpinched(mask, start):
    while True:
        a, b, c, d = mask[:-1, :-1], mask[:-1, 1:], mask[1:, :-1], mask[1:, 1:]
        falling, rising = a & d & ~b & ~c, b & c & ~a & ~d
        if not (falling.any() or rising.any()):
            return mask
        for found, pair in ((falling, ((0, 0), (1, 1))), (rising, ((0, 1), (1, 0)))):
            for j, i in zip(*np.nonzero(found), strict=True):
                first, second = ((int(j) + dj, int(i) + di) for dj, di in pair)
                mask[second if first == start else first] = False
        mask = piece_of(mask, start)


def _holes(mask):
    ringed = np.pad(~mask, 1, constant_values=True)
    return (~mask) & ~piece_of(ringed, (0, 0))[1:-1, 1:-1]


def _one_outline(mask, start, keep):
    start = (int(start[0]), int(start[1]))
    mask = _unpinched(mask, start)
    while True:
        holes = _holes(mask)
        if not holes.any():
            return mask
        outside = np.pad(~mask & ~holes, 1, constant_values=True)
        edge = outside[:-2, 1:-1] | outside[2:, 1:-1] | outside[1:-1, :-2] | outside[1:-1, 2:]
        first = tuple(int(v) for v in np.argwhere(holes)[0])
        hole = piece_of(holes, first)
        near = np.pad(hole, 1)
        rim = mask & (near[:-2, 1:-1] | near[2:, 1:-1] | near[1:-1, :-2] | near[1:-1, 2:])
        cut = _search(mask.shape, [(int(j), int(i)) for j, i in zip(*np.nonzero(rim & ~keep), strict=True)], mask & ~keep,
                      lambda at, edge=edge: edge[at])
        if not cut:
            return None
        for at in cut:
            mask[at] = False
        mask = _unpinched(piece_of(mask, start), start)


def _traced(mask, cell, size, unit, stand, tolerance):
    corners = mask_outline({"rows": ["".join("1" if v else "0" for v in row) for row in mask]})
    raw = [(i * cell[0] - size[0] / 2, j * cell[1] - size[1] / 2) for i, j in corners]
    if area2(raw) < 0:
        raw.reverse()
    for within in (tolerance, tolerance / 2, 0.0):
        outline = _simplified(raw, within) if within else raw
        zone = [(round(x / unit[0], 3), round(z / unit[1], 3)) for x, z in outline]
        if (len(zone) >= 3 and area2(zone) > 0 and simple(zone) and inside(zone, stand)
                and edge_distance(zone, stand) >= FIGURE_ROOM):
            return outline
    return None


def _simplified(points, tolerance):
    far = max(range(len(points)), key=lambda k: math.dist(points[0], points[k]))
    return _thinned(points[:far + 1], tolerance)[:-1] + _thinned(points[far:] + points[:1], tolerance)[:-1]


def _thinned(line, tolerance):
    if len(line) < 3:
        return line
    (ax, az), (bx, bz) = line[0], line[-1]
    ux, uz = bx - ax, bz - az
    long = max(ux * ux + uz * uz, 1e-12)

    def off(p):
        t = max(0.0, min(1.0, ((p[0] - ax) * ux + (p[1] - az) * uz) / long))
        return math.hypot(p[0] - ax - t * ux, p[1] - az - t * uz)

    k = max(range(1, len(line) - 1), key=lambda n: off(line[n]))
    if off(line[k]) <= tolerance:
        return [line[0], line[-1]]
    return _thinned(line[:k + 1], tolerance)[:-1] + _thinned(line[k:], tolerance)


def ways_of(sides, centre, size):
    ways, seen = [], set()
    for known in ("found", "hidden"):
        for side, facts in enumerate(sides.get(known, [])):
            if not facts.get("targets") or side in seen:
                continue
            seen.add(side)
            nx, nz = NORMALS[side]
            east, north = centre
            x, z = nx * HALF, nz * HALF
            if side % 2 == 0:
                z = -(facts.get("along", north) - north) * grid.CELL_UNITS * ROOM_ACROSS / size[1]
                z = max(-HALF, min(HALF, z))
            else:
                x = (facts.get("along", east) - east) * grid.CELL_UNITS * ROOM_ACROSS / size[0]
                x = max(-HALF, min(HALF, x))
            ways.append((x, z))
    return ways


def drawn_room(laid, reader, rid, seen):
    west, south, wide, long = laid.drawn(rid, (seen["x"], seen["y"], seen["z"]))[0]
    scale = (reader.get(baked_layout.GROUND, rid) or {}).get("s", 1.0)
    return (west + wide / 2, south + long / 2), (wide * scale * grid.CELL_UNITS, long * scale * grid.CELL_UNITS)


def land_rooms(reader):
    """The outdoor land rooms of `reader`'s store that get a floor of their own, each as floor_of() takes it (LandRoom)."""
    world = WorldFolder(".", surface=land_surface_pieces.of_reader(reader, "land"))
    meta = world.load("world.json")
    box, fine, cuts = meta["box"], land_samples.load_fine(world), land_samples.load_cuts(world)
    spec = meta["surface"]["water_sheet"]
    runs, levels = land_codecs.decode_sheet(zlib.decompress(world.read_bytes(spec["file"])), int(spec["runs_count"]), int(spec["points"]))
    reach, sheet = land_codecs.sheet_points(runs, levels, fine.shape)
    sheet[reach <= 0] = np.nan
    heights = world.load("heights.json")["rooms"]
    blocks = closed_sides.blocks_of(heights, box)
    survey = reader.all("room.pm")
    laid = Laid(baked_layout.read(reader, LAYOUT_FIELDS))
    zoned = hand_records(hand_layers.read("play_zones").get("play_zones") or ())
    water = vocab.terrain("water_and_under")
    for key, facts in reader.all("room_fact").items():
        rid = str(facts["id"])
        if (facts["indoor"] or facts["bridge"] or key in zoned or survey[key]["terrain"] in water or rid not in blocks
                or "floor" not in heights[rid]):
            continue
        (east, north), size = drawn_room(laid, reader, rid, survey[key])

        def place(xs, zs, east=east, north=north):
            return east + xs / grid.CELL_UNITS, north - zs / grid.CELL_UNITS

        def height(xs, zs, place=place):
            return land_samples.sample_drawn_many(fine, cuts, box, *place(xs, zs))

        def deep(xs, zs, place=place):
            return wading.depths(fine, sheet, box, *place(xs, zs)) > wading.WADE_MOST

        placed = placed_of(reader, key)
        yield LandRoom(rid, survey[key], (east, north), height, size, float(heights[rid]["floor"]),
                       stand_of(placed), ways_of(facts["sides"], (east, north), size), deep, bool(placed))


def placed_of(reader, key):
    return (reader.get("entry", input_view.LAYOUT_ROOM + key) or {}).get("place", {}).get("spot:player")


def stand_of(placed):
    """The hand's `spot:player`, east and north of the room's middle, as (x, z)."""
    return (float(placed["at"][0]), -float(placed["at"][1])) if placed else (0.0, 0.0)


def records(reader, limits=LIMITS):
    """({room id: {"zone"}}, {why: how many land rooms got none}) of the laid land and the rooms `reader`'s store holds."""
    rooms = {room.id: room for room in land_rooms(reader)}

    def measured(rid):
        room = rooms[rid]
        return floor_of(room.height, room.size, room.floor, room.stand, room.ways, limits, room.deep)

    out, none = {}, collections.Counter()
    for rid, found in piece_runner.compute(STEP, list(rooms), measured).items():
        if "none" in found:
            none[found["none"]] += 1
        else:
            out[rid] = {"zone": found["zone"]}
    return out, dict(none)


def open_records(reader, out, say):
    """{room id: {"zone", "open"}} of the hand's `open_floors`, checked against the rooms of `reader`'s store and OUT's play zones."""
    named = open_floors.hand_records(hand_layers.read("play_zones").get("open_floors") or ())
    if not named:
        return {}
    held = hand_receipts.rooms_of(reader, named)
    laid = Laid(baked_layout.read(reader, LAYOUT_FIELDS))
    rooms = []
    for rid, name in open_floors.bound(named, held).items():
        key, facts = held[name]
        row = named[name]
        centre, size = drawn_room(laid, reader, rid, reader.get("room.pm", key))
        sides = {(side, str(target)) for known in ("found", "hidden") for side, way in enumerate(facts["sides"].get(known, []))
                 for target in way.get("targets") or ()}
        rooms.append(open_floors.OpenRoom(rid, row["row"], row["zone"], row["stand"] or stand_of(placed_of(reader, key)), laid.frame_of(rid),
                                          centre, size, sides, facts["bridge"]))
        if row["stand"]:
            say("  open floor %s: room %s: its stand point is checked only; the figure keeps the hand's player spot, else the middle" % (row["row"], name))
    with open(os.path.join(out, play_zones.FILE), encoding="utf-8") as handle:
        open_floors.check(rooms, set(json.load(handle)["rooms"]))
    say("  open floors: %d rooms from the hand" % len(rooms))
    return {room.id: {"zone": room.zone, "open": True} for room in rooms}


def write(out, store_file=None, say=print):
    store = Store(store_file or store_path(), create=False)
    try:
        opened = open_records(store.reader(), out, say)
        rooms, none = records(store.reader())
    finally:
        store.close()
    rooms.update(opened)
    document = {"schema": 1, "rooms": {rid: rooms[rid] for rid in sorted(rooms, key=int)}}
    path = os.path.join(out, FILE)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(document, handle, separators=(",", ":"))
        handle.write("\n")
    game_rows.write(path, document)
    say("  people's floor: %d rooms; none for %s" % (len(rooms), ", ".join("%d (%s)" % (n, why) for why, n in sorted(none.items())) or "none"))
    return document


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", required=True, help="the bake folder")
    parser.add_argument("--store", help="another piece store (a test's)")
    a = parser.parse_args(argv)
    write(a.out, a.store)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
