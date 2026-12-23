"""A town's dike dug in its own frame's land: the `fosse` of its space's `earthworks` (bake/inputs/earthworks_spec.py), a ditch without water
along a line of the frame's cells.

It is dug its `depth` under the land as it lies, FOSSE_HALF units either side of the line at full depth, its sides rising STEEP. It never
undermines a room: no nearer than ROOM_CLEAR to an open room, BUILDING_CLEAR to a roofed one (its footing and the town's ring stand there), and
it leaves the cell past each way out of the frame whole (a road without a bridge crosses on a causeway). A room named in `spans` is a bridge: the
dike runs on under it from side to side, ROOM_CLEAR off the rooms along those sides, roofed or not, and a room at a corner narrows nothing. Water and rock are never moved.
The turf bank of the town's great hedge (`hedge`) is raised beside it on open land, never on a room, a causeway or the dug ground."""
from __future__ import annotations

import math
from itertools import pairwise

import numpy as np

from bake.inputs import earthworks_spec, town_hedge
from bake.shared import grid
from bake.shared.noise import value_noise
from bake.side_pieces.shell_rock import OUT_SIDES, outside_box

CELL = grid.CELL_UNITS
FOSSE_HALF = 4.0
STEEP = 0.9
ROOM_CLEAR = 1.0
BUILDING_CLEAR = 3.6
LIP_WANDER = 1.2
LIP_LENGTH = 11.0
CUT_SHARE = 0.5
TOUCH = 1e-6
BANK_SLOPE = 1.6
ROOFED = "roofed"


def lattice(line):
    return [(float(x) + 0.5, float(y) + 0.5) for x, y in line]


def line_distance(line, gx, gy):
    """Each point's distance, in units, to the line of lattice points `line`."""
    out = np.full(np.shape(gx), np.inf)
    for (ax, ay), (bx, by) in pairwise(line):
        dx, dy = bx - ax, by - ay
        length = dx * dx + dy * dy
        t = np.clip(((gx - ax) * dx + (gy - ay) * dy) / length, 0.0, 1.0) if length else 0.0
        out = np.minimum(out, np.hypot(gx - ax - t * dx, gy - ay - t * dy) * CELL)
    return out


def box_distance(box, gx, gy):
    x0, y0, x1, y1 = box
    return np.hypot(np.maximum(np.maximum(x0 - gx, gx - x1), 0.0), np.maximum(np.maximum(y0 - gy, gy - y1), 0.0)) * CELL


def room_left(rooms, rects, gx, gy):
    """How far each point may lie from the present ground for the rooms `rooms` ({room: its clearance}) near it: nothing within a room's
    clearance, STEEP more a unit."""
    out = np.full(np.shape(gx), np.inf)
    for rid, clear in rooms.items():
        out = np.minimum(out, box_distance(rects[rid], gx, gy) - clear)
    return np.maximum(out, 0.0) * STEEP


def beside(a, b):
    """Whether two boxes touch along a stretch of a side, not at a corner alone."""
    over = [min(a[k + 2], b[k + 2]) - max(a[k], b[k]) for k in (0, 1)]
    return min(over) >= -TOUCH and max(over) > TOUCH


def causeways(rects, ways):
    return [outside_box(rects[rid], side) for rid, side in ways if rid in rects and side in OUT_SIDES]


def approach_levels(works, rects, tops, footing):
    """{bridge: the level its ground spreads at past it}, the lowest floor beside it: the deck stands over its approaches, the open land does not."""
    spans = [rid for rid in works.get("spans", ()) if rid in rects]
    beside = {rid: [tops[other] for other in footing if other not in spans and box_apart(rects[rid], rects[other]) <= 1e-6] for rid in spans}
    return {rid: min([tops[rid], *levels]) for rid, levels in beside.items()}


