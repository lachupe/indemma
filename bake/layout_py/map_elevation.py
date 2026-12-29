"""MapElevation (tools/found_gd/ground/map_elevation.gd): what a room meets across a side (across, the face step, squeezed, continuous) and
the lift controls of its relief row (controls, by cell or by point along its sides), read over the layout state."""
from __future__ import annotations

import math

from bake.layout_py import built_floor, elevation_read as er
from bake.layout_py import ground_choice, land_read, map_layout, rect_index, relief_scale, town_hill
from bake.layout_py import godot_math as gm, space_elevation
from bake.room_rules.room_facts import presentation
from bake.shared import exit_rule, grid, way_shape
from bake.shared import relief_height as rm
from bake.shared import vec32 as v32

STOREY = grid.LEVEL_HEIGHT
CLIFF = 5.0
LAND_FACE = 16.0
LAND_FACE_TERRAIN = ("MOUNTAINS", "HILLS", "FIELD", "FOREST", "BRUSH", "ROAD")
ROCK_FACE_TERRAIN = ("MOUNTAINS",)
ROCK_FACE = 2.0 * CLIFF
FACE_CLEAR = 0.3
SIZE = rm.SIZE
EDGE_INDEX = (3, 7, 5, 1)
CORNERS = ((3, 7, 6, 0, 1), (5, 7, 8, 2, 1), (5, 1, 2, 2, 3), (3, 1, 0, 0, 3))


def raise_of(layout, rid):
    return ground_choice.raise_of(layout, rid)


def room_floor(layout, rid):
    return ground_choice.room_floor(layout, rid)


def climbs_between(rooms, rid, other):
    for direction in map_layout.VERTICAL:
        if other in exit_rule.of_room(rooms, rid, direction) or rid in exit_rule.of_room(rooms, other, direction):
            return True
    return False


def led_to(view, layout, rid, side, beyond):
    """Of the rooms across `side`, the one the way through it leads to: this room's exit, else a one-way coming in. With neither, the
    one that stands at the side."""
    standing = land_read.facing_in(layout, rid, beyond)
    here = [str(room) for room in beyond]
    led = [room for room in exit_rule.of_room(view.rooms, rid, map_layout.HORIZONTAL[side]) if room in here] \
        or [room for room in here if rid in exit_rule.of_room(view.rooms, room, map_layout.HORIZONTAL[(side + 2) % 4])]
    return standing if not led or standing in led else led[0]


def across(view, layout, rid, side):
    """The step from the room to the one across `side`. Where either room is a lifted house, the two raises are measured from different
    grounds, so the step is the difference of the floors."""
    if er.on_grid(layout, rid) or town_hill.stands(layout, rid):
        return {}
    beyond = map_layout.beside(layout, rid, side)
    if not beyond:
        return {}
    other = led_to(view, layout, rid, side, beyond)
    rise = raise_of(layout, other) - raise_of(layout, rid)
    gap = town_hill.side_gap(layout, rid, other, side)
    if gap is not None:
        rise = gap
    ground = room_floor(layout, other) - room_floor(layout, rid) if gap is None else gap
    if rid in layout.lifted.lifts or other in layout.lifted.lifts:
        rise = ground
    joined = er.joined_across(view.rooms, rid, side, other) or er.eased_between(layout, rid, other) or squeezed(view, layout, rid, other)
    ledge = er.ledge_between(layout, rid, other)
    cliff = not joined and (abs(ground) > face_step(layout, rid, other) or ledge)
    climb = climbs_between(view.rooms, rid, other)
    open_air = not joined and bool(map_layout.river_under(layout, rid))
    return {"room": other, "rise": rise, "ground": ground, "joined": joined,
            "face": not joined and not open_air and (abs(rise) > er.SAME or cliff),
            "climb": climb, "held": "", "plinth": False, "ledge": ledge,
            "rocky": ledge or land_read.has_ledge(layout, rid) or land_read.has_ledge(layout, other)}


