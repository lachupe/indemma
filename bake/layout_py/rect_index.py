from __future__ import annotations

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout
from bake.layout_py.godot_values import Vector3i
from bake.room_rules.side_records.geometry import line_hash
from bake.shared import vec32 as v32
from bake.layout_py.godot_values import Rect2, Vector2, Vector3, Vector3i
from bake.shared import grid


def delving(record):
    skies = record.get("found", {}).get("skies", {})
    rock = int(skies.get("underground", 0))
    total = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
    if total > 0:
        return rock * 2 > total
    return str(record.get("kind", "")) in ("cave", "mine")

RECT_EPSILON = 0.001
BESIDE_GAP = 0.02
BESIDE_OVERLAP = 0.25


def authored_rect(layout, id):
    from bake.layout_py import map_layout
    authored_table = layout.rects.authored
    if id not in authored_table:
        return map_layout.rect_of(layout, id)
    authored = authored_table[id]
    cell = authored["cell"]
    centre = authored["centre"] if isinstance(authored["centre"], Vector2) else Vector2(float(cell[0]), float(cell[1]))
    size = authored["size"] if isinstance(authored["size"], Vector2) else gm.ONE2
    return gm.rect2(gm.sub2(centre, gm.mul2(size, 0.5)), size)


def authored_cell(layout, id):
    from bake.layout_py import map_layout
    if id in layout.rects.authored:
        return layout.rects.authored[id]["cell"]
    return map_layout.cell_of(layout, id)


def centre_cell(centre, storey):
    return Vector3i(gm.ceili(centre[0] - 0.5 - RECT_EPSILON), gm.ceili(centre[1] - 0.5 - RECT_EPSILON), storey)


def rects_overlap(a, b):
    a_end, b_end = gm.rect_end(a), gm.rect_end(b)
    return min(a_end[0], b_end[0]) - max(a[0], b[0]) > RECT_EPSILON and min(a_end[1], b_end[1]) - max(a[1], b[1]) > RECT_EPSILON


def smaller_inside(inner, outer):
    inner_end, outer_end = gm.rect_end(inner), gm.rect_end(outer)
    return inner[0] >= outer[0] - RECT_EPSILON and inner[1] >= outer[1] - RECT_EPSILON \
        and inner_end[0] <= outer_end[0] + RECT_EPSILON and inner_end[1] <= outer_end[1] + RECT_EPSILON \
        and gm.rect_area(inner) < gm.rect_area(outer) - RECT_EPSILON


def cell_rect(cell):
    return Rect2(gm.r(cell[0] - 0.5), gm.r(cell[1] - 0.5), 1.0, 1.0)


def cell_at(point, storey):
    return Vector3i(gm.floori(point[0] + 0.5), gm.floori(point[1] + 0.5), storey)


def rect_cells(rect, storey):
    end = gm.rect_end(rect)
    cells = [Vector3i(x, y, storey)
             for y in range(gm.floori(rect[1] + 0.5 + RECT_EPSILON), gm.ceili(end[1] + 0.5 - RECT_EPSILON))
             for x in range(gm.floori(rect[0] + 0.5 + RECT_EPSILON), gm.ceili(end[0] + 0.5 - RECT_EPSILON))]
    if not cells:
        cells.append(cell_at(gm.rect_center(rect), storey))
    return cells


def side_strip(rect, side):
    end = gm.rect_end(rect)
    if side == 0:
        return gm.rect2((rect[0] - BESIDE_GAP, rect[1]), (BESIDE_GAP, rect[3]))
    if side == 1:
        return gm.rect2((rect[0], end[1]), (rect[2], BESIDE_GAP))
    if side == 2:
        return gm.rect2((end[0], rect[1]), (BESIDE_GAP, rect[3]))
    return gm.rect2((rect[0], rect[1] - BESIDE_GAP), (rect[2], BESIDE_GAP))


def overlap_along(rect, other, side):
    rect_end, other_end = gm.rect_end(rect), gm.rect_end(other)
    if side % 2 == 0:
        return Vector2(max(rect[1], other[1]), min(rect_end[1], other_end[1]))
    return Vector2(max(rect[0], other[0]), min(rect_end[0], other_end[0]))


def stands_across(rect, other, side):
    if not gm.rect_intersects(other, side_strip(rect, side)):
        return False
    along = overlap_along(rect, other, side)
    shorter = min(rect[3], other[3]) if side % 2 == 0 else min(rect[2], other[2])
    return along[1] - along[0] >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


