"""The ground records GroundChoice stands in for once LayoutFacts.fill gave it its overlay (bake/ground/ground_choice.gd records): f, g,
e, rl, ed, s, h, q, S, bf, fd of a room, answered live to the way rules' LandLayout over the layout state (the front stairs, 3l), and the
room's ground shape (relief and edge). No land: a key 3l never asks raises Unported."""
from __future__ import annotations

import math
from collections.abc import Mapping

from bake.layout_py import face_depth, ground_choice, map_layout, rect_index, terrain_facts


def ground_shape(reads, layout, rid):
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor)
    edge = [] if indoor else terrain_facts.land_edge(reads.catalogue, layout, rid)
    if not relief and edge:
        relief = terrain_facts.flat_relief(reads.catalogue, layout, rid)
    return relief, edge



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
            return ground_choice.room_floor(self.layout, self.rid)
        if key == "g":
            under = ground_choice.ground_under(self.layout, self.rid)
            return None if under == ground_choice.room_floor(self.layout, self.rid) else under
        if key in ("rl", "ed"):
            return self.shape()[key] or None
        if key == "s":
            scale = rect_index.relief_scale(self.layout, self.rid)
            return None if scale == 1.0 else scale
        if key == "S":
            return ground_choice.surfaced(self.layout, self.rid) or None
        if key == "h":
            return ground_choice.land_holds(self.layout, self.rid) or None
        if key == "q":
            return terrain_facts.grid_floor(self.layout, self.rid) or None
        if key == "e":
            return ground_choice.entrance_lift(self.layout, self.rid) or None
        if key == "bf":
            floor = ground_choice.baked_floor(self.layout, self.rid)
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
