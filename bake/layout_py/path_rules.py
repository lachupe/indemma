"""Trodden paths (PathRules.find_all, PathRecord, MapLayout.register_paths): which exits are drawn as a course over free cells, found on
the layout state a boundary dump holds. A record is a GodotObject as the dump holds it; the record of a pair is one object under both
exit keys. Rect and vector maths are float32 (bake.ways.vec32); the offsets of crossings are RectIndex.line_hash, the one owner."""
from __future__ import annotations

import math

from bake.layout_py import overlay_reads, rule_views
from bake.layout_py.godot_values import GodotObject, Vector2i, Vector3i
from bake.layout_py.layout_reads import LayoutReads, OFFSETS, SIDES, Unported, WORLD, cell_rect, expand_to, rects_overlap, same_band_by
from bake.room_rules.side_records.geometry import line_hash
from bake.ways import vec32 as v32

MOST_FREE = 3
PIVOT_BARRED = ("WATER", "RAPIDS", "SHALLOW", "UNDERWATER", "CITY", "INDOORS")
BUILT_TERRAIN = ("CITY", "INDOORS")
SHEER = 0.6
GENTLE = 0.16
GRID_SIZE = 16.0
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north"}
X, W, K, UNDER = "X", "W", "K", "UNDER"
NO_PIVOT = ""
OPEN_SKY = "open"
NOT_FOUND = object()


def cell2(x, y):
    return Vector2i(int(x), int(y))


def plus(a, b):
    return Vector2i(a[0] + b[0], a[1] + b[1])


def minus(a, b):
    return Vector2i(a[0] - b[0], a[1] - b[1])


def times(a, k):
    return Vector2i(a[0] * k, a[1] * k)


def negated(a):
    return Vector2i(-a[0], -a[1])


def signi(value):
    return (value > 0) - (value < 0)


def side_of(step):
    for side in range(4):
        if OFFSETS[side][0] == step[0] and OFFSETS[side][1] == step[1]:
            return side
    return -1


def crossing_offset(cell, side, storey):
    column = cell[0] + (1 if side == 2 else 0)
    row = cell[1] + (1 if side == 1 else 0)
    return line_hash(side % 2, column, row, storey) - 0.5


def climbable(rise, free):
    return abs(rise) <= SHEER * GRID_SIZE * float(max(free, 1))


def own_exits(a, direction, b):
    return {a + "|" + direction: True, b + "|" + OPPOSITE[direction]: True}


def way_back(catalogue, origin, direction, target):
    entry = catalogue.rooms[origin]["exits"].get(direction, {})
    flags = entry.get("flags", [])
    if "EXIT" not in flags or "FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags:
        return False
    return target in entry.get("outgoing", [])


class Context:
    def __init__(self, layout, catalogue, overlay):
        self.layout = layout
        self.reads = LayoutReads(layout)
        self.catalogue = catalogue
        self.over = overlay_reads.OverlayReads(overlay, self.reads)
        self.view, self.sky, self.mazes = rule_views.sky_and_maze(catalogue, overlay, self.reads)
        self.holes = {cell: True for cell in self.reads.holes(WORLD)}
        self.claims = {}
        for claim in layout.claimed.rects.get(WORLD, []):
            self.claims.setdefault(int(claim["level"]), []).append(claim["rect"])
        self.free, self.covered, self.bridges = {}, {}, {}

    def targets(self, rid, direction):
        return self.view.targets(rid, direction)


