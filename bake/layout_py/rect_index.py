from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py.godot_values import Rect2, Vector2, Vector3, Vector3i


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
SIZE = 16.0
LEVEL_HEIGHT = 4.6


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
    return min(a_end[0], b_end[0]) - max(a.x, b.x) > RECT_EPSILON and min(a_end[1], b_end[1]) - max(a.y, b.y) > RECT_EPSILON


def cell_rect(cell):
    return Rect2(gm.r(cell[0] - 0.5), gm.r(cell[1] - 0.5), 1.0, 1.0)


def cell_at(point, storey):
    return Vector3i(gm.floori(point[0] + 0.5), gm.floori(point[1] + 0.5), storey)


def rect_cells(rect, storey):
    end = gm.rect_end(rect)
    cells = [Vector3i(x, y, storey)
             for y in range(gm.floori(rect.y + 0.5 + RECT_EPSILON), gm.ceili(end[1] + 0.5 - RECT_EPSILON))
             for x in range(gm.floori(rect.x + 0.5 + RECT_EPSILON), gm.ceili(end[0] + 0.5 - RECT_EPSILON))]
    if not cells:
        cells.append(cell_at(gm.rect_center(rect), storey))
    return cells


def side_strip(rect, side):
    end = gm.rect_end(rect)
    if side == 0:
        return gm.rect2((rect.x - BESIDE_GAP, rect.y), (BESIDE_GAP, rect.h))
    if side == 1:
        return gm.rect2((rect.x, end[1]), (rect.w, BESIDE_GAP))
    if side == 2:
        return gm.rect2((end[0], rect.y), (BESIDE_GAP, rect.h))
    return gm.rect2((rect.x, rect.y - BESIDE_GAP), (rect.w, BESIDE_GAP))


def overlap_along(rect, other, side):
    rect_end, other_end = gm.rect_end(rect), gm.rect_end(other)
    if side % 2 == 0:
        return Vector2(max(rect.y, other.y), min(rect_end[1], other_end[1]))
    return Vector2(max(rect.x, other.x), min(rect_end[0], other_end[0]))


def stands_across(rect, other, side):
    if not gm.rect_intersects(other, side_strip(rect, side)):
        return False
    along = overlap_along(rect, other, side)
    shorter = min(rect.h, other.h) if side % 2 == 0 else min(rect.w, other.w)
    return along[1] - along[0] >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


def same_band(a, b):
    return abs(a - b) < LEVEL_HEIGHT * 0.5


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
    return Vector3(gm.r(cell[0] * SIZE), gm.r(cell[2] * LEVEL_HEIGHT), gm.r(-cell[1] * SIZE))


def frame_in(layout, frame, outer):
    from bake.layout_py import map_layout
    placed = gm.IDENTITY
    up = frame
    steps = 0
    spaces = layout.frames.spaces
    while up != outer and up in spaces and steps < 64:
        placed = gm.transform_mul(spaces[up]["transform"], placed)
        up = spaces[up]["parent"]
        steps += 1
    if up == outer:
        return placed
    return gm.transform_mul(gm.transform_affine_inverse(map_layout.chain_of(layout, outer)), map_layout.chain_of(layout, frame))


def joined(layout, a, b):
    from bake.layout_py import map_layout
    for direction in map_layout.HORIZONTAL + map_layout.VERTICAL:
        if b in map_layout.of_room(layout, a, direction) or a in map_layout.of_room(layout, b, direction):
            return True
    return False
