"""Channels through composed places, in the same east/north metres as their gate parts."""
from itertools import pairwise

import numpy as np

from bake.shared import exit_rule, grid, land_mask

OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
TURN = {"north": 0.0, "west": 90.0, "south": 180.0, "east": 270.0}
NORMAL = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
FACE_TOL = 0.05
APPROACH_TOL = 1e-3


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


def gate_faults(row, rooms):
    spec = row.get("waterway") or {}
    directions = spec.get("directions")
    if not isinstance(directions, list) or len(directions) != 2 or any(d not in OPPOSITE for d in directions):
        return [(None, "waterway needs two portal directions")]
    portals = spec.get("portals") or []
    gates = spec.get("gates") or []
    path = spec.get("path") or []
    centre = row.get("centre")
    if not isinstance(portals, list) or len(portals) != 2:
        return [(None, "waterway needs two portals")]
    if not isinstance(gates, list) or len(gates) != 2:
        return [(None, "waterway needs two gate positions")]
    if not isinstance(centre, list) or len(centre) != 2:
        return [(None, "waterway needs the bed centre")]
    parts = row.get("parts") or []
    out = []
    for number, (portal, direction, index) in enumerate(zip(portals, directions, gates, strict=True), 1):
        portal = str(portal)
        if type(index) is not int or not 0 <= index < len(path):
            out.append((portal, f"water gate {number} is off the channel"))
            continue
        room = rooms.get(portal)
        if not isinstance(room, dict) or "rect" not in room:
            out.append((portal, "water portal room is not on the map"))
            continue
        if map_exit(room, direction) is None:
            out.append((portal, f"water portal room has no {direction} exit"))
            continue
        point = face_point(room["rect"], direction)
        want = ((point[0] - float(centre[0])) * grid.CELL_UNITS, (point[1] - float(centre[1])) * grid.CELL_UNITS)
        at = spec.get("outlet_gate", path[index]) if number == 2 else path[index]
        if not isinstance(at, (list, tuple)) or len(at) != 2 or any(
                abs(float(at[k]) - want[k]) > FACE_TOL for k in (0, 1)):
            out.append((portal, f"water gate {number} at {at} is not the {direction} edge of its room "
                                f"({want[0]:.2f}, {want[1]:.2f})"))
            continue
        want_turn = TURN[OPPOSITE[direction]]
        at_parts = [p for p in parts if isinstance(p.get("at"), (list, tuple)) and len(p["at"]) == 2 and
                    abs(float(p["at"][0]) - float(at[0])) <= 1e-3 and abs(float(p["at"][1]) - float(at[1])) <= 1e-3]
        if not at_parts:
            out.append((portal, f"water gate {number} has no gate part on the channel at {at}"))
        if any(abs(float(p.get("turn", 0.0)) - want_turn) > 1e-3 for p in at_parts):
            out.append((portal, f"water gate {number} does not face {OPPOSITE[direction]} for a portal exiting {direction}"))
    return out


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


def join(row, box, height, labels, reaches, reach_of):
    spec = row["waterway"]
    entry, exit_ = spec["gates"]
    start, end = (reach_of[spec[k]] for k in ("inlet", "outlet"))
    high, low = (reaches[k]["level"] for k in (start, end))
    if high < low:
        raise ValueError(f'{row["id"]} would flow uphill')
    path = np.array(spec["path"], dtype=float)
    radius = spec["width"] / 2
    centre = np.asarray(row["centre"])
    cell = grid.CELL_UNITS
    west, south = centre + (path.min(axis=0) - radius) / cell
    width, depth = (np.ptp(path, axis=0) + 2 * radius) / cell
    i0, i1, j0, j1 = grid.fine_points((west, south, width, depth), box)
    x = (grid.east_cells(box, np.arange(i0, i1)) - centre[0]) * cell
    y = (grid.north_cells(box, np.arange(j0, j1)) - centre[1]) * cell
    distance, segment = nearest(spec, x[None, :], y[:, None])
    wet = distance <= radius
    tag = labels[j0:j1, i0:i1]
    bed = height[j0:j1, i0:i1]
    for k, point in ((start, path[0]), (end, path[-1])):
        contact = np.hypot(x[None, :] - point[0], y[:, None] - point[1]) <= radius
        if not np.any(contact & (tag == k + 1)):
            raise ValueError(f'{row["id"]} channel misses reach {k + 1}')
    if np.any(wet & ~np.isin(tag, [0, start + 1, end + 1])):
        raise ValueError(f'{row["id"]} channel touches unrelated water')
    cut = wet & (tag == 0)
    for i, delta in enumerate(np.diff(path, axis=0)):
        mask = cut & (segment == i)
        if not mask.any():
            continue
        if i < entry or i >= exit_:
            k = start if i < entry else end
        else:
            k = len(reaches)
            level = high + (low - high) * (i - entry + 1) / (exit_ - entry + 1)
            reaches.append({"level": level, "rooms": [], "kind": "course", "course": row["id"],
                            "flow": delta / np.linalg.norm(delta), "key": f'c{row["id"]}.{i}'})
        tag[mask] = k + 1
    floor = np.array([np.inf] + [r["level"] - 0.65 for r in reaches])
    land_mask.write(height, np.minimum(bed, floor[tag]), mask=cut, win=(j0, j1, i0, i1), keep=~cut)
    gates = {tuple(spec["path"][entry]): high, tuple(spec.get("outlet_gate", spec["path"][exit_])): low}
    row["parts"] = [dict(p, rise=float(gates[tuple(p["at"])]) - row["level"] - 0.12)
                    if tuple(p["at"]) in gates else p for p in row["parts"]]