def find_all(layout, catalogue, overlay, surface=None):
    if surface is not None:
        raise Unported("a land surface in the path rules")
    ctx = Context(layout, catalogue, overlay)
    reads = ctx.reads
    found = {}
    rooms = catalogue.rooms
    for rid, room in rooms.items():
        exits = room["exits"]
        if not exits or reads.frame_of(rid) != WORLD:
            continue
        here = reads.cell_of(rid)
        unit = unit_room(reads, rid, here)
        for side in range(4):
            direction = SIDES[side]
            entry = exits.get(direction)
            if entry is None:
                continue
            flags = entry.get("flags", [])
            if "EXIT" not in flags or "RANDOM" in flags or "SPECIAL" in flags:
                continue
            for target in entry.get("outgoing", []):
                to = str(target)
                if to == rid or to not in rooms:
                    continue
                if unit:
                    there = reads.cell_of(to)
                    if tuple(a - b for a, b in zip(there, here)) == tuple(OFFSETS[side]) and unit_room(reads, to, there) and reads.same_band(rid, to):
                        continue
                key = rid + "|" + direction
                if key in found and not found[key].steep:
                    break
                made = classify(ctx, rid, direction, to)
                if not isinstance(made, GodotObject):
                    continue
                if key in found and not made.steep:
                    del found[key]
                if key not in found:
                    found[key] = made
                back = to + "|" + OPPOSITE[direction]
                if way_back(catalogue, to, OPPOSITE[direction], rid) and (back not in found or (found[back].steep and not made.steep)):
                    found[back] = made
                if not made.steep:
                    break
        for direction in ("up", "down"):
            entry = exits.get(direction)
            if entry is None:
                continue
            flags = entry.get("flags", [])
            if "EXIT" not in flags or "RANDOM" in flags or "SPECIAL" in flags:
                continue
            key = rid + "|" + direction
            for target in entry.get("outgoing", []):
                to = str(target)
                if key in found or to == rid or to not in rooms:
                    continue
                made = sideways_climb(ctx, rid, direction, to)
                if not isinstance(made, GodotObject):
                    continue
                found[key] = made
                opposite = "down" if direction == "up" else "up"
                back = to + "|" + opposite
                if way_back(catalogue, to, opposite, rid) and back not in found:
                    found[back] = made
    set_paths(layout, found)
    return found


def set_paths(layout, found):
    layout.props["paths"] = found
    path_rooms = layout.props.get("_path_rooms")
    if path_rooms:
        path_rooms.clear()
    register_paths(layout)


def register_paths(layout):
    land = layout.land
    land.under_paths.clear()
    land.river_cells.clear()
    reads = LayoutReads(layout)
    for record in layout.paths.values():
        if not record.river:
            continue
        if record.kind == UNDER:
            if record.pivot and not reads.river_under(record.pivot):
                land.under_paths[record.pivot] = [record.props["from"], record.to]
        elif record.kind == W and record.props["from"] in layout.rooms:
            storey = reads.cell_of(record.props["from"])[2]
            for cell in record.cells:
                land.river_cells[Vector3i(cell[0], cell[1], storey)] = record.props["from"]


def unit_room(reads, rid, cell):
    sizes, centres = reads.rects.sizes, reads.rects.centres
    if rid in sizes and tuple(sizes[rid]) != (1.0, 1.0):
        return False
    return rid not in centres or tuple(centres[rid]) == (float(cell[0]), float(cell[1]))


def ordinary_step(reads, a, b, side):
    here, there = reads.cell_of(a), reads.cell_of(b)
    return tuple(p - q for p, q in zip(there, here)) == tuple(OFFSETS[side]) and unit_room(reads, a, here) and unit_room(reads, b, there) \
        and reads.same_band(a, b)


