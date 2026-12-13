"""GroundEdges (bake/ground/ground_edges.gd) over the live layout state: the room on a ground cell round a room (cell_room), the rooms
of a cell standing on their space's ground storey (on_ground), and a room's nine ground cells where its ground blends with another
(cell_grounds, of which the layout emit stores grounds_differ), asked of the room rules' World `w` (terrain, look, sky, sides) and the
state. Step 3l reads no story, so a SHALLOW room's marsh is MARSH_UNBAKED; the feet of spaces are not ported (foot_across), as the emit
asks frame rooms only."""
from __future__ import annotations

from bake.layout_py import elevation_read, land_read, map_layout, map_presentation, rect_index
from bake.layout_py import godot_math as gm
from bake.layout_py.godot_values import Vector2, Vector3i
from bake.room_rules.room_facts import water
from bake.shared import vec32 as v32
from bake.shared import grid

SHALLOW = water.TYPES["SHALLOW"]
STREET_KINDS = (water.PAVING, water.BARE_EARTH, water.BARE_SAND)
GROUND_RECTS = 16
GROUND_REACH = 0.45
MARSH_UNBAKED = 0.2
COLOURS = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f",
           "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361",
           "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
COLOUR_NONE = "73796c"
NO_GROUND = (0.0, 0.0, 0.0, 0.0)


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
    return tuple(v32.r(channel / 255.0) for channel in channels)


def colours_equal(a, b):
    return all(gm.is_equal_approx32(p, q) for p, q in zip(a, b))


def marshiness(w, rid):
    return MARSH_UNBAKED if w.catalogue.field(rid, "terrain") == "SHALLOW" else 0.0


def ground_colour(w, rid):
    terrain = w.floors.terrain_of(rid)
    colour = colour_of(w.resolve(rid).get("ground_color", COLOURS.get(terrain, COLOUR_NONE)))
    if terrain != "SHALLOW" and water.ground_type(w, rid) == SHALLOW:
        terrains = w.overlay.data.get("terrain", {})
        own = terrains.get(terrain, {})
        if colours_equal(colour, colour_of(own.get("ground_color", COLOURS.get(terrain, COLOUR_NONE)))):
            colour = colour_of(terrains.get("SHALLOW", {}).get("ground_color", COLOURS.get("SHALLOW", COLOUR_NONE)))
    return colour


def blend_ground(w, rid):
    kind = water.blend_kind(w, rid)
    if kind < 0:
        return None
    return kind, ground_colour(w, rid), marshiness(w, rid)


def ground_cell(ground):
    kind, colour, marsh = ground
    return colour[0], colour[1], colour[2], v32.r(float(kind + 1) + marsh * 0.4)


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


def foot_across(w, layout, rid, cell):
    raise map_layout.Unported("GroundEdges.foot_across reads the feet of spaces (FootRead, LayoutLand.ground_cells): not ported, the "
                              "layout emit asks the grounds of frame rooms only")


def distance_squared(a, b):
    dx, dy = v32.r(a[0] - b[0]), v32.r(a[1] - b[1])
    return v32.r(v32.r(dx * dx) + v32.r(dy * dy))


def ground_rects(w, layout, rid):
    if not rect_grid(layout, rid):
        return {}
    own = blend_ground(w, rid)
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
            ground = blend_ground(w, key)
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
    own = blend_ground(w, rid)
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
                    ground = own if other == rid else blend_ground(w, other)
            elif not same:
                other = cell_room(layout, rid, east, south)
                if not other:
                    ground = foot_across(w, layout, rid, map_layout.around_cell(layout, rid, east, -south)) \
                        if frame == map_layout.WORLD else None
                else:
                    ground = blend_ground(w, other)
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
