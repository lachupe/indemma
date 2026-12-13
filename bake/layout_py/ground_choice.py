"""GroundHeight (src/shared/map/height/ground_height.gd) and GroundChoice (bake/ground/ground_choice.gd) over the layout state: the
layout's own ground object `layout.ground`, whose `land` is a world_surface.GroundLand (no land in 3l; the step's fine land, Source FINE,
in 6e, 6w, 8s and 8). The land as drawn is bake/shared/land_samples' (the one owner of GroundHeight.land_at_point); a floor is the land's
where the land holds the room, the drawn space's ground or the elevation elsewhere; a room's relief and edge its ground shape. `Records`
answers the ground records GroundChoice stands in for (f, g, e, rl, ed, s, h, q, S, bf, fd) to the way rules' LandLayout over the
layout state."""
from __future__ import annotations

import math
from collections.abc import Mapping

import numpy as np

from bake.layout_py import face_depth, map_layout, rect_index, terrain_facts
from bake.layout_py import godot_math as gm
from bake.layout_py import world_surface as ws
from bake.layout_py.godot_values import Rect2, Vector2, Vector3
from bake.shared import land_samples, plate_rim as plate_rims
from bake.shared import vec32 as v32

NONE, SAMPLER, FINE = ws.NO_LAND, ws.SAMPLER, ws.FINE
LEVEL_HEIGHT = 4.6
SIZE = 16.0
DECK_WATER_REACH = 4.0
LIFT_OFF_LAND = 0.25
EDGE_INSET = 3.0
RIM_INSET = 0.3
PLATE_TERRAINS = ("INDOORS", "TUNNEL", "CAVERN", "UNDERWATER")
NO_RECT = Rect2(0.0, 0.0, 0.0, 0.0)


class LandAsked(NotImplementedError):
    pass


def land_of(layout):
    return layout.ground.land


def has_land(layout):
    return land_of(layout).source != NONE


def has_fine(layout):
    return land_of(layout).source == FINE


def has_grid(layout):
    return land_of(layout).source == FINE


def hold(layout, held):
    ground = layout.ground
    map_layout.put(ground, "land", held if held is not None else ws.GroundLand())
    map_layout.put(ground, "_land_rooms_of", None)


def attach(layout, surface):
    hold(layout, ws.GroundLand.of_surface(surface))


def attach_sampler(layout, sampler):
    hold(layout, ws.GroundLand.of_sampler(sampler))


def owns(layout, cell):
    land = land_of(layout)
    return land.source == FINE and land.surface is not None and land.surface.owns(cell[0], cell[1])


def owns_any(layout):
    land = land_of(layout)
    return land.source == FINE and land.surface is not None and land.surface.owned_cells > 0


def massif_style(layout, rid):
    surface = land_of(layout).surface
    return str(surface.massif_rooms.get(rid, "")) if surface is not None else ""


def is_fixed(layout, rid):
    surface = land_of(layout).surface
    return surface is not None and rid in surface.room_fixed


def deck_arch(layout, rid):
    surface = land_of(layout).surface
    fixed = surface.room_fixed.get(rid) if surface is not None else None
    return float(fixed.get("arch", 0.0)) if isinstance(fixed, dict) else 0.0


def baked_land_room(layout, rid):
    land = land_of(layout)
    if land.surface is None or land.source != FINE:
        return rid in layout.ground._land_rooms
    entry = land.surface.room_heights.get(rid)
    return isinstance(entry, dict) and bool(entry.get("land", False))


def land_room_ids(layout):
    ground = layout.ground
    land = ground.land
    if land.surface is None or land.source != FINE:
        return ground._land_rooms
    if ground._land_rooms_of is not land.surface:
        rooms = {}
        for rid, entry in land.surface.room_heights.items():
            if isinstance(entry, dict) and bool(entry.get("land", False)):
                rooms[str(rid)] = True
        map_layout.put(ground, "_land_rooms", rooms)
        map_layout.put(ground, "_land_rooms_of", land.surface)
    return ground._land_rooms


def surface_answer(layout, version, key, compute):
    ground = layout.ground
    if version != ground._surface_version:
        map_layout.put(ground, "_surface_known", {})
        map_layout.put(ground, "_surface_version", version)
    known = ground._surface_known.get(key)
    if known is not None:
        return bool(known)
    answer = bool(compute())
    if version == ground._surface_version:
        ground._surface_known[key] = answer
    return answer


