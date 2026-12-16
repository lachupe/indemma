"""Storeys (tools/found_gd/layout/storeys.gd): a space's storeys stacked on their ways up and down, the free level of a storey that does not
fit, a vertical space's place over or under its front room, and the reach of a column of free cells."""
from __future__ import annotations

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index, rule_settings
from bake.layout_py import space_nesting
from bake.layout_py.godot_values import Vector2, Vector2i, Vector3, Vector3i
from bake.shared import way_shape
from bake.shared import grid

UNBOUNDED = 1 << 20
ONE_LEVEL_NEAR = 3


def group_lifts(layout):
    for room in layout.frames.group_of:
        if room in layout.rects.realised:
            continue
        record = ml.elevation_record(layout, room)
        if str(record.get("origin", "")) != "hand":
            continue
        height = float(layout.land.elevation.get(room, 0.0))
        if abs(height) > 0.0001:
            layout.lifted.lifts[room] = height


def frame_hand_floors(layout):
    for room in layout.rects.realised:
        if layout.rects.realised[room] == ml.WORLD:
            continue
        if str(ml.elevation_record(layout, room).get("origin", "")) != "hand":
            continue
        drawn = ml.space(layout, ml.space_of(layout, room)).get("drawn")
        if not isinstance(drawn, dict):
            continue
        layout.lifted.lifts[room] = float(layout.land.elevation.get(room, 0.0)) - float(drawn["ground"])


def storey_misfit(layout, storey, offset, taken, cells, joins):
    own = {}
    for room in storey:
        own[room] = True
        cell = gm.add3i(ml.mmapper_cell(layout, room), offset)
        if cell in taken:
            return "%s would stand in the cell of %s" % (ml.room_name(layout, room), ml.room_name(layout, taken[cell]))
    for way in joins:
        start, to, rise = way[0], way[1], way[2]
        if start in own and to in cells:
            from_cell = gm.add3i(ml.mmapper_cell(layout, start), offset)
            to_cell = cells[to]
        elif to in own and start in cells:
            from_cell = cells[start]
            to_cell = gm.add3i(ml.mmapper_cell(layout, to), offset)
        else:
            continue
        if to_cell != gm.add3i(from_cell, Vector3i(0, 0, rise)):
            return "the way %s from %s does not come out %s it" % ("up" if rise > 0 else "down", ml.room_name(layout, start),
                                                                   "over" if rise > 0 else "under")
    return ""


def storey_level(layout, storey, cells, joins, first):
    own = {room: True for room in storey}
    votes = {first: 0}
    for way in joins:
        start, to, rise = way[0], way[1], way[2]
        if start in own and to not in own and to in cells:
            level = cells[to][2] - rise - ml.mmapper_cell(layout, start)[2]
            votes[level] = votes.get(level, 0) + 1
        elif to in own and start not in own and start in cells:
            level = cells[start][2] + rise - ml.mmapper_cell(layout, to)[2]
            votes[level] = votes.get(level, 0) + 1
    best = first
    for level in votes:
        if votes[level] > votes[best]:
            best = level
    bounds = storey_bounds(layout, storey, cells, joins)
    if bounds[0] <= bounds[1]:
        return gm.clampi(best, bounds[0], bounds[1])
    chosen = best
    least = math.inf
    for level in range(bounds[1], bounds[0] + 1):
        cost = misdirected(layout, own, cells, joins, level)
        if cost < least - 0.001 or (abs(cost - least) <= 0.001 and abs(level - best) < abs(chosen - best)):
            least = cost
            chosen = level
    return chosen


def misdirected(layout, own, cells, joins, level):
    cost = 0.0
    for way in joins:
        start, to, rise = way[0], way[1], way[2]
        if start in own and to not in own and to in cells:
            from_cell = gm.add3i(ml.mmapper_cell(layout, start), Vector3i(0, 0, level))
            to_cell = cells[to]
        elif to in own and start not in own and start in cells:
            from_cell = cells[start]
            to_cell = gm.add3i(ml.mmapper_cell(layout, to), Vector3i(0, 0, level))
        else:
            continue
        climb = (to_cell[2] - from_cell[2]) * rise
        if climb > 0:
            continue
        if climb < 0:
            cost += 2.0
        elif max(abs(to_cell[0] - from_cell[0]), abs(to_cell[1] - from_cell[1])) <= ONE_LEVEL_NEAR:
            cost += 0.75
        else:
            cost += 2.0
    return cost