def same_band(a, b):
    return abs(a - b) < grid.LEVEL_HEIGHT * 0.5


def enter(cells, id, under):
    for cell in under:
        there = cells.get(cell, ())
        if id in there:
            continue
        more = list(there)
        more.append(id)
        cells[cell] = more


def leave(cells, id, under):
    for cell in under:
        there = cells.get(cell)
        if there is None or id not in there:
            continue
        left = [room for room in there if str(room) != id]
        if not left:
            del cells[cell]
        else:
            cells[cell] = left


def units(cell):
    return Vector3(gm.r(cell[0] * grid.CELL_UNITS), gm.r(cell[2] * grid.LEVEL_HEIGHT), gm.r(-cell[1] * grid.CELL_UNITS))


def frame_in(layout, frame, outer):
    return frame_placed(map_layout.Reads(layout), frame, outer)


def frame_placed(reads, frame, outer):
    placed = gm.IDENTITY
    up = frame
    steps = 0
    while up != outer and steps < 64:
        held = reads.frame_placing(up)
        if held is None:
            break
        placed = gm.transform_mul(held[0], placed)
        up = held[1]
        steps += 1
    if up == outer:
        return placed
    return gm.transform_mul(gm.transform_affine_inverse(reads.chain_of(outer)), reads.chain_of(frame))


def joined(layout, a, b):
    from bake.layout_py import map_layout
    for direction in map_layout.HORIZONTAL + map_layout.VERTICAL:
        if b in map_layout.of_room(layout, a, direction) or a in map_layout.of_room(layout, b, direction):
            return True
    return False

WALK_REACH = grid.CELL_UNITS
WALK_FACING = 0.7
WALK_SAMPLE = 1.0
WALK_ASIDE = 0.25
WALK_RISE = 2.0 * grid.LEVEL_HEIGHT
FRONT_CLEAR = 0.0001


def pick_room(layout, point, frame, storey, prefer=""):
    first = ""
    for room in map_layout.index_of(layout, frame).get(cell_at(point, storey), map_layout.NOBODY):
        if not gm.rect_has_point(gm.rect_grow(rect_in(layout, room, frame), 0.0001), point):
            continue
        if room == prefer:
            return prefer
        if not first:
            first = room
    return first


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
    return basis_of(map_layout.dims_of(layout, rid), relief_scale(layout, rid))


def basis_of(dims, scale):
    size = v32.mul(dims, scale)
    return v32.IDENTITY if size == (1.0, 1.0) else v32.basis_scale((size[0], 1.0, size[1]))


def size_offset(layout, rid):
    return offset_of(layout.rects.centres.get(rid), map_layout.cell_of(layout, rid))


def offset_of(centre, cell):
    if centre is None:
        return (0.0, 0.0, 0.0)
    return v32.v3((centre[0] - cell[0]) * grid.CELL_UNITS, 0.0, -(centre[1] - cell[1]) * grid.CELL_UNITS)


def open_lift(layout, rid):
    lifts = layout.lifted.lifts
    return lifts.get(rid, 0.0) if lifts and map_layout.in_open_space(layout, rid) else 0.0


def room_transform(layout, rid, active="", origin=gm.ZERO3I):
    return placed(map_layout.Reads(layout), rid, active, origin)


def placed(reads, rid, active="", origin=gm.ZERO3I):
    frame = reads.frame_of(rid)
    cell = reads.cell_of(rid)
    basis = basis_of(reads.dims_of(rid), reads.relief_scale(rid))
    offset = offset_of(reads.centre(rid), cell)
    if frame == active:
        step = gm.sub3i(cell, origin)
        return gm.transform(basis, gm.add3(gm.v3(step[0] * grid.CELL_UNITS, step[2] * grid.LEVEL_HEIGHT + reads.room_floor(rid),
                                                 -step[1] * grid.CELL_UNITS), offset))
    shift = gm.transform(gm.IDENTITY_BASIS, gm.mul3(units(origin), -1.0))
    own = gm.transform(basis, gm.add3(gm.add3(units(cell), offset), gm.mul3(gm.UP, reads.open_lift(rid))))
    return gm.transform_mul(gm.transform_mul(shift, frame_placed(reads, frame, active)), own)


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
    return gm.idiv(len(cells) - 1, 2)


