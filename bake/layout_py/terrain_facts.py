"""TerrainFacts (bake/ground/terrain_facts.gd): a room's relief row, the hills around it and the lift MapElevation gives it, as the
layout asks it with no land (step 3l): its grid floor flat over no land, no eased edge (the land steps' eased edges raise here)."""
from __future__ import annotations

from bake.layout_py import elevation_read, ground_choice, land_read, map_elevation, map_layout
from bake.room_rules.room_facts import presentation
from bake.shared import exit_rule
from bake.shared import relief_height as rm
from bake.shared import vec32 as v32

RELIEF_HEIGHT = {"HILLS": 3.4, "MOUNTAINS": 4.6}
RELIEF_TERRAINS = ("FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS")
WAY_COUNTRY = ("HILLS", "MOUNTAINS")
EASE_TERRAINS = ("FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD")
SIZE = rm.SIZE


def relief_of(view, layout, rid, hills=True):
    if grid_floor(layout, rid):
        return []
    cell = map_layout.cell_of(layout, rid)
    controls = [0.0] * 9
    if hills:
        around = [around_relief(view, layout, rid, dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
        if around[4] >= 0.0:
            controls = [
                around[4],
                rm.shared_rise([around[4], around[3]]), rm.shared_rise([around[4], around[7]]),
                rm.shared_rise([around[4], around[5]]), rm.shared_rise([around[4], around[1]]),
                rm.shared_rise([around[4], around[3], around[7], around[6]]),
                rm.shared_rise([around[4], around[5], around[7], around[8]]),
                rm.shared_rise([around[4], around[5], around[1], around[2]]),
                rm.shared_rise([around[4], around[3], around[1], around[0]]),
            ]
    lift = map_elevation.controls(view, layout, rid)
    if max(controls) <= 0.0 and not lift:
        return []
    result = [v32.r(cell[0] * SIZE), v32.r(-cell[1] * SIZE)]
    if elevation_read.water_level(layout, rid):
        controls[0] = -1.0
    result.extend(v32.r(value) for value in controls)
    bits = ((land_cells_round(layout, rid) | land_sides_round(layout, rid)) & rm.LAND_MASK) \
        | ((bank_sides(layout, rid) & rm.BANK_MASK) << rm.BANK_AT) | ((way_sides(view, layout, rid) & rm.WAY_MASK) << rm.WAY_AT)
    result.append(v32.r(float(bits)))
    if lift:
        result.extend(lift[:9])
        result.append(v32.r(ground_choice.raise_of(layout, rid)))
        result.extend(lift[9:])
    return result


def land_cells_round(layout, rid):
    if not map_layout.has_land(layout):
        return 0
    raise map_layout.Unported("TerrainFacts.land_cells_round reads the land: the land steps' (6w, 8s)")


def land_sides_round(layout, rid):
    if not map_layout.has_land(layout):
        return 0
    raise map_layout.Unported("TerrainFacts.land_sides_round reads the land: the land steps' (6w, 8s)")


def way_sides(view, layout, rid):
    if rid not in view.rooms or not way_room(view, layout, rid):
        return 0
    exits = view.rooms[rid]["exits"]
    country = view.field(rid, "terrain", "FIELD") in WAY_COUNTRY
    bits = 0
    for side in range(4):
        out = exits.get(map_layout.HORIZONTAL[side], {})
        beyond = map_layout.beside(layout, rid, side)
        if len(beyond) != 1:
            continue
        other = str(beyond[0])
        if other not in view.rooms or not (country or view.field(other, "terrain", "FIELD") in WAY_COUNTRY):
            continue
        back = view.rooms[other]["exits"].get(map_layout.HORIZONTAL[(side + 2) % 4], {})
        if presentation.secret_door(out) or presentation.secret_door(back):
            continue
        if not ((other in out.get("outgoing", []) and way_marked(out)) or (rid in back.get("outgoing", []) and way_marked(back))):
            continue
        if way_room(view, layout, other) and not elevation_read.ledge_between(layout, rid, other) \
                and not elevation_read.ledge_between(layout, other, rid):
            bits |= 1 << side
    return bits


def way_room(view, layout, rid):
    if map_layout.frame_of(layout, rid) != map_layout.WORLD or view.field(rid, "terrain", "FIELD") not in RELIEF_TERRAINS \
            or map_layout.dims_of(layout, rid) != map_layout.ONE or not elevation_read.whole_cells(layout, rid) \
            or map_layout.realised(layout, rid):
        return False
    cell = map_layout.cell_of(layout, rid)
    return cell[2] == 0 and len(map_layout.rooms_at(layout, map_layout.WORLD, cell)) == 1 and not map_layout.is_bridge(layout, rid) \
        and not map_layout.is_deck(layout, rid) and not map_layout.river_under(layout, rid) and not land_read.under_bridge(layout, rid)


def way_marked(entry):
    return "ROAD" in entry.get("flags", [])


def around_relief(view, layout, rid, dx, dy):
    frame = map_layout.frame_of(layout, rid)
    if elevation_read.by_cell(layout, rid):
        return cell_relief(view, layout, map_layout.around_cell(layout, rid, dx, dy), frame)
    rect = map_layout.rect_of(layout, rid)
    half = v32.mul(rect[2:], 0.5)
    point = v32.add(v32.center(rect), v32.v2(dx * (half[0] + elevation_read.PROBE), dy * (half[1] + elevation_read.PROBE)))
    return rooms_relief(view, elevation_read.rooms_holding(layout, frame, map_layout.storey_of(layout, rid), point))


def cell_relief(view, layout, cell, frame=map_layout.WORLD):
    return rooms_relief(view, map_layout.rooms_at(layout, frame, cell))


def rooms_relief(view, rooms):
    best = 0.0
    for other in rooms:
        terrain = view.field(other, "terrain", "FIELD")
        if terrain not in RELIEF_TERRAINS:
            return -1.0
        exits = view.exits_of(other)
        for direction in ("up", "down"):
            if exit_rule.exit_of(exits.get(direction, {})):
                return -1.0
        best = max(best, float(RELIEF_HEIGHT.get(terrain, 0.0)))
    return best


def bank_sides(layout, rid):
    if not land_read.has_ledge(layout, rid):
        return 0
    bits = 0
    for direction in ("up", "down"):
        way = land_read.border_way(layout, rid, direction)
        if bool(way.get("eased", False)) and str(way.get("kind", "")) == "bank":
            bits |= 1 << int(way["side"])
    return bits


def is_fixed(layout, rid):
    surface = layout.ground.land.surface
    if surface is None:
        return False
    raise map_layout.Unported("GroundHeight.is_fixed reads the land surface: the land steps' (6w, 8s)")


def grid_floor(layout, rid):
    return map_layout.frame_of(layout, rid) == map_layout.WORLD and not is_fixed(layout, rid) and not map_layout.realised(layout, rid) \
        and map_layout.storey_of(layout, rid) == 0 and map_layout.dims_of(layout, rid) == map_layout.ONE \
        and elevation_read.whole_cells(layout, rid)


def may_ease(view, layout, rid):
    if view.field(rid, "terrain", "FIELD") not in EASE_TERRAINS or not map_layout.has_land(layout):
        return False
    raise map_layout.Unported("TerrainFacts.may_ease reads the land: the land steps' (6w, 8s)")


def eases(view, layout, rid):
    if not may_ease(view, layout, rid):
        return False
    raise map_layout.Unported("TerrainFacts.eases reads the land: the land steps' (6w, 8s)")


def land_edge(view, layout, rid):
    if grid_floor(layout, rid):
        return floor_grid(layout, rid)
    return eased_edge(view, layout, rid)


def eased_edge(view, layout, rid):
    if not eases(view, layout, rid):
        return []
    raise map_layout.Unported("TerrainFacts.eased_edge reads the land: the land steps' (6w, 8s)")


def floor_grid(layout, rid):
    cell = map_layout.cell_of(layout, rid)
    origin = v32.v2(cell[0] * SIZE, -cell[1] * SIZE)
    floor = ground_choice.room_floor(layout, rid)
    result = [origin[0], origin[1], v32.r(floor)]
    reach = rm.GRID_REACH * rm.RELIEF_STEP
    heights = ground_choice.lattice(layout, v32.sub(origin, v32.v2(reach, reach)), rm.RELIEF_STEP, rm.GRID_COUNT)
    result.extend(v32.r(height - floor) for height in heights)
    return result


def flat_relief(view, layout, rid):
    cell = map_layout.cell_of(layout, rid)
    result = [v32.r(cell[0] * SIZE), v32.r(-cell[1] * SIZE)] + [0.0] * 9
    result.append(v32.r(float((land_cells_round(layout, rid) & rm.LAND_MASK) | ((way_sides(view, layout, rid) & rm.WAY_MASK) << rm.WAY_AT))))
    return result
