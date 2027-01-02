from __future__ import annotations

import copy
import json
import math
import os

import numpy as np

from bake.shared import code_ran, grid
from bake.shared.common import PROJECT

TABLE = "data/props/way_shapes.json"


@code_ran.memo()
def table(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


def names(row, project=PROJECT):
    return tuple(table(project)[row])


def built_spaces(project=PROJECT):
    return names("built_spaces", project)


def valid_ways(value, project=PROJECT):
    return isinstance(value, dict) and all((said == "stairs" if key in ("west", "north", "east", "south") else
                                            key in ("up", "down") and isinstance(said, str) and said in names("kinds", project))
                                           for key, said in value.items())


def number(name, project=PROJECT):
    return float(table(project)["numbers"][name])


def ladder_most(project=PROJECT):
    return grid.LEVEL_HEIGHT * number("ladder_most_storeys", project)


def deck_half(project=PROJECT):
    return number("deck_width", project) / 2.0


F = np.float32
GRID_SIZE = grid.CELL_UNITS
FINISH_NATURAL = "natural"
FINISH_ROUGH = "rough"
FINISHED = "finished"
FLOOR_RISE = "floor_rise"
REACH = "reach"
FOOT_BY = "foot_by"
MOUTH_AT = "mouth_at"
ARRIVE_AT = "arrive_at"


def snapped(value, step):
    return float("%.15g" % (math.floor(float(value) / step + 0.5) * step))


def fposmod(value, by):
    out = math.fmod(value, by)
    if (out < 0.0 < by) or (out > 0.0 > by):
        out += by
    return out


def rows(name, project=PROJECT):
    return table(project)[name]


def pair(values):
    return (F(values[0]), F(values[1]))


def rect(values):
    return (F(values[0]), F(values[1]), F(values[2]), F(values[3]))


def size(kind, project=PROJECT):
    sizes = rows("sizes", project)
    return pair(sizes.get(kind, sizes["stairs"]))


def size_of(anchor, project=PROJECT):
    stated = anchor.get("size") or ()
    if len(stated) == 2:
        return (F(stated[0]), F(stated[1]))
    return size(str(anchor.get("way", "stairs")), project)


def exit_place(direction, project=PROJECT):
    return copy.deepcopy(rows("exits", project).get(direction, {}))


def hole_row(kind, project=PROJECT):
    return copy.deepcopy(rows("holes", project).get(kind, {}))


def round_hole(anchor, project=PROJECT):
    return bool(hole_row(str(anchor.get("way", "")), project).get("round", False))


def opening_margin(project=PROJECT):
    return number("opening_margin", project)


def hole_rim(project=PROJECT):
    return number("hole_rim", project)


def wall_open(project=PROJECT):
    return number("wall_open", project)


def wall_natural(project=PROJECT):
    return number("wall_natural", project)


def arrow_only(anchor):
    return str(anchor.get("facing_way", "")) == "arrow"


def has_down_opening(anchor):
    return "way" in anchor and "ground_way" not in anchor and not bool(anchor.get("no_opening", False))


def drawn_room_end(anchor):
    return "way" in anchor and not arrow_only(anchor) and "ground_way" not in anchor


def rect_end(r):
    return (r[0] + r[2], r[1] + r[3])


def rect_center(r):
    return (r[0] + r[2] * F(0.5), r[1] + r[3] * F(0.5))


def rect_grow(r, by):
    by = F(by)
    return (r[0] - by, r[1] - by, r[2] + by * F(2.0), r[3] + by * F(2.0))


def rect_grow_individual(r, left, top, right, bottom):
    return (r[0] - F(left), r[1] - F(top), r[2] + (F(left) + F(right)), r[3] + (F(top) + F(bottom)))


def rect_expand(r, point):
    bx, by = r[0], r[1]
    ex, ey = rect_end(r)
    bx, by = min(bx, point[0]), min(by, point[1])
    ex, ey = max(ex, point[0]), max(ey, point[1])
    return (bx, by, ex - bx, ey - by)


def rect_intersects(a, b):
    if a[0] >= b[0] + b[2] or a[0] + a[2] <= b[0]:
        return False
    if a[1] >= b[1] + b[3] or a[1] + a[3] <= b[1]:
        return False
    return True


def rect_has_point(r, p):
    if p[0] < r[0] or p[1] < r[1]:
        return False
    return not (p[0] >= r[0] + r[2] or p[1] >= r[1] + r[3])


def rect_has_area(r):
    return r[2] > 0.0 and r[3] > 0.0


def footprint(anchor, project=PROJECT):
    w, d = size_of(anchor, project)
    return (-w / F(2.0), -d / F(2.0), w, d)


def hole(anchor, project=PROJECT):
    whole = size_of(anchor, project)
    back = float(whole[1]) / 2.0
    row = rows("holes", project).get(str(anchor.get("way", "")), {})
    cut = str(row.get("cut", "whole"))
    if cut == "back":
        return rect((float(row["x"]), back - float(row["from_back"]), float(row["width"]), float(row["depth"])))
    if cut == "sides":
        return rect((-float(whole[0]) / 2.0 + float(row["side"]), back - float(row["from_back"]),
                     float(whole[0]) - float(row["side"]) * 2.0, float(row["depth"])))
    if cut == "middle":
        rim = hole_rim(project)
        w, d = F(min(float(whole[0]) - rim, float(row["most"]))), F(min(float(whole[1]) - rim, float(row["most"])))
        return (-w / F(2.0), -d / F(2.0), w, d)
    if cut == "rect":
        return rect(row["rect"])
    if cut == "front":
        wide, deep = float(whole[0]), float(whole[1]) - float(row["front"])
        lid = row.get("under_door", {}) if anchor.get("way_door", False) else {}
        if lid:
            wide, deep = min(wide, float(lid["width"])), min(deep, float(lid["depth"]))
        return rect((-wide / 2.0, -back + float(row["front"]), wide, deep))
    if cut == "none":
        return (F(0.0), F(0.0), F(0.0), F(0.0))
    return (-whole[0] / F(2.0), -whole[1] / F(2.0), whole[0], whole[1])


def default_hole(project=PROJECT):
    return rect(table(project)["hole"])


def point(anchor):
    at = anchor.get("at") or (0.0, 0.0)
    return (F(at[0]), F(at[2]) if len(at) > 2 else F(0.0), F(-float(at[1])))


def exit_turn(direction, anchor, project=PROJECT):
    default = float(rows("exits", project)[direction]["facing"])
    return math.radians(default - float(anchor.get("facing", default)))


def turned(turn, local):
    angle = F(turn)
    c, s = F(math.cos(angle)), F(math.sin(angle))
    x, y, z = (F(v) for v in local)
    return (c * x + s * z, y, -s * x + c * z)


def plus(a, b):
    return tuple(p + q for p, q in zip(a, b))


def in_shape(anchor, frame=None):
    if frame is None:
        return anchor
    at = anchor.get("at") or (0.0, 0.0)
    east, north = frame.to_shape(at)
    return dict(anchor, at=[east, north] + list(at[2:]))


def in_room(direction, anchor, local, project=PROJECT, frame=None):
    return plus(point(in_shape(anchor, frame)), turned(exit_turn(direction, anchor, project), local))


def mouth(anchor, project=PROJECT):
    at = anchor.get(MOUTH_AT)
    if isinstance(at, (list, tuple)) and len(at) == 2:
        return (F(at[0]), F(0.0), F(at[1]))
    return (F(0.0), F(0.0), F(-float(size_of(anchor, project)[1]) / 2.0 - number("mouth", project)))


def turned_rect(offsets, pivot, turn):
    ex, ey = rect_end(offsets)
    out = None
    for cx, cy in ((offsets[0], offsets[1]), (ex, offsets[1]), (ex, ey), (offsets[0], ey)):
        spot = plus(pivot, turned(turn, (cx, F(0.0), cy)))
        flat = (spot[0], spot[2])
        out = (flat[0], flat[1], F(0.0), F(0.0)) if out is None else rect_expand(out, flat)
    return out


def stairwell_rect(direction, anchor, project=PROJECT, frame=None):
    reach_rect = footprint(anchor, project) if "way" in anchor else rect(rows("stairwell", project)[direction])
    return turned_rect(reach_rect, point(in_shape(anchor, frame)), exit_turn(direction, anchor, project))


def hole_rect(anchor, project=PROJECT, frame=None):
    cut = hole(anchor, project) if "way" in anchor else default_hole(project)
    return turned_rect(cut, point(in_shape(anchor, frame)), exit_turn("down", anchor, project))