def door_local(layout, rid, side):
    door = v32.mul(v32.mul(side_normal(side), grid.CELL_UNITS), 0.5)
    if rid not in layout.rects.sizes:
        return door
    stretches = len(map_layout.edge_cells(layout, rid, side))
    along = ((way_stretch(layout, rid, side) + 0.5) / stretches - 0.5) * grid.CELL_UNITS
    return v32.add(door, v32.v3(0.0, 0.0, -along) if side % 2 == 0 else v32.v3(along, 0.0, 0.0))


def footprint_holds(record, at):
    centre = record.get("footprint_centre", (math.inf, math.inf, math.inf))
    fit = record.get("front_fit")
    size = v32.mul(tuple(fit["size"]), grid.CELL_UNITS) if isinstance(fit, dict) and "size" in fit else (0.0, 0.0)
    if not (abs(at[0] - centre[0]) <= size[0] * 0.5 and abs(at[2] - centre[2]) <= size[1] * 0.5 and abs(at[1] - centre[1]) < grid.LEVEL_HEIGHT * 0.5):
        return False
    if "cells" not in record:
        return True
    column = (math.floor(at[0] / grid.CELL_UNITS + 0.5), math.floor(-at[2] / grid.CELL_UNITS + 0.5))
    return any(cell[0] == column[0] and cell[1] == column[1] for cell in record["cells"])


def stands_at(layout, frame, level, at, except_, masses):
    cell = Vector3i(math.floor(at[0] / grid.CELL_UNITS + 0.5), math.floor(-at[2] / grid.CELL_UNITS + 0.5), level)
    point = v32.v2(at[0] / grid.CELL_UNITS, -at[2] / grid.CELL_UNITS)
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
            if stands_at(layout, space, gm.roundi(local[1] / grid.LEVEL_HEIGHT), local, except_, map_layout.holes(layout, space)):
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
    here = room_transform(layout, origin, shown)
    there = room_transform(layout, target, shown)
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
    within = abs(on_floor[0]) <= grid.CELL_UNITS * 0.5 + 0.01 and abs(on_floor[2]) <= grid.CELL_UNITS * 0.5 + 0.01
    if v32.dot(gap, out) < -0.01 and not within:
        return False
    level = map_layout.cell_of(layout, origin)[2]
    except_ = [origin, target]
    return clear_between(layout, shown, level, leave, enter, v32.mul(out, WALK_ASIDE), except_) \
        or clear_between(layout, shown, level, leave, enter, v32.mul(v32.neg(out), WALK_ASIDE), except_)



def near_point(layout, point, radius, frame, storey):
    found = []
    index = map_layout.index_of(layout, frame)
    if not index:
        return found
    middle = cell_at(point, storey)
    reach = gm.mul2(gm.ONE2, radius)
    box = gm.rect2(gm.sub2(point, reach), gm.mul2(reach, 2.0))
    rings = gm.ceili(radius + 0.5)
    for ring in range(rings + 1):
        for y in range(-ring, ring + 1):
            for x in range(-ring, ring + 1):
                if max(abs(x), abs(y)) != ring:
                    continue
                for room in index.get(Vector3i(middle[0] + x, middle[1] + y, middle[2]), ()):
                    if room not in found and gm.rect_intersects(map_layout.rect_of(layout, room), box):
                        found.append(room)
    return found


def below(layout, id):
    if not layout.frames.frame_of and not layout.places.local:
        p = layout.rooms[id]["map_position_enu"]
        return layout.cells.get(Vector3i(int(p[0]), int(p[1]), int(p[2]) - 1), [])
    if id in layout.rects.realised:
        return stacked_on(layout, id, -1)
    cell = map_layout.cell_of(layout, id)
    return map_layout.rooms_at(layout, map_layout.frame_of(layout, id), Vector3i(cell[0], cell[1], cell[2] - 1))


def stacked_on(layout, id, step):
    found = []
    space = map_layout.space_of(layout, id)
    storey = int(layout.lifted.subs.get(id, 0)) + step
    for other in map_layout.taken_by(layout, map_layout.rect_of(layout, id), map_layout.frame_of(layout, id), map_layout.storey_of(layout, id), [id]):
        if map_layout.space_of(layout, other) == space and int(layout.lifted.subs.get(other, 0)) == storey:
            found.append(other)
    return found