def lay(works, rows, rects, tops, footing, ways, kind, height, water, px, py, solid):
    """The `works` in the land's `height` and `kind`, in place; the depth dug at each point. `solid` the kinds no work moves."""
    gx, gy = np.meshgrid(px, py)
    free = (water == 0) & ~np.isin(kind, solid)
    drop = np.zeros(height.shape)
    spans = [rid for rid in works.get("spans", ()) if rid in rects]
    fosse = works["fosse"]
    depth = float(fosse["depth"])
    reach = line_distance(lattice(fosse["line"]), gx, gy) + (value_noise(gx * CELL / LIP_LENGTH, gy * CELL / LIP_LENGTH) - 0.5) * LIP_WANDER
    ashore = [rid for rid in footing if rid not in spans]
    left = room_left({rid: BUILDING_CLEAR if str(rows[rid][8]) == ROOFED else ROOM_CLEAR for rid in ashore}, rects, gx, gy)
    for rid in spans:
        under = box_distance(rects[rid], gx, gy) == 0.0
        kind[free & under] = earthworks_spec.OPEN
        left = np.where(under, room_left({other: ROOM_CLEAR for other in ashore if beside(rects[rid], rects[other])}, rects, gx, gy), left)
    for box in causeways(rects, ways):
        left = np.minimum(left, box_distance(box, gx, gy) * STEEP)
    cut = np.minimum(np.clip(depth - np.maximum(reach - FOSSE_HALF, 0.0) * STEEP, 0.0, depth), left)
    dug = free & (kind == earthworks_spec.OPEN) & (cut > 0.0)
    drop[dug] = cut[dug]
    height[dug] -= cut[dug]
    if "hedge" in works:
        raised = bank_of(works["hedge"], gx, gy)
        for box in causeways(rects, ways):
            raised[box_distance(box, gx, gy) == 0.0] = 0.0
        laid = free & (kind == earthworks_spec.OPEN) & ~dug
        height[laid] += np.minimum(raised, room_left(dict.fromkeys(footing, ROOM_CLEAR), rects, gx, gy))[laid]
    return drop


def bank_of(hedge, gx, gy):
    """How high the turf under a town's hedge (bake/inputs/town_hedge.py) lies over the land at each point: whole under the hedge, BANK_SLOPE metres down to it."""
    near = np.full(np.shape(gx), np.inf)
    for line in town_hedge.curves(hedge):
        for x, y in line:
            near = np.minimum(near, np.hypot(gx - x, gy - y) * CELL)
    return float(hedge["bank"]) * np.clip(1.0 + (float(hedge["width"]) / 2.0 - near) / BANK_SLOPE, 0.0, 1.0)


def box_apart(a, b):
    return math.hypot(max(a[0] - b[2], b[0] - a[2], 0.0), max(a[1] - b[3], b[1] - a[3], 0.0))


def breaks(works, drop, rects, ways, px, py):
    """The stretches [(x, y), units] of a fosse's line that are not dug to CUT_SHARE of its depth, but at its two ends and where a way out
    crosses it: every one is a dike that stops in the open. A bridge whose middle is not dug so is one too, at the line's end or not."""
    fosse = works["fosse"]
    line, depth = lattice(fosse["line"]), float(fosse["depth"])
    ends = FOSSE_HALF + BUILDING_CLEAR + depth / STEEP
    ramp = FOSSE_HALF + depth / STEEP
    boxes = causeways(rects, ways)
    points = []
    for (ax, ay), (bx, by) in pairwise(line):
        steps = max(1, int(math.ceil(math.hypot(bx - ax, by - ay) * CELL)))
        points += [(ax + (bx - ax) * k / steps, ay + (by - ay) * k / steps) for k in range(steps)]
    points.append(line[-1])

    def dug(x, y):
        return drop[int(np.abs(py - y).argmin()), int(np.abs(px - x).argmin())] >= CUT_SHARE * depth
    out, run = [], []
    for n, (x, y) in enumerate(points):
        whole = dug(x, y)
        crossed = any(box_distance(box, x, y) <= ramp for box in boxes)
        if whole or crossed or min(n, len(points) - 1 - n) < ends:
            if run:
                out.append((run[0], len(run)))
            run = []
        else:
            run.append((round(x - 0.5, 2), round(y - 0.5, 2)))
    middles = [((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0) for box in (rects[rid] for rid in works.get("spans", ()))]
    return out + ([(run[0], len(run))] if run else []) + [((round(x - 0.5, 2), round(y - 0.5, 2)), 1) for x, y in middles if not dug(x, y)]
