from __future__ import annotations

import math

from bake.layout_py.godot_values import Rect2, Vector2, Vector3i
from bake.shared import vec32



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


def rect(x, y, w, h):
    return Rect2(vec32.r(x), vec32.r(y), vec32.r(w), vec32.r(h))


def end(of):
    return Vector2(*vec32.end(of))


def center(of):
    return Vector2(*vec32.center(of))


def rects_overlap(a, b):
    a_end, b_end = end(a), end(b)
    return min(a_end.x, b_end.x) - max(a.x, b.x) > RECT_EPSILON and min(a_end.y, b_end.y) - max(a.y, b.y) > RECT_EPSILON


def cell_rect(cell):
    return rect(cell.x - 0.5, cell.y - 0.5, 1.0, 1.0)


def cell_at(point, storey):
    return Vector3i(math.floor(point.x + 0.5), math.floor(point.y + 0.5), storey)


def rect_cells(of, storey):
    of_end = end(of)
    cells = []
    for y in range(math.floor(of.y + 0.5 + RECT_EPSILON), math.ceil(of_end.y + 0.5 - RECT_EPSILON)):
        for x in range(math.floor(of.x + 0.5 + RECT_EPSILON), math.ceil(of_end.x + 0.5 - RECT_EPSILON)):
            cells.append(Vector3i(x, y, storey))
    if not cells:
        cells.append(cell_at(center(of), storey))
    return cells


def side_strip(of, side):
    if side == 0:
        return rect(of.x - BESIDE_GAP, of.y, BESIDE_GAP, of.h)
    if side == 1:
        return rect(of.x, end(of).y, of.w, BESIDE_GAP)
    if side == 2:
        return rect(end(of).x, of.y, BESIDE_GAP, of.h)
    return rect(of.x, of.y - BESIDE_GAP, of.w, BESIDE_GAP)


def overlap_along(of, other, side):
    of_end, other_end = end(of), end(other)
    if side % 2 == 0:
        return Vector2(vec32.r(max(of.y, other.y)), vec32.r(min(of_end.y, other_end.y)))
    return Vector2(vec32.r(max(of.x, other.x)), vec32.r(min(of_end.x, other_end.x)))


def stands_across(of, other, side):
    if not vec32.intersects(other, side_strip(of, side)):
        return False
    along = overlap_along(of, other, side)
    shorter = min(of.h, other.h) if side % 2 == 0 else min(of.w, other.w)
    return along.y - along.x >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


def leave(cells, rid, under):
    for cell in under:
        if cell not in cells or rid not in cells[cell]:
            continue
        left = [room for room in cells[cell] if str(room) != rid]
        if not left:
            del cells[cell]
        else:
            cells[cell] = left