def classify(ctx, a, direction, b):
    reads = ctx.reads
    side = SIDES.index(direction) if direction in SIDES else -1
    if side < 0:
        return "frame"
    if reads.frame_of(a) != WORLD or reads.frame_of(b) != WORLD:
        return "frame"
    if ordinary_step(reads, a, b, side) or reads.adjacent(a, b, side):
        return "step"
    if ctx.mazes.is_maze(a) or ctx.mazes.is_maze(b):
        return "maze"
    if reads.deathtrap(a) or reads.deathtrap(b):
        return "death"
    if reads.storey_of(a) != reads.storey_of(b) or not reads.same_band(a, b) or not same_band_by(reads.raise_of(a), reads.raise_of(b)):
        return "storey"
    if under_cover(ctx, a) or under_cover(ctx, b):
        return "cover"
    storey = reads.storey_of(a)
    cell_a, cell_b = reads.cell_of(a), reads.cell_of(b)
    here, there = cell2(cell_a[0], cell_a[1]), cell2(cell_b[0], cell_b[1])
    g = cell2(OFFSETS[side][0], OFFSETS[side][1])
    delta = minus(there, here)
    rise = reads.room_floor(b) - reads.room_floor(a)
    step = plus(here, g)
    if reads.water(a) and reads.water(b) and delta == times(g, 2):
        bridge = bridge_at(ctx, step, storey)
        if bridge:
            return record(ctx, UNDER, a, direction, b, [], bridge, [here, step, there], rise, True)
    manhattan = abs(delta[0]) + abs(delta[1])
    if manhattan == 1 and delta != negated(g):
        if not cell_free(ctx, step, storey):
            return "X-S"
        beyond = plus(step, delta)
        if cell_free(ctx, beyond, storey):
            return record(ctx, X, a, direction, b, [step, beyond], NO_PIVOT, [here, step, beyond, there], rise, False, not climbable(rise, 2))
        open_id = open_room(ctx, beyond, storey, [side_of(negated(delta)), side_of(negated(g))], own_exits(a, direction, b))
        if not open_id:
            return "X-D"
        return record(ctx, X, a, direction, b, [step], open_id, [here, step, beyond, there], rise, False, not climbable(rise, 1))
    if abs(delta[0]) == 1 and abs(delta[1]) == 1:
        aside = minus(delta, g)
        if abs(aside[0]) + abs(aside[1]) != 1:
            return "behind"
        if cell_free(ctx, step, storey):
            return record(ctx, W, a, direction, b, [step], NO_PIVOT, [here, step, there], rise, both_water(ctx, a, b), not climbable(rise, 1))
        pivot = open_room(ctx, step, storey, [side_of(negated(g)), side_of(aside)], own_exits(a, direction, b))
        if not pivot:
            return "K-S"
        first = reads.room_floor(pivot) - reads.room_floor(a)
        second = reads.room_floor(b) - reads.room_floor(pivot)
        return record(ctx, K, a, direction, b, [], pivot, [here, step, there], rise, False,
                      abs(first) > GENTLE * GRID_SIZE or abs(second) > GENTLE * GRID_SIZE)
    course = said_cells(ctx, a, direction, here, there, storey)
    if not course:
        if not cell_free(ctx, step, storey):
            return "W-S"
        course = search(ctx, here, g, there, storey)
    if not course:
        return "W"
    through = [here] + list(course) + [there]
    return record(ctx, W, a, direction, b, course, NO_PIVOT, through, rise, both_water(ctx, a, b), not climbable(rise, len(course)))


def record(ctx, kind, a, direction, b, cells, pivot, through, rise, river, steep=False):
    reads = ctx.reads
    crossings = []
    storey = reads.storey_of(a)
    straight = said_straight(ctx, a, direction, b)
    for index in range(len(through) - 1):
        crossed = side_of(minus(through[index + 1], through[index]))
        crossings.append(GodotObject("", {"cell": through[index], "side": crossed,
                                          "offset": 0.0 if straight else crossing_offset(through[index], crossed, storey)}))
    made = GodotObject("PathRecord", {"kind": kind, "from": a, "to": b, "dir": direction, "cells": list(cells), "pivot": pivot,
                                      "crossings": crossings, "enter_side": side_of(minus(through[-2], through[-1])), "rise": rise,
                                      "river": river, "steep": steep, "climb": {}})
    if steep:
        made.props["climb"] = climb_of(ctx, made, through)
    return made


def sideways_climb(ctx, a, direction, b):
    reads = ctx.reads
    if reads.frame_of(a) != WORLD or reads.frame_of(b) != WORLD:
        return "frame"
    cell_a, cell_b = reads.cell_of(a), reads.cell_of(b)
    offset = tuple(p - q for p, q in zip(cell_b, cell_a))
    aside = max(abs(offset[0]), abs(offset[1]))
    if offset[2] != 0 or reads.storey_of(a) != reads.storey_of(b) or not reads.same_band(a, b):
        return "storey"
    if aside > MOST_FREE or abs(offset[0]) + abs(offset[1]) <= 1:
        return "step"
    if ground_ways_applies(reads, a, b):
        return "ground"
    if ctx.mazes.is_maze(a) or ctx.mazes.is_maze(b):
        return "maze"
    if reads.deathtrap(a) or reads.deathtrap(b):
        return "death"
    if under_cover(ctx, a) or under_cover(ctx, b):
        return "cover"
    storey = reads.storey_of(a)
    here, there = cell2(cell_a[0], cell_a[1]), cell2(cell_b[0], cell_b[1])
    axes = [cell2(signi(offset[0]), 0), cell2(0, signi(offset[1]))]
    if abs(offset[1]) > abs(offset[0]):
        axes.reverse()
    for g in axes:
        if g == Vector2i(0, 0):
            continue
        course = search(ctx, here, g, there, storey)
        if not course:
            continue
        through = [here] + list(course) + [there]
        return record(ctx, W, a, direction, b, course, NO_PIVOT, through, reads.room_floor(b) - reads.room_floor(a), False, True)
    return "W"


PIECE_CROSS = 0.3
REACH_CELLS = 2.5