def face_step(layout, rid, other):
    terrains = []
    for room in (rid, other):
        if not room:
            continue
        if map_layout.frame_of(layout, room) != map_layout.WORLD or abs(raise_of(layout, room)) > er.SAME:
            return 2.0 * CLIFF
        terrains.append(map_layout.terrain_of(layout, room))
    rock = False
    for terrain in terrains:
        if terrain not in LAND_FACE_TERRAIN:
            return 2.0 * CLIFF
        rock = rock or terrain in ROCK_FACE_TERRAIN
    return ROCK_FACE if rock else LAND_FACE


def shelled(view):
    return view.state.meta.get("cave_shells", {})


def shell_owns(view, rid):
    return rid in shelled(view)


def holds_level(view, layout, rid):
    return er.level_floor(layout, rid) or map_layout.realised(layout, rid) or shell_owns(view, rid)


def squeezed(view, layout, rid, other):
    if not other or not (relief_scale.lone(layout, rid) or relief_scale.lone(layout, other)):
        return False
    if holds_level(view, layout, rid) or holds_level(view, layout, other) or er.ledge_between(layout, rid, other):
        return False
    return not climbs_between(view.rooms, rid, other)


def secret_side(view, rid, side, other):
    out = view.rooms[rid]["exits"].get(map_layout.HORIZONTAL[side], {})
    back = view.rooms[other]["exits"].get(map_layout.HORIZONTAL[(side + 2) % 4], {})
    return presentation.secret_door(out) or presentation.secret_door(back)


def concealed(view, layout, rid, side, other):
    if not other or rid not in view.rooms or other not in view.rooms or not secret_side(view, rid, side, other):
        return False
    gap = room_floor(layout, other) - room_floor(layout, rid)
    lower = rid if gap > 0.0 else other
    return abs(gap) > 0.0001 and built_floor.built(view, lower) and not holds_level(view, layout, lower)


def secret_ramp(view, layout, rid, side, other, watery):
    if not concealed(view, layout, rid, side, other) or room_floor(layout, other) < room_floor(layout, rid):
        return False
    return er.joined_across(view.rooms, rid, side, other) and not continuous(view, layout, rid, side, other) \
        and not abutment(view, layout, rid, side, other, watery)


def hides_ramps(view, layout, rid):
    if er.on_grid(layout, rid) or town_hill.stands(layout, rid) or holds_level(view, layout, rid):
        return False
    watery = er.water_level(layout, rid)
    return any(secret_ramp(view, layout, rid, side, str(other), watery) for side in range(4) for other in map_layout.beside(layout, rid, side))


def continuous(view, layout, rid, side, other):
    if town_hill.stands(layout, other):
        return False
    joined = er.joined_across(view.rooms, rid, side, other) and not concealed(view, layout, rid, side, other)
    if joined or er.eased_between(layout, rid, other) or squeezed(view, layout, rid, other):
        return True
    if er.ledge_between(layout, rid, other):
        return False
    return abs(raise_of(layout, other) - raise_of(layout, rid)) < er.SAME \
        and abs(room_floor(layout, other) - room_floor(layout, rid)) <= face_step(layout, rid, other)