def storey_bounds(layout, storey, cells, joins):
    own = {room: True for room in storey}
    low = -UNBOUNDED
    high = UNBOUNDED
    for way in joins:
        start, to, rise = way[0], way[1], way[2]
        if start in own and to not in own and to in cells:
            level = cells[to][2] - ml.mmapper_cell(layout, start)[2]
            if rise > 0:
                high = min(high, level - 1)
            else:
                low = max(low, level + 1)
        elif to in own and start not in own and start in cells:
            level = cells[start][2] - ml.mmapper_cell(layout, to)[2]
            if rise > 0:
                low = max(low, level + 1)
            else:
                high = min(high, level - 1)
    return Vector2i(low, high)


def free_offset(layout, storey, taken, level=0, bounds=Vector2i(-UNBOUNDED, UNBOUNDED)):
    levels = rule_settings.of(layout).storey_levels
    if bounds[0] > bounds[1]:
        bounds = Vector2i(bounds[1], bounds[0])
    bounded = bounds[0] > -UNBOUNDED or bounds[1] < UNBOUNDED
    start = gm.clampi(level, bounds[0], bounds[1]) if bounded else level
    reach = levels * 2 + 1 if not bounded else levels * 2 + 1 + len(taken) * 2
    for k in range(reach):
        step = 0 if k == 0 else gm.idiv(k + 1, 2) * (1 if k % 2 == 1 else -1)
        at = start + step
        if bounded and (at < bounds[0] or at > bounds[1]):
            continue
        offset = Vector3i(0, 0, at)
        if not any(gm.add3i(ml.mmapper_cell(layout, room), offset) in taken for room in storey):
            return offset
    return Vector3i(0, 0, level + levels + 1)


def column_reach(layout, frame, front_cell, normal, tangent, column, most):
    free = 0
    while free < most:
        cell = gm.add3i(gm.add3i(front_cell, gm.mul3i(normal, free + 1)), gm.mul3i(tangent, column))
        if not (ml.cell_free(layout, frame, cell) and ml.in_miniature(layout, frame, cell)):
            break
        free += 1
    return free


def way_spot(layout, id, place):
    at = place.get("at", [0.0, 0.0])
    dims = ml.dims_of(layout, id)
    return gm.v2(float(at[0]) * dims[0], float(at[1]) * dims[1])


def entrance_reach(layout, entrance, place):
    cell = ml.cell_of(layout, entrance)
    middle = gm.mul2(gm.sub2(ml.centre_of(layout, entrance), gm.v2_of(cell)), grid.CELL_UNITS)
    if not place:
        return middle
    return gm.add2(middle, way_spot(layout, entrance, place))


def storey_fit(layout, parent, stairwell, reach, low, high, entrance, level):
    vertical = layout.claimed.vertical
    for scale in rule_settings.of(layout).vertical_scales:
        over = gm.sub2(stairwell, gm.div2(gm.mul2(reach, scale), grid.CELL_UNITS))
        west = over[0] + (low[0] - entrance[0] - 0.5) * scale
        east = over[0] + (high[0] - entrance[0] + 0.5) * scale
        south = over[1] + (low[1] - entrance[1] - 0.5) * scale
        north = over[1] + (high[1] - entrance[1] + 0.5) * scale
        free = True
        for y in range(gm.floori(south + 0.5 + 0.001), gm.ceili(north - 0.5 - 0.001) + 1):
            for x in range(gm.floori(west + 0.5 + 0.001), gm.ceili(east - 0.5 - 0.001) + 1):
                cell = Vector3i(x, y, level)
                if not ml.cell_free(layout, parent, cell) or (parent in vertical and cell in vertical[parent]):
                    free = False
                    break
            if not free:
                break
        if free:
            return scale
    return 0.0


def members_at(layout, frame, level):
    return [room for room in ml.space(layout, frame).get("members", []) if rect_index.authored_cell(layout, room)[2] == level]