def span_in(rect, start, end):
    first, last = 0.0, 1.0
    rect_end = v32.end(rect)
    for axis in range(2):
        step = end[axis] - start[axis]
        low = rect[axis] - start[axis]
        high = rect_end[axis] - start[axis]
        if abs(step) < 0.00001:
            if low > 0.0 or high < 0.0:
                return 1.0, 0.0
            continue
        first = max(first, min(low / step, high / step))
        last = min(last, max(low / step, high / step))
    return v32.r(first), v32.r(last)


def crosses_room(reads, rid, far):
    frame = reads.frame_of(rid)
    start = v32.center(reads.rect_of(rid))
    end = v32.center(reads.rect_of(far))
    leaves = span_in(reads.rect_of(rid), start, end)[1]
    enters = span_in(reads.rect_of(far), start, end)[0]
    least = PIECE_CROSS / GRID_SIZE
    run = v32.distance(start, end)
    reach = v32.grow(expand_to((start[0], start[1], 0.0, 0.0), end), least)
    lo = min(reads.storey_of(rid), reads.storey_of(far))
    hi = max(reads.storey_of(rid), reads.storey_of(far))
    for storey in range(lo, hi + 1):
        for other in reads.taken_by(reach, frame, storey, (rid, far)):
            inside = span_in(reads.rect_in(other, frame), start, end)
            if (min(inside[1], enters) - max(inside[0], leaves)) * run > least:
                return True
    return False


def ground_ways_applies(reads, rid, far):
    if not far or far == rid or far not in reads.rooms or rid not in reads.rooms:
        return False
    if reads.frame_of(rid) != reads.frame_of(far):
        return False
    if (reads.realised(rid) or reads.realised(far)) and not (reads.realised(rid) and reads.realised(far) and reads.space_of(rid) == reads.space_of(far)):
        return False
    a, b = reads.rect_of(rid), reads.rect_of(far)
    a_end, b_end = v32.end(a), v32.end(b)
    if v32.intersects(a, b) and not (a_end[0] <= b[0] + 0.001 or b_end[0] <= a[0] + 0.001 or a_end[1] <= b[1] + 0.001 or b_end[1] <= a[1] + 0.001):
        return False
    centre_a, centre_b = v32.center(a), v32.center(b)
    apart = v32.sub(centre_b, centre_a)
    return max(abs(apart[0]), abs(apart[1])) <= REACH_CELLS and not crosses_room(reads, rid, far)


def climb_of(ctx, made, through):
    reads = ctx.reads
    last = len(through) - 1
    pivot_cell = Vector2i(1 << 30, 1 << 30)
    if made.pivot != NO_PIVOT:
        cell = reads.cell_of(made.pivot)
        pivot_cell = cell2(cell[0], cell[1])
    rooms, heights = [], []
    floor_a, floor_b = reads.room_floor(made.props["from"]), reads.room_floor(made.to)
    for index in range(len(through)):
        t = float(index) / float(last)
        room = made.props["from"] if index == 0 else made.to if index == last else made.pivot if through[index] == pivot_cell else ""
        rooms.append(room)
        if room:
            heights.append(reads.room_floor(room))
        else:
            heights.append(floor_a + (floor_b - floor_a) * t + 0.0)
    best, steepest = -1, -1.0
    for index in range(last):
        if not rooms[index] and not rooms[index + 1]:
            continue
        rise = abs(heights[index + 1] - heights[index])
        if rise > steepest + 0.001:
            steepest = rise
            best = index
    if best < 0:
        return {}
    crossing = made.crossings[best]
    near = bool(rooms[best]) and (not rooms[best + 1] or heights[best] <= heights[best + 1])
    host = rooms[best] if near else rooms[best + 1]
    side = crossing.side if near else (crossing.side + 2) % 4
    rise_by = (heights[best + 1] - heights[best]) * (1.0 if near else -1.0)
    return {"kind": "ground", "by": "profile", "crossing": best, "room": host, "side": side, "rise": rise_by}


def said_cells(ctx, a, direction, here, there, storey):
    said = ctx.over.path_course(a).get(direction)
    if not isinstance(said, list):
        return []
    course, last = [], here
    for cell in said:
        if not isinstance(cell, list) or len(cell) != 2:
            return []
        at = cell2(cell[0], cell[1])
        if abs(at[0] - last[0]) + abs(at[1] - last[1]) != 1 or not cell_free(ctx, at, storey):
            return []
        course.append(at)
        last = at
    if not course or abs(there[0] - last[0]) + abs(there[1] - last[1]) != 1:
        return []
    return course


