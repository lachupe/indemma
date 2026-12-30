from __future__ import annotations

import collections
import dataclasses
import math
from typing import Any

from bake.shared import stage_clocks
from bake.land.arda import lift_of
from bake.shared.common import log
from bake.shared.grid import cell_texels, rect_texels
from bake.land.land_blend import blend
from bake.inputs.rect_points import rect_of
from bake.land.room_heights import SEAT_LIMIT, corridor_cells, flat_clusters
from bake.inputs.spaces import land_spaces, lay_vacated, vacated_cells
from bake.land.warp import DEM_EXTENT, DEM_LEFT, DEM_TOP

SMALL_METRES = DEM_EXTENT / 2000


@dataclasses.dataclass(frozen=True)
class LandInputs:
    rooms: Any
    body: Any
    left_out: Any
    spaces: Any
    spaces_source: Any
    paths: Any
    shaping: Any
    box: Any
    texels: Any
    width: Any
    rows: Any
    prior: Any
    blend_rooms: Any
    follow_rooms: Any
    follow_share: Any
    grid: Any
    small: Any
    sea: Any
    curve: Any
    aloft: Any = frozenset()
    grounds: Any = dataclasses.field(default_factory=dict)


def prior_at(grid, small, sea, curve, x, y):
    east, north = grid(x, y)
    fx, fy = (east * 1000 - DEM_LEFT) / SMALL_METRES, (DEM_TOP - north * 1000) / SMALL_METRES
    i, j = min(max(int(fx), 0), 1998), min(max(int(fy), 0), 1998)
    tx, ty = fx - i, fy - j
    value = ((small[i, j] * (1 - tx) + small[i + 1, j] * tx) * (1 - ty)
             + (small[i, j + 1] * (1 - tx) + small[i + 1, j + 1] * tx) * ty)
    return lift_of(max(0.0, value - sea), curve)


def name_of_space(rooms, space):
    front = str(space.get("front", ""))
    return "%s %s" % (front, rooms[front]["name"] if front in rooms else "?")


def laid(inputs, height, height_report):
    rooms, body, solve_out, solve_spaces, spaces_source, paths, shaping, box, texels, width = (
        inputs.rooms, inputs.body, inputs.left_out, inputs.spaces, inputs.spaces_source, inputs.paths, inputs.shaping, inputs.box,
        inputs.texels, inputs.width)
    aloft = inputs.aloft
    grounded = {room_id for room_id in body if room_id not in aloft}
    floors = {room_id: value for room_id, value in height.items() if room_id not in aloft}

    def texel_index(texel):
        return texel[1] * width + texel[0]

    clusters = flat_clusters(rooms, floors, grounded, solve_out)
    flat = {room_id: level for group, level in clusters for room_id in group}
    height_report["flat_clusters"] = len(clusters)
    for room_id, level in inputs.grounds.values():
        if room_id in floors:
            floors[room_id] = flat[room_id] = level
    by_texel = collections.defaultdict(list)
    for room_id, value in sorted(floors.items(), key=lambda row: str(row[0])):
        room = rooms[room_id]
        if room_id not in body or room["terrain"] not in shaping or room_id in solve_out:
            continue
        value = flat.get(room_id, value)
        for texel in rect_texels(rect_of(room), box, texels):
            by_texel[texel].append(value)
    room_cells, room_ids = collections.defaultdict(list), collections.defaultdict(set)
    for room_id, room in rooms.items():
        if room_id in body and room_id not in solve_out and room["z"] == 0 and room_id in floors and room["terrain"] in shaping:
            west, south, wide, deep = rect_of(room)
            for y in range(math.floor(south + 0.5), math.ceil(south + deep + 0.5)):
                for x in range(math.floor(west + 0.5), math.ceil(west + wide + 0.5)):
                    room_cells[(x, y)].append(flat.get(room_id, floors[room_id]))
                    room_ids[(x, y)].add(str(room_id))
    footprints, footprint_offsets = 0, []
    land_without = blended(inputs, {texel_index(t): sum(v) / len(v) for t, v in by_texel.items()})
    for space_id, space in solve_spaces.items():
        cells = set(space["footprint"])
        if not cells or space_id in land_spaces(spaces_source):
            continue
        around = [value for (x, y) in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                  if (x + dx, y + dy) not in cells for value in room_cells.get((x + dx, y + dy), [])]
        front = space["front"]
        ground_room = space.get("ground_room") or ""
        stated_room = inputs.grounds.get(space_id, ("",))[0]
        stand_room = ground_room if ground_room in floors else (front if space["stands_front"] and front in floors else "")
        stand_room = stated_room if stated_room in floors else stand_room
        stands = bool(stand_room)
        if stands:
            level = flat.get(stand_room, floors[stand_room])
        elif around:
            level = sum(around) / len(around)
        elif front in floors:
            level = flat.get(front, floors[front])
        else:
            level = sum(prior_at(inputs.grid, inputs.small, inputs.sea, inputs.curve, x, y) for x, y in cells) / len(cells)
        under = [land_without[texel_index(t)] for x, y in cells for t in cell_texels(x, y, box, texels)]
        land = sum(under) / len(under) if under else level
        if abs(level - land) > SEAT_LIMIT and not stands:
            footprint_offsets.append([round(level - land, 2), name_of_space(rooms, space)])
            level = land
        for x, y, own in [(x, y, room_ids[(x, y)] <= {str(r) for r in space["rooms"]}) for x, y in cells]:
            for texel in cell_texels(x, y, box, texels):
                if own or not by_texel[texel] or level > sum(by_texel[texel]) / len(by_texel[texel]):
                    by_texel[texel] = [level]
        footprints += 1
    height_report["footprints_laid_level"] = footprints
    height_report["footprints_seated_on_the_land"] = {
        "what": "footprints whose level (the rooms round, or the anchor) stood more than SEAT_LIMIT off the land the "
                "rooms shape without them: seated on that land; the level's offset from it, each",
        "limit": SEAT_LIMIT, "seated": len(footprint_offsets),
        "offsets": sorted(footprint_offsets, key=lambda row: abs(row[0]), reverse=True)[:40]}
    corridors, corridor_water = stage_clocks.timed(log, "corridor_cells", "corridor_cells", corridor_cells, rooms, floors, grounded - solve_out, flat, solve_out, paths)
    gaps = 0
    for (x, y), values in corridors.items():
        free = [texel for texel in cell_texels(x, y, box, texels) if texel not in by_texel]
        for texel in free:
            by_texel[texel].append(sum(values) / len(values))
        gaps += 1 if free else 0
    height_report["corridor_cells"] = gaps
    height_report["corridor_water_cells"] = len(corridor_water)
    height_report["vacated_cells_laid"] = lay_vacated(by_texel, vacated_cells(rooms, solve_spaces, spaces_source.get("realised", {})), room_cells,
                                                      lambda c: cell_texels(c[0], c[1], box, texels), lambda t: land_without[texel_index(t)], SEAT_LIMIT)
    rooms_height = {}
    for (i, j), values in sorted(by_texel.items()):
        rooms_height[j * width + i] = sum(values) / len(values)
    return rooms_height, corridor_water


def blended(inputs, rooms_height):
    texels = inputs.texels
    return blend(inputs.prior, rooms_height, inputs.width, inputs.rows, inputs.blend_rooms * texels, keep=0.7 ** (1.0 / texels),
                 near=inputs.follow_rooms * texels, near_keep=inputs.follow_share ** (1.0 / texels))
