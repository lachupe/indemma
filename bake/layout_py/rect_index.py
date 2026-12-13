from __future__ import annotations

import math

from bake.layout_py import ground_choice, map_layout
from bake.layout_py.godot_values import Vector3i
from bake.room_rules.side_records.geometry import godot_round, line_hash
from bake.shared import vec32 as v32

LEVEL_HEIGHT = 4.6
GRID_SIZE = 16.0
RECT_EPSILON = 0.001
BESIDE_GAP = 0.02
BESIDE_OVERLAP = 0.25
WALK_REACH = GRID_SIZE
WALK_FACING = 0.7
WALK_SAMPLE = 1.0
WALK_ASIDE = 0.25
WALK_RISE = 2.0 * LEVEL_HEIGHT
FRONT_CLEAR = 0.0001


def delving(record):
    skies = record.get("found", {}).get("skies", {})
    rock = int(skies.get("underground", 0))
    total = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
    if total > 0:
        return rock * 2 > total
    return str(record.get("kind", "")) in ("cave", "mine")


def rects_overlap(a, b):
    ax, ay = v32.end(a)
    bx, by = v32.end(b)
    return min(ax, bx) - max(a[0], b[0]) > RECT_EPSILON and min(ay, by) - max(a[1], b[1]) > RECT_EPSILON


def same_band(a, b):
    return abs(a - b) < LEVEL_HEIGHT * 0.5


def cell_rect(cell):
    return (v32.r(cell[0] - 0.5), v32.r(cell[1] - 0.5), 1.0, 1.0)


def centre_cell(centre, storey):
    return Vector3i(math.ceil(centre[0] - 0.5 - RECT_EPSILON), math.ceil(centre[1] - 0.5 - RECT_EPSILON), storey)


def cell_at(point, storey):
    return Vector3i(math.floor(point[0] + 0.5), math.floor(point[1] + 0.5), storey)


def rect_cells(rect, storey):
    ex, ey = v32.end(rect)
    cells = []
    for y in range(math.floor(rect[1] + 0.5 + RECT_EPSILON), math.ceil(ey + 0.5 - RECT_EPSILON)):
        for x in range(math.floor(rect[0] + 0.5 + RECT_EPSILON), math.ceil(ex + 0.5 - RECT_EPSILON)):
            cells.append(Vector3i(x, y, storey))
    if not cells:
        cells.append(cell_at(v32.center(rect), storey))
    return cells


def side_strip(rect, side):
    ex, ey = v32.end(rect)
    r = v32.r
    if side == 0:
        return (r(rect[0] - BESIDE_GAP), rect[1], r(BESIDE_GAP), rect[3])
    if side == 1:
        return (rect[0], ey, rect[2], r(BESIDE_GAP))
    if side == 2:
        return (ex, rect[1], r(BESIDE_GAP), rect[3])
    return (rect[0], r(rect[1] - BESIDE_GAP), rect[2], r(BESIDE_GAP))


def overlap_along(rect, other, side):
    ex, ey = v32.end(rect)
    ox, oy = v32.end(other)
    if side % 2 == 0:
        return max(rect[1], other[1]), min(ey, oy)
    return max(rect[0], other[0]), min(ex, ox)


def stands_across(rect, other, side):
    if not v32.intersects(other, side_strip(rect, side)):
        return False
    low, high = overlap_along(rect, other, side)
    shorter = min(rect[3], other[3]) if side % 2 == 0 else min(rect[2], other[2])
    return high - low >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


def expand_to(rect, point):
    begin_x, begin_y = rect[0], rect[1]
    end_x, end_y = v32.end(rect)
    begin_x, begin_y = min(begin_x, point[0]), min(begin_y, point[1])
    end_x, end_y = max(end_x, point[0]), max(end_y, point[1])
    return begin_x, begin_y, v32.r(end_x - begin_x), v32.r(end_y - begin_y)


def authored_rect(layout, rid):
    authored = layout.rects.authored
    if rid not in authored:
        return map_layout.rect_of(layout, rid)
    entry = authored[rid]
    cell = entry["cell"]
    centre = tuple(entry["centre"]) if hasattr(entry["centre"], "_fields") else (float(cell[0]), float(cell[1]))
    size = tuple(entry["size"]) if hasattr(entry["size"], "_fields") else (1.0, 1.0)
    x, y = v32.sub(centre, v32.mul(size, 0.5))
    return x, y, size[0], size[1]


def authored_cell(layout, rid):
    authored = layout.rects.authored
    if rid in authored:
        return authored[rid]["cell"]
    return map_layout.cell_of(layout, rid)