def said_straight(ctx, a, direction, b):
    if str(ctx.over.path_course(a).get(direction, "")) == "straight":
        return True
    back = ctx.over.path_course(b)
    for side in back:
        if str(back[side]) == "straight" and a in ctx.targets(b, str(side)):
            return True
    return False


def both_water(ctx, a, b):
    return ctx.reads.water(a) and ctx.reads.water(b)


def under_cover(ctx, rid):
    if rid in ctx.covered:
        return ctx.covered[rid]
    found = ctx.reads.terrain_of(rid) == "UNDERWATER" or ctx.sky.sky(rid) != OPEN_SKY
    ctx.covered[rid] = found
    return found


def is_bridge(ctx, rid):
    if rid in ctx.bridges:
        return ctx.bridges[rid]
    found = ctx.reads.is_deck(rid)
    if not found:
        for prop in ctx.over.room_props(rid):
            if overlay_reads.is_span(overlay_reads.kind_of(prop)):
                found = True
                break
    ctx.bridges[rid] = found
    return found


def bridge_at(ctx, cell, storey):
    for rid in ctx.reads.rooms_at(WORLD, Vector3i(cell[0], cell[1], storey)):
        if not ctx.reads.water(rid) and not ctx.reads.deathtrap(rid) and is_bridge(ctx, rid):
            return rid
    return ""


def cell_free(ctx, at, storey):
    cell = Vector3i(at[0], at[1], storey)
    if cell in ctx.free:
        return ctx.free[cell]
    found = ctx.reads.cell_free(WORLD, cell) and cell not in ctx.holes
    if found:
        square = cell_rect(cell)
        for rect in ctx.claims.get(storey, ()):
            if rects_overlap(rect, square):
                found = False
                break
    ctx.free[cell] = found
    return found


def open_room(ctx, at, storey, sides, own):
    reads = ctx.reads
    cell = Vector3i(at[0], at[1], storey)
    there = reads.rooms_at(WORLD, cell)
    if len(there) != 1:
        return ""
    rid = str(there[0])
    if reads.cell_of(rid) != cell or reads.deathtrap(rid) or reads.terrain_of(rid) in PIVOT_BARRED or under_cover(ctx, rid):
        return ""
    if is_bridge(ctx, rid) or reads.covered(WORLD, cell) or reads.fronts_from(rid) or reads.side_doors_of(rid):
        return ""
    for side in sides:
        if banded(ctx, rid, side, own):
            return ""
    return rid


def banded(ctx, rid, side, own):
    reads = ctx.reads
    name = SIDES[side]
    back = SIDES[(side + 2) % 4]
    if stated(ctx, rid, name) or door_in(ctx, rid, name, own):
        return True
    for other in reads.beside(rid, side):
        other = str(other)
        if stated(ctx, other, back) or door_in(ctx, other, back, own):
            return True
        entry = ctx.catalogue.rooms[other]["exits"].get(back, {})
        if reads.terrain_of(other) in BUILT_TERRAIN and "EXIT" not in entry.get("flags", []):
            return True
    return False


def door_in(ctx, rid, side, own):
    entry = ctx.catalogue.rooms[rid]["exits"].get(side, {})
    return "DOOR" in entry.get("flags", []) and (rid + "|" + side) not in own


def stated(ctx, rid, side):
    said = ctx.over.boundaries(rid).get(side)
    return said is not None and str(said) != "none"


def search(ctx, here, g, there, storey):
    start = plus(here, g)
    if not cell_free(ctx, start, storey):
        return []
    aside = Vector2i(-g[1], g[0])
    towards = minus(there, here)
    if towards[0] * aside[0] + towards[1] * aside[1] < 0:
        aside = negated(aside)
    steps = [g, aside, negated(aside), negated(g)]
    parent = {start: start}
    depth = {start: 1}
    queue = [start]
    head = 0
    while head < len(queue):
        cell = queue[head]
        head += 1
        if abs(cell[0] - there[0]) + abs(cell[1] - there[1]) == 1:
            course = []
            while True:
                course.insert(0, cell)
                if cell == start:
                    break
                cell = parent[cell]
            return course
        if depth[cell] >= MOST_FREE:
            continue
        for step in steps:
            following = plus(cell, step)
            if following in parent or following == here or following == there or not cell_free(ctx, following, storey):
                continue
            parent[following] = cell
            depth[following] = depth[cell] + 1
            queue.append(following)
    return []
