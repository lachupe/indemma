from __future__ import annotations

import ctypes
import math

import numpy as np

from bake.shared import native, plate_rim
from bake.shared import way_shape as ws
from bake.shared.way_shape import F, snapped
from bake.sockets import waterway
from bake.ways import room_clear
from bake.ways import room_slots as rs
from bake.ways.way_records import RoomFrame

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


def worded_slope(placed):
    return str(placed.get("way", "")) == "slope" and str(placed.get("way_origin", "")) == "words" and not placed.get("way_door", False)


def small_slope(run):
    return {"way": "slope", "size": (F(ws.hole_row(SMALL_KIND)["width"]), F(run + float(ws.hole_row("slope")["front"])))}


def slope_runs():
    shortest = float(ws.hole_row(SMALL_KIND)["depth"])
    longest = float(ws.size("slope")[1]) - float(ws.hole_row("slope")["front"])
    return [round(shortest + HOLE_STEP * k, 2) for k in range(int((longest - shortest) / HOLE_STEP + 0.001), -1, -1)]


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


def about_centre(frame):
    """`frame` with its centre taken as the origin: the frame of a plate, whose spots are plan metres about the room's centre."""
    return RoomFrame((0.0, 0.0), frame.dims, frame.scale)


def opening_outline(placed, spot, frame=rs.UNIT):
    """The opening of `placed` with its spot at `spot` (plan metres about the room's centre) as a plan rectangle (east, north, width, depth)."""
    moved = dict(placed)
    moved["at"] = list(frame.from_plan(spot))
    cut = ws.rect_grow(ws.hole_rect(moved, frame=frame), ws.opening_margin())
    return tuple(F(frame.shape(v)) for v in (cut[0], -(cut[1] + cut[3]), cut[2], cut[3]))


def snapped32(value, step):
    step = F(step)
    return F(np.floor(F(value) / step + F(0.5))) * step


def distance(a, b):
    dx, dy = a[0] - b[0], a[1] - b[1]
    return F(math.sqrt(float(F(dx * dx + dy * dy))))


def moved_to(placed, p, frame=rs.UNIT):
    return dict(placed, at=list(frame.from_plan(p)))


def clear_at(placed, p, frame=rs.UNIT):
    return rs.clear_of_people(ws.stairwell_rect("down", moved_to(placed, p, frame), frame=frame), frame)


def nearest_opening(plate, outline, spot, room, half, takes):
    kernel = native.plate_fit()
    if kernel is None:
        return nearest_opening_loop(plate, outline, spot, room, half, takes)
    c = plate["c"]
    inward = plate_rim.angle_of(c[0] - spot[0], c[1] - spot[1])
    reach = float(distance(c, spot)) + room
    rim = np.ascontiguousarray(plate["r"], np.float64)
    ring, k, out = ctypes.c_double(HOLE_STEP), ctypes.c_int64(0), (ctypes.c_float * 2)()
    while kernel(native.ptr(rim), len(rim), c[0], c[1], spot[0], spot[1], outline[0], outline[1], outline[2], outline[3], inward, room, reach,
                 half, ctypes.byref(ring), ctypes.byref(k), out):
        p = (F(out[0]), F(out[1]))
        if takes(p):
            return p
        k.value += 1
    return None


def nearest_opening_loop(plate, outline, spot, room, half, takes):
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
            if float(distance(p, c)) <= room + 0.0001 and plate_rim.opening_on(plate, moved) and takes(p):
                return p
        ring += HOLE_STEP
    return None


