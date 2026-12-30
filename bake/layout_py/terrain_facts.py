"""TerrainFacts (tools/found_gd/ground/terrain_facts.gd): a room's relief row, the hills around it and the lift MapElevation gives it, the land
cells and sides round a world room, and the edge a room eases onto the land, read over the layout state (step 3l has no land: its grid
floors are flat and nothing eases)."""
from __future__ import annotations

import math

from bake.layout_py import built_floor, elevation_read, godot_math, ground_choice, land_read, map_elevation, map_layout, rect_index, town_hill
from bake.layout_py.godot_values import Vector3i
from bake.shared import exit_rule
from bake.shared import relief_height as rm
from bake.shared import surface_rank
from bake.shared import vec32 as v32

RELIEF_HEIGHT = {"HILLS": 3.4, "MOUNTAINS": 4.6}
RELIEF_TERRAINS = ("FIELD", "FOREST", "BRUSH", "ROAD", "HILLS", "MOUNTAINS")
WAY_COUNTRY = ("HILLS", "MOUNTAINS")
EASE_TERRAINS = ("FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD")
SIZE = rm.SIZE
NONE, MERGED, FACED = 0, 1, 2
EASE_LEAST = 0.4


def relief_of(view, layout, rid, hills=True, found_ways=False, lift=None):
    if gridded(layout, rid):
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
    if lift is None:
        lift = map_elevation.controls(view, layout, rid, found_ways)
    stairs = map_elevation.street_stairs(view, layout, rid)
    built = bool(lift or stairs) and built_floor.built(view, rid, street_stair=bool(stairs))
    if stairs and built:
        lift = (lift or [0.0] * 9) + stairs
    if max(controls) <= 0.0 and not lift:
        return []
    result = [v32.r(cell[0] * SIZE), v32.r(-cell[1] * SIZE)]
    if elevation_read.water_level(layout, rid):
        controls[0] = -1.0
    result.extend(v32.r(value) for value in controls)
    bits = ((land_cells_round(layout, rid) | land_sides_round(layout, rid)) & rm.LAND_MASK) \
        | ((bank_sides(layout, rid) & rm.BANK_MASK) << rm.BANK_AT) | ((way_sides(view, layout, rid) & rm.WAY_MASK) << rm.WAY_AT)
    if built:
        bits |= 1 << rm.BUILT_AT
    result.append(v32.r(float(bits)))
    if lift:
        result.extend(lift[:9])
        result.append(v32.r(ground_choice.raise_of(layout, rid)))
        result.extend(lift[9:])
    return result


def found_relief(view, layout, rid):
    return relief_of(view, layout, rid, False, True) if map_elevation.hides_ramps(view, layout, rid) else []


def side_bit(side):
    offset = map_layout.OFFSETS[side]
    return 1 << ((offset[1] + 1) * 3 + (offset[0] + 1))


def open_land(layout, cell):
    return not map_layout.rooms_at(layout, map_layout.WORLD, cell) and not map_layout.covered(layout, map_layout.WORLD, cell) \
        and land_read.cell_land(layout, cell)


def land_cells_round(layout, rid):
    if not map_layout.has_land(layout) or map_layout.frame_of(layout, rid) != map_layout.WORLD or not elevation_read.whole_cells(layout, rid) \
            or map_layout.dims_of(layout, rid) != map_layout.ONE:
        return 0
    cell = map_layout.cell_of(layout, rid)
    bits = 0
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if (dx != 0 or dy != 0) and open_land(layout, Vector3i(cell[0] + dx, cell[1] + dy, cell[2])):
                bits |= 1 << ((dy + 1) * 3 + (dx + 1))
    return bits


def land_sides_round(layout, rid):
    if not map_layout.has_land(layout) or map_layout.frame_of(layout, rid) != map_layout.WORLD \
            or (elevation_read.whole_cells(layout, rid) and map_layout.dims_of(layout, rid) == map_layout.ONE):
        return 0
    rect = map_layout.rect_of(layout, rid)
    storey = map_layout.storey_of(layout, rid)
    bits = 0
    for side in range(4):
        for there in rect_index.rect_cells(rect_index.side_strip(rect, side), storey):
            if open_land(layout, there):
                bits |= side_bit(side)
                break
    return bits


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
        if map_elevation.secret_side(view, rid, side, other):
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


def cell_relief(view, layout, cell, frame):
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


def land_side(view, layout, rid, side):
    if elevation_read.on_grid(layout, rid) or town_hill.stands(layout, rid):
        return NONE
    beside = godot_math.add3i(map_layout.cell_of(layout, rid), map_layout.OFFSETS[side])
    if map_layout.rooms_at(layout, map_layout.WORLD, beside) or map_layout.covered(layout, map_layout.WORLD, beside) \
            or not math.isnan(map_layout.footprint_level(layout, beside)):
        return NONE
    if abs(ground_choice.raise_of(layout, rid)) > elevation_read.SAME:
        return FACED
    if elevation_read.water_level(layout, rid):
        return MERGED
    step = abs((ground_choice.at_cell(layout, beside) - ground_choice.ground_under(layout, rid)) * 0.5)
    return FACED if step > map_elevation.CLIFF else MERGED


