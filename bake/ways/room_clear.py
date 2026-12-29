"""A way's piece kept out of the other rooms of its frame (WayRules.piece_rect, crossed_rooms, clear_of_rooms): the piece laid in
the frame by its room's rect and scale; a piece over another room moves to the first free slot, else names the rooms it reaches into."""
from __future__ import annotations

import math

from bake.shared import grid, way_shape as ws
from bake.ways import room_slots as rs, shell_ways, way_columns as columns
from bake.ways.way_records import RoomFrame, Strings

PIECE_CROSS = 0.3
ENCLOSE_SLACK = 0.01
PULL_SLACK = 0.05
CELL = grid.CELL_UNITS


def piece_rect(laid, rid, direction, anchor):
    return rect_in(laid.centre_of(rid), laid.dims_of(rid), laid.scale_of(rid), direction, anchor)


def rect_in(centre, dims, scale, direction, anchor):
    """The piece's (west, south, width, height) in cells: its spot stretched by the room's `dims`, its own size by `scale`."""
    box = ws.stairwell_rect(direction, anchor)
    at = anchor.get("at") or (0.0, 0.0)
    east, north = float(at[0]), float(at[1])
    cx, cy = centre
    spot = (cx * CELL + dims[0] * east, cy * CELL + dims[1] * north)
    low = ((float(box[0]) - east) * scale, (-float(box[1] + box[3]) - north) * scale)
    return ((spot[0] + low[0]) / CELL, (spot[1] + low[1]) / CELL, float(box[2]) * scale / CELL, float(box[3]) * scale / CELL)


def intersects(a, b):
    return not (a[0] >= b[0] + b[2] or a[0] + a[2] <= b[0] or a[1] >= b[1] + b[3] or a[1] + a[3] <= b[1])


def encloses(outer, rect):
    return rect[0] >= outer[0] and rect[1] >= outer[1] and rect[0] + rect[2] <= outer[0] + outer[2] \
        and rect[1] + rect[3] <= outer[1] + outer[3]


def grow(rect, by):
    return rect[0] - by, rect[1] - by, rect[2] + by * 2.0, rect[3] + by * 2.0


def intersection(a, b):
    if not intersects(a, b):
        return 0.0, 0.0, 0.0, 0.0
    x, y = max(a[0], b[0]), max(a[1], b[1])
    return x, y, min(a[0] + a[2], b[0] + b[2]) - x, min(a[1] + a[3], b[1] + b[3]) - y


def near_point(laid, point, radius, frame, storey):
    found = []
    index = laid.index_of(frame)
    if not index:
        return found
    middle = (math.floor(point[0] + 0.5), math.floor(point[1] + 0.5))
    box = (point[0] - radius, point[1] - radius, radius * 2.0, radius * 2.0)
    rings = math.ceil(radius + 0.5)
    for ring in range(rings + 1):
        for y in range(-ring, ring + 1):
            for x in range(-ring, ring + 1):
                if max(abs(x), abs(y)) != ring:
                    continue
                for room in index.get((middle[0] + x, middle[1] + y, storey)) or ():
                    if room not in found and intersects(laid.rect_of(room), box):
                        found.append(room)
    return found


def crossed_rooms(laid, rid, direction, anchor, far=""):
    found = []
    piece = piece_rect(laid, rid, direction, anchor)
    own = laid.rect_of(rid)
    least = PIECE_CROSS / CELL
    column = far if columns.stacked(laid, rid, far, direction, anchor.get("way")) else ""
    middle = (piece[0] + piece[2] * 0.5, piece[1] + piece[3] * 0.5)
    for other in near_point(laid, middle, max(piece[2], piece[3]) + 1.0, laid.frame_of(rid), laid.storey_of(rid)):
        if other == rid or other == column or encloses(grow(laid.rect_of(other), ENCLOSE_SLACK), own):
            continue
        shared = intersection(piece, laid.rect_of(other))
        if shared[2] > least and shared[3] > least:
            found.append(other)
    return Strings(found)


def clear_of_rooms(laid, rid, ways, depths_of, doorways, fars):
    frame = RoomFrame.of(laid, rid)
    for direction in list(ways):
        far = str(fars.get(direction, ""))
        anchor = ways[direction]
        if "at" not in anchor or str(anchor.get("placed_by", "")) in ("hand", "linked", "shell") or shell_ways.shelled(anchor) \
                or bool(anchor.get("fit_plate", False)) or ws.arrow_only(anchor) or "ground_way" in anchor or bool(anchor.get("well", False)):
            continue
        crossed = crossed_rooms(laid, rid, direction, anchor, far)
        if not crossed:
            continue
        other_direction = "down" if direction == "up" else "up"
        other_rect = None
        if other_direction in ways and "at" in ways[other_direction]:
            other_rect = ws.rect_grow(ws.stairwell_rect(other_direction, ways[other_direction], frame=frame), rs.WAY_CLEARANCE)
        depths = list(depths_of[direction]) if direction in depths_of else [0.0, 0.0, 0.0, 0.0]
        tries = []
        for slot in rs.STEPS:
            candidate = dict(anchor)
            candidate.update(rs.place_in_slot(str(anchor.get("way", "")), direction, slot, depths, doorways, frame))
            tries.append((slot, candidate))
        for name, start in [("", anchor)] + list(tries):
            pulled = pulled_inside(laid, rid, direction, start)
            if pulled is not None:
                tries.append((name + " pulled" if name else "pulled", pulled))
        moved = False
        for slot, candidate in tries:
            rect = ws.stairwell_rect(direction, candidate, frame=frame)
            if (other_rect is not None and ws.rect_has_area(other_rect) and ws.rect_intersects(rect, other_rect)) \
                    or not rs.fits(rect, depths, frame) or crossed_rooms(laid, rid, direction, candidate, far) \
                    or (slot.endswith("pulled") and rect[1] + rect[3] * 0.5 > 0.0):
                continue
            anchor.update(candidate)
            anchor["stepped"] = slot
            anchor["clear_of"] = crossed
            moved = True
            break
        if not moved:
            anchor["into_rooms"] = crossed


def pulled_inside(laid, rid, direction, anchor):
    piece = piece_rect(laid, rid, direction, anchor)
    own = laid.rect_of(rid)
    if piece[2] > own[2] or piece[3] > own[3]:
        return None
    shift = [max(own[0] - piece[0], 0.0) + min(own[0] + own[2] - piece[0] - piece[2], 0.0),
             max(own[1] - piece[1], 0.0) + min(own[1] + own[3] - piece[1] - piece[3], 0.0)]
    if abs(shift[0]) < 1e-9 and abs(shift[1]) < 1e-9:
        return None
    dims = laid.dims_of(rid)
    at = anchor.get("at") or (0.0, 0.0)
    moved = [float(at[k]) + (shift[k] * CELL + math.copysign(PULL_SLACK, shift[k]) * (shift[k] != 0.0)) / float(dims[k]) for k in (0, 1)]
    return dict(anchor, at=[round(moved[0], 2), round(moved[1], 2)])
