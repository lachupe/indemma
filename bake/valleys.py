"""The gentle bank of a river that runs where no room is (FIX.372; the user, 2026-11-05, through the coordinator: "gentle sloped banks, not
steep cuts"): a hand course (rivers_hand.json) and a far river (bake/arda_rivers.py) lie in a shallow valley, not in a trench.

One rule, one number: beside such water the land stands at most SLOPE a unit over the water for each unit away from it, out to REACH;
past it the slope it may keep steepens over FADE to 45 degrees (bank()), so the cut meets the land on a slope, never in a wall, by LIMIT at
the farthest; and where the bank rule raises the land beside it (bake/banks.py), the raise falls back to the land at SLOPE too, not at 45
degrees. The water's edge is then a crossing of a
slope, not of a flat shelf at the sheet's height: the land's coarse rings (8 and 16 units a vertex, WorldTerrain) cut the sheet on a line
that follows the shore instead of stepping by their own quads, and the course reads as a river in its bed, not a ditch.

Applied by every stage that shapes such a bank, each with this module's numbers: the coarse carve of the rivers' texels (carve_sides(),
after hand.carve_rivers()), the hand courses' cut (surface_rivers.finish_rivers(): profile()), the bank rule's raise (banks.settle():
SLOPE for a course's water) and, the last word on the land beside a course, cut() after the bank rule (tools/planes_faces_stage.py).

An open end (taper()): a course end with no room and no water beyond it (a far river's or the sea's paint) narrows over TAPER_RUN to
TAPER_LEAST of its width, so its water thins out into the land (and shallows: its bed's depth grows from its shore) instead of stopping
in a round cut (RV.15 at 110879, RV.21 at 12181: the Anduin's and the Glanduin's tributaries end 3-5 cells out with no river there)."""
from __future__ import annotations

import math

import numpy as np

from bake.grid import FINE, UNIT, east_cells, north_cells

## The slope (rise over run) the land beside the water keeps at the most, how far out (units); the run (units) past it over which the slope
## steepens to 45 degrees, and the farthest (units) any cut reaches.
SLOPE = 0.15
REACH = 32.0
FADE = 16.0
LIMIT = 72.0
## How far from the water (units) the last cut reads the course's water (its points within this, as the bank rule's reach does).
NEAR_RISE = 0.04
## An open end: the length (units) over which the course narrows, and its width's share at the end.
TAPER_RUN = 24.0
TAPER_LEAST = 0.15
## Water beyond an end: the class water (0..1, the coarse classes' blue) from which a texel is a river's (150 of 255, land_codecs), and
## the ring (cells) round the end that is read for it, off the course's own swath (its paint's soft edge too); a far river's paint keeps a
## gap of a cell or two to a course's end (arda_rivers.NEAR_ROOMS), which the ring reaches over.
FED_CLASS = 150.0 / 255.0
FED_NEAR, FED_FAR = 1.5, 3.0
## Land this near (cells) to a room's cell is the rooms' (their plates, sides and banks shape it), not the bank of a river where no room is:
## no rule here touches it (the Misty Mountains' courses among rooms, RV.2-RV.6, keep their shape).
ROOM_KEEP = 2


def room_cells_of(C):
    """The cells every room stands in on the land, as the bake places them (C.room_cells: a space's rooms too, which have no plate), else the
    plated rooms' middles (an older surface dump)."""
    cells = getattr(C, "room_cells", None)
    return set(cells) if cells else {(int(math.floor(r["cx"] + 0.5)), int(math.floor(r["cy"] + 0.5))) for r in C.rooms.values() if "cx" in r}


def near_rooms(shape, box, cells, per_cell=FINE):
    """Bool over a grid of `shape` (rows north to south, `per_cell` points to a cell, the world box `box`): the points within ROOM_KEEP cells
    of a room's cell (`cells`, (x, y))."""
    keep = np.zeros(shape, bool)
    for x, y in cells:
        i, j = (int(x) - box["west"]) * per_cell, (box["north"] - int(y)) * per_cell
        keep[max(j - ROOM_KEEP * per_cell, 0):max(j + (ROOM_KEEP + 1) * per_cell, 0), max(i - ROOM_KEEP * per_cell, 0):max(i + (ROOM_KEEP + 1) * per_cell, 0)] = True
    return keep