def controls(view, layout, rid, found_ways=False):
    if er.on_grid(layout, rid) or town_hill.stands(layout, rid):
        return []
    land = map_layout.has_land(layout)
    if not map_layout.has_elevation(layout) and not land:
        return []
    frame = map_layout.frame_of(layout, rid)
    raised = raise_of(layout, rid)
    own = room_floor(layout, rid)
    if holds_level(view, layout, rid):
        return []
    watery = er.water_level(layout, rid)
    if not er.by_cell(layout, rid):
        return controls_by_point(view, layout, rid, own, watery, found_ways)
    around = []
    found = land or abs(raised) > 0.0001
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            room = er.standing_in(layout, map_layout.rooms_at(layout, frame, map_layout.around_cell(layout, rid, dx, dy)), rid)
            if dx == 0 and dy == 0:
                room = rid
            around.append(room)
            if room and abs(raise_of(layout, room)) > 0.0001:
                found = True
    if not found:
        return []
    edges = [side_height(view, layout, rid, side, around[EDGE_INDEX[side]], own, watery) for side in range(4)]
    corners = []
    for corner in CORNERS:
        dx = corner[2] % 3 - 1
        dy = corner[2] // 3 - 1
        cells = [map_layout.corner_cell(layout, rid, dx, dy, (dx, 0)), map_layout.corner_cell(layout, rid, dx, dy, (0, dy)),
                 map_layout.corner_cell(layout, rid, dx, dy, (dx, dy))]
        at_corner = [er.standing_in(layout, map_layout.rooms_at(layout, frame, there), "") for there in cells]
        corners.append(corner_height(view, layout, rid, at_corner, corner[3], corner[4], own, watery))
    result = [v32.r(value) for value in [0.0] + edges + corners]
    half = abutment_half()
    ramps = []
    for side in range(4):
        ends = [corners[k] for k in ((0, 3), (0, 1), (1, 2), (3, 2))[side]]
        code = side_code(view, layout, rid, side, around[EDGE_INDEX[side]], [edges[side]] + ends)
        if code >= rm.STRAIGHT_CODE and not abutment(view, layout, rid, side, around[EDGE_INDEX[side]], watery):
            result.extend(v32.r(value) for value in (code, -8.0, 8.0, edges[side], ends[0], ends[1]))
        if abutment(view, layout, rid, side, around[EDGE_INDEX[side]], watery):
            ends = (corners[(0, 0, 1, 3)[side]], corners[(3, 1, 2, 2)[side]])
            code = side + rm.ABUTMENT_CODE
            result.extend(v32.r(value) for value in (code, -8.0, -half, 0.0, ends[0], edges[side],
                                                     code, -half, half, 0.0, edges[side], edges[side],
                                                     code, half, 8.0, 0.0, edges[side], ends[1]))
        if found_ways and secret_ramp(view, layout, rid, side, around[EDGE_INDEX[side]], watery):
            ramps.extend(ramp_row(layout, rid, side, around[EDGE_INDEX[side]], (-8.0, 8.0), ends))
    return kept_controls(result + ramps, raised)


def street_stairs(view, layout, rid):
    overlay = view.reads.overlay
    ways = overlay.rooms().get(rid, {}).get("ways") if overlay is not None else None
    if not ways or map_layout.frame_of(layout, rid) == map_layout.WORLD:
        return []
    ramps = []
    for side, direction in enumerate(map_layout.HORIZONTAL):
        if ways.get(direction) != "stairs":
            continue
        targets = map_layout.of_room(layout, rid, direction)
        if len(targets) != 1:
            continue
        other = targets[0]
        if map_layout.frame_of(layout, rid) != map_layout.frame_of(layout, other) or secret_side(view, rid, side, other):
            continue
        rect, far = map_layout.rect_of(layout, rid), map_layout.rect_of(layout, other)
        if not rect_index.stair_across(layout, rid, other, side) or rect_index.rects_overlap(rect, far):
            continue
        gap = ground_choice.stand_height(layout, other) - ground_choice.stand_height(layout, rid)
        if gap <= rm.RAMP_REACH * 0.5 + 0.0005:
            continue
        axis = side % 2
        span = rect_index.overlap_along(rect, far, side)
        along = [SIZE * ((point - rect[1 - axis]) / rect[3 - axis] - 0.5) for point in span]
        if not axis:
            along = [-along[1], -along[0]]
        ramps.extend(v32.r(value) for value in (side + rm.STRAIGHT_CODE + rm.RAMP_CODE, *along, gap, 0.0, 0.0))
    return ramps


def ramp_row(layout, rid, side, other, ends, heights):
    gap = room_floor(layout, other) - room_floor(layout, rid)
    return [v32.r(value) for value in (side + rm.STRAIGHT_CODE + rm.RAMP_CODE, ends[0], ends[1], gap, heights[0], heights[1])]


def side_code(view, layout, rid, side, other, heights):
    own = built_floor.built(view, rid)
    if (not own and not (other and built_floor.built(view, other))) or all(abs(height) <= 0.0001 for height in heights):
        return side
    ramped = own and heights[0] > 0.0 and er.joined_across(view.rooms, rid, side, other) and not concealed(view, layout, rid, side, other)
    return side + rm.STRAIGHT_CODE + (rm.RAMP_CODE if ramped else 0)


