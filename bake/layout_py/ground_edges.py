"""GroundEdges (bake/ground/ground_edges.gd) over the live layout state: the room on a ground cell round a room (cell_room), the rooms
of a cell standing on their space's ground storey (on_ground), a room's nine ground cells where its ground blends with another
(cell_grounds), the rects of the grounds round it (ground_rects), the stretches of its sides open to the land (land_spans), whether it
lies open to the sky (lies_open) and the ground a space's foot lays beside it (foot_across), asked of the room rules' World `w`
(terrain, look, sky, sides) and the state. A SHALLOW room's marsh is the story's (heights.json of the land folder), MARSH_UNBAKED
where the folder has none (3l)."""
from __future__ import annotations

import math

from bake.layout_py import elevation_read, foot_read, ground_choice, land_read, layout_land, map_layout, map_presentation, rect_index
from bake.layout_py import godot_math as gm
from bake.layout_py import world_surface as ws
from bake.layout_py.godot_values import Color, Vector2, Vector3i
from bake.room_rules.room_facts import presentation, water
from bake.room_rules.side_records import boundary
from bake.shared import vec32 as v32
from bake.shared import grid

SHALLOW = water.TYPES["SHALLOW"]
STREET_KINDS = (water.PAVING, water.BARE_EARTH, water.BARE_SAND)
GROUND_RECTS = 16
GROUND_REACH = 0.45
MARSH_UNBAKED = 0.2
LAND_PAST = 100.0
JOIN_GAP = 2.0
COLOURS = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f",
           "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361",
           "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
COLOUR_NONE = "73796c"
NO_GROUND = Color(0.0, 0.0, 0.0, 0.0)


def storey_in_space(layout, rid):
    subs = layout.lifted.subs
    return int(subs.get(rid, 0)) if subs else 0


def on_ground(layout, there):
    if len(there) < 2:
        return there
    kept = [room for room in there if storey_in_space(layout, str(room)) == 0]
    return kept if kept else there


def river_cell(layout, cell):
    return layout.land.river_cells.get(cell, "") if layout.paths_drawn else ""


def cell_room(layout, rid, east, south):
    cell = map_layout.around_cell(layout, rid, east, -south)
    there = on_ground(layout, map_layout.rooms_at(layout, map_layout.frame_of(layout, rid), cell))
    other = land_read.facing_in(layout, "", there)
    if not other and layout.paths_drawn:
        return river_cell(layout, cell)
    if other and not map_layout.water(layout, other) and land_read.under_bridge(layout, other) and land_read.facing_in(layout, rid, there) != other:
        return ""
    return other


def ground_room(layout, frame, cell):
    own = land_read.facing_in(layout, "", on_ground(layout, map_layout.rooms_at(layout, frame, cell)))
    over = rect_index.pick_room(layout, Vector2(float(cell[0]), float(cell[1])), frame, cell[2], own)
    return over if over else own


def colour_of(text):
    code = str(text).lstrip("#")
    if len(code) in (3, 4):
        code = "".join(digit * 2 for digit in code)
    if len(code) not in (6, 8):
        raise ValueError("no html colour: %r" % text)
    channels = [int(code[at:at + 2], 16) for at in range(0, len(code), 2)]
    if len(channels) == 3:
        channels.append(255)
    return Color(*(v32.r(channel / 255.0) for channel in channels))


def colours_equal(a, b):
    return all(gm.is_equal_approx32(p, q) for p, q in zip(a, b))


def story(layout):
    surface = layout.ground.land.surface
    path = getattr(surface, "heights_path", "") if surface is not None else ""
    return ws.pack_cached(path) if path and ws.pack_exists(path) else None


def marshiness(w, layout, rid):
    if w.catalogue.field(rid, "terrain") != "SHALLOW":
        return 0.0
    baked = story(layout)
    marsh = baked.get("marshiness") if isinstance(baked, dict) else None
    if isinstance(marsh, dict) and rid in marsh:
        return float(marsh[rid])
    return MARSH_UNBAKED


