"""The floor reads of GroundChoice (bake/ground/ground_choice.gd over src/shared/map/height/ground_height.gd), the layout's own
ground object `layout.ground`, as the layout step asks them: no land (step 3l lays the map out before the land is drawn), so a floor
is the drawn space's ground or the elevation, and a room's relief and edge its ground shape. A ground with land (GroundHeight.Source
SAMPLER or FINE) is refused. `Records` answers the ground records GroundChoice stands in for (f, g, e, rl, ed, s, h, q, S, bf, fd) to the way rules'
LandLayout over the layout state."""
from __future__ import annotations

import math
from collections.abc import Mapping

from bake.layout_py import face_depth, map_layout, rect_index, terrain_facts

NONE, SAMPLER, FINE = 0, 1, 2
LEVEL_HEIGHT = 4.6


class LandAsked(NotImplementedError):
    pass


def has_land(layout):
    return layout.ground.land.source != NONE


def _no_land(layout):
    if has_land(layout):
        raise LandAsked("the layout port reads no land: GroundHeight with a land source is the land steps' (6w, 8s)")


def at_cell(layout, cell):
    _no_land(layout)
    return 0.0


def cell_middle(layout, cell, fallback=None):
    if fallback is not None and not has_land(layout):
        return fallback.height_at(cell[0], cell[1])
    return at_cell(layout, (cell[0], cell[1], 0))


def deck_water(layout, rid):
    surface = layout.ground.land.surface
    if not map_layout.is_deck(layout, rid) and not (surface is not None and rid in surface.water_decks):
        return math.nan
    level = deck_water_of(layout, rid)
    return level if not math.isnan(level) else land_under(layout, rid)


def lattice(layout, origin, step, count):
    _no_land(layout)
    return [0.0] * (count * count)


def owns_any(layout):
    return layout.ground.land.source == FINE and layout.ground.land.surface is not None \
        and layout.ground.land.surface.owned_cells > 0


def land_holds(layout, rid):
    if not owns_any(layout) or rid not in layout.rooms or map_layout.frame_of(layout, rid) != map_layout.WORLD \
            or map_layout.storey_of(layout, rid) != 0:
        return False
    raise LandAsked("GroundChoice.land_holds reads the land surface: the land steps' (6w, 8s)")


def baked_floor(layout, rid):
    if layout.ground.land.source != FINE:
        return math.nan
    raise LandAsked("GroundHeight.baked_floor reads the fine land: the land steps' (6w, 8s)")


def raise_of(layout, rid):
    _no_land(layout)
    lifts = layout.lifted.lifts
    if lifts and rid in lifts:
        return lifts[rid]
    elevation = layout.land.elevation
    if not elevation:
        return 0.0
    return elevation.get(rid, 0.0)


def land_under(layout, rid):
    _no_land(layout)
    return 0.0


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


def ground_under(layout, rid):
    stood = seated_floor(layout, math.nan, rid)
    return land_under(layout, rid) if math.isnan(stood) else stood - raise_of(layout, rid)


def room_floor(layout, rid):
    _no_land(layout)
    stood = seated_floor(layout, math.nan, rid)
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



def own_ground(layout, rid):
    if map_layout.frame_of(layout, rid) != map_layout.WORLD or map_layout.storey_of(layout, rid) != 0:
        return False
    if not map_layout.realised(layout, rid):
        return True
    raise map_layout.Unported("GroundChoice.own_ground of a realised room (LayoutLand.miniature_on_land, off_land)")


def house(catalogue, layout, rid):
    return rid in catalogue.house_floors and rid in layout.rooms and own_ground(layout, rid)


def ground_shape(reads, layout, rid):
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor)
    edge = [] if indoor else terrain_facts.land_edge(reads.catalogue, layout, rid)
    if not relief and edge:
        relief = terrain_facts.flat_relief(reads.catalogue, layout, rid)
    return relief, edge


def surfaced(layout, rid):
    if not land_holds(layout, rid):
        return False
    raise LandAsked("GroundChoice.surfaced over land the room holds: the land steps' (6w, 8s)")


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
            return surfaced(self.layout, self.rid) or None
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