def abutment_half():
    return way_shape.number("deck_width") / 2.0 + 0.3


def abutment(view, layout, rid, side, other, watery):
    if watery or not other:
        return False
    if not map_layout.river_under(layout, other) and not map_layout.is_deck(layout, other) and not map_layout.is_bridge(layout, other):
        return False
    return continuous(view, layout, rid, side, other)


def kept_controls(result, raised):
    if abs(raised) > 0.0001:
        return result
    for value in result:
        if abs(value) > 0.0001:
            return result
    return []


def side_height(view, layout, rid, side, other, own, watery):
    if not other:
        return 0.0
    if not continuous(view, layout, rid, side, other):
        return 0.0
    if not watery and (holds_level(view, layout, other) or map_layout.river_under(layout, other) or map_layout.is_deck(layout, other)
                       or map_layout.is_bridge(layout, other)):
        return room_floor(layout, other) - own
    if watery != er.water_level(layout, other):
        return 0.0 if watery else room_floor(layout, other) - own
    gap = room_floor(layout, other) - own
    if built_floor.built(view, other if gap > 0.0 else rid):
        return max(gap, 0.0)
    return gap * 0.5


def corner_height(view, layout, rid, at_corner, first_side, second_side, own, watery):
    first, second, diagonal = at_corner
    links = ((rid, first_side, first), (rid, second_side, second), (first, second_side, diagonal), (second, first_side, diagonal))
    reached = {rid: True}
    grew = True
    while grew:
        grew = False
        for a, link_side, b in links:
            if not a or not b or (a in reached) == (b in reached):
                continue
            start = a if a in reached else b
            to = b if a in reached else a
            side = link_side if start == a else (link_side + 2) % 4
            if continuous(view, layout, start, side, to):
                reached[to] = True
                grew = True
    laid = built_corner(view, layout, reached)
    if not math.isnan(laid):
        return laid - own
    held = math.nan
    for room in reached:
        if holds_level(view, layout, room) and not watery:
            held = room_floor(layout, room)
            break
    if math.isnan(held):
        water_total = 0.0
        water_rooms = 0
        for room in reached:
            if er.water_level(layout, room):
                water_total += room_floor(layout, room)
                water_rooms += 1
        if 0 < water_rooms < len(reached):
            held = water_total / water_rooms
    if not math.isnan(held):
        return held - own
    total = 0.0
    for room in reached:
        total += room_floor(layout, room)
    return total / len(reached) - own


def built_corner(view, layout, reached):
    if any(er.water_level(layout, room) for room in reached):
        return math.nan
    free = [room for room in reached if not holds_level(view, layout, room)]
    floors = [room_floor(layout, room) for room in free if built_floor.built(view, room)]
    if not floors:
        return math.nan
    return max(max(floors), sum(room_floor(layout, room) for room in free) / len(free))


