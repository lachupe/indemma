"""A river led through a composed place between two rooms of water: one walled course, its path and openings in the gem's east/north metres."""
from itertools import pairwise

import numpy as np

from bake.shared import exit_rule, grid

OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
NORMAL = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
FACE_TOL = 0.05
APPROACH_TOL = 1e-3
BED_DEPTH = 0.65
MEET_STEP = 0.1


def face_point(rect, direction):
    west, south, width, height = (float(v) for v in rect)
    if direction == "west":
        return west, south + height / 2.0
    if direction == "east":
        return west + width, south + height / 2.0
    if direction == "south":
        return west + width / 2.0, south
    if direction == "north":
        return west + width / 2.0, south + height
    raise ValueError(f"unknown exit direction {direction!r}")


def map_exit(room, direction):
    return next((targets for d, targets, flags in room.get("exits") or ()
                 if d == direction and exit_rule.is_exit(flags)), None)


def portals(spec):
    return [str(o["portal"]) for o in (spec or {}).get("openings", ()) if o.get("portal")]


def portal_sides(rows):
    """{(room, side)}: the ways in that lead through an opening of a drawn gem's waterway; the gem draws those sides itself."""
    return {(str(o["portal"]), OPPOSITE[o["side"]]) for row in rows if row.get("laid") and row.get("drawn")
            for o in (row.get("waterway") or {}).get("openings", ()) if o.get("portal")}


def resolved(spec, id_of):
    return dict(spec, inlet=id_of[spec["inlet"]], outlet=id_of[spec["outlet"]],
                openings=[dict(o, portal=id_of[o["portal"]]) if o.get("portal") else dict(o) for o in spec["openings"]])


def course_faults(row, rooms):
    spec, centre = row["waterway"], row["centre"]
    out = []
    for name, point in (("inlet", spec["path"][0]), ("outlet", spec["path"][-1])):
        room = rooms.get(str(spec[name]))
        if room is None or room.get("cls") != "water":
            out.append((spec[name], f"the waterway's {name} is no room of water"))
        elif _rect_gap(room["rect"], centre, point) > spec["width"] / 2:
            out.append((spec[name], f"the waterway misses its {name}"))
    ends = {str(spec["inlet"]), str(spec["outlet"])}
    path = np.concatenate([np.linspace(a, b, max(2, int(np.hypot(b[0] - a[0], b[1] - a[1])) + 1)) for a, b in pairwise(spec["path"])])
    for ident, room in rooms.items():
        if room.get("cls") == "water" and str(ident) not in ends and "rect" in room and _rect_gap(
                room["rect"], centre, path) < spec["width"] / 2 - FACE_TOL:
            out.append((ident, "the waterway runs into unrelated water"))
    for number, opening in enumerate(spec["openings"], 1):
        if not opening.get("portal"):
            continue
        portal = str(opening["portal"])
        direction = OPPOSITE[opening["side"]]
        room = rooms.get(portal)
        if room is None or "rect" not in room:
            out.append((portal, "water portal room is not on the map"))
            continue
        if map_exit(room, direction) is None:
            out.append((portal, f"water portal room has no {direction} exit"))
            continue
        point = face_point(room["rect"], direction)
        want = [(point[k] - float(centre[k])) * grid.CELL_UNITS for k in (0, 1)]
        at = spec["path"][opening["vertex"]]
        if any(abs(float(at[k]) - want[k]) > FACE_TOL for k in (0, 1)):
            out.append((portal, f"water opening {number} at {at} is not the {direction} edge of its room ({want[0]:.2f}, {want[1]:.2f})"))
    return out


def _rect_gap(rect, centre, points):
    west, south, width, height = (float(v) for v in rect)
    x, y = (np.asarray(centre, float) + np.asarray(points, float) / grid.CELL_UNITS).T
    return float(np.min(np.hypot(np.maximum(np.maximum(west - x, x - west - width), 0),
                                 np.maximum(np.maximum(south - y, y - south - height), 0)))) * grid.CELL_UNITS