def ground_colour(w, rid):
    terrain = w.floors.terrain_of(rid)
    colour = colour_of(w.resolve(rid).get("ground_color", COLOURS.get(terrain, COLOUR_NONE)))
    if terrain != "SHALLOW" and water.ground_type(w, rid) == SHALLOW:
        terrains = w.overlay.data.get("terrain", {})
        own = terrains.get(terrain, {})
        if colours_equal(colour, colour_of(own.get("ground_color", COLOURS.get(terrain, COLOUR_NONE)))):
            colour = colour_of(terrains.get("SHALLOW", {}).get("ground_color", COLOURS.get("SHALLOW", COLOUR_NONE)))
    return colour


def blend_ground(w, layout, rid):
    kind = water.blend_kind(w, rid)
    if kind < 0:
        return None
    return [kind, ground_colour(w, rid), marshiness(w, layout, rid)]


def ground_cell(ground):
    kind, colour, marsh = ground
    return Color(colour[0], colour[1], colour[2], v32.r(float(kind + 1) + marsh * 0.4))


def world_grid(layout, rid):
    size = map_layout.dims_of(layout, rid)
    return not elevation_read.whole_cells(layout, rid) and size[0] <= 2.0 + 0.001 and size[1] <= 2.0 + 0.001


def rect_grid(layout, rid):
    size = map_layout.dims_of(layout, rid)
    return size[0] <= 3.001 and size[1] <= 3.001 and not elevation_read.by_cell(layout, rid)


def paving_open(w, layout, rid, east, south, across=None):
    sides = ([0 if east < 0 else 2] if east != 0 else []) + ([3 if south > 0 else 1] if south != 0 else [])
    if any(map_presentation.boundary_closed(w, rid, side) for side in sides):
        return False
    other = str(across) if across is not None else cell_room(layout, rid, east, south)
    if other and other != rid and any(map_presentation.boundary_closed(w, other, (side + 2) % 4) for side in sides):
        return False
    return True


def footprints(layout, frame):
    return layout.claimed.cells.get(frame, {})


def stands_on_land(layout, space):
    return layout_land.miniature_on_land(layout, space) or str(map_layout.space(layout, space).get("footing", "")) == "draped"


def lays_ground(layout, space, cell):
    if stands_on_land(layout, space):
        return False
    return bool(layout_land.ground_cells(layout, space, [cell]))


def room_meets_foot(layout, rid, space):
    return rid in map_layout.space(layout, space).get("meets", [])


def foot_ground(w, layout, space):
    record = map_layout.space(layout, space)
    if not record or not foot_read.blends_with_land(layout, space):
        return None
    outside = str(map_layout.front_way(layout, space).get("room", ""))
    terrain = foot_read.ground_terrain(w.catalogue, record, outside)
    kind = water.TYPES.get(terrain, 0)
    if kind not in water.BLENDED_TYPES:
        return None
    fallback = COLOURS.get(terrain, COLOUR_NONE)
    colour = colour_of(fallback) if foot_read.stated_ground(record) or not outside \
        else colour_of(w.resolve(outside).get("ground_color", fallback))
    return [kind, colour, 0.0]


def foot_across(w, layout, rid, cell):
    space = footprints(layout, map_layout.WORLD).get(cell)
    if space is None or not lays_ground(layout, str(space), cell):
        return None
    if not room_meets_foot(layout, rid, str(space)) or water.blend_kind(w, rid) < 0:
        return None
    return foot_ground(w, layout, str(space))


def lies_open(w, layout, rid):
    return not map_layout.realised(layout, rid) and not presentation.stands_aloft(w, rid) and not presentation.is_indoor(w, rid) \
        and w.sky.look_sky(rid) == "open"


def open_city_sides(w, rid):
    if presentation.is_indoor(w, rid) or w.sky.look_sky(rid) != "open":
        return [False, False, False, False]
    return [str(boundary.boundary(w, rid, side).get("kind", "none")) == "none" for side in range(4)]


def open_land(layout, storey, at):
    if elevation_read.rooms_holding(layout, map_layout.WORLD, storey, at):
        return False
    cell = rect_index.cell_at(at, storey)
    return not map_layout.covered(layout, map_layout.WORLD, cell) and land_read.cell_land(layout, cell)


def side_span(rect, side):
    end = gm.rect_end(rect)
    return Vector2(rect[1], end[1]) if side % 2 == 0 else Vector2(rect[0], end[0])


