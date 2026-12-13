"""The ground records of GroundChoice (bake/ground/ground_choice.gd records): what LayoutFacts.fill stores as layout.grounds, one record a
room in GDScript's key order (f, g, e, rl, ed, rf, ls, s, h, x, w, q, H, O, S, st, rg, ac, ct, ab, gw, pc, dk, bf, fd, then
ground_facts: gc, gt, mh, lo, wg, cg, sp, gr, bg, cr), each key one function of the live state. `Records` answers the same keys live to
the way rules' LandLayout (the front stairs, 3l); `records` writes them all (the land steps' 9f). The room rules' World `w` (sky, sides,
grounds) and the way rules' LandLayout `laid` are asked only by the keys that need them."""
from __future__ import annotations

import math
from collections.abc import Mapping

from bake.layout_py import elevation_read, face_depth, ground_choice, ground_edges, layout_land, map_elevation, map_layout, rect_index
from bake.layout_py import terrain_facts
from bake.room_rules.room_facts import presentation, water, words
from bake.room_rules.side_records import boundary
from bake.shared import relief_height as rm

ORDER = ("f", "g", "e", "rl", "ed", "rf", "ls", "s", "h", "x", "w", "q", "H", "O", "S", "st", "rg", "ac", "ct", "ab", "gw", "pc", "dk",
         "bf", "fd", "gc", "gt", "mh", "lo", "wg", "cg", "sp", "gr", "bg", "cr")


class Unasked(NotImplementedError):
    pass


def ground_shape(reads, layout, rid):
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor)
    edge = [] if indoor else terrain_facts.land_edge(reads.catalogue, layout, rid)
    if not len(relief) and len(edge):
        relief = terrain_facts.flat_relief(reads.catalogue, layout, rid)
    return relief, edge


def filled(values):
    return values if len(values) else None