def land_sides(view, layout, rid):
    merged, faced = 0, 0
    open_bits = land_cells_round(layout, rid)
    for side in range(4):
        kind = land_side(view, layout, rid, side)
        if kind == MERGED:
            merged |= side_bit(side) & open_bits
        elif kind == FACED:
            faced |= side_bit(side)
    return merged, faced


def grid_floor(layout, rid):
    return map_layout.frame_of(layout, rid) == map_layout.WORLD and not ground_choice.is_fixed(layout, rid) and not map_layout.realised(layout, rid) \
        and map_layout.storey_of(layout, rid) == 0 and map_layout.dims_of(layout, rid) == map_layout.ONE \
        and elevation_read.whole_cells(layout, rid)


def gridded(layout, rid):
    return grid_floor(layout, rid) or town_hill.stands(layout, rid)


def may_ease(view, layout, rid):
    if view.field(rid, "terrain", "FIELD") not in EASE_TERRAINS or not map_layout.has_land(layout) \
            or map_layout.frame_of(layout, rid) != map_layout.WORLD or map_layout.realised(layout, rid) or elevation_read.on_grid(layout, rid):
        return False
    cell = map_layout.cell_of(layout, rid)
    return elevation_read.rects_equal_approx(map_layout.rect_of(layout, rid), rect_index.cell_rect(cell)) \
        and not land_read.under_bridge(layout, rid) and not map_layout.is_bridge(layout, rid) \
        and abs(ground_choice.raise_of(layout, rid)) <= elevation_read.SAME and len(map_layout.rooms_at(layout, map_layout.WORLD, cell)) == 1


def eases_whole(view, layout, rid):
    if not may_ease(view, layout, rid):
        return False
    return all(land_side(view, layout, rid, side) != FACED for side in range(4))


def eases(view, layout, rid):
    if not may_ease(view, layout, rid):
        return False
    merged, faced = land_sides(view, layout, rid)
    return faced == 0 or merged != 0


def land_edge(view, layout, rid):
    if town_hill.stands(layout, rid):
        return town_hill.floor_grid(layout, rid, ground_choice.room_floor(layout, rid))
    if grid_floor(layout, rid):
        return floor_grid(layout, rid)
    return eased_edge(view, layout, rid)


def eased_edge(view, layout, rid):
    if not eases(view, layout, rid):
        return []
    bits = land_cells_round(layout, rid)
    mask = 0
    merged, faced = land_sides(view, layout, rid)
    alone = faced != 0
    if alone:
        bits &= merged
        mask = faced
    if bits == 0:
        return []
    cell = map_layout.cell_of(layout, rid)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx == 0 and dy == 0:
                continue
            k = (dy + 1) * 3 + (dx + 1)
            there = Vector3i(cell[0] + dx, cell[1] + dy, cell[2])
            if dx == 0 or dy == 0:
                ledged = ledge_between(layout, cell, there)
            else:
                ledged = ledge_between(layout, there, Vector3i(cell[0] + dx, cell[1], cell[2])) \
                    or ledge_between(layout, there, Vector3i(cell[0], cell[1] + dy, cell[2]))
            if ledged:
                mask |= 1 << k
                continue
            for other in map_layout.rooms_at(layout, map_layout.WORLD, there):
                if alone or not eases_whole(view, layout, str(other)):
                    mask |= 1 << k
                    break
    floor = ground_choice.room_floor(layout, rid)
    result = [v32.r(cell[0] * SIZE), v32.r(-cell[1] * SIZE)]
    far = 0.0
    points = [v32.v2(cell[0] + (-8.0 + rm.EDGE_STEP * i) / SIZE, cell[1] - (-8.0 + rm.EDGE_STEP * j) / SIZE)
              for j in range(rm.EDGE_LATTICE) for i in range(rm.EDGE_LATTICE)]
    for height in lands_between(layout, points):
        target = height - surface_rank.LAND_UNDER + surface_rank.EASE_OVER_LAND - floor
        far = max(far, abs(target))
        result.append(v32.r(target))
    if far < EASE_LEAST:
        return []
    result.append(float(bits))
    result.append(float(mask))
    return result


def lands_between(layout, points):
    return [v32.r(ground_choice.at(layout, point[0] * SIZE, -point[1] * SIZE)) for point in points]


def ledge_between(layout, a, b):
    step = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    toward = next((side for side, offset in enumerate(map_layout.OFFSETS) if tuple(offset) == step), -1)
    if toward < 0:
        return False
    for rid in map_layout.rooms_at(layout, map_layout.WORLD, a):
        if land_read.climb_side(layout, str(rid)) == toward:
            return True
    for rid in map_layout.rooms_at(layout, map_layout.WORLD, b):
        if land_read.climb_side(layout, str(rid)) == (toward + 2) % 4:
            return True
    return False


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