def open_stretches(layout, rid, rect, storey, side):
    eps = map_layout.RECT_EPSILON
    span = side_span(rect, side)
    strip = rect_index.side_strip(rect, side)
    taken = []
    cuts = [span[0], span[1]]
    for there in rect_index.rect_cells(strip, storey):
        edge = (float(there[1]) if side % 2 == 0 else float(there[0])) - 0.5
        if span[0] + eps < edge < span[1] - eps:
            cuts.append(edge)
        for other in map_layout.rooms_at(layout, map_layout.WORLD, there):
            if str(other) == rid:
                continue
            theirs = map_layout.rect_of(layout, str(other))
            shared = rect_index.overlap_along(rect, theirs, side)
            if not gm.rect_intersects(theirs, strip) or shared[1] - shared[0] <= eps:
                continue
            taken.append(shared)
            for at in shared:
                if span[0] + eps < at < span[1] - eps:
                    cuts.append(at)
    cuts.sort()
    end = gm.rect_end(rect)
    line = (rect[0], end[1], end[0], rect[1])[side]
    normal = (float(map_layout.OFFSETS[side][0]), float(map_layout.OFFSETS[side][1]))
    found = []
    for k in range(len(cuts) - 1):
        if cuts[k + 1] - cuts[k] <= eps:
            continue
        middle = (cuts[k] + cuts[k + 1]) * 0.5
        if any(shared[0] <= middle <= shared[1] for shared in taken):
            continue
        point = v32.v2(line, middle) if side % 2 == 0 else v32.v2(middle, line)
        across = rect_index.cell_at(v32.add(point, v32.mul(normal, elevation_read.PROBE)), storey)
        if map_layout.covered(layout, map_layout.WORLD, across) or not land_read.cell_land(layout, across):
            continue
        if found and abs(found[-1][1] - cuts[k]) <= eps:
            found[-1] = Vector2(found[-1][0], v32.r(cuts[k + 1]))
        else:
            found.append(Vector2(v32.r(cuts[k]), v32.r(cuts[k + 1])))
    return span, found


def land_spans(w, layout, rid, terrain_type, standing):
    spans = [[], [], [], []]
    city = terrain_type == water.TYPES["CITY"] and w.catalogue.field(rid, "terrain") == "CITY"
    if not map_layout.has_land(layout) or not standing or map_layout.frame_of(layout, rid) != map_layout.WORLD \
            or not (terrain_type in water.BLENDED_TYPES or city) \
            or abs(ground_choice.raise_of(layout, rid)) > elevation_read.SAME or map_layout.deathtrap(layout, rid):
        return spans
    sides_open = open_city_sides(w, rid) if city else [True, True, True, True]
    if not any(sides_open):
        return spans
    eps = map_layout.RECT_EPSILON
    rect = map_layout.rect_of(layout, rid)
    storey = map_layout.storey_of(layout, rid)
    centre = gm.rect_center(rect)
    climb = land_read.climb_side(layout, rid)
    if climb >= 0:
        sides_open[climb] = False
    for side in range(4):
        if not sides_open[side]:
            continue
        span, stretches = open_stretches(layout, rid, rect, storey, side)
        for stretch in stretches:
            ends = []
            for at in stretch:
                local = (at - centre[0]) / rect[2] * grid.CELL_UNITS if side % 2 == 1 else -(at - centre[1]) / rect[3] * grid.CELL_UNITS
                if abs(at - span[0]) <= eps or abs(at - span[1]) <= eps:
                    local = math.copysign(LAND_PAST, local) if local != 0.0 else 0.0
                ends.append(local)
            spans[side].append(Vector2(v32.r(min(ends)), v32.r(max(ends))))
    end = gm.rect_end(rect)
    for corner in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
        x_side = 0 if corner[0] < 0 else 2
        y_side = 1 if corner[1] > 0 else 3
        z = -8.0 * corner[1]
        x = 8.0 * corner[0]
        if not (sides_open[x_side] and sides_open[y_side]):
            continue
        if any(s[0] <= z <= s[1] for s in spans[x_side]) or any(s[0] <= x <= s[1] for s in spans[y_side]):
            continue
        point = (end[0] if corner[0] > 0 else rect[0], end[1] if corner[1] > 0 else rect[1])
        beyond = v32.add(point, v32.mul((float(corner[0]), float(corner[1])), elevation_read.PROBE))
        there = rect_index.cell_at(beyond, storey)
        if elevation_read.rooms_holding(layout, map_layout.WORLD, storey, beyond) or map_layout.covered(layout, map_layout.WORLD, there) \
                or not land_read.cell_land(layout, there):
            continue
        across_x = not open_land(layout, storey, v32.add(point, v32.mul((float(corner[0]), float(-corner[1])), elevation_read.PROBE)))
        across_y = not open_land(layout, storey, v32.add(point, v32.mul((float(-corner[0]), float(corner[1])), elevation_read.PROBE)))
        if across_x and across_y:
            spans[x_side].append(Vector2(z, z))
    return spans