def _on_world_floor(layout, rid):
    return owns_any(layout) and rid in layout.rooms and map_layout.frame_of(layout, rid) == map_layout.WORLD \
        and map_layout.storey_of(layout, rid) == 0


def land_under_lift(layout, rid):
    if not _on_world_floor(layout, rid):
        return False
    return surface_answer(layout, layout.version, "l" + rid,
                          lambda: off_land(layout, rid) and owns(layout, map_layout.cell_of(layout, rid)))


def land_under_deck(layout, rid):
    if not _on_world_floor(layout, rid):
        return False
    return surface_answer(layout, layout.version, "d" + rid,
                          lambda: is_fixed(layout, rid) and owns(layout, map_layout.cell_of(layout, rid)))


def land_draws(layout, rid):
    return land_holds(layout, rid) or land_under_deck(layout, rid) or land_under_lift(layout, rid)


def plate_rect(layout, rid):
    if rid not in layout.rooms:
        return NO_RECT
    if map_layout.frame_of(layout, rid) == map_layout.WORLD and (map_layout.storey_of(layout, rid) != 0 or land_draws(layout, rid)):
        return NO_RECT
    return map_layout.rect_of(layout, rid)


def plate_rects(layout, frame=map_layout.WORLD, storey=0):
    result = {}
    for rid in layout.rooms:
        if map_layout.frame_of(layout, rid) != frame or map_layout.storey_of(layout, rid) != storey:
            continue
        rect = plate_rect(layout, rid)
        if rect[2] > 0.0 and rect[3] > 0.0:
            result[rid] = rect
    return result


def _fine(land):
    return land.image.halves()


def _cuts(land):
    return None if land.cuts is None else land.cuts.bytes2d()[:, :, 0]


def _box(land):
    return {"west": land.west, "north": land.north}


def land_at_point(layout, x, z):
    land = land_of(layout)
    if land.source == NONE:
        return 0.0
    if land.source == SAMPLER:
        return land_samples.sampled_at(land.sampler, x, z)
    return land_samples.sample_drawn(_fine(land), _cuts(land), _box(land), x / SIZE, -z / SIZE)


def lands_at(layout, xs, zs):
    land = land_of(layout)
    if land.source != FINE:
        return [land_at_point(layout, x, z) for x, z in zip(xs, zs)]
    east = np.asarray(xs, np.float64) / SIZE
    north = -np.asarray(zs, np.float64) / SIZE
    return land_samples.sample_drawn_many(_fine(land), _cuts(land), _box(land), east, north).tolist()


def at(layout, x, z, frame=map_layout.WORLD, storey=0):
    if frame != map_layout.WORLD:
        return _floor_at(layout, x, z, frame, storey)
    return land_at_point(layout, x, z)


def at_local(layout, xz, origin, frame=map_layout.WORLD, storey=0):
    return at(layout, xz[0] + origin[0] * SIZE, xz[1] - origin[1] * SIZE, frame, storey)


def at_cell(layout, cell):
    return at(layout, cell[0] * SIZE, -cell[1] * SIZE)


def cell_middle(layout, cell, fallback=None):
    if fallback is not None and not has_land(layout):
        return fallback.height_at(cell[0], cell[1])
    return at_cell(layout, (cell[0], cell[1], 0))


def _floor_at(layout, x, z, frame, storey):
    point = v32.v2(x / SIZE, -z / SIZE)
    for rid in map_layout.space(layout, frame).get("members", []):
        rid = str(rid)
        if map_layout.frame_of(layout, rid) == frame and map_layout.storey_of(layout, rid) == storey \
                and v32.has_point(map_layout.rect_of(layout, rid), point):
            return room_floor(layout, rid)
    return math.nan


def lattice(layout, origin, step, count):
    land = land_of(layout)
    if land.source != FINE:
        return [v32.r(land_at_point(layout, origin[0] + i * step, origin[1] + j * step)) for j in range(count) for i in range(count)]
    return land_samples.lattice(_fine(land), _cuts(land), _box(land), origin, step, count).astype(np.float64).tolist()


def _middle(layout, rid):
    return v32.center(map_layout.rect_of(layout, rid))