def rect_in(layout, rid, frame):
    realised = layout.rects.realised
    if realised and rid in realised and frame != realised[rid]:
        return authored_rect(layout, rid)
    return map_layout.rect_of(layout, rid)


def stair_across(layout, origin, target, side):
    if side < 0 or side > 3:
        return False
    frame = map_layout.frame_of(layout, origin)
    if frame == map_layout.WORLD or map_layout.frame_of(layout, target) != frame or map_layout.realised(layout, origin) \
            or map_layout.realised(layout, target):
        return False
    if abs(map_layout.storey_of(layout, target) - map_layout.storey_of(layout, origin)) != 1:
        return False
    return stands_across(map_layout.rect_of(layout, origin), map_layout.rect_of(layout, target), side)


def front_step(layout, space, origin, target):
    front = map_layout.front_way(layout, space)
    return bool(front) and origin == str(front["room"]) and target == str(front["to"])


def main_door(layout, origin, target):
    for space in (map_layout.space_of(layout, target), map_layout.space_of(layout, origin)):
        if front_step(layout, space, origin, target) or front_step(layout, space, target, origin):
            return True
    return False


def adjacent(layout, origin, target, side):
    if map_layout.frame_of(layout, origin) != map_layout.frame_of(layout, target):
        return False
    if target in map_layout.beside(layout, origin, side):
        return True
    if stair_across(layout, origin, target, side):
        return True
    if map_layout.space_of(layout, origin) == map_layout.space_of(layout, target):
        return False
    if main_door(layout, origin, target):
        return True
    if (map_layout.in_open_space(layout, origin) or map_layout.in_open_space(layout, target)) \
            and tuple(a - b for a, b in zip(authored_cell(layout, target), authored_cell(layout, origin))) == tuple(map_layout.OFFSETS[side]):
        return True
    return drawn_across(layout, origin, target, side)


def hand_scale(layout, rid):
    entry = layout.places.hand.get(rid)
    scale = entry.get("scale") if isinstance(entry, dict) else None
    if isinstance(scale, (int, float)) and not isinstance(scale, bool) and 0.0 < float(scale) <= 1.0:
        return float(scale)
    return math.nan


def relief_scale(layout, rid):
    scales = layout.rects.scales
    if not scales or rid not in scales or rid in layout.rects.sizes or rid in layout.rects.centres:
        return 1.0
    if map_layout.realised(layout, rid) or map_layout.frame_of(layout, rid) != map_layout.WORLD or not math.isnan(hand_scale(layout, rid)):
        return 1.0
    return scales[rid]


def size_basis(layout, rid):
    size = v32.mul(map_layout.dims_of(layout, rid), relief_scale(layout, rid))
    return v32.IDENTITY if size == (1.0, 1.0) else v32.basis_scale((size[0], 1.0, size[1]))


def size_offset(layout, rid):
    if rid not in layout.rects.centres:
        return (0.0, 0.0, 0.0)
    cell = map_layout.cell_of(layout, rid)
    centre = layout.rects.centres[rid]
    return v32.v3((centre[0] - cell[0]) * GRID_SIZE, 0.0, -(centre[1] - cell[1]) * GRID_SIZE)


def room_transform(layout, rid):
    cell = map_layout.cell_of(layout, rid)
    origin = v32.add(v32.v3(cell[0] * GRID_SIZE, cell[2] * LEVEL_HEIGHT + ground_choice.room_floor(layout, rid), -cell[1] * GRID_SIZE),
                     size_offset(layout, rid))
    return v32.transform(size_basis(layout, rid), origin)


def side_normal(side):
    offset = map_layout.OFFSETS[side]
    return (float(offset[0]), 0.0, -float(offset[1]))


def flat(vector, unit=True):
    level = (vector[0], 0.0, vector[2])
    return v32.normalized(level) if unit else level


def way_stretch(layout, rid, side):
    frame = map_layout.frame_of(layout, rid)
    cells = map_layout.edge_cells(layout, rid, side)
    leads_to = map_layout.of_room(layout, rid, map_layout.HORIZONTAL[side])
    for k, cell in enumerate(cells):
        for target in leads_to:
            if target in map_layout.rooms_at(layout, frame, cell):
                return k
    for k, cell in enumerate(cells):
        if not [room for room in map_layout.rooms_at(layout, frame, cell) if room != rid]:
            return k
    return (len(cells) - 1) // 2