def fit_once(plate, placed, dry=None, frame=rs.UNIT):
    dry = dry or (lambda _placed: True)
    at = placed["at"]
    spot = tuple(F(v) for v in frame.in_plan(at))
    outline = opening_outline(placed, spot, frame)
    how = "kept"
    if not plate_rim.opening_on(plate, outline) or not dry(placed):
        ex, ey = outline[0] + outline[2], outline[1] + outline[3]
        reach = max(float(distance(corner, spot)) for corner in ((outline[0], outline[1]), (ex, ey), (outline[0], ey), (ex, outline[1])))
        room = max_radius(plate) - reach - plate_rim.HOLE_MARGIN
        how = NOWHERE
        if room >= 0.0:
            side = (1.0 if spot[1] > 0.0 else -1.0) if spot[1] != 0.0 else 1.0
            found = None
            for clear in (True, False):
                def takes(p, clear=clear):
                    return (not clear or clear_at(placed, p, frame)) and dry(moved_to(placed, p, frame))
                for half in (side, 0.0):
                    if found is None:
                        found = nearest_opening(plate, outline, spot, room, half, takes)
            if found is not None:
                spot = found
                how = "moved"
    result = dict(placed)
    east, north = frame.from_plan(spot)
    result["at"] = [snapped(east, 0.01), snapped(north, 0.01)] + list(at[2:])
    result["fit_plate"] = True
    result["plate_fit"] = how
    return result


def fit_on(plate, placed, small_way=None, own=None, dry=None, frame=rs.UNIT):
    fitted = own if own else fit_once(plate, placed, dry, frame)
    if not small_way:
        small_way = small_kind(ws.FINISHED)
    if str(fitted.get("plate_fit", "")) != NOWHERE or "small_kind" in placed:
        return fitted
    small = dict(placed)
    small["way"] = str(small_way["way"])
    small["size"] = [float(small_way["size"][0]), float(small_way["size"][1])]
    shrunk = fit_once(plate, small, dry, frame)
    if str(shrunk.get("plate_fit", "")) == NOWHERE:
        return fitted
    shrunk["small_kind"] = str(placed.get("way", ""))
    return shrunk


def fit_slope(plate, placed, own, dry=None, frame=rs.UNIT):
    longest = None
    for run in slope_runs():
        fitted = fit_on(plate, placed, small_slope(run), own, dry, frame)
        if str(fitted["plate_fit"]) == NOWHERE:
            continue
        if clear_at(fitted, tuple(F(v) for v in frame.in_plan(fitted["at"])), frame):
            return fitted
        longest = longest or fitted
    return longest or own


def channel_of(layout, rid):
    entry = layout.plate(rid)
    return entry.get("channel") if isinstance(entry, dict) else None


def over_channel(layout, rid, placed):
    channel = channel_of(layout, rid)
    return bool(channel) and "at" in placed and waterway.meets(channel, room_clear.piece_rect(layout, rid, "down", placed))


def walled_floor(walls, frame=rs.UNIT):
    """The floor inside a room's `walls` (their depths: west, north, east, south) as a plate in plan metres about the room's centre, for a
    floor the land does not make."""
    west, north, east, south = (frame.shape(rs.reach(frame, side, float(depth))) for side, depth in enumerate(walls))
    radii = []
    for k in range(plate_rim.BEARINGS):
        x, y = math.cos(math.tau * k / plate_rim.BEARINGS), math.sin(math.tau * k / plate_rim.BEARINGS)
        radii.append(min((east if x > 0.0 else west) / max(abs(x), 1e-9), (north if y > 0.0 else south) / max(abs(y), 1e-9)))
    return {"r": radii, "c": (F(0.0), F(0.0))}


def fit_on_plate(layout, rid, placed, finish, walls=None, keep=None):
    """The way down on the ground its room stands on: the land's plate, or the floor inside `walls` where the land does not hold the room,
    never over a river led under it, and only where `keep` lets it stand."""
    if "at" not in placed:
        return placed
    entry = layout.plate(rid)
    if walls is None and (not isinstance(entry, dict) or len(entry.get("rim") or []) != plate_rim.BEARINGS):
        return placed
    frame = about_centre(RoomFrame.of(layout, rid))
    plate = walled_floor(walls, frame) if walls is not None else plate_rim.plate_from(entry, layout.centre_of(rid))

    def dry(at):
        return not over_channel(layout, rid, at) and (keep is None or keep(at))
    fitted = fit_once(plate, placed, dry, frame)
    if str(fitted["plate_fit"]) != NOWHERE:
        return fitted
    if worded_slope(placed):
        sloped = fit_slope(plate, placed, fitted, dry, frame)
        if str(sloped["plate_fit"]) != NOWHERE:
            return sloped
    return fit_on(plate, placed, small_kind(finish, bool(placed.get("way_door", False))), fitted, dry, frame)