def distance_squared(a, b):
    dx, dy = v32.r(a[0] - b[0]), v32.r(a[1] - b[1])
    return v32.r(v32.r(dx * dx) + v32.r(dy * dy))


def ground_rects(w, layout, rid):
    if not rect_grid(layout, rid):
        return {}
    own = blend_ground(w, layout, rid)
    if own is None:
        return {}
    frame = map_layout.frame_of(layout, rid)
    rect = map_layout.rect_of(layout, rid)
    centre = gm.rect_center(rect)
    area = gm.rect_grow(rect, GROUND_REACH)
    found = []
    seen = {rid}
    for there in rect_index.rect_cells(area, map_layout.storey_of(layout, rid)):
        for other in map_layout.rooms_at(layout, frame, there):
            key = str(other)
            if key in seen:
                continue
            seen.add(key)
            theirs = map_layout.rect_of(layout, key)
            if not rect_index.rects_overlap(theirs, area):
                continue
            ground = blend_ground(w, layout, key)
            if ground is None:
                continue
            found.append((distance_squared(gm.rect_center(theirs), centre), theirs, ground))
    found = [(0.0, rect, own)] + gm.sorted_by(found, lambda a, b: a[0] < b[0])
    rects, grounds = [], []
    for _, theirs, ground in found[:GROUND_RECTS]:
        end = gm.rect_end(theirs)
        rects.append((v32.r((theirs[0] - centre[0]) * grid.CELL_UNITS), v32.r(-(end[1] - centre[1]) * grid.CELL_UNITS),
                      v32.r((end[0] - centre[0]) * grid.CELL_UNITS), v32.r(-(theirs[1] - centre[1]) * grid.CELL_UNITS)))
        grounds.append(ground_cell(ground))
    return {"rects": rects, "grounds": grounds}


def cell_grounds(w, layout, rid):
    own = blend_ground(w, layout, rid)
    if own is None:
        return []
    frame = map_layout.frame_of(layout, rid)
    wet = own[0] in water.WATER_TYPES or own[0] == SHALLOW
    on_grid = world_grid(layout, rid)
    cells = []
    other_ground = False
    for south in (-1, 0, 1):
        for east in (-1, 0, 1):
            ground = own
            same = east == 0 and south == 0
            if not same and on_grid:
                at = map_layout.cell_of(layout, rid)
                there = Vector3i(at[0] + east, at[1] - south, at[2])
                other = ground_room(layout, frame, there)
                same = other == rid
                if not other:
                    ground = foot_across(w, layout, rid, there) if frame == map_layout.WORLD else None
                else:
                    ground = own if other == rid else blend_ground(w, layout, other)
            elif not same:
                other = cell_room(layout, rid, east, south)
                if not other:
                    ground = foot_across(w, layout, rid, map_layout.around_cell(layout, rid, east, -south)) \
                        if frame == map_layout.WORLD else None
                else:
                    ground = blend_ground(w, layout, other)
            if ground is not None and not same and (own[0] in STREET_KINDS or ground[0] in STREET_KINDS) \
                    and not paving_open(w, layout, rid, east, south):
                ground = None
            if ground is None:
                cells.append(NO_GROUND)
                continue
            cells.append(ground_cell(ground))
            kind, colour, marsh = ground
            if kind in water.WATER_TYPES and not wet:
                continue
            if kind != own[0] or not colours_equal(colour, own[1]) or not gm.is_equal_approx(marsh, own[2]):
                other_ground = True
    if not other_ground and rect_grid(layout, rid):
        grounds = ground_rects(w, layout, rid).get("grounds", [])
        for k in range(1, len(grounds)):
            kind = int(grounds[k][3] + 0.5) - 1
            if (kind not in water.WATER_TYPES or wet) and not colours_equal(grounds[k], grounds[0]):
                other_ground = True
    return cells if other_ground else []
