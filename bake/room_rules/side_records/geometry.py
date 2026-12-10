"""Where a way crosses a room's side, in the layout's float32 (RectIndex.way_crossing, MapLayout.edge_cells, RoomSpots.way_along).

A rect is (x, y, w, h) of numpy float32, read from the room's `layout_room` piece (centre and size, the layout's own values)."""
from __future__ import annotations

import math

import numpy as np

from bake.room_rules.room_facts.layout import WORLD
from bake.shared import vocab

BUILT_OR_DUG = vocab.terrain("built_or_dug")

F = np.float32
GRID_SIZE = F(16.0)
RECT_EPSILON = F(0.001)
BESIDE_GAP = F(0.02)
BESIDE_OVERLAP = F(0.25)
CROSSING_SHIFT = F(2.0)
CROSSING_ROOM = F(5.8)
CMP_EPSILON = 0.00001
HORIZONTAL = ("west", "north", "east", "south")
NORMALS = ((-1.0, 0.0), (0.0, -1.0), (1.0, 0.0), (0.0, 1.0))


def piece_rect(layout, rid):
    cx, cy = (F(v) for v in layout.of(rid).get("centre", (0.0, 0.0)))
    w, h = (F(v) for v in layout.of(rid).get("size", (1.0, 1.0)))
    half_w, half_h = w * F(0.5), h * F(0.5)
    return (cx - half_w, cy - half_h, w, h)


def end(rect):
    return rect[0] + rect[2], rect[1] + rect[3]


def side_span(rect, side):
    ex, ey = end(rect)
    return (rect[1], ey) if side % 2 == 0 else (rect[0], ex)


def side_strip(rect, side):
    x, y, w, h = rect
    ex, ey = end(rect)
    if side == 0:
        return (x - BESIDE_GAP, y, BESIDE_GAP, h)
    if side == 1:
        return (x, ey, w, BESIDE_GAP)
    if side == 2:
        return (ex, y, BESIDE_GAP, h)
    return (x, y - BESIDE_GAP, w, BESIDE_GAP)


def overlap_along(rect, other, side):
    ex, ey = end(rect)
    ox, oy = end(other)
    if side % 2 == 0:
        return (max(rect[1], other[1]), min(ey, oy))
    return (max(rect[0], other[0]), min(ex, ox))


def intersects(a, b):
    ax, ay = end(a)
    bx, by = end(b)
    return a[0] < bx and ax > b[0] and a[1] < by and ay > b[1]


def stands_across(rect, other, side):
    if not intersects(other, side_strip(rect, side)):
        return False
    along = overlap_along(rect, other, side)
    shorter = min(rect[3], other[3]) if side % 2 == 0 else min(rect[2], other[2])
    return float(along[1] - along[0]) >= min(float(BESIDE_OVERLAP), float(shorter) * 0.5) - 0.0001


def rect_cells(rect, storey):
    ex, ey = end(rect)
    half = F(0.5)
    cells = [(x, y, storey)
             for y in range(math.floor(rect[1] + half + RECT_EPSILON), math.ceil(ey + half - RECT_EPSILON))
             for x in range(math.floor(rect[0] + half + RECT_EPSILON), math.ceil(ex + half - RECT_EPSILON))]
    if not cells:
        cx, cy = rect[0] + rect[2] * half, rect[1] + rect[3] * half
        cells.append((math.floor(cx + half), math.floor(cy + half), storey))
    return cells


def edge_cells(layout, rid, side):
    return rect_cells(side_strip(piece_rect(layout, rid), side), layout.storey_of(rid))


def is_equal_approx(a, b):
    if a == b:
        return True
    return abs(a - b) < max(CMP_EPSILON * abs(a), CMP_EPSILON)


def is_equal_approx32(a, b):
    a, b = F(a), F(b)
    if a == b:
        return True
    return abs(a - b) < max(F(CMP_EPSILON) * abs(a), F(CMP_EPSILON))


def unit_room(layout, rid):
    rect = piece_rect(layout, rid)
    scale = min(max(layout.scale_of(rid), 0.01), 1.0)
    return is_equal_approx(float(rect[2]), 1.0) and is_equal_approx(float(rect[3]), 1.0) and is_equal_approx(scale, 1.0)


def side_toward(layout, a, b, lists):
    if a == b or not layout.of(a) or not layout.of(b) or layout.frame_of(a) != layout.frame_of(b) or layout.storey_of(a) != layout.storey_of(b):
        return -1
    for side in range(4):
        if b in lists[side]:
            return side
    return -1


def line_hash(kind, column, row, storey):
    h = (kind * 0x2545F491) ^ (column * 0x9E3779B1) ^ (row * 0x85EBCA77) ^ (storey * 0xC2B2AE3D)
    h &= 0xFFFFFFFF
    for _ in range(3):
        h ^= h >> 16
        h = (h * 0x045D9F3B) & 0xFFFFFFFF
    h ^= h >> 16
    return float(h & 0xFFFFFF) / float(0xFFFFFF)


def godot_round(value):
    return int(math.floor(abs(value) + 0.5)) * (1 if value >= 0 else -1)


