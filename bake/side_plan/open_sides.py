"""The open-water sides of rooms of water (D3): the sides sea_sides_hand.json lists as open_sea (MAPEDIT.5, the Gulf of Lhun's
column 104361-104394 and 104383-104392, the Lhun mouth) and land_hand.json's open_water_sides (104356 W, 104359 N). The user,
2026-10-24, of the Gulf: "Their blocked exit west should be open. Currently there is some small piece of land between the sea
and this locked in water where the player can move." Such a side has no bank, no levee and no shore of its own: the room's water
runs out over it into the open water beyond.

One geometry for the bake's two readers: the water stage (bake/water/water_bake.py: the water runs across the side, no bank is raised
in its apron) and the bake's verify (bake/tools/verify.py: open_side_faults(), no land over the room's water along the side).
A room's rect is in cells (west, south, width, height); a fine point (I column, J row) is read in the same cells through the box."""
from __future__ import annotations

import numpy as np

from bake.shared import exit_rule
from bake.shared.grid import CELL_UNITS, north_cells  # noqa: F401
SIDES = ("north", "east", "south", "west")
## The water runs OPEN_REACH units past the side at the least, OPEN_REACH_NOISE more by a noise (no shore on the cell's line).
OPEN_REACH = 5.0
OPEN_REACH_NOISE = 5.0
## No bank rises within OPEN_APRON units past the side (the land the surface holds just under the room's water there, open_water_areas()).
OPEN_APRON = 14.0
## The sea's water (water_bake.sea_reaches(), FIX.271) runs SEA_REACH units past the side at the least, SEA_REACH_NOISE more, within the
## apron: out over the room's ground where the land's shader blends it past the cell's side (world_terrain.gdshader's rooms' blend, up to
## about two thirds of a cell), which out of the water was drawn as the bank's earth, the strip between the sea and River Lhun 104394.
## Its edge wanders over SEA_WANDER points (FIX.271's combined trial 00424d2de, River Lhun 104364: 4 units of a noise a few points across
## left the edge two points either way, a straight line along the gulf's 11 cells where its light water meets the deep sea; no straight
## lines in nature): sea_reach_units().
SEA_REACH = 10.0
SEA_REACH_NOISE = 12.0
SEA_WANDER = 9.0
## An open side of the sea's water keeps its apron SEA_APRON past it (FIX.298): past the furthest its water runs (SEA_REACH +
## SEA_REACH_NOISE) by a bank's band and a point, so the first dry point past the water is still in it. With the
## apron ending where the water did, that point took a bank, raised along the signed distance of the river's line through the rooms (13
## units off): spikes of land 2.7 to 3.3 over the open sea west of the Gulf of Lhun, one point wide (the user, 2026-10-26: "There are
## some rocky formations in the sea north of Harlond").
SEA_APRON = SEA_REACH + SEA_REACH_NOISE + 6.0
## ... and SEA_APRON_END past the side's ends, out past the side only (the first dry rows past a column's end: 104383's south end by
## Harlond stood 1.3 to 2.5 over the sea), never into another room's rect (the water stage leaves those out).
SEA_APRON_END = 6.0
## The sea's level where the bake passes none (FIX.271): the bake's heights are world units above the sea (bake.json heights.height_curve[0],
## lift_of(0); world_bake passes the recipe's), and the land across an open side of the sea's water lies SEA_FLOOR_UNDER under it.
SEA_LEVEL = 0.0
SEA_FLOOR_UNDER = 0.25
## ... and in the apron of a side of the sea's water (SEA_APRON) a dry point past the water standing less than SEA_LOW_LAND over the sea is
## laid there too (water_bake.water_reaches()): the sea's floor, not a strip of land a few tenths over it past the wandering edge.
SEA_LOW_LAND = 1.0
## The check: from CHECK_IN units inside the side to CHECK_OUT past it, keeping CHECK_CORNER off the side's ends, no point over the
## room's water by more than CHECK_OVER; past a side of the sea's water, over its apron (SEA_APRON out, SEA_APRON_END past its ends), no
## point over the sea by more than SEA_CHECK_OVER (FIX.298: the spikes stood 15 units out, where the check of CHECK_OUT never looked).
CHECK_IN = 2.0
CHECK_OUT = 4.0
CHECK_CORNER = 3.0
CHECK_OVER = 0.02
SEA_CHECK_OVER = 0.5
## Another room's ground runs a rim past its rect (its plate's give, its shore down to the water): the check leaves OTHER_RIM units
## round it (878 by the Lhun mouth: its shore 0.55 to 0.88 over the sea, 5 to 7 units off its rect).
OTHER_RIM = 8.0