def controls_by_point(view, layout, rid, own, watery, found_ways=False):
    frame = map_layout.frame_of(layout, rid)
    storey = map_layout.storey_of(layout, rid)
    rect = map_layout.rect_of(layout, rid)
    ex, ey = v32.end(rect)
    centre = v32.center(rect)
    knots = {}
    stretches = []
    middles = []
    found = map_layout.has_land(layout) or abs(raise_of(layout, rid)) > 0.0001
    for side in range(4):
        offset = map_layout.OFFSETS[side]
        normal = (float(offset[0]), float(offset[1]))
        span = (rect[1], ey) if side % 2 == 0 else (rect[0], ex)
        line = (rect[0], ey, ex, rect[1])[side]
        crossing = []
        seen = {}
        cuts = [span[0], span[1]]
        strip = rect_index.side_strip(rect, side)
        for there in rect_index.rect_cells(strip, storey):
            for other in map_layout.rooms_at(layout, frame, there):
                key = str(other)
                if key == rid or key in seen:
                    continue
                seen[key] = True
                theirs = map_layout.rect_of(layout, key)
                shared = rect_index.overlap_along(rect, theirs, side)
                if not v32.intersects(theirs, strip) or shared[1] - shared[0] <= rect_index.RECT_EPSILON:
                    continue
                crossing.append((key, shared))
                if abs(raise_of(layout, key)) > 0.0001:
                    found = True
                for at in shared:
                    if span[0] + rect_index.RECT_EPSILON < at < span[1] - rect_index.RECT_EPSILON:
                        cuts.append(at)
        cuts.sort()
        runs = []
        for k in range(len(cuts) - 1):
            if cuts[k + 1] - cuts[k] <= rect_index.RECT_EPSILON:
                continue
            middle = (cuts[k] + cuts[k + 1]) * 0.5
            holding = [key for key, shared in crossing if shared[0] <= middle <= shared[1]]
            other = er.standing_in(layout, holding, rid)
            if runs and runs[-1][2] == other:
                runs[-1][1] = cuts[k + 1]
            else:
                runs.append([cuts[k], cuts[k + 1], other])
        here = []
        for start, end, other in runs:
            heights = [side_height(view, layout, rid, side, other, own, watery),
                       knot_height(view, layout, rid, side, line, start, knots, own, watery),
                       knot_height(view, layout, rid, side, line, end, knots, own, watery)]
            here.append([start, end] + heights + [side_code(view, layout, rid, side, other, heights), other])
        stretches.append(here)
        middles.append(rm.stretch_height(here, (span[0] + span[1]) * 0.5))
    if not found:
        return []
    west = stretches[0]
    east = stretches[2]
    result = [v32.r(value) for value in (0.0, middles[0], middles[1], middles[2], middles[3],
                                         west[-1][4], east[-1][4], east[0][3], west[0][3])]
    ramps = []
    for side in range(4):
        here = stretches[side]
        plain = len(here) == 1 and here[0][5] < rm.STRAIGHT_CODE
        for stretch in here:
            hidden = found_ways and secret_ramp(view, layout, rid, side, stretch[6], watery)
            if plain and not hidden:
                continue
            ends = []
            for at in (stretch[0], stretch[1]):
                ends.append((at - centre[0]) / rect[2] * SIZE if side % 2 == 1 else -(at - centre[1]) / rect[3] * SIZE)
            heights = [stretch[3], stretch[4]]
            if ends[0] > ends[1]:
                ends.reverse()
                heights.reverse()
            if not plain:
                result.extend(v32.r(value) for value in (stretch[5], ends[0], ends[1], stretch[2], heights[0], heights[1]))
            if hidden:
                ramps.extend(ramp_row(layout, rid, side, stretch[6], ends, heights))
    return kept_controls(result + ramps, raise_of(layout, rid))


def knot_height(view, layout, rid, side, line, along, knots, own, watery):
    point = v32.v2(line, along) if side % 2 == 0 else v32.v2(along, line)
    key = v32.v2(gm.snappedf(point[0], 0.0001), gm.snappedf(point[1], 0.0001))
    if key in knots:
        return knots[key]
    frame = map_layout.frame_of(layout, rid)
    storey = map_layout.storey_of(layout, rid)
    rect = map_layout.rect_of(layout, rid)
    offset = map_layout.OFFSETS[side]
    normal = v32.mul((float(offset[0]), float(offset[1])), er.PROBE)
    tangent = v32.mul((0.0, 1.0) if side % 2 == 0 else (1.0, 0.0), er.PROBE)
    inward = 1.0 if v32.has_point(rect, v32.add(v32.sub(point, normal), tangent)) else -1.0
    turned = v32.mul(tangent, inward)
    quarters = (v32.add(v32.add(point, normal), turned), v32.sub(v32.sub(point, normal), turned), v32.sub(v32.add(point, normal), turned))
    at_corner = [er.standing_in(layout, er.rooms_holding(layout, frame, storey, quarter), "") for quarter in quarters]
    along_side = (3 if inward > 0.0 else 1) if side % 2 == 0 else (0 if inward > 0.0 else 2)
    height = corner_height(view, layout, rid, at_corner, side, along_side, own, watery)
    knots[key] = height
    return height