def crossing_shift(w, a, b, side, line, shared):
    layout = w.layout
    if not unit_room(layout, a) or not unit_room(layout, b):
        return 0.0
    if w.catalogue.field(a, "terrain") in BUILT_OR_DUG or w.catalogue.field(b, "terrain") in BUILT_OR_DUG:
        return 0.0
    if any(layout.of(r).get("fronts_from", False) or layout.of(r).get("has_side_doors", False) for r in (a, b)):
        return 0.0
    for room, at in ((a, side), (b, (side + 2) % 4)):
        if "DOOR" in w.catalogue.exits_of(room).get(HORIZONTAL[at], {}).get("flags", ()):
            return 0.0
    reach = min(float(CROSSING_SHIFT), (float(shared[1] - shared[0]) * float(GRID_SIZE) - float(CROSSING_ROOM)) * 0.5)
    if reach <= 0.0:
        return 0.0
    middle = (float(shared[0]) + float(shared[1])) * 0.5
    column = godot_round(line + 0.5) if side % 2 == 0 else godot_round(middle)
    row = godot_round(middle) if side % 2 == 0 else godot_round(line + 0.5)
    return (line_hash(side % 2, column, row, layout.storey_of(a)) * 2.0 - 1.0) * reach / float(GRID_SIZE)


def way_crossing(w, a, b, lists):
    side = side_toward(w.layout, a, b, lists)
    if side < 0:
        return None
    rect, other = piece_rect(w.layout, a), piece_rect(w.layout, b)
    shared = overlap_along(rect, other, side)
    ex, ey = end(rect)
    ox, oy = end(other)
    line = (float(rect[0]) + float(ox), float(ey) + float(other[1]), float(ex) + float(other[0]), float(rect[1]) + float(oy))[side] * 0.5
    along = (float(shared[0]) + float(shared[1])) * 0.5 + crossing_shift(w, a, b, side, line, shared)
    return (F(line), F(along)) if side % 2 == 0 else (F(along), F(line))


def stair_across(layout, origin, target, side):
    if side < 0 or side > 3 or not layout.of(target):
        return False
    frame = layout.frame_of(origin)
    if frame == WORLD or layout.frame_of(target) != frame or layout.realised(origin) or layout.realised(target):
        return False
    if abs(layout.storey_of(target) - layout.storey_of(origin)) != 1:
        return False
    return stands_across(piece_rect(layout, origin), piece_rect(layout, target), side)


def world_point(placed, local_x, local_z):
    ox, oz, xx, xz, zx, zz = (F(v) for v in placed)
    return (xx * F(local_x) + zx * F(local_z) + ox, xz * F(local_x) + zz * F(local_z) + oz)


def way_cell(layout, rid, side, targets, cells):
    on_side = layout.of(rid)["edge_rooms"][side]
    for k in range(len(cells)):
        for target in targets:
            if target in on_side[k]:
                return k
    frame = layout.frame_of(rid)
    drawn = [layout.of(t)["world"] for t in targets if layout.of(t) and layout.frame_of(t) != frame and layout.of(t).get("world")]
    if drawn and layout.of(rid).get("world"):
        placed = layout.of(rid)["world"]
        best, nearest = -1, math.inf
        nx, nz = NORMALS[side]
        for k in range(len(cells)):
            along = float(F((k + 0.5) / len(cells) - 0.5) * GRID_SIZE)
            lx = nx * float(GRID_SIZE) * 0.5 + (0.0 if side % 2 == 0 else along)
            lz = nz * float(GRID_SIZE) * 0.5 + (-along if side % 2 == 0 else 0.0)
            px, pz = world_point(placed, lx, lz)
            for at in drawn:
                distance = float(np.hypot(px - F(at[0]), pz - F(at[1])))
                if distance < nearest:
                    nearest, best = distance, k
        if best >= 0:
            return best
    for k in range(len(cells)):
        if all(r == rid for r in on_side[k]):
            return k
    return (len(cells) - 1) // 2


def way_stretch(w, rid, side):
    on_side = w.layout.edge_rooms(rid, side)
    leads = w.catalogue.targets(rid, HORIZONTAL[side])
    for k, rooms in enumerate(on_side):
        if any(target in rooms for target in leads):
            return k
    for k, rooms in enumerate(on_side):
        if all(room == rid for room in rooms):
            return k
    return (len(on_side) - 1) // 2


def door_local(w, rid, side):
    half = GRID_SIZE * F(0.5)
    x, z = F(NORMALS[side][0]) * half, F(NORMALS[side][1]) * half
    if not w.layout.own_size(rid):
        return (x, z)
    stretches = len(w.layout.edge_rooms(rid, side))
    along = ((way_stretch(w, rid, side) + 0.5) / stretches - 0.5) * float(GRID_SIZE)
    return (x, z + F(-along)) if side % 2 == 0 else (x + F(along), z)


def clamp(value, low, high):
    return min(max(value, low), high)


def way_along(w, rid, side, targets, partner, lists):
    layout = w.layout
    span = side_span(piece_rect(layout, rid), side)
    following = lists[side]
    through = partner if partner in following else ""
    for target in targets:
        if not through and target in following:
            through = target
    if through:
        at = way_crossing(w, rid, through, lists)
        if at is not None:
            return float(clamp(at[1] if side % 2 == 0 else at[0], span[0], span[1]))
    for target in targets:
        if stair_across(layout, rid, target, side):
            shared = overlap_along(piece_rect(layout, rid), piece_rect(layout, target), side)
            return float(clamp((shared[0] + shared[1]) * F(0.5), span[0], span[1]))
    cells = edge_cells(layout, rid, side)
    if len(cells) > 1:
        cell = cells[clamp(way_cell(layout, rid, side, targets, cells), 0, len(cells) - 1)]
        return float(clamp(F(cell[1] if side % 2 == 0 else cell[0]), span[0], span[1]))
    return float((span[0] + span[1]) * F(0.5))