def bank(d):
    """The most the land may stand over the water at a distance `d` (units): SLOPE a unit out to REACH, then a slope steepening evenly to 1
    over FADE and 1 beyond (continuous, its slope too); inf past LIMIT."""
    d = np.asarray(d, np.float64)
    x = np.clip(d - REACH, 0.0, FADE)
    rise = NEAR_RISE + SLOPE * np.minimum(d, REACH) + SLOPE * x + (1.0 - SLOPE) * x * x / (2.0 * FADE) + np.maximum(d - REACH - FADE, 0.0)
    return np.where(d <= LIMIT, rise, np.inf)


## The most (units) the gentle bank lets the land down: it shapes a river's low banks; ground higher over it than the bank and this is a
## cliff or a gorge's wall, and keeps its shape (water_verdict.DROP_MOST, the drop the water rules call a ledge; RV.5 among the Misty
## Mountains' rooms of a space, which no plate marks, was cut 25 units and its water raised over its cliff).
CUT_MOST = 3.0


def gentle(land, water, d):
    """`land` let down to the gentle bank over `water` at the distance `d` (units), by CUT_MOST at the most: never raised."""
    land = np.asarray(land, np.float64)
    want = np.asarray(water, np.float64) + bank(d)
    return np.where(np.isfinite(want), np.maximum(np.minimum(land, want), land - CUT_MOST), land)


def profile(sub, lv, dm, core):
    """finish_rivers()'s cut beside a hand course: `sub` (the land) let down to the bed `lv` over a core of `core` units about the line and the
    gentle bank beyond it (`dm` the distance to the line, units)."""
    return np.where(dm <= core, np.minimum(sub, lv), gentle(sub, lv, np.maximum(dm - core, 0.0)))


def fed(up, path, end, swath):
    """Whether water lies beyond the course's end `end` (0 or -1) of `path` (fine points, x then y): a texel of river or sea class
    (`up`, the coarse classes' blue upsampled: grid.Upsampler) on a ring FED_NEAR to FED_FAR cells round the end, all round it but straight
    back along the course (within 150 degrees of the way it leaves), farther than `swath` (points) from the course's own line."""
    path = np.asarray(path, np.float64)
    tip = path[end]
    back = path[min(len(path) - 1, 6)] if end == 0 else path[max(len(path) - 7, 0)]
    way = tip - back
    way = way / max(float(np.hypot(*way)), 1e-9)
    pts = []
    for r in np.linspace(FED_NEAR, FED_FAR, 5) * FINE:
        for a in np.radians(np.linspace(-150.0, 150.0, 31)):
            c, s = math.cos(a), math.sin(a)
            pts.append(tip + r * np.array([way[0] * c - way[1] * s, way[0] * s + way[1] * c]))
    pts = np.array(pts)
    near = np.min(np.hypot(pts[:, None, 0] - path[None, ::3, 0], pts[:, None, 1] - path[None, ::3, 1]), axis=1)
    pts = pts[near > swath]
    if not len(pts):
        return False
    js = np.clip(np.round(pts[:, 1]).astype(np.int64), 0, up.rows - 1)
    is_ = np.clip(np.round(pts[:, 0]).astype(np.int64), 0, up.columns - 1)
    return bool((up.at(js, is_) >= FED_CLASS).any())


def taper(path, open_start, open_end):
    """The share of a course's half width at each point of `path` (fine points): 1, narrowing to TAPER_LEAST over the last TAPER_RUN units
    toward an open end."""
    path = np.asarray(path, np.float64)
    along = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(path, axis=0).T))]) * UNIT
    share = np.ones(len(path))
    ends = ([along] if open_start else []) + ([along[-1] - along] if open_end else [])
    for run in ends:
        t = np.clip(run / TAPER_RUN, 0.0, 1.0)
        share = np.minimum(share, TAPER_LEAST + (1.0 - TAPER_LEAST) * t * t * (3.0 - 2.0 * t))
    return share


