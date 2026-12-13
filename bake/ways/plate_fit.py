from __future__ import annotations

import ctypes
import math

import numpy as np

from bake.shared import native, plate_rim
from bake.shared import way_shape as ws
from bake.shared.way_shape import F, snapped
from bake.ways import room_slots as rs

HOLE_STEP = 0.1
NOWHERE = "nowhere"
SUPPORTED = "support"
SMALL_KIND = "trapdoor"
SMALL_NATURAL = "hole"


def small_hole():
    cut = ws.hole_row(SMALL_KIND)
    return (F(float(cut["width"]) + ws.hole_rim()), F(float(cut["depth"]) + ws.hole_rim()))


def small_kind(finish, door=False):
    if finish == ws.FINISH_NATURAL and not door:
        return {"way": SMALL_NATURAL, "size": small_hole()}
    return {"way": SMALL_KIND, "size": ws.size(SMALL_KIND)}


def small_plate_reach():
    most = 0.0
    for small in (small_kind(ws.FINISH_NATURAL), small_kind(ws.FINISHED)):
        size = small["size"]
        outline = opening_outline({"way": small["way"], "size": [float(size[0]), float(size[1])], "at": [0.0, 0.0]}, (0.0, 0.0))
        x, y = F(outline[0]), F(outline[1])
        ex, ey = F(x + F(outline[2])), F(y + F(outline[3]))
        for cx, cy in ((x, y), (ex, ey), (x, ey), (ex, y)):
            most = max(most, float(F(np.sqrt(F(F(cx * cx) + F(cy * cy))))))
    return most + plate_rim.HOLE_MARGIN


def max_radius(plate):
    return max([0.0] + list(plate["r"]))


def opening_outline(placed, spot):
    moved = dict(placed)
    moved["at"] = [float(spot[0]), float(spot[1])]
    cut = ws.rect_grow(ws.hole_rect(moved), ws.opening_margin())
    return (cut[0], -(cut[1] + cut[3]), cut[2], cut[3])


def snapped32(value, step):
    step = F(step)
    return F(np.floor(F(value) / step + F(0.5))) * step


def distance(a, b):
    dx, dy = a[0] - b[0], a[1] - b[1]
    return F(math.sqrt(float(F(dx * dx + dy * dy))))


def clear_at(placed, p):
    moved = dict(placed)
    moved["at"] = [float(p[0]), float(p[1])]
    return rs.clear_of_people(ws.stairwell_rect("down", moved))


def nearest_opening(plate, outline, spot, room, half, people):
    kernel = native.plate_fit()
    if kernel is None:
        return nearest_opening_loop(plate, outline, spot, room, half, people)
    c = plate["c"]
    inward = plate_rim.angle_of(c[0] - spot[0], c[1] - spot[1])
    reach = float(distance(c, spot)) + room
    rim = np.ascontiguousarray(plate["r"], np.float64)
    ring, k, out = ctypes.c_double(HOLE_STEP), ctypes.c_int64(0), (ctypes.c_float * 2)()
    while kernel(native.ptr(rim), len(rim), c[0], c[1], spot[0], spot[1], outline[0], outline[1], outline[2], outline[3], inward, room, reach,
                 half, ctypes.byref(ring), ctypes.byref(k), out):
        p = (F(out[0]), F(out[1]))
        if not people or clear_at(people, p):
            return p
        k.value += 1
    return None


def nearest_opening_loop(plate, outline, spot, room, half, people):
    c = plate["c"]
    inward = plate_rim.angle_of(c[0] - spot[0], c[1] - spot[1])
    reach = float(distance(c, spot)) + room
    ring = HOLE_STEP
    while ring <= reach:
        count = max(8, math.ceil(math.tau * ring / HOLE_STEP))
        for k in range(count):
            turn = math.tau * math.ceil(k * 0.5) / count * (1.0 if k % 2 == 1 else -1.0)
            angle = F(inward + turn)
            step = (F(math.cos(angle)) * F(ring), F(math.sin(angle)) * F(ring))
            p = (snapped32(spot[0] + step[0], 0.01), snapped32(spot[1] + step[1], 0.01))
            if half != 0.0 and float(p[1]) * half < 0.0:
                continue
            moved = (outline[0] + p[0] - spot[0], outline[1] + p[1] - spot[1], outline[2], outline[3])
            if float(distance(p, c)) <= room + 0.0001 and plate_rim.opening_on(plate, moved) and (not people or clear_at(people, p)):
                return p
        ring += HOLE_STEP
    return None


def fit_once(plate, placed):
    at = placed["at"]
    spot = (F(at[0]), F(at[1]))
    outline = opening_outline(placed, spot)
    how = "kept"
    if not plate_rim.opening_on(plate, outline):
        ex, ey = outline[0] + outline[2], outline[1] + outline[3]
        reach = max(float(distance(corner, spot)) for corner in ((outline[0], outline[1]), (ex, ey), (outline[0], ey), (ex, outline[1])))
        room = max_radius(plate) - reach - plate_rim.HOLE_MARGIN
        how = NOWHERE
        if room >= 0.0:
            side = (1.0 if spot[1] > 0.0 else -1.0) if spot[1] != 0.0 else 1.0
            found = None
            for people in (placed, {}):
                for half in (side, 0.0):
                    if found is None:
                        found = nearest_opening(plate, outline, spot, room, half, people)
            if found is not None:
                spot = found
                how = "moved"
    result = dict(placed)
    result["at"] = [snapped(spot[0], 0.01), snapped(spot[1], 0.01)] + list(at[2:])
    result["fit_plate"] = True
    result["plate_fit"] = how
    return result


def fit_on(plate, placed, small_way=None, own=None):
    fitted = own if own else fit_once(plate, placed)
    if not small_way:
        small_way = small_kind(ws.FINISHED)
    if str(fitted.get("plate_fit", "")) != NOWHERE or "small_kind" in placed:
        return fitted
    small = dict(placed)
    small["way"] = str(small_way["way"])
    small["size"] = [float(small_way["size"][0]), float(small_way["size"][1])]
    shrunk = fit_once(plate, small)
    if str(shrunk.get("plate_fit", "")) == NOWHERE:
        return fitted
    shrunk["small_kind"] = str(placed.get("way", ""))
    return shrunk


def fit_on_plate(layout, rid, placed, finish):
    if "at" not in placed:
        return placed
    entry = layout.plate(rid)
    if not isinstance(entry, dict) or len(entry.get("rim") or []) != plate_rim.BEARINGS:
        return placed
    plate = plate_rim.plate_from(entry, layout.centre_of(rid))
    fitted = fit_once(plate, placed)
    if str(fitted["plate_fit"]) != NOWHERE:
        return fitted
    return fit_on(plate, placed, small_kind(finish, bool(placed.get("way_door", False))), fitted)
