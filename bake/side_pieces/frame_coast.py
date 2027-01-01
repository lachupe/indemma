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
SLOW = 3.0
SHORE_KEEP = 0.55
SHORE_VARY = 0.7
POND_KEEP = 1.0
POND_LEAST = 0.6
WATERFRONT = 4.0
FRONT_STRAIGHT = 1.0
FRONT_NARROW = 0.5
ROCK_SLOPE = 4.5
BEACH_BITE = 0.28
BEACH_LAP = 0.12
BEACH_RISE = 0.15
BEACH_SLOPE = 5.0
BEACH_BED = 0.35
BEACH_RUN = 0.6
SHAPES = ("keeps", "cliffs", "rocks", "streams")


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its coast}, {} without the file. Only streams can stand without a gulf.
    A shape of one point or a statement without its reason is refused (ValueError)."""
    path = os.path.join(overlays_dir, FILE)
    try:
        with open(path, encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces") or {}
    except FileNotFoundError:
        return {}
    out = {}
    for space, entry in sorted(spaces.items()):
        coast = entry.get("coast")
        if not coast:
            continue
        lines = [row["line"] for name in SHAPES for row in coast.get(name, ())]
        if "gulf" in coast:
            lines.append(coast["gulf"] or [])
        elif not coast.get("streams") or any(coast.get(name) for name in SHAPES if name != "streams"):
            raise ValueError("%s: %s: only streams can stand without a gulf" % (FILE, space))
        lines += [row["wood"] for row in coast.get("streams", ()) if row.get("wood")]
        if any(len(line) < 2 or any(len(point) != 3 for point in line) for line in lines):
            raise ValueError("%s: %s: a line needs two points of [x, y, half width]" % (FILE, space))
        if not entry.get("reason") or any(not row.get("reason") for name in (*SHAPES, "beaches") for row in coast.get(name, ())):
            raise ValueError("%s: %s: a statement without its reason" % (FILE, space))
        out[str(space)] = on_lattice(coast)
    return out


def on_lattice(coast):
    """`coast` with every place moved from a cell's number, its middle, to the land's lattice, where a cell runs from its number on."""
    def moved(line):
        return [[x + 0.5, y + 0.5, half] for x, y, half in line]

    out = dict(coast)
    if "gulf" in coast:
        out["gulf"] = moved(coast["gulf"])
    for name in SHAPES:
        out[name] = [dict(row, line=moved(row["line"]), **({"wood": moved(row["wood"])} if row.get("wood") else {})) for row in coast.get(name, ())]
    for row in out["streams"]:
        row["under"] = [[x + 0.5, y + 0.5] for x, y in row.get("under", ())]
    out["beaches"] = [dict(row, at=[row["at"][0] + 0.5, row["at"][1] + 0.5]) for row in coast.get("beaches", ())]
    return out


def room_at(rects, x, y):
    """The first room whose rectangle holds the cell, None where none does."""
    return next((rid for rid in sorted(rects, key=str) if rects[rid][0] <= x < rects[rid][2] and rects[rid][1] <= y < rects[rid][3]), None)


def with_fronts(coast, fronts):
    """`fronts` (frame_land.sea_fronts()) of a space with a stated coast: the edges' own sea sides, no mask."""
    return dict(fronts or {"sides": {}}, by="hand", sea_at=None, coast=coast)


def rooms_over(row, rects):
    """The rooms a stated stream runs `under`."""
    out = [room_at(rects, *at) for at in row.get("under", ())]
    if None in out:
        raise ValueError("%s: a stream under %s, where no room is" % (FILE, row["under"]))
    return out


def beach_rooms(coast, rects):
    """The rooms the hand states as a beach: the land draws their floor."""
    out = [room_at(rects, *row["at"]) for row in (coast or {}).get("beaches", ())]
    if None in out:
        raise ValueError("%s: a beach where no room is" % FILE)
    return out


