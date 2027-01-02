"""A side passage (GroundWays.passage, passage_open, passage_ends; WayRules.passage_landing): a stair or path run out along the lower
room at a model's grade, kept while its line stays clear of the other rooms of the storey; where it first meets one, a landing.
Where it stands off a room's floor it climbs through every way whose footprint lies within lift_reach() of its line (by the radius of its
room's ways, cave_way_size.way_radius()) (climbs_through()):
the shell lifts the ground that wide, and the way's arrow lies its mouth and half its own width past the footprint."""
from __future__ import annotations

from bake.shared import way_shape as ws
from bake.shared.cave_way_size import ARROW_HALF
from bake.shared.way_shape import snapped
from bake.ways import ground_between, ground_ends, ground_look
from bake.shared import vec32 as v
from bake.ways.ground_anchor import local_points
from bake.ways.ground_ends import CELL, MODEL_GRADE, MODEL_INSET
from bake.ways.ground_faces import FLAT
from bake.ways.ground_plan import drawer

KEEP = 4.0
SAMPLES = 64
NAN = float("nan")


def passage(ways, way, kind, text):
    if str(way.get("piece", "arrow")) in ("arrow", "model", "rope"):
        return {}
    laid = ways.laid
    lo, hi, a, b = str(way["lo"]), str(way["hi"]), way["a"], way["b"]
    low_id = lo if a[1] <= b[1] else hi
    low = a if low_id == lo else b
    high = b if low_id == lo else a
    flat = v.v2(low[0] - high[0], low[2] - high[2])
    run = v.length(flat)
    wanted = abs(high[1] - low[1]) / MODEL_GRADE
    if run > 0.001 and wanted > run:
        away = v.div(flat, run)
        west, east, north, south = ground_ends.bounds(laid, low_id, MODEL_INSET)
        reach = wanted
        for axis in range(2):
            step = away[axis]
            start = high[0] if axis == 0 else high[2]
            lo_edge, hi_edge = (west, east) if axis == 0 else (north, south)
            if step > 0.0001:
                reach = min(reach, (hi_edge - start) / step)
            elif step < -0.0001:
                reach = min(reach, (lo_edge - start) / step)
        reach = max(reach, run)
        low = v.v3(high[0] + away[0] * reach, low[1], high[2] + away[1] * reach)
    result = ground_between.between(laid, low if low_id == lo else high, high if low_id == lo else low, False, "", False, True)
    if kind == "water":
        ground_between.as_piece(result, "arrow", "water")
    else:
        ground_between.as_piece(result, "path" if kind == "slope" else "steps", "side passage")
    result["branch"] = "side passage"
    result["lo"] = lo
    result["hi"] = hi
    ground_look.look_of(result, "", text, "|".join(sorted((lo, hi))))
    result["builder"] = drawer(ways.w, low_id, hi if low_id == lo else lo)
    return result


def _cells(laid, rid, far):
    cells = []
    for key in laid.on_storey(laid.frame_of(rid), laid.storey_of(rid)):
        if key in (rid, far):
            continue
        box = ground_ends.rect(laid, key)
        middle = v.center(box)
        cell = v.merge((v.r(middle[0] - 0.5), v.r(middle[1] - 0.5), 1.0, 1.0), box)
        cells.append(v.grow((cell[0] * CELL, cell[1] * CELL, cell[2] * CELL, cell[3] * CELL), KEEP))
    return cells


def passage_open(laid, rid, far, start, finish):
    cells = _cells(laid, rid, far)
    if not cells:
        return 1.0
    for i in range(SAMPLES + 1):
        p = v.lerp(start, finish, float(i) / SAMPLES)
        point = (p[0], -p[2])
        if any(v.has_point(cell, point) for cell in cells):
            return float(max(i - 1, 0)) / SAMPLES
    return 1.0


def lift_reach(way):
    return way + ws.number("mouth") + ARROW_HALF


def climbs_through(way, box, floor, radius):
    near = v.grow(box, lift_reach(radius))
    points = (v.lerp(way["a"], way["b"], float(i) / SAMPLES) for i in range(SAMPLES + 1))
    return any(abs(p[1] - floor) > FLAT and v.has_point(near, (p[0], -p[2])) for p in points)


def passage_ends(laid, rid, way, start=0.0):
    a, b = way["a"], way["b"]
    foot, head = (a, b) if a[1] <= b[1] else (b, a)
    out = []
    for p in local_points(laid, rid, [v.lerp(foot, head, start), head]):
        out.extend([snapped(p[0], 0.01), snapped(-p[2], 0.01), snapped(p[1], 0.01)])
    return out


def passage_landing(laid, way):
    if not way:
        return NAN
    a, b = way["a"], way["b"]
    low = str(way["lo"]) if a[1] <= b[1] else str(way["hi"])
    high = str(way["hi"]) if low == str(way["lo"]) else str(way["lo"])
    foot, head = (a, b) if a[1] <= b[1] else (b, a)
    if passage_open(laid, low, high, foot, head) < 1.0:
        return NAN
    return 1.0 - passage_open(laid, high, low, head, foot)