def baked_floor(layout, rid):
    land = land_of(layout)
    if land.source != FINE or map_layout.frame_of(layout, rid) != map_layout.WORLD:
        return math.nan
    surface = land.surface
    fixed = surface.room_fixed.get(rid) if surface is not None else None
    if isinstance(fixed, dict) and "floor" in fixed:
        return float(fixed["floor"])
    if surface is not None and not math.isnan(surface.atop_floor(rid)):
        return surface.atop_floor(rid)
    if surface is not None and rid in surface.water_decks:
        return float(surface.water_decks[rid])
    storey = map_layout.storey_of(layout, rid)
    if storey == 0:
        level = reach_level(layout, rid)
        if not math.isnan(level):
            return level
        middle = _middle(layout, rid)
        return at(layout, middle[0] * SIZE, -middle[1] * SIZE)
    entry = surface.room_heights.get(rid) if surface is not None else None
    if isinstance(entry, dict) and "floor" in entry and int(entry.get("storey", 0)) == storey:
        return float(entry["floor"])
    return math.nan


def waded(layout, rid):
    land = land_of(layout)
    return land.surface is not None and land.source == FINE and rid in land.surface.water_waded


def reach_level(layout, rid):
    land = land_of(layout)
    if land.surface is None or land.source != FINE:
        return math.nan
    return land.surface.water_level_of(rid)


def reach_of(layout, rid):
    land = land_of(layout)
    if land.surface is None or land.source != FINE:
        return 0
    return int(land.surface.water_rooms.get(rid, 0))


def fine_floor(layout, rid):
    if land_of(layout).source != FINE:
        return math.nan
    if map_layout.realised(layout, rid) and not baked_land_room(layout, rid):
        return math.nan
    drawn = baked_floor(layout, rid)
    if math.isnan(drawn):
        return math.nan
    storey = map_layout.storey_of(layout, rid)
    return drawn - storey * LEVEL_HEIGHT if storey != 0 else drawn


def land_under(layout, rid):
    if not has_land(layout) or map_layout.frame_of(layout, rid) != map_layout.WORLD:
        return 0.0
    middle = _middle(layout, rid)
    return at(layout, middle[0] * SIZE, -middle[1] * SIZE)


def stand_height(layout, rid):
    return room_floor(layout, rid) + map_layout.storey_of(layout, rid) * LEVEL_HEIGHT


def raise_of(layout, rid):
    if not math.isnan(fine_floor(layout, rid)):
        return 0.0
    lifts = layout.lifted.lifts
    if lifts and rid in lifts:
        return lifts[rid]
    elevation = layout.land.elevation
    if not elevation:
        return 0.0
    return elevation.get(rid, 0.0)


def band_lift(layout, rid):
    lifts = layout.lifted.lifts
    return lifts.get(rid, 0.0) if lifts else 0.0


def plate_rim(layout, rid):
    surface = land_of(layout).surface
    plate = surface.plates.get(rid) if surface is not None else None
    if not isinstance(plate, dict) or "rim" not in plate or "c" not in plate or len(plate["rim"]) != plate_rims.BEARINGS:
        return {}
    centre = plate["c"]
    return {"centre": v32.mul(v32.v2(float(centre[0]), float(centre[1])), SIZE), "radii": [v32.r(radius) for radius in plate["rim"]]}


def edge_point(layout, rid, side):
    rect = map_layout.rect_of(layout, rid)
    offset = v32.v2(map_layout.OFFSETS[side][0], map_layout.OFFSETS[side][1]) if 0 <= side < 4 else (0.0, 0.0)
    heading = offset if offset != (0.0, 0.0) else (1.0, 0.0)
    reach = math.inf
    if abs(heading[0]) > 0.0001:
        reach = min(reach, rect[2] * 0.5 / abs(heading[0]))
    if abs(heading[1]) > 0.0001:
        reach = min(reach, rect[3] * 0.5 / abs(heading[1]))
    reach *= SIZE
    on_land = land_holds(layout, rid)
    start = v32.mul(v32.center(rect), SIZE)
    plate = plate_rim(layout, rid) if on_land else {}
    if plate:
        start = plate["centre"]
        reach = min(reach - RIM_INSET, plate_rims.radius_toward(plate["radii"], plate_rims.angle_of(heading[0], heading[1])) - RIM_INSET)
    else:
        reach -= EDGE_INSET
    point = v32.add(start, v32.mul(heading, max(reach, 0.0)))
    height = at(layout, point[0], -point[1]) if on_land else stand_height(layout, rid)
    return Vector3(*v32.v3(point[0], height, -point[1]))