def _spread(level, free, reach_points):
    """(lowest level, distance in units) of the water `level` (inf where none) carried over the `free` points by an 8-neighbour chamfer,
    out to `reach_points` points: each point takes the water it is nearest to, its level that water's."""
    d = np.where(np.isfinite(level), 0.0, np.inf)
    w = level.astype(np.float64).copy()
    steps = [(dy, dx, UNIT * (math.sqrt(2.0) if dy and dx else 1.0)) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
    H, W = d.shape
    for _ in range(reach_points):
        pd, pw = np.pad(d, 1, constant_values=np.inf), np.pad(w, 1, constant_values=np.inf)
        moved = False
        for dy, dx, cost in steps:
            nd = pd[1 + dy:1 + dy + H, 1 + dx:1 + dx + W] + cost
            take = free & (nd < d - 1e-6)
            if take.any():
                d = np.where(take, nd, d)
                w = np.where(take, pw[1 + dy:1 + dy + H, 1 + dx:1 + dx + W], w)
                moved = True
        if not moved:
            break
    return w, d


def cut(land, final, sheet, held, courses, boxes):
    """The last cut beside the hand courses' water (after banks.settle()): every dry point within LIMIT of a course's water (`courses`, its
    reach ids; `boxes`, their water.json `bbox` [i0, j0, i1, j1]), not `held`, let down to the gentle bank over that water's sheet. In place
    on `land` (float16 or float32, rows north to south); returns the number of points let down."""
    from bake.common import f16_down
    rows, columns = land.shape
    pad = int(math.ceil(LIMIT / UNIT)) + 2
    course = np.zeros(int(final.max()) + 1, bool)
    course[[k for k in courses if k < len(course)]] = True
    lowered = 0
    for i0, j0, i1, j1 in boxes:
        a0, a1, b0, b1 = max(j0 - pad, 0), min(j1 + pad + 1, rows), max(i0 - pad, 0), min(i1 + pad + 1, columns)
        lab = final[a0:a1, b0:b1]
        wet = lab > 0
        mine = course[lab] & wet
        if not mine.any():
            continue
        level = np.where(mine, sheet[a0:a1, b0:b1], np.inf)
        level = np.where(np.isnan(level), np.inf, level)
        w, d = _spread(level, ~wet, pad)
        h = land[a0:a1, b0:b1].astype(np.float64)
        new = gentle(h, w, d)
        take = ~wet & ~held[a0:a1, b0:b1] & np.isfinite(d) & (new < h - 1e-3)
        if take.any():
            block = land[a0:a1, b0:b1]
            block[take] = f16_down(new[take]).astype(land.dtype)
            lowered += int(take.sum())
    return lowered


def carve_sides(surface, width, rows, water, room_cells, texels, box):
    """The coarse land beside the far rivers' texels (`water`, their own blue, arda_rivers.far_blue(), as an array or a PIL image: a river's
    150 to 240, as hand.carve_rivers() reads it, after it; the hand courses' banks are finish_rivers()' and the rooms' rivers the rooms') let down to the gentle bank over the lowest river texel within LIMIT, off the cells within ROOM_KEEP of a room's
    (`room_cells`, (x, y)). `surface` a flat list (rows x columns, changed in place). Returns the number of texels let down."""
    from PIL import Image
    if not isinstance(water, Image.Image):
        water = Image.fromarray(np.asarray(water, dtype=np.uint8), "L")
    if water.size != (width, rows):
        water = water.resize((width, rows), Image.BILINEAR)
    blue = np.asarray(water, np.float32).reshape(rows, width)
    river = (blue >= 150) & (blue < 240)
    land = np.asarray(surface, np.float64).reshape(rows, width)
    keep = near_rooms((rows, width), box, room_cells, texels)
    texel = FINE * UNIT / texels
    reach = int(math.ceil(LIMIT / texel))
    # gentle() over every river texel within LIMIT, taken the least of: the least of the water's level plus bank() over the offsets (`want`),
    # then gentle()'s rule once (min and max are exact, so this is the bytes of gentle() offset by offset). Block by block with a halo of
    # `reach` texels, and only blocks with a river texel within it: no texel reads farther (FEAT.517 R2 G; tests/test_valleys.py).
    level = np.pad(np.where(river & np.isfinite(land), land, np.inf), reach, constant_values=np.inf)
    offsets = [(dy, dx, math.hypot(dy, dx) * texel) for dy in range(-reach, reach + 1) for dx in range(-reach, reach + 1)]
    offsets = [(dy, dx, bank(dist)) for dy, dx, dist in offsets if 0 < dist <= LIMIT]
    flat = land.ravel()
    taken = 0
    for y0 in range(0, rows, SIDE_BLOCK):
        for x0 in range(0, width, SIDE_BLOCK):
            y1, x1 = min(y0 + SIDE_BLOCK, rows), min(x0 + SIDE_BLOCK, width)
            if not np.isfinite(level[y0:y1 + 2 * reach, x0:x1 + 2 * reach]).any():
                continue
            want = np.full((y1 - y0, x1 - x0), np.inf)
            for dy, dx, rise in offsets:
                want = np.minimum(want, level[y0 + reach - dy:y1 + reach - dy, x0 + reach - dx:x1 + reach - dx] + rise)
            here = land[y0:y1, x0:x1]
            out = np.maximum(np.minimum(here, want), here - CUT_MOST)
            take = ~river[y0:y1, x0:x1] & ~keep[y0:y1, x0:x1] & (out < here - 1e-3)
            for j, i in zip(*np.nonzero(take)):
                k = (y0 + j) * width + x0 + i
                flat[k] = out[j, i]
                surface[k] = float(flat[k])
            taken += int(take.sum())
    return taken


## carve_sides()'s blocks (texels a side): any size gives the same bytes; this one keeps numpy's arrays large and skips most of the map.
SIDE_BLOCK = 128


def settle_courses(bank_rule, land, final, sheet, held, doc, plates, box, inputs=None, pieces=None):
    """The bank rule (bank_rule.settle()) with the plain hand courses' raise falling gently, then cut() beside their water, both off the land
    near_rooms() of every room (the surface `inputs`' room_cells, a space's rooms too) and of the `plates` (surface.json, their middles
    `c`): the planes stage's last change to the land beside water. Returns
    the bank rule's report, with `valley_cut` the points cut()."""
    cells = {tuple(c) for c in (inputs or {}).get("room_cells") or []} | {(int(round(p["c"][0])), int(round(p["c"][1]))) for p in plates.values() if p.get("c")}
    keep = near_rooms(land.shape, box, cells)
    from bake.hand import read_hand_rivers
    plain = {c["id"] for c in read_hand_rivers() if not c.get("canyon")}       # (a canyon keeps its walls; a gorge's or a step's course is no hand course)
    courses = [r for r in doc["reaches"] if r.get("kind") == "course" and r.get("course") in plain]
    report = bank_rule.settle(land, final, sheet, held, gentle=[int(r["id"]) for r in courses], away=~keep, pieces=pieces)
    report["valley_cut"] = cut(land, final, sheet, held | keep, [int(r["id"]) for r in courses], [r["bbox"] for r in courses if r.get("bbox")])
    return report


## An end with a room of any kind (a gap, a cave's mouth, a ford's bank) within this (cells) is that room's, not open land.
ROOM_END = 1.5


def course_share(rv, path, half, start_room, end_room, up, rooms=(), box=None):
    """taper() of a hand course (one with a `width` and no `canyon`: a canyon's, a gorge's or a step's course keeps its hand shape): an end is open where no room holds it, no
    lake feeds it (`from_lake`, the first end) and no water lies beyond it (fed(), off the course's own swath: its half width and half a cell)."""
    if not rv.get("width") or rv.get("canyon"):
        return np.ones(len(path))
    swath = half / UNIT + FINE

    cells = np.array([(float(x), float(y)) for x, y in rooms]).reshape(-1, 2) if box else np.zeros((0, 2))

    def by_room(end):
        if not len(cells):
            return False
        x, y = east_cells(box, path[end][0]), north_cells(box, path[end][1])
        return bool((np.hypot(cells[:, 0] - x, cells[:, 1] - y) <= ROOM_END).any())

    def open_at(room, end):
        return room is None and not (end == 0 and rv.get("from_lake")) and not by_room(end) and not fed(up, path, end, swath)
    return taper(path, open_at(start_room, 0), open_at(end_room, -1))