def lay_beach(rect, top, levels, px, py, open_, kind, water, height):
    """A beach room's floor as sand on the land's own points, `open_` and wet kind given: water beside a side comes in over it, the sea
    (`levels` {body: (level, whether the sea)}) in a deep bow and a pond in a shallow one, and the sand rises from every water to the
    floor's height `top`. Returns the sand's points, which run out over the dry ground round the room."""
    dry, wet = open_
    x0, y0, x1, y1 = rect
    gx, gy = np.meshgrid(px, py)
    wx, wy = wander(gx, gy)
    ragged = np.clip((np.hypot(wx - gx, wy - gy) * CELL / face_line.WANDER / (1.0 + SLOW) - 0.5) * 2.0, -1.0, 1.0)
    room = (gx > x0) & (gx < x1) & (gy > y0) & (gy < y1)
    water[room], kind[room] = 0, dry
    rows, columns = np.nonzero(room)
    top_row, last_row, left, right = rows.min(), rows.max(), columns.min(), columns.max()
    outside = {"north": (np.full(rows.shape, top_row - 1), columns), "south": (np.full(rows.shape, last_row + 1), columns),
               "west": (rows, np.full(rows.shape, left - 1)), "east": (rows, np.full(rows.shape, right + 1))}
    for side, beside in outside.items():
        body = water[np.clip(beside[0], 0, water.shape[0] - 1), np.clip(beside[1], 0, water.shape[1] - 1)]
        here = (rows, columns)
        past, _ = beyond_side(rect, side, gx[here], gy[here])
        along = gx[here] - (x0 + x1) / 2.0 if side in ("north", "south") else gy[here] - (y0 + y1) / 2.0
        deep = np.array([(BEACH_BITE if levels[int(b)][1] else BEACH_LAP) if b else 0.0 for b in body])
        bow = deep * (1.0 - (2.0 * along) ** 2) * (1.0 + 0.3 * ragged[here])
        laid = (body > 0) & (-past < bow) & (water[here] == 0)
        water[rows[laid], columns[laid]], kind[rows[laid], columns[laid]] = body[laid], wet
    apart = np.hypot(np.maximum(np.maximum(x0 - gx, gx - x1), 0.0), np.maximum(np.maximum(y0 - gy, gy - y1), 0.0))
    sand = (kind == dry) & (water == 0) & (apart <= BEACH_RUN * (1.0 + 0.4 * ragged))
    rise = np.full(kind.shape, float(top))
    around = apart <= 1.0
    for body in np.unique(water[around & (water > 0)]):
        pool = np.argwhere(around & (water == body))
        spots = np.stack([gx[pool[:, 0], pool[:, 1]], gy[pool[:, 0], pool[:, 1]]], 1)
        far = np.hypot(gx[..., None] - spots[:, 0], gy[..., None] - spots[:, 1]).min(-1)
        rise = np.minimum(rise, levels[int(body)][0] + BEACH_RISE + (far - 1.0 / grid.FINE) * BEACH_SLOPE)
        flooded = room & (water == body)
        height[flooded] = levels[int(body)][0] - BEACH_BED
    height[room & sand] = rise[room & sand]
    skirt = sand & ~room
    height[skirt] = np.maximum(height[skirt], np.minimum(rise[skirt], top - apart[skirt] * BEACH_SLOPE / 2.0))
    return sand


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
    ending where it meets the gulf; as wide as its side for FRONT_STRAIGHT cells and along the dry rooms' kept strips, past that its edges
    moved by wander() and narrowing), and the decks that touch them."""
    gx, gy = np.meshgrid(px, py)
    wx, wy = wander(gx, gy)
    hand_land = within(coast.get("keeps", ()), wx, wy)
    gulf = (outside_line(coast.get("gulf", ()), wx, wy) <= 0.0) & ~hand_land
    keep = shore_keep(rects, dry, still, sides, gx, gy, wx, wy)
    fronts = np.zeros(open_.shape, bool)
    touching = np.zeros(open_.shape, bool)
    point = 1.0 / grid.FINE
    for rid in sorted(sides, key=str):
        for side in sides[rid]:
            past, along = beyond_side(rects[rid], side, gx, gy)
            ends = WATERFRONT + (wx - gx + wy - gy)
            straight = (past <= ends) & (along <= np.hypot(wx - gx, wy - gy) * np.clip(past, 0.0, 1.0) * 0.5)
            far, aside = beyond_side(rects[rid], side, wx, wy)
            natural = (far <= WATERFRONT) & (aside + FRONT_NARROW * np.clip(far / WATERFRONT, 0.0, 1.0) ** 2 <= 0.0)
            strip = open_ & (past > 0.0) & np.where((past <= FRONT_STRAIGHT) | keep, straight, natural)
            start = strip & (past <= point) & (along <= 0.0)
            fronts |= flood(start, strip & ~(gulf & ~keep)) | start
            touching |= start
    edge = np.zeros(open_.shape, bool)
    edge[[0, -1], :] = edge[:, [0, -1]] = True
    reach = (open_ & ((gulf & ~keep) | fronts)) | deck
    return flood((edge & open_ & gulf & ~keep) | touching, reach)