def hand_open_sides(map_path=None):
    """({room id: [side names]}, [sea room ids]): the open-water sides the hand lists, the one reader of both layers: sea_sides_hand.json's
    open_sea rooms (an empty list: every side the room has no exit on) and land_hand.json's open_water_sides. world_bake.py lays the
    water over them; land_compile (tools/land_trench.py) never stands a canyon wall on them (FEAT.289: the River Bruinen leaves 6969
    through its east side, a gorge's wall there stood land over its water)."""
    from bake.inputs import readings_sides
    from bake.shared import keys
    resolve = keys.map_resolver(map_path)
    from bake.inputs.hand_readers import read_land_extras
    sides = {}
    for key, raw in readings_sides.load_sea_hand().items():
        room_id = resolve(key)
        if room_id is not None and isinstance(raw, dict) and raw.get("treatment") == "open_sea":
            sides[room_id] = [str(side) for side in raw.get("sides") or []]
    sea = sorted(sides, key=int)
    for key, listed in read_land_extras()["open_water_sides"].items():
        room_id = resolve(key)
        if room_id is not None:
            sides[room_id] = listed
    return sides, sea


def listed_sides(rooms, open_sides):
    """[(room, side)] of `open_sides` (hand_open_sides(): room -> side names, [] for every side without an exit) for the rooms of `rooms`."""
    out = []
    for rid, sides in (open_sides or {}).items():
        r = rooms.get(str(rid))
        if r is None:
            continue
        wanted = list(sides) if sides else [d for d in SIDES if not any(e[0] == d and exit_rule.is_exit(e[2]) for e in r["exits"])]
        out.extend((str(rid), side) for side in wanted)
    return out


def side_offsets(x, y, rect, side):
    """(out, beyond) of the point (x, y), in cells, from `side` of the rect (west, south, width, height): `out` how far across the side
    (0 or less on the rect's side of its line), `beyond` how far past the side's ends along it (0 between them)."""
    west, south, width, height = rect[:4]
    if side in ("west", "east"):
        out, along, length = (west - x if side == "west" else x - west - width), y - south, height
    else:
        out, along, length = (y - south - height if side == "north" else south - y), x - west, width
    return out, max(-along, along - length, 0.0)


def side_distances(I, J, rect, side, box, fine):
    """For points (I, J) (arrays of fine columns and rows): (out, lateral, inward) in units. `out` how far past the side (negative inside
    the room), `lateral` how far beyond the side's ends along it (negative within them), `inward` the room's half depth across the side."""
    w, s, ww, hh = rect
    x = (np.asarray(I, np.float64) + 0.5) / fine + box["west"] - 0.5
    y = north_cells(box, np.asarray(J, np.float64), fine)
    if side == "west":
        out, lat, depth = w - x, np.maximum(s - y, y - (s + hh)), ww
    elif side == "east":
        out, lat, depth = x - (w + ww), np.maximum(s - y, y - (s + hh)), ww
    elif side == "north":
        out, lat, depth = y - (s + hh), np.maximum(w - x, x - (w + ww)), hh
    elif side == "south":
        out, lat, depth = s - y, np.maximum(w - x, x - (w + ww)), hh
    else:
        raise ValueError("no side %r" % side)
    return out * CELL_UNITS, lat * CELL_UNITS, depth * CELL_UNITS / 2.0