def place_vertical(layout, record, ways=None):
    from bake.layout_py import layout_placement as placement
    from bake.layout_py import space_schema
    ways = {} if ways is None else ways
    entry = record["entry"]
    hand = record.get("hand", entry)
    front = ml.front_way(layout, record["id"])
    front_room = str(front["room"])
    way = str(front["dir"])
    parent = record["parent"]
    entrance = str(front["to"])
    fit = placement.stated_fit(layout, entry, front_room)
    front_cell = ml.cell_of(layout, front_room)
    level = front_cell[2] + (1 if way == "up" else -1)
    placement.set_door(layout, record, -1)
    record["inside"] = True
    seated = "outside" in ways and bool(ways["outside"]) and "at" not in fit
    spot = way_shape.exit_place(way)["at"]
    found = way_spot(layout, front_room, ways["outside"]) if seated else gm.v2(float(spot[0]), float(spot[1]))
    stated = placement.hand_footprint(fit, {"at": found, "size": gm.mul2(gm.ONE2, rule_settings.of(layout).stairwell_spot), "facing": 0.0})
    at = stated["at"]
    size = stated["size"]
    facing = stated["facing"]
    record["footprint_by"] = "hand" if bool(stated["by_hand"]) else "stairwell"
    front_units = rect_index.units(front_cell)
    origin = ml.centre_of(layout, front_room)
    placement.put_fit(record, origin, at, size, facing)
    centre = gm.add3(gm.v3(origin[0] * grid.CELL_UNITS, front_units[1], -origin[1] * grid.CELL_UNITS), gm.v3(at[0], 0.0, -at[1]))
    if abs(at[0]) >= grid.CELL_UNITS * 0.5 or abs(at[1]) >= grid.CELL_UNITS * 0.5:
        middle = gm.add2(origin, gm.div2(at, grid.CELL_UNITS))
        half = gm.mul2(gm.div2(size, grid.CELL_UNITS), 0.5)
        for y in range(gm.floori(middle[1] - half[1] + 0.5), gm.ceili(middle[1] + half[1] - 0.5) + 1):
            for x in range(gm.floori(middle[0] - half[0] + 0.5), gm.ceili(middle[0] + half[0] - 0.5) + 1):
                space_nesting.touch(layout, parent, Vector3i(x, y, front_cell[2]), record["id"])
    storey = members_at(layout, record["id"], int(record["front_level"]))
    entrance_cell = layout.places.local[entrance]
    low = Vector2i(1 << 30, 1 << 30)
    high = Vector2i(-(1 << 30), -(1 << 30))
    for room in storey:
        cell = layout.places.local[room]
        low = gm.min2i(low, Vector2i(cell[0], cell[1]))
        high = gm.max2i(high, Vector2i(cell[0], cell[1]))
    stairwell = gm.v2(origin[0] + at[0] / grid.CELL_UNITS, origin[1] + at[1] / grid.CELL_UNITS)
    reach = entrance_reach(layout, entrance, ways.get("inside", {})) if seated else gm.ZERO2
    meet = seated and bool(ways.get("inside", {}))
    best = storey_fit(layout, parent, stairwell, reach, low, high, entrance_cell, level)
    if meet and best <= 0.0 and not gm.zero_approx2(reach):
        middle_fit = storey_fit(layout, parent, stairwell, gm.ZERO2, low, high, entrance_cell, level)
        if middle_fit > 0.0:
            best = middle_fit
            reach = gm.ZERO2
            meet = False
    record["seated"] = seated
    record["ways_meet"] = meet
    record["reach"] = reach
    record["fit"] = best
    scale = best if best > 0.0 else 1.0
    if "scale" in entry:
        scale = gm.clampf(float(entry["scale"]), 0.01, 1.0)
    record["scale"] = scale
    settings = rule_settings.of(layout)
    if space_schema.says_display(hand):
        record["display"] = space_schema.said_display(entry)
        record["display_by"] = "hand"
    else:
        shown = placement.auto_display(best, settings.miniature_floor, True, placement.laid_storeys(record), placement.in_instance(layout, record))
        record["display"] = "portal" if shown == "portal" or (shown == placement.OVER_STOREYS and "scale" not in entry) else "miniature"
        record["display_by"] = "fit over its front room" if way == "up" else "fit under its front room"
        if record["display"] == "miniature" and placement.stacked(layout, record):
            record["display"] = "portal"
            record["display_by"] = placement.STACKED
    over = gm.sub2(stairwell, gm.div2(gm.mul2(reach, scale), grid.CELL_UNITS))
    if record["display"] == "miniature":
        vertical = layout.claimed.vertical
        if parent not in vertical:
            vertical[parent] = {}
        for y in range(gm.floori(over[1] + (low[1] - entrance_cell[1] - 0.5) * scale + 0.501),
                       gm.ceili(over[1] + (high[1] - entrance_cell[1] + 0.5) * scale - 0.501) + 1):
            for x in range(gm.floori(over[0] + (low[0] - entrance_cell[0] - 0.5) * scale + 0.501),
                           gm.ceili(over[0] + (high[0] - entrance_cell[0] + 0.5) * scale - 0.501) + 1):
                vertical[parent][Vector3i(x, y, level)] = record["id"]
    target = gm.v3(centre[0] - reach[0] * scale, level * grid.LEVEL_HEIGHT, centre[2] + reach[1] * scale)
    basis = gm.basis_scale(gm.mul3(Vector3(1.0, 1.0, 1.0), scale))
    record["level"] = {"floor": "room" if parent == ml.WORLD else "none", "land": 0.0, "on_ground": False,
                       "transform": gm.transform(basis, gm.sub3(target, gm.basis_xform(basis, rect_index.units(entrance_cell)))),
                       "placement": gm.transform(gm.basis_axis_angle(gm.UP, -gm.deg_to_rad(facing)), centre), "centre": centre}
    placement.legend_placed(record)