def approach_faults(exits, rooms, approaches):
    out = []
    by_room = {str(w.get("room")): w for w in approaches or ()}
    for entry in exits or ():
        room = str(entry.get("room"))
        direction = entry.get("direction")
        if direction not in OPPOSITE:
            continue
        record = rooms.get(room)
        if not isinstance(record, dict) or "rect" not in record:
            out.append((room, "waterway town exit room is not on the map"))
            continue
        if map_exit(record, direction) is None:
            out.append((room, f"{entry.get('key')} is not an exit of the map"))
            continue
        walk = by_room.get(room)
        if walk is None:
            out.append((room, f"waterway town has no approach to its {direction} exit face"))
            continue
        point = face_point(record["rect"], direction)
        at = walk.get("at")
        if not isinstance(at, (list, tuple)) or len(at) != 2 or any(
                abs(float(at[k]) - point[k]) > APPROACH_TOL for k in (0, 1)):
            out.append((room, f"land approach at {at} misses the room's {direction} exit face "
                              f"({point[0]:.3f}, {point[1]:.3f})"))
        normal = NORMAL[OPPOSITE[direction]]
        facing = walk.get("out")
        if not isinstance(facing, (list, tuple)) or len(facing) != 2 or any(
                abs(float(facing[k]) - normal[k]) > APPROACH_TOL for k in (0, 1)):
            out.append((room, f"land approach faces away from the room's {direction} exit face"))
    return out


def nearest(spec, x, y):
    distance = np.full(np.broadcast(x, y).shape, np.inf)
    segment = np.zeros_like(distance, dtype=int)
    for i, ((ax, ay), (bx, by)) in enumerate(pairwise(spec["path"])):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        here = np.hypot(x - ax - t * dx, y - ay - t * dy)
        segment = np.where(here < distance, i, segment)
        distance = np.minimum(distance, here)
    return distance, segment


def levels(spec, high, low):
    """The water's level on each stretch of the path: the inlet's before the first opening, the outlet's past the last, even steps between."""
    if high < low:
        raise ValueError("a waterway would flow uphill")
    entry, exit_ = spec["openings"][0]["vertex"], spec["openings"][-1]["vertex"]
    share = [min(max((i - entry + 1) / (exit_ - entry + 1), 0.0), 1.0) for i in range(len(spec["path"]) - 1)]
    return [round(float(high + (low - high) * s), 4) for s in share]


def settle(sockets, rows, water_levels):
    """Each laid gem's waterway given its levels from its two rooms' water, on its row and on its resolved socket. Returns the courses."""
    by_id, out = {s["id"]: s for s in sockets}, []
    for row in rows:
        spec = row.get("waterway")
        if not spec or not row.get("laid"):
            continue
        spec["levels"] = levels(spec, water_levels[str(spec["inlet"])], water_levels[str(spec["outlet"])])
        row["parts"] = [_on_water(part, row, spec) if "over_water" in part else part for part in row.get("parts", [])]
        by_id[row["id"]].update(waterway=dict(spec), parts=row["parts"])
        out.append({"id": row["id"], "centre": list(row["centre"]),
                    **{k: spec[k] for k in ("inlet", "outlet", "path", "width", "levels")}})
    return out


def _on_water(part, row, spec):
    _distance, segment = nearest(spec, np.array([part["at"][0]]), np.array([part["at"][1]]))
    return dict(part, rise=round(spec["levels"][int(segment[0])] + float(part["over_water"]) - float(row["level"]), 3))


def window(course, win, west, north, per):
    """(bool mask, level) over the fine points `win` (j0, j1, i0, i1): the points of the channel and the water's level on each."""
    j0, j1, i0, i1 = win
    centre = course["centre"]
    x = ((np.arange(i0, i1) + 0.5) / per + west - 0.5 - centre[0]) * grid.CELL_UNITS
    y = (north + 0.5 - (np.arange(j0, j1) + 0.5) / per - centre[1]) * grid.CELL_UNITS
    distance, segment = nearest(course, x[None, :], y[:, None])
    return distance <= course["width"] / 2, np.asarray(course["levels"], float)[segment]