def side_bbox(rect, side, box, fine, past, along=0.0):
    """(i0, j0, i1, j1) fine points round the side's strip from the room's middle to `past` units beyond the side, `along` units past its
    ends."""
    w, s, ww, hh = rect
    p = past / CELL_UNITS
    a = along / CELL_UNITS
    x0, x1, y0, y1 = (w, w + ww, s - a, s + hh + a) if side in ("west", "east") else (w - a, w + ww + a, s, s + hh)
    if side == "west":
        x0, x1 = w - p, w + ww / 2.0
    elif side == "east":
        x0, x1 = w + ww / 2.0, w + ww + p
    elif side == "north":
        y0, y1 = s + hh / 2.0, s + hh + p
    else:
        y0, y1 = s - p, s + hh / 2.0
    i0 = (x0 - box["west"] + 0.5) * fine - 0.5
    i1 = (x1 - box["west"] + 0.5) * fine - 0.5
    j0 = (box["north"] + 0.5 - y1) * fine - 0.5
    j1 = (box["north"] + 0.5 - y0) * fine - 0.5
    return int(np.floor(i0)) - 1, int(np.floor(j0)) - 1, int(np.ceil(i1)) + 1, int(np.ceil(j1)) + 1


def sea_reach_units(I, J):
    """How far past an open side the sea's water runs at fine points (I, J) (columns, rows): SEA_REACH, and up to SEA_REACH_NOISE more by a
    noise SEA_WANDER points across."""
    from bake.shared.noise import value_noise
    I = np.asarray(I, np.float64)
    J = np.asarray(J, np.float64)
    return (SEA_REACH + SEA_REACH_NOISE * value_noise(I / SEA_WANDER + 5.3, J / SEA_WANDER + 47.9)).astype(np.float32)


def zone_field(I, J, rect, side, box, fine, reach_units):
    """The open side's water as a signed distance (units, < 0 inside): from the room's middle to `reach_units` (scalar or array) past the side,
    between the side's ends."""
    out, lat, inward = side_distances(I, J, rect, side, box, fine)
    return np.maximum(np.maximum(out - reach_units, lat), -out - inward)


def apron_reach(sea):
    """How far past an open side its apron runs: SEA_APRON for a side of the sea's water, OPEN_APRON for another."""
    return SEA_APRON if sea else OPEN_APRON


def apron_box(rect, side, box, fine, sea=False):
    """side_bbox() round a side's apron (apron()), with two units to spare."""
    return side_bbox(rect, side, box, fine, apron_reach(sea) + 2.0, SEA_APRON_END + 2.0 if sea else 0.0)


def apron(I, J, rect, side, box, fine, sea=False):
    """The points within apron_reach() units past the side (and the room's half next to it) where no bank is raised; a side of the sea's
    water's also SEA_APRON_END past its ends, out past the side."""
    if not sea:
        return zone_field(I, J, rect, side, box, fine, OPEN_APRON) < 0
    out, lat, inward = side_distances(I, J, rect, side, box, fine)
    lat = np.where(out > 0, lat - SEA_APRON_END, lat)
    return np.maximum(np.maximum(out - SEA_APRON, lat), -out - inward) < 0


def plate_rect(plate):
    """A surface.json plate's rect in cells: its centre `c` and its part (units)."""
    cx, cy = plate["c"]
    pw, ph = (plate.get("part") or (CELL_UNITS, CELL_UNITS))[:2]
    return (cx - pw / CELL_UNITS / 2.0, cy - ph / CELL_UNITS / 2.0, pw / CELL_UNITS, ph / CELL_UNITS)


def sea_plate(plate, sea_level=SEA_LEVEL):
    """Whether a plate's water is the sea's (FIX.271: the rooms of the sea and the water joined to them stand at the sea's level)."""
    return "water" in plate and abs(float(plate["water"]) - sea_level) < 0.01


