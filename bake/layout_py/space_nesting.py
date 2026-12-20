"""SpaceNesting (tools/found_gd/layout/space_nesting.gd): the cells a space's footprint claims in its parent, the cells it touches, the depth of
a space and the warning of rooms crowded into one cell."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index
from bake.layout_py.godot_values import Rect2, Vector2, Vector3i


def touch(layout, frame, cell, id):
    touching = layout.claimed.touching
    if frame not in touching:
        touching[frame] = {}
    there = touching[frame]
    if cell not in there:
        there[cell] = []
    if id not in there[cell]:
        there[cell].append(id)


def warn_shared_cells(layout, frame, cells):
    under = layout.land.under
    decks = layout.land.decks
    for cell, there in cells.items():
        if len(there) < 2:
            continue
        standing = []
        for room in there:
            id = str(room)
            if id in under and str(under[id][0]) in there:
                continue
            crowded = False
            for other in there:
                other = str(other)
                under_deck = id in decks or other in decks or "bridge" in ml.room_name(layout, id).lower() \
                    or "bridge" in ml.room_name(layout, other).lower() or ml.is_bridge(layout, id) or ml.is_bridge(layout, other)
                crowded = crowded or (other != id and not under_deck
                                      and rect_index.rects_overlap(ml.rect_of(layout, id), ml.rect_of(layout, other)))
            if not crowded:
                continue
            name = ml.room_name(layout, id)
            if name not in standing:
                standing.append(name)
        if len(standing) >= 2:
            layout.warnings.append("%s has %d rooms in one cell, %s: %s" % (
                "The world" if frame == ml.WORLD else "Space %s" % frame, len(standing), gm.text(cell), ", ".join(standing)))


def depth_of(layout, id):
    depth = 0
    up = id
    spaces = layout.frames.spaces
    while up in spaces and depth < 64:
        up = spaces[up]["parent"]
        depth += 1
    return depth


def claim(layout, frame, id, centre, half, level):
    claimed = layout.claimed
    if frame not in claimed.cells:
        claimed.cells[frame] = {}
    if frame not in claimed.rects:
        claimed.rects[frame] = []
    rect = gm.rect2(gm.sub2(centre, half), gm.mul2(half, 2.0))
    claimed.rects[frame].append({"space": id, "rect": rect, "level": level})
    covered_claims = {}
    cells = claimed.cells[frame]
    for y in range(gm.floori(centre[1] - half[1] + 0.5), gm.ceili(centre[1] + half[1] - 0.5) + 1):
        for x in range(gm.floori(centre[0] - half[0] + 0.5), gm.ceili(centre[0] + half[0] - 0.5) + 1):
            cell = Vector3i(x, y, level)
            before = cells.get(cell)
            if before is not None and str(before) != id and footprints_overlap(layout, str(before), cell, rect):
                covered_claims.setdefault(str(before), []).append(cell)
            cells[cell] = id
            touch(layout, frame, cell, id)
    return covered_claims


def footprints_overlap(layout, other, cell, rect):
    square = gm.rect2((cell[0] - 0.5, cell[1] - 0.5), gm.ONE2)
    theirs = square
    record = layout.frames.spaces.get(other, {})
    if "cells" not in record and str(record.get("front", {}).get("room", "")) in layout.rooms:
        fit = record["front_fit"]
        half = gm.mul2(fit["size"], 0.5)
        theirs = gm.rect2(gm.sub2(fit["at"], half), gm.mul2(half, 2.0))
    shared = gm.rect_intersection(gm.rect_intersection(rect, theirs), square)
    return gm.rect_area(shared) > 0.001


def space_ids(layout):
    return sorted(str(space) for space in layout.frames.spaces)


def members_of(layout, frame):
    return [str(room) for room in ml.space(layout, frame).get("members", [])]


def floor_in_frame(layout, id, space):
    return rect_index.room_transform(layout, id, space, gm.ZERO3I)[10]


def is_ship(layout, id):
    return str(ml.space(layout, id).get("icon", "")) == "ship"


def is_wreck(layout, id):
    return is_ship(layout, id) and str(ml.space(layout, id).get("kind", "")) == "wreck"


def house_apart(layout, space):
    record = layout.frames.spaces.get(space)
    return isinstance(record, dict) and bool(record.get("entry", {}).get("house_apart", False))


def one_roof(layout, space):
    record = layout.frames.spaces.get(space)
    return isinstance(record, dict) and bool(record.get("entry", {}).get("one_roof", False))


def hole_key(cell):
    return "hole:%d:%d:%d" % (cell[0], cell[1], cell[2])


def nested_in(layout, frame):
    claimed = layout.claimed
    if claimed.nested_version != layout.version or claimed.nested_count != len(layout.frames.spaces):
        index = {}
        for space in space_ids(layout):
            parent = str(layout.frames.spaces[space].get("parent", ""))
            index.setdefault(parent, []).append(space)
        ml.put(claimed, "nested", index)
        ml.put(claimed, "nested_version", layout.version)
        ml.put(claimed, "nested_count", len(layout.frames.spaces))
    return claimed.nested.get(frame, [])