def flows(course):
    """{level: the summed (east, north) run of the stretches at that level}."""
    out = {}
    for level, step in zip(course["levels"], np.diff(np.asarray(course["path"], float), axis=0), strict=True):
        out[level] = out.get(level, 0.0) + step
    return out


def hold(row, fine, west, north, per):
    """The channel's bed on the final land: no point of it stands over its bed."""
    course = {"centre": row["centre"], **row["waterway"]}
    win = bounds(course, fine.shape, west, north, per)
    mask, level = window(course, win, west, north, per)
    part = fine[win[0]:win[1], win[2]:win[3]]
    part[mask] = np.minimum(part[mask], (level - BED_DEPTH)[mask])


def mask_of(row, shape, west, north, per):
    course = {"centre": row["centre"], "levels": np.zeros(len(row["waterway"]["path"]) - 1), **row["waterway"]}
    win = bounds(course, shape, west, north, per)
    out = np.zeros(shape, bool)
    out[win[0]:win[1], win[2]:win[3]] = window(course, win, west, north, per)[0]
    return out


def meets(course, rect):
    """Whether the channel runs under any point of `rect` (west, south, width, height, in cells)."""
    path = np.concatenate([np.linspace(a, b, max(2, int(np.hypot(b[0] - a[0], b[1] - a[1]) / MEET_STEP) + 1)) for a, b in pairwise(course["path"])])
    return _rect_gap(rect, course["centre"], path) < course["width"] / 2


def mark(rows, rooms, plates):
    """Each dry room's plate over a laid gem's channel given that `channel`, and `slab` where its floor is built and not the land."""
    for row in rows:
        if not row.get("laid") or not row.get("waterway"):
            continue
        course = {"centre": row["centre"], "path": row["waterway"]["path"], "width": row["waterway"]["width"]}
        for rid, room in rooms.items():
            if rid in plates and room["cls"] != "water" and meets(course, room["rect"]):
                plates[rid]["channel"] = course
                if room.get("built_floor"):
                    plates[rid]["slab"] = True


def bed_at_centre(plate, per=grid.FINE):
    """Whether the land read at the plate's centre (its four fine points) is the channel's bed."""
    course = plate.get("channel")
    if not course:
        return False
    x, y = (np.floor((c + 0.5) * per - 0.5) + np.arange(2) for c in plate["c"])
    east, north = (((v + 0.5) / per - 0.5 - centre) * grid.CELL_UNITS for v, centre in zip((x, y), course["centre"], strict=True))
    return bool((nearest(course, east[None, :], north[:, None])[0] <= course["width"] / 2).any())


def on_slab(plate):
    """Whether the plate's floor is a slab over the river, so that the land at its centre is the bed and never the floor."""
    return bool(plate.get("slab")) and bed_at_centre(plate)


class Held:
    """The channels of the laid gems on the join's final grid: `mask` is water no pass after the carve takes or banks, hold() their bed's last word."""

    def __init__(self, rows, shape, west, north, per):
        self.rows = [row for row in rows if row.get("laid") and row.get("waterway")]
        self.place = (west, north, per)
        self.mask = np.zeros(shape, bool)
        for row in self.rows:
            self.mask |= mask_of(row, shape, *self.place)

    def hold(self, fine):
        for row in self.rows:
            hold(row, fine, *self.place)


def bounds(course, shape, west, north, per):
    path = np.asarray(course["centre"], float) + np.asarray(course["path"], float) / grid.CELL_UNITS
    reach = course["width"] / 2 / grid.CELL_UNITS
    (x0, y0), (x1, y1) = path.min(axis=0) - reach, path.max(axis=0) + reach
    i0, i1 = (int(np.floor((v - west + 0.5) * per)) for v in (x0, x1))
    j0, j1 = (int(np.floor((north + 0.5 - v) * per)) for v in (y1, y0))
    return max(j0, 0), min(j1 + 1, shape[0]), max(i0, 0), min(i1 + 1, shape[1])