def side_items(plates, sides, sea_level=SEA_LEVEL):
    """([(room, side, rect, the room's water level)] of every open side of a room of water, the same of those of the sea's water): what the
    check reads (`sides`: [{room, side}], surface.json features.open_water; `plates` its plates)."""
    items, sea_items = [], []
    for entry in sides:
        rid, side = str(entry["room"]), str(entry["side"])
        plate = plates.get(rid)
        if plate is None or side not in SIDES or "water" not in plate:
            continue                      # (a room of land's open side: the surface holds the land across at its floor)
        items.append((rid, side, plate_rect(plate), float(plate["water"])))
        if sea_plate(plate, sea_level):
            sea_items.append((rid, side, plate_rect(plate), float(plate["water"])))
    return items, sea_items


def ground_rects(plates, vacated=()):
    """The rects (cells) that are rooms' ground: every plate's, and each cell a room of a space left on the land (heights.json `vacated`,
    bake/inputs/spaces.py vacated_cells()): a house drawn as a model keeps its cell as its pad's ground when its room leaves (FEAT.271: 878 A Dwarven
    Home's shore by the Lhun mouth, its rim's ground before, stood 1.0 over the sea when its plate left with it)."""
    return [plate_rect(plate) for plate in plates.values() if "c" in plate] + [(x - 0.5, y - 0.5, 1.0, 1.0) for x, y in (tuple(c)[:2] for c in vacated)]


def open_side_faults(fine, box, plates, sides, points_per_cell, sea_level=SEA_LEVEL, vacated=()):
    """The open sides of rooms of water (side_items()) whose strip holds land over the room's water (strip_faults()), and the sides of the
    sea's water whose apron holds land over the sea past the rooms' ground (sea_faults(), ground_rects(); `vacated`: heights.json's)."""
    items, sea_items = side_items(plates, sides, sea_level)
    return strip_faults(fine, box, items, points_per_cell) + sea_faults(fine, box, sea_items, points_per_cell, ground_rects(plates, vacated))


def checked_mask(shape, box, plates, sides, points_per_cell, sea_level=SEA_LEVEL, vacated=()):
    """Bool over the grid: every point open_side_faults() reads (each side's strip, each sea side's apron past the rooms' ground). A pass that
    raises land holds these, and the check sees what it left (FEAT.271: a house's level pad raised 878's cell's rim 0.28 more over the Gulf)."""
    mask = np.zeros(shape, bool)
    items, sea_items = side_items(plates, sides, sea_level)
    others = rimmed(ground_rects(plates, vacated))
    for group, sea in ((items, False), (sea_items, True)):
        for _rid, side, rect, _level in group:
            i0, j0, i1, j1 = apron_box(rect, side, box, points_per_cell, True) if sea else side_bbox(rect, side, box, points_per_cell, CHECK_OUT + 2.0)
            i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, shape[1]), min(j1, shape[0])
            if i0 >= i1 or j0 >= j1:
                continue
            J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
            mask[j0:j1, i0:i1] |= sea_points(I, J, rect, side, box, points_per_cell, others) if sea else strip_points(I, J, rect, side, box, points_per_cell)
    return mask


def strip_points(I, J, rect, side, box, points_per_cell):
    """Bool at the points (I, J): a side's strip, CHECK_IN inside it to CHECK_OUT past it, CHECK_CORNER off its ends (strip_faults())."""
    out, lat, _ = side_distances(I, J, rect, side, box, points_per_cell)
    return (out >= -CHECK_IN) & (out <= CHECK_OUT) & (lat <= -CHECK_CORNER)


def sea_points(I, J, rect, side, box, points_per_cell, rimmed_others):
    """Bool at the points (I, J): a sea side's apron past CHECK_OUT, but the rooms' ground (`rimmed_others`: rimmed() rects) (sea_faults())."""
    out, _, _ = side_distances(I, J, rect, side, box, points_per_cell)
    return (out > CHECK_OUT) & apron(I, J, rect, side, box, points_per_cell, True) & ~in_rects(I, J, rimmed_others, box, points_per_cell)