def water_near(layout, x, z, reach):
    land = land_of(layout)
    if land.surface is None or land.source != FINE or not land.surface.water_chunks:
        return math.nan
    per = float(land.per)
    ci = gm.roundi((x / SIZE - (land.west - 0.5)) * per - 0.5)
    cj = gm.roundi(((land.north + 0.5) + z / SIZE) * per - 0.5)
    r = math.ceil(reach / (SIZE / per))
    return land.surface.water_level_in(ci - r, ci + r, cj - r, cj + r)


def deck_water_of(layout, rid):
    if map_layout.frame_of(layout, rid) != map_layout.WORLD:
        return math.nan
    middle = _middle(layout, rid)
    return water_near(layout, middle[0] * SIZE, -middle[1] * SIZE, DECK_WATER_REACH)


def deck_water(layout, rid):
    surface = land_of(layout).surface
    if not map_layout.is_deck(layout, rid) and not (surface is not None and rid in surface.water_decks):
        return math.nan
    level = deck_water_of(layout, rid)
    return level if not math.isnan(level) else land_under(layout, rid)


def same_band(layout, a, b):
    lifts = layout.lifted.lifts
    if not lifts:
        return True
    la = lifts.get(a, 0.0)
    lb = lifts.get(b, 0.0)
    if la == lb:
        return True
    return abs(la - lb) < LEVEL_HEIGHT * 0.5 * min(map_layout.scale_of(layout, a), map_layout.scale_of(layout, b))


def seated_floor(layout, baked, rid):
    if not math.isnan(baked) or not map_layout.realised(layout, rid):
        return baked
    drawn = map_layout.space(layout, map_layout.space_of(layout, rid)).get("drawn")
    return float(drawn["ground"]) + raise_of(layout, rid) if isinstance(drawn, dict) else math.nan


def _stood(layout, rid):
    from bake.layout_py import layout_land
    return seated_floor(layout, layout_land.baked_floor(layout, rid), rid)


def ground_under(layout, rid):
    drawn = fine_floor(layout, rid)
    if not math.isnan(drawn):
        return drawn
    stood = _stood(layout, rid)
    return land_under(layout, rid) if math.isnan(stood) else stood - raise_of(layout, rid)


def room_floor(layout, rid):
    drawn = fine_floor(layout, rid)
    if not math.isnan(drawn):
        return drawn
    stood = _stood(layout, rid)
    return land_under(layout, rid) + raise_of(layout, rid) if math.isnan(stood) else stood


def relative_elevation(layout, rid, in_town):
    if in_town and str(map_layout.elevation_record(layout, rid).get("origin", "")) == "hand":
        return 0.0
    return float(layout.land.elevation.get(rid, 0.0))


def entrance_lift(layout, rid):
    space = map_layout.space_of(layout, rid)
    spaces = layout.frames.spaces
    if space == map_layout.WORLD or space not in spaces \
            or not (bool(spaces[space].get("open", False)) or map_layout.miniature_space(layout, space)):
        return 0.0
    in_town = map_layout.drawn_frame(layout, spaces[space]["parent"]) != map_layout.WORLD
    into = str(spaces[space].get("front", {}).get("to", ""))
    return relative_elevation(layout, rid, in_town) - relative_elevation(layout, into, in_town)



def _miniature_on_land(layout, space):
    from bake.layout_py import layout_land
    return layout_land.miniature_on_land(layout, space)


def off_land(layout, rid):
    return map_layout.realised(layout, rid) and abs(float(layout.lifted.lifts.get(rid, 0.0))) > LIFT_OFF_LAND \
        and _miniature_on_land(layout, map_layout.space_of(layout, rid)) and not baked_land_room(layout, rid)


def own_ground(layout, rid):
    if map_layout.frame_of(layout, rid) != map_layout.WORLD or map_layout.storey_of(layout, rid) != 0:
        return False
    if not map_layout.realised(layout, rid):
        return True
    return _miniature_on_land(layout, map_layout.space_of(layout, rid)) and not off_land(layout, rid)