def door_local(layout, rid, side):
    door = v32.mul(v32.mul(side_normal(side), GRID_SIZE), 0.5)
    if rid not in layout.rects.sizes:
        return door
    stretches = len(map_layout.edge_cells(layout, rid, side))
    along = ((way_stretch(layout, rid, side) + 0.5) / stretches - 0.5) * GRID_SIZE
    return v32.add(door, v32.v3(0.0, 0.0, -along) if side % 2 == 0 else v32.v3(along, 0.0, 0.0))


def footprint_holds(record, at):
    centre = record.get("footprint_centre", (math.inf, math.inf, math.inf))
    fit = record.get("front_fit")
    size = v32.mul(tuple(fit["size"]), GRID_SIZE) if isinstance(fit, dict) and "size" in fit else (0.0, 0.0)
    if not (abs(at[0] - centre[0]) <= size[0] * 0.5 and abs(at[2] - centre[2]) <= size[1] * 0.5 and abs(at[1] - centre[1]) < LEVEL_HEIGHT * 0.5):
        return False
    if "cells" not in record:
        return True
    column = (math.floor(at[0] / GRID_SIZE + 0.5), math.floor(-at[2] / GRID_SIZE + 0.5))
    return any(cell[0] == column[0] and cell[1] == column[1] for cell in record["cells"])


def stands_at(layout, frame, level, at, except_, masses):
    cell = Vector3i(math.floor(at[0] / GRID_SIZE + 0.5), math.floor(-at[2] / GRID_SIZE + 0.5), level)
    point = v32.v2(at[0] / GRID_SIZE, -at[2] / GRID_SIZE)
    for room in map_layout.rooms_at(layout, frame, cell):
        if str(room) not in except_ and not map_layout.deathtrap(layout, str(room)) \
                and v32.has_point(v32.grow(rect_in(layout, str(room), frame), FRONT_CLEAR), point):
            return True
    if cell in masses:
        return True
    for space in map_layout.spaces_over(layout, frame, cell):
        record = layout.frames.spaces[space]
        if record["display"] == "miniature":
            local = v32.transform_xform(v32.transform_affine_inverse(tuple(record["transform"])), at)
            if stands_at(layout, space, godot_round(local[1] / LEVEL_HEIGHT), local, except_, map_layout.holes(layout, space)):
                return True
        elif footprint_holds(record, at) and str(map_layout.front_way(layout, space).get("to", "")) not in except_:
            return True
    return False


def clear_between(layout, frame, level, start, end, aside, except_):
    count = math.ceil(v32.length(flat(v32.sub(end, start), False)) / WALK_SAMPLE)
    masses = map_layout.holes(layout, frame)
    for i in range(1, count):
        at = v32.add(v32.lerp(start, end, float(i) / count), aside)
        if stands_at(layout, frame, level, at, except_, masses):
            return False
    return True


def drawn_across(layout, origin, target, side):
    shown = map_layout.frame_of(layout, origin)
    if shown != map_layout.WORLD:
        raise map_layout.Unported("RectIndex.room_transform of a room drawn in a space")
    here = room_transform(layout, origin)
    there = room_transform(layout, target)
    arrive = (side + 2) % 4
    leave = v32.transform_xform(here, door_local(layout, origin, side))
    enter = v32.transform_xform(there, door_local(layout, target, arrive))
    if abs(enter[1] - leave[1]) > WALK_RISE:
        return False
    out = flat(v32.basis_xform(here[:9], side_normal(side)))
    if v32.dot(flat(v32.basis_xform(there[:9], side_normal(arrive))), v32.neg(out)) < WALK_FACING:
        return False
    gap = flat(v32.sub(enter, leave), False)
    if v32.length(gap) > WALK_REACH + 0.01:
        return False
    on_floor = v32.transform_xform(v32.transform_affine_inverse(here), enter)
    within = abs(on_floor[0]) <= GRID_SIZE * 0.5 + 0.01 and abs(on_floor[2]) <= GRID_SIZE * 0.5 + 0.01
    if v32.dot(gap, out) < -0.01 and not within:
        return False
    level = map_layout.cell_of(layout, origin)[2]
    except_ = [origin, target]
    return clear_between(layout, shown, level, leave, enter, v32.mul(out, WALK_ASIDE), except_) \
        or clear_between(layout, shown, level, leave, enter, v32.mul(v32.neg(out), WALK_ASIDE), except_)


def leave(cells, rid, under):
    for cell in under:
        if cell not in cells or rid not in cells[cell]:
            continue
        left = [room for room in cells[cell] if str(room) != rid]
        if not left:
            del cells[cell]
        else:
            cells[cell] = left