def in_rects(I, J, rects, box, fine):
    """The points (I, J) inside any of `rects` (cells: west, south, width, height)."""
    x = (np.asarray(I, np.float64) + 0.5) / fine + box["west"] - 0.5
    y = north_cells(box, np.asarray(J, np.float64), fine)
    inside = np.zeros(np.shape(x), bool)
    if not np.size(x):
        return inside
    x0, x1, y0, y1 = float(x.min()), float(x.max()), float(y.min()), float(y.max())
    for w, s, ww, hh in (tuple(r)[:4] for r in rects):
        if w <= x1 and w + ww >= x0 and s <= y1 and s + hh >= y0:
            inside |= (x >= w) & (x <= w + ww) & (y >= s) & (y <= s + hh)
    return inside


def over_extent(I, J, rects, box, fine):
    """The indices of `rects` (an n x 4 array, cells) over the extent of the points (I, J): in_rects()'s own first test, made over all the rects at
    once, so a caller filters only those before in_rects() (the same points; bake-speed 4c, the closed sides' banks against every dry room)."""
    if not np.size(I):
        return []
    x = (np.asarray(I, np.float64) + 0.5) / fine + box["west"] - 0.5
    y = north_cells(box, np.asarray(J, np.float64), fine)
    x0, x1, y0, y1 = float(x.min()), float(x.max()), float(y.min()), float(y.max())
    return np.flatnonzero((rects[:, 0] <= x1) & (rects[:, 0] + rects[:, 2] >= x0) & (rects[:, 1] <= y1) & (rects[:, 1] + rects[:, 3] >= y0))


def rimmed(rects):
    """`rects` (cells: west, south, width, height) each grown by OTHER_RIM: another room's ground. Past them a sea side's apron is the sea's
    floor however high the land came (water_bake.water_reaches() lays it there, sea_faults() checks it; FIX.617: the void land beside a
    raised sea cliff, 110680 High above the Gulf, stood 1.9 over the Gulf of Lhun north of 110691)."""
    rim = OTHER_RIM / CELL_UNITS
    return [(w - rim, s - rim, ww + 2 * rim, hh + 2 * rim) for w, s, ww, hh in (tuple(r)[:4] for r in rects)]


def sea_faults(fine, box, items, points_per_cell, others=()):
    """`items` [(room, side, rect, the sea's level)]: those whose apron (apron(), its ends too) from CHECK_OUT past the side holds a point
    over the sea by more than SEA_CHECK_OVER; a point in another room's rect (`others`), or within OTHER_RIM of it, is that room's ground
    (the water stage's apron leaves its rect too). [[room, side + " apron", points over, highest over the sea]]."""
    rows, columns = fine.shape
    faults = []
    others = rimmed(others)
    for rid, side, rect, level in items:
        i0, j0, i1, j1 = apron_box(rect, side, box, points_per_cell, True)
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, columns), min(j1, rows)
        if i0 >= i1 or j0 >= j1:
            continue
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        strip = sea_points(I, J, rect, side, box, points_per_cell, others)
        rise = fine[j0:j1, i0:i1].astype(np.float64) - level
        over = strip & (rise > SEA_CHECK_OVER)
        if over.any():
            faults.append([rid, side + " apron", int(over.sum()), round(float(rise[over].max()), 2)])
    return faults


def strip_faults(fine, box, items, points_per_cell):
    """`items` [(room, side, rect, the room's water level)]: those whose strip, from CHECK_IN inside the side to CHECK_OUT past it and off
    its ends by CHECK_CORNER, holds a point over the water by more than CHECK_OVER. [[room, side, points over, highest over the water]]."""
    rows, columns = fine.shape
    faults = []
    for rid, side, rect, level in items:
        i0, j0, i1, j1 = side_bbox(rect, side, box, points_per_cell, CHECK_OUT + 2.0)
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, columns), min(j1, rows)
        if i0 >= i1 or j0 >= j1:
            continue
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        strip = strip_points(I, J, rect, side, box, points_per_cell)
        rise = fine[j0:j1, i0:i1].astype(np.float64) - level
        over = strip & (rise > CHECK_OVER)
        if over.any():
            faults.append([rid, side, int(over.sum()), round(float(rise[over].max()), 2)])
    return faults