class Grounds:
    def __init__(self, reads, layout, w=None, laid=None):
        self.reads, self.layout, self.w, self.laid = reads, layout, w, laid
        self.view = reads.catalogue
        self.shapes, self.facts = {}, {}
        self.asks = {"f": self.floor, "g": self.under, "e": self.lift, "rl": self.relief, "ed": self.edge, "rf": self.plain,
                     "ls": self.land_sides, "s": self.scale, "h": self.holds, "x": self.off_land, "w": self.built, "q": self.on_grid,
                     "H": self.house, "O": self.own_ground, "S": self.surfaced, "st": self.settled, "rg": self.rings, "ac": self.across,
                     "ct": self.controls, "ab": self.banks, "gw": self.way_sides, "pc": self.climbs, "dk": self.deck, "bf": self.baked,
                     "fd": self.faces, "gc": self.colour, "gt": self.kind, "mh": self.marsh, "lo": self.open, "wg": self.world_grid,
                     "cg": self.cell_grounds, "sp": self.spans, "gr": self.rects, "bg": self.blend, "cr": self.around}

    def world(self):
        if self.w is None:
            raise Unasked("the ground records' room rules (a World over the live layout) were not given")
        return self.w

    def ways(self):
        if self.laid is None:
            raise Unasked("the ground records' way rules (a LandLayout over the live layout) were not given")
        return self.laid

    def value(self, rid, key):
        return self.asks[key](rid)

    def record(self, rid):
        made = {}
        for key in ORDER:
            found = self.asks[key](rid)
            if found is not None:
                made[key] = found
        return made

    def shape(self, rid):
        if rid not in self.shapes:
            self.shapes[rid] = ground_shape(self.reads, self.layout, rid)
        return self.shapes[rid]

    def floor(self, rid):
        return ground_choice.room_floor(self.layout, rid)

    def under(self, rid):
        under = ground_choice.ground_under(self.layout, rid)
        return None if under == ground_choice.room_floor(self.layout, rid) else under

    def lift(self, rid):
        return ground_choice.entrance_lift(self.layout, rid) or None

    def relief(self, rid):
        return filled(self.shape(rid)[0])

    def edge(self, rid):
        return filled(self.shape(rid)[1])

    def plain(self, rid):
        plain = terrain_facts.relief_of(self.view, self.layout, rid, False)
        return None if list(plain) == list(self.shape(rid)[0]) else plain

    def land_sides(self, rid):
        sides = [terrain_facts.land_side(self.view, self.layout, rid, side) for side in range(4)]
        return sides if any(kind != rm.NONE for kind in sides) else None

    def scale(self, rid):
        scale = rect_index.relief_scale(self.layout, rid)
        return None if scale == 1.0 else scale

    def holds(self, rid):
        return ground_choice.land_holds(self.layout, rid) or None

    def off_land(self, rid):
        return ground_choice.off_land(self.layout, rid) or None

    def built(self, rid):
        return ground_choice.built(self.view, self.layout, rid) or None

    def on_grid(self, rid):
        return terrain_facts.grid_floor(self.layout, rid) or None

    def house(self, rid):
        return ground_choice.house(self.view, self.layout, rid) or None

    def own_ground(self, rid):
        return ground_choice.own_ground(self.layout, rid) or None

    def surfaced(self, rid):
        if not ground_choice.land_holds(self.layout, rid):
            return None
        if not self.reads.sky.indoor(rid) or self.world().floors.natural_terrain(rid) or ground_choice.house(self.view, self.layout, rid):
            return True
        return None

    def settled(self, rid):
        layout = self.layout
        if map_layout.frame_of(layout, rid) != map_layout.WORLD:
            return None
        return map_layout.settled(layout, map_layout.cell_of(layout, rid), map_layout.WORLD) or None

    def rings(self, rid):
        rings = [boundary.faces_ring(self.world(), rid, side) for side in range(4)]
        return rings if any(rings) else None

    def across(self, rid):
        steps = [map_elevation.across(self.view, self.layout, rid, side) for side in range(4)]
        return steps if any(steps) else None

    def controls(self, rid):
        return filled(map_elevation.controls(self.view, self.layout, rid))

    def banks(self, rid):
        layout = self.layout
        if not map_layout.river_under(layout, rid) and not map_layout.is_deck(layout, rid) and not map_layout.is_bridge(layout, rid):
            return None
        banks = []
        for side in range(4):
            banks.append([str(other) for other in map_layout.beside(layout, rid, side)
                          if map_elevation.abutment(self.view, layout, str(other), (side + 2) % 4, rid,
                                                    elevation_read.water_level(layout, str(other)))])
        return banks if any(banks) else None

    def way_sides(self, rid):
        from bake.ways import ground_reach
        sides = {}
        for direction in map_layout.VERTICAL:
            far = presentation.far_end(self.world(), rid, direction)
            if ground_reach.applies(self.ways(), rid, far):
                sides[direction] = ground_reach.side_toward(self.ways(), rid, far)
        return sides or None

    def climbs(self, rid):
        from bake.ways import ground_look, ledge_courses
        if not self.layout.paths_drawn:
            return None
        found = []
        for record, way in ledge_courses.climbs(self.ways(), rid):
            climb = record["climb"]
            side = int(climb["side"])
            ground_look.look_of(way, "", words.joined(self.world().catalogue, rid), "%s#%d" % (rid, side))
            found.append({"side": side, "direction": "up" if float(climb["rise"]) >= 0.0 else "down", "way": way,
                          "from": record.get("from", ""), "to": record.get("to", ""), "dir": record.get("dir", "")})
        return found or None

    def deck(self, rid):
        return layout_land.deck_over(self.layout, rid) or None

    def baked(self, rid):
        floor = ground_choice.baked_floor(self.layout, rid)
        return None if math.isnan(floor) else floor

    def faces(self, rid):
        faces = [face_depth.face_depth(self.view, self.layout, rid, side) for side in range(4)]
        return faces if any(depth != 0.0 for depth in faces) else None

    def ground(self, rid):
        if rid not in self.facts:
            w, layout = self.world(), self.layout
            self.facts[rid] = (water.ground_type(w, rid), ground_edges.lies_open(w, layout, rid))
        return self.facts[rid]

    def colour(self, rid):
        return ground_edges.ground_colour(self.world(), rid)

    def kind(self, rid):
        return self.ground(rid)[0]

    def marsh(self, rid):
        return ground_edges.marshiness(self.world(), self.layout, rid) or None

    def open(self, rid):
        return self.ground(rid)[1] or None

    def world_grid(self, rid):
        return ground_edges.world_grid(self.layout, rid) or None

    def cell_grounds(self, rid):
        return filled(ground_edges.cell_grounds(self.world(), self.layout, rid))

    def spans(self, rid):
        kind, lies_open = self.ground(rid)
        spans = ground_edges.land_spans(self.world(), self.layout, rid, kind, lies_open)
        return spans if any(spans) else None

    def rects(self, rid):
        return ground_edges.ground_rects(self.world(), self.layout, rid) or None

    def blend(self, rid):
        return ground_edges.blend_ground(self.world(), self.layout, rid) or None

    def around(self, rid):
        around = [ground_edges.cell_room(self.layout, rid, east, south) for south in (-1, 0, 1) for east in (-1, 0, 1)]
        return around if any(around) else None


def records(reads, layout, w, laid):
    grounds = Grounds(reads, layout, w, laid)
    made = {str(rid): grounds.record(str(rid)) for rid in layout.rooms}
    map_layout.holes(layout, map_layout.WORLD)
    for space in layout.frames.spaces:
        map_layout.holes(layout, space)
    return made


class Record(Mapping):
    def __init__(self, grounds, rid):
        self.grounds, self.rid = grounds, rid
        self.known = {}

    def value(self, key):
        if key not in self.known:
            self.known[key] = self.grounds.value(self.rid, key)
        return self.known[key]

    def __getitem__(self, key):
        found = self.value(key)
        if found is None:
            raise KeyError(key)
        return found

    def get(self, key, default=None):
        found = self.value(key)
        return default if found is None else found

    def __contains__(self, key):
        return key in self.grounds.asks and self.value(key) is not None

    def __bool__(self):
        return True

    def __iter__(self):
        return (key for key in ORDER if key in self)

    def __len__(self):
        return sum(1 for _ in self)


class Records(Mapping):
    def __init__(self, reads, layout, w=None, laid=None):
        self.grounds = Grounds(reads, layout, w, laid)
        self.layout = layout
        self.held = {}

    def __getitem__(self, rid):
        if rid not in self.layout.rooms:
            raise KeyError(rid)
        if rid not in self.held:
            self.held[rid] = Record(self.grounds, rid)
        return self.held[rid]

    def __iter__(self):
        return iter(self.layout.rooms)

    def __len__(self):
        return len(self.layout.rooms)