def house(catalogue, layout, rid):
    return catalogue is not None and rid in catalogue.house_floors and rid in layout.rooms and own_ground(layout, rid)


def _floors(layout):
    from bake.layout_py import rule_views
    return rule_views.floors_of(map_layout.catalogue(layout), layout)


def built_by_rule(layout, rid):
    if map_layout.hand_built_floor(layout, rid):
        return True
    if house(map_layout.catalogue(layout), layout, rid):
        return False
    if map_layout.terrain_of(layout, rid) not in PLATE_TERRAINS:
        return False
    return not _floors(layout).natural_terrain(rid)


def built(layout, rid):
    return built_by_rule(layout, rid)


def land_holds(layout, rid):
    if not _on_world_floor(layout, rid):
        return False

    def holds():
        cell = map_layout.cell_of(layout, rid)
        if baked_land_room(layout, rid):
            return owns(layout, cell) and not built(layout, rid)
        if map_layout.realised(layout, rid) and not _miniature_on_land(layout, map_layout.space_of(layout, rid)):
            return False
        if off_land(layout, rid):
            return False
        return owns(layout, cell) and not is_fixed(layout, rid) and not built(layout, rid)
    return surface_answer(layout, layout.version, "r" + rid, holds)


def ground_shape(reads, layout, rid):
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor)
    edge = [] if indoor else terrain_facts.land_edge(reads.catalogue, layout, rid)
    if not relief and edge:
        relief = terrain_facts.flat_relief(reads.catalogue, layout, rid)
    return relief, edge


def surfaced(reads, layout, rid):
    indoor = reads.sky.indoor(rid)
    return (not indoor or bool(reads.floors.natural_terrain(rid)) or house(reads.catalogue.state, layout, rid)) and land_holds(layout, rid)


class Record(Mapping):
    def __init__(self, reads, layout, rid):
        self.reads, self.layout, self.rid = reads, layout, rid
        self.known = {}

    def shape(self):
        if "rl" not in self.known:
            self.known["rl"], self.known["ed"] = ground_shape(self.reads, self.layout, self.rid)
        return self.known

    def value(self, key):
        if key == "f":
            return room_floor(self.layout, self.rid)
        if key == "g":
            under = ground_under(self.layout, self.rid)
            return None if under == room_floor(self.layout, self.rid) else under
        if key in ("rl", "ed"):
            return self.shape()[key] or None
        if key == "s":
            scale = rect_index.relief_scale(self.layout, self.rid)
            return None if scale == 1.0 else scale
        if key == "S":
            return surfaced(self.reads, self.layout, self.rid) or None
        if key == "h":
            return land_holds(self.layout, self.rid) or None
        if key == "q":
            return terrain_facts.grid_floor(self.layout, self.rid) or None
        if key == "e":
            return entrance_lift(self.layout, self.rid) or None
        if key == "bf":
            floor = baked_floor(self.layout, self.rid)
            return None if math.isnan(floor) else floor
        if key == "fd":
            faces = [face_depth.face_depth(self.reads.catalogue, self.layout, self.rid, side) for side in range(4)]
            return faces if any(depth != 0.0 for depth in faces) else None
        raise map_layout.Unported("the 3l ground record's %r (GroundChoice.records) is not ported: step 3l never asks it" % key)

    def __getitem__(self, key):
        found = self.value(key)
        if found is None:
            raise KeyError(key)
        return found

    def get(self, key, default=None):
        found = self.value(key)
        return default if found is None else found

    def __contains__(self, key):
        return self.value(key) is not None

    def __bool__(self):
        return True

    def __iter__(self):
        return (key for key in ("f", "g", "e", "rl", "ed", "s", "h", "q", "S", "bf", "fd") if key in self)

    def __len__(self):
        return sum(1 for _ in self)


class Records(Mapping):
    def __init__(self, reads, layout):
        self.reads, self.layout = reads, layout
        self.held = {}

    def __getitem__(self, rid):
        if rid not in self.layout.rooms:
            raise KeyError(rid)
        if rid not in self.held:
            self.held[rid] = Record(self.reads, self.layout, rid)
        return self.held[rid]

    def __iter__(self):
        return iter(self.layout.rooms)

    def __len__(self):
        return len(self.layout.rooms)
