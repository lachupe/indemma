"""The coast a hand states for a space (data/overlays/frame_sides_hand.json, its one reader), laid in that space's own land by
bake/side_pieces/frame_land.py. Land is the default. The sea stands only inside the stated `gulf`, in a waterfront's own water before a front
side, and under the decks that touch either; the world's sea mask is not read. A shape is a line of [x, y, half width] in the frame's
lattice, its edges moved by wander().

A dry room keeps a strip of land at every side that is no waterfront, and so does a pond, so the shore never runs on a cell line; a pond's
strip stands over its water, a weir between it and the lower sea."""
from __future__ import annotations

import json
import os
from itertools import pairwise

import numpy as np

from bake.land import face_line
from bake.shared import grid, hand_layer_files

FILE = "frame_sides_hand.json"
CELL = float(grid.FINE * grid.UNIT)
SIDES = ("north", "south", "east", "west")
SLOW = 3.0
SHORE_KEEP = 0.55
SHORE_VARY = 0.7
POND_KEEP = 1.0
POND_LEAST = 0.6
WATERFRONT = 4.0
ROCK_SLOPE = 4.5
SHAPES = ("keeps", "cliffs", "rocks", "streams")


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its coast}, {} without the file. A coast without a gulf, a shape of one point, a side of no such name or a statement without its
    reason is refused (ValueError)."""
    path = os.path.join(overlays_dir, FILE)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        spaces = json.load(handle).get("spaces") or {}
    out = {}
    for space, entry in sorted(spaces.items()):
        coast = entry.get("coast")
        if not coast:
            continue
        lines = [coast.get("gulf") or []] + [row["line"] for name in SHAPES for row in coast.get(name, ())]
        lines += [row["wood"] for row in coast.get("streams", ()) if row.get("wood")]
        if any(len(line) < 2 or any(len(point) != 3 for point in line) for line in lines):
            raise ValueError("%s: %s: a line needs two points of [x, y, half width]" % (FILE, space))
        if any(row["at"][2] not in SIDES for row in coast.get("fronts", ())):
            raise ValueError("%s: %s: a front's side is one of %s" % (FILE, space, ", ".join(SIDES)))
        if not entry.get("reason") or any(not row.get("reason") for name in SHAPES + ("fronts", "levels") for row in coast.get(name, ())):
            raise ValueError("%s: %s: a statement without its reason" % (FILE, space))
        out[str(space)] = on_lattice(coast)
    return out


def on_lattice(coast):
    """`coast` with every place moved from a cell's number, its middle, to the land's lattice, where a cell runs from its number on."""
    def moved(line):
        return [[x + 0.5, y + 0.5, half] for x, y, half in line]

    out = dict(coast, gulf=moved(coast["gulf"]))
    for name in SHAPES:
        out[name] = [dict(row, line=moved(row["line"]), **({"wood": moved(row["wood"])} if row.get("wood") else {})) for row in coast.get(name, ())]
    for name in ("fronts", "levels"):
        out[name] = [dict(row, at=[row["at"][0] + 0.5, row["at"][1] + 0.5] + row["at"][2:]) for row in coast.get(name, ())]
    for row in out["streams"]:
        row["under"] = [[x + 0.5, y + 0.5] for x, y in row.get("under", ())]
    return out


def room_at(rects, x, y):
    """The first room whose rectangle holds the cell, None where none does."""
    return next((rid for rid in sorted(rects, key=str) if rects[rid][0] <= x < rects[rid][2] and rects[rid][1] <= y < rects[rid][3]), None)


def with_fronts(coast, fronts, rects):
    """`fronts` (frame_land.sea_fronts()) of a space with a stated coast: the hand's own fronts beside the exits', no mask."""
    fronts = fronts or {"sides": {}}
    sides = {rid: list(found) for rid, found in fronts["sides"].items()}
    for row in coast.get("fronts", ()):
        x, y, side = row["at"]
        rid = room_at(rects, x, y)
        if rid is None:
            raise ValueError("%s: a front at %s, %s, where no room is" % (FILE, x, y))
        if side not in sides.setdefault(rid, []):
            sides[rid].append(side)
    return dict(fronts, sides=sides, by="hand", sea_at=None, coast=coast)


def with_levels(coast, bodies, rects):
    """`bodies` [(rooms, level, storey)] with the levels the hand states."""
    out = list(bodies)
    for row in (coast or {}).get("levels", ()):
        rid = room_at(rects, *row["at"])
        found = [n for n, body in enumerate(out) if rid in body[0]]
        if not found:
            raise ValueError("%s: a level at %s, where no water is" % (FILE, row["at"]))
        out[found[0]] = (out[found[0]][0], float(row["level"]), out[found[0]][2])
    return out


def rooms_over(row, rects):
    """The rooms a stated stream runs `under`."""
    out = [room_at(rects, *at) for at in row.get("under", ())]
    if None in out:
        raise ValueError("%s: a stream under %s, where no room is" % (FILE, row["under"]))
    return out


def wander(gx, gy):
    """(gx, gy) moved in cells by the natural face line and by the same line SLOW times longer and wider."""
    xs, zs = gx * CELL, gy * CELL
    east, north = face_line.warp(xs, zs)
    slow_east, slow_north = face_line.warp(xs / SLOW, zs / SLOW)
    return gx - (east + SLOW * slow_east) / CELL, gy - (north + SLOW * slow_north) / CELL


def outside_line(line, gx, gy):
    """How far each point lies outside the shape of `line`, in cells, negative inside it."""
    out = np.full(np.shape(gx), np.inf)
    for (ax, ay, a), (bx, by, b) in pairwise(line):
        dx, dy = bx - ax, by - ay
        length = dx * dx + dy * dy
        t = np.clip(((gx - ax) * dx + (gy - ay) * dy) / length, 0.0, 1.0) if length else 0.0
        out = np.minimum(out, np.hypot(gx - ax - t * dx, gy - ay - t * dy) - (a + (b - a) * t))
    return out


def within(rows, gx, gy):
    out = np.zeros(np.shape(gx), bool)
    for row in rows:
        out |= outside_line(row["line"], gx, gy) <= 0.0
    return out


def flood(start, reach):
    """The points of `reach` joined to `start` by their sides."""
    out = start & reach
    while True:
        pad = np.pad(out, 1)
        grown = out | (reach & (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]))
        if np.array_equal(grown, out):
            return out
        out = grown


def beyond_side(rect, side, gx, gy):
    """(how far each point lies past the side, how far it lies outside the side's own width), in cells."""
    x0, y0, x1, y1 = rect
    past = {"north": gy - y1, "south": y0 - gy, "east": gx - x1, "west": x0 - gx}[side]
    along = np.maximum(x0 - gx, gx - x1) if side in ("north", "south") else np.maximum(y0 - gy, gy - y1)
    return past, along


def shore_keep(rects, dry, still, sides, gx, gy, wx, wy):
    """The land no sea takes: SHORE_KEEP cells round each dry room, less or more by the wandering line, POND_KEEP round still water; none
    before a front side nor round a deck."""
    out = np.zeros(np.shape(gx), bool)
    share = 1.0 + SHORE_VARY * (np.hypot(wx - gx, wy - gy) * CELL / face_line.WANDER / (1.0 + SLOW) * 2.0 - 1.0)
    for rid in list(dry) + list(still):
        x0, y0, x1, y1 = rects[rid]
        apart = np.hypot(np.maximum(np.maximum(x0 - gx, gx - x1), 0.0), np.maximum(np.maximum(y0 - gy, gy - y1), 0.0))
        near = apart <= (np.maximum(POND_KEEP * share, POND_LEAST) if rid in still else SHORE_KEEP * share)
        for side in sides.get(rid, ()):
            past, along = beyond_side(rects[rid], side, gx, gy)
            near &= ~((past > 0.0) & (along <= past))
        out |= near
    return out


def stream_points(row, gx, gy):
    """The points of a stated stream, its banks wandering a quarter of the shore's way: it is narrow."""
    wx, wy = wander(gx, gy)
    return outside_line(row["line"], gx + (wx - gx) / 4.0, gy + (wy - gy) / 4.0) <= 0.0


def raise_rocks(coast, sea, level, bed, gx, gy, rooms, kind, water, height):
    """The stated rocks in the sea: each top as stated along its line, falling ROCK_SLOPE units a cell to the bed. Past the rooms a rock over
    the sea's level is land; under a deck and in a room of the sea the water is kept round it. Returns the points risen."""
    wx, wy = wander(gx, gy)
    risen = np.zeros(kind.shape, bool)
    for row in coast.get("rocks", ()):
        off = np.maximum(outside_line(row["line"], gx + (wx - gx) / 2.0, gy + (wy - gy) / 2.0), 0.0)
        top = np.maximum(float(row["top"]) - off * ROCK_SLOPE, level - bed)
        up = sea & (top > height)
        height[up] = top[up]
        risen |= up & (top > level - bed + 0.1)
    land = risen & ~rooms & (height > level)
    kind[land], water[land] = 0, 0
    return risen


def sea_reach(coast, rects, sides, dry, still, open_, deck, px, py):
    """The sea's points of a stated coast: the gulf open to the land's edge or to a front, each front's own water (WATERFRONT cells at most,
    ending where it meets the gulf), and the decks that touch them."""
    gx, gy = np.meshgrid(px, py)
    wx, wy = wander(gx, gy)
    hand_land = within(coast.get("keeps", ()), wx, wy)
    gulf = (outside_line(coast["gulf"], wx, wy) <= 0.0) & ~hand_land
    keep = shore_keep(rects, dry, still, sides, gx, gy, wx, wy)
    fronts = np.zeros(open_.shape, bool)
    touching = np.zeros(open_.shape, bool)
    point = 1.0 / grid.FINE
    for rid in sorted(sides, key=str):
        for side in sides[rid]:
            past, along = beyond_side(rects[rid], side, gx, gy)
            ends = WATERFRONT + (wx - gx + wy - gy)
            strip = open_ & (past > 0.0) & (past <= ends) & (along <= np.hypot(wx - gx, wy - gy) * np.clip(past, 0.0, 1.0) * 0.5)
            start = strip & (past <= point) & (along <= 0.0)
            fronts |= flood(start, strip & ~(gulf & ~keep)) | start
            touching |= start
    edge = np.zeros(open_.shape, bool)
    edge[[0, -1], :] = edge[:, [0, -1]] = True
    reach = (open_ & ((gulf & ~keep) | fronts)) | deck
    return flood((edge & open_ & gulf & ~keep) | touching, reach)
