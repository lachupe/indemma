"""The ground records of GroundChoice (tools/found_gd/ground/ground_choice.gd records): what LayoutFacts.fill stores as layout.grounds, one record a
room in GDScript's key order (f, g, e, rl, hr, ed, rf, ls, s, h, x, w, q, H, O, S, st, rg, ac, ct, ab, gw, pc, dk, bf, fd, hb, then
ground_facts: gc, gt, mh, lo, wg, cg, sp, gr, bg, cr, and mf: the room's whole floor is a model's, FEAT.939), each key one function of the live state. `Records` answers the same keys live to
the way rules' LandLayout (the front stairs, 3l); `records` writes them all (the land steps' 9f), `way_records` the keys the ways steps read
(6w, 8s), the land heights round a room (`ed`) only where its drawn floor asks for them. The room rules' World `w` (sky, sides,
grounds) and the way rules `laid` (the ways step's GroundAsks: gw, pc) are asked only by the keys that need them."""
from __future__ import annotations

import math
from collections.abc import Mapping

from bake.layout_py import elevation_read, face_depth, ground_choice, ground_edges, layout_land, map_elevation, map_layout, rect_index
from bake.layout_py import space_nesting, terrain_facts, town_hill
from bake.layout_py.godot_values import PackedFloat32Array, PackedStringArray
from bake.room_rules.room_facts import water
from bake.room_rules.side_records import boundary
from bake.shared import piece_runner
from bake.shared import relief_height as rm

ORDER = ("f", "g", "e", "rl", "hr", "ed", "rf", "ls", "s", "h", "x", "w", "q", "H", "O", "S", "st", "rg", "ac", "ct", "ab", "gw", "pc", "dk",
         "bf", "fd", "hb", "gc", "gt", "mh", "lo", "wg", "cg", "sp", "gr", "bg", "cr", "mf")
WAY_KEYS = ("f", "g", "e", "rl", "ed", "s", "h", "x", "w", "q", "S", "bf", "fd", "hb")
SURFACED_WAY_KEYS = tuple(key for key in WAY_KEYS if key != "ed")


class Unasked(NotImplementedError):
    pass


def ground_shape(reads, layout, rid, lift=None):
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor, lift=lift)
    edge = [] if indoor and not town_hill.stands(layout, rid) else terrain_facts.land_edge(reads.catalogue, layout, rid)
    if not len(relief) and len(edge):
        relief = terrain_facts.flat_relief(reads.catalogue, layout, rid)
    return relief, edge


def bare_relief(reads, layout, rid):
    """ground_shape()'s relief alone: a grid floor always has an edge, so its land heights need not be read to know it."""
    indoor = reads.sky.indoor(rid)
    relief = terrain_facts.relief_of(reads.catalogue, layout, rid, not indoor)
    if indoor or len(relief) or not (terrain_facts.gridded(layout, rid) or len(terrain_facts.eased_edge(reads.catalogue, layout, rid))):
        return relief
    return terrain_facts.flat_relief(reads.catalogue, layout, rid)


def filled(values):
    return values if len(values) else None


class Grounds:
    def __init__(self, reads, layout, w=None, laid=None, blends=None):
        self.reads, self.layout, self.w, self.laid, self.blends = reads, layout, w, laid, blends
        self.view = reads.catalogue
        self.shapes, self.facts, self.floors, self.lifts = {}, {}, {}, {}
        self.asks = {"f": self.floor, "g": self.under, "e": self.lift, "rl": self.relief, "hr": self.found_relief, "ed": self.edge, "rf": self.plain,
                     "ls": self.land_sides, "s": self.scale, "h": self.holds, "x": self.off_land, "w": self.built, "q": self.on_grid,
                     "H": self.house, "O": self.own_ground, "S": self.surfaced, "st": self.settled, "rg": self.rings, "ac": self.across,
                     "ct": self.controls, "ab": self.banks, "gw": self.way_sides, "pc": self.climbs, "dk": self.deck, "bf": self.baked,
                     "fd": self.faces, "hb": self.beside_on_hill, "gc": self.colour, "gt": self.kind, "mh": self.marsh, "lo": self.open, "wg": self.world_grid,
                     "cg": self.cell_grounds, "sp": self.spans, "gr": self.rects, "bg": self.blend, "cr": self.around,
                     "mf": self.model_floor}
        self.surfaced_asks = dict(self.asks, rl=self.relief_alone)

    def world(self):
        if self.w is None:
            raise Unasked("the ground records' room rules (a World over the live layout) were not given")
        return self.w

    def ways(self):
        if self.laid is None:
            raise Unasked("the ground records' way rules (bake/ways/ground_asks.GroundAsks over the live layout) were not given")
        return self.laid

    def asking(self, w, laid, blends=None):
        self.w, self.laid = w, laid
        if blends is not None:
            self.blends = blends
        return self

    def value(self, rid, key):
        return self.asks[key](rid)

    def record(self, rid):
        return answers(self.asks, ORDER, rid)

    def way_record(self, rid):
        """The keys LandLayout reads. A surfaced room's drawn floor is the land itself (LandLayout.drawn_floor()): its record holds no edge."""
        if self.surfaced(rid):
            return answers(self.surfaced_asks, SURFACED_WAY_KEYS, rid)
        return answers(self.asks, WAY_KEYS, rid)

    def lift_controls(self, rid):
        if rid not in self.lifts:
            self.lifts[rid] = map_elevation.controls(self.view, self.layout, rid)
        return self.lifts[rid]

    def shape(self, rid):
        if rid not in self.shapes:
            lift = None if terrain_facts.gridded(self.layout, rid) else self.lift_controls(rid)
            self.shapes[rid] = ground_shape(self.reads, self.layout, rid, lift=lift)
        return self.shapes[rid]

    def floor_pair(self, rid):
        if rid not in self.floors:
            self.floors[rid] = ground_choice.floor_and_under(self.layout, rid)
        return self.floors[rid]

    def floor(self, rid):
        return self.floor_pair(rid)[0]

    def under(self, rid):
        floor, under = self.floor_pair(rid)
        return None if under == floor else under

    def lift(self, rid):
        return ground_choice.entrance_lift(self.layout, rid) or None

    def relief(self, rid):
        return filled(PackedFloat32Array(self.shape(rid)[0]))

    def found_relief(self, rid):
        return filled(PackedFloat32Array(terrain_facts.found_relief(self.view, self.layout, rid)))

    def relief_alone(self, rid):
        return filled(PackedFloat32Array(bare_relief(self.reads, self.layout, rid)))

    def edge(self, rid):
        return filled(PackedFloat32Array(self.shape(rid)[1]))

    def plain(self, rid):
        if self.reads.sky.indoor(rid):
            return None
        lift = None if terrain_facts.gridded(self.layout, rid) else self.lift_controls(rid)
        plain = terrain_facts.relief_of(self.view, self.layout, rid, False, lift=lift)
        return None if list(plain) == list(self.shape(rid)[0]) else PackedFloat32Array(plain)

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
        return ground_choice.built(self.layout, rid) or None

    def on_grid(self, rid):
        return terrain_facts.grid_floor(self.layout, rid) or None

    def house(self, rid):
        return ground_choice.house(self.view.state, self.layout, rid) or None

    def own_ground(self, rid):
        return ground_choice.own_ground(self.layout, rid) or None

    def surfaced(self, rid):
        if not ground_choice.land_holds(self.layout, rid):
            return None
        if not self.reads.sky.indoor(rid) or self.world().floors.natural_terrain(rid) or ground_choice.house(self.view.state, self.layout, rid):
            return True
        return None

    def model_floor(self, rid):
        surface = ground_choice.land_of(self.layout).surface
        gem = surface.model_floor_of(rid) if surface is not None else None
        if gem and self.surfaced(rid):
            raise ValueError("gems_hand.json %s: floor_of names %s, whose ground the land draws: the floor would lie there twice" % (gem, rid))
        return True if gem else None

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
        return filled(PackedFloat32Array(self.lift_controls(rid)))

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
        return self.ways().way_sides(self.world(), self.layout, rid) or None

    def climbs(self, rid):
        if not self.layout.paths_drawn:
            return None
        return self.ways().climbs(self.world(), rid) or None

    def deck(self, rid):
        return layout_land.deck_over(self.layout, rid) or None

    def baked(self, rid):
        floor = ground_choice.baked_floor(self.layout, rid)
        return None if math.isnan(floor) else floor

    def faces(self, rid):
        faces = [face_depth.face_depth(self.view, self.layout, rid, side) for side in range(4)]
        return faces if any(depth != 0.0 for depth in faces) else None

    def beside_on_hill(self, rid):
        return town_hill.besides(self.layout, rid)

    def ground(self, rid):
        if rid not in self.facts:
            w, layout = self.world(), self.layout
            self.facts[rid] = (water.ground_type(w, rid), ground_edges.lies_open(w, layout, rid))
        return self.facts[rid]

    def colour(self, rid):
        blend = ground_edges.blend_of(self.world(), self.layout, rid, self.blends) if self.blends is not None else None
        return blend[1] if blend is not None else ground_edges.ground_colour(self.world(), rid)

    def kind(self, rid):
        return self.ground(rid)[0]

    def marsh(self, rid):
        return ground_edges.marshiness(self.world(), self.layout, rid) or None

    def open(self, rid):
        return self.ground(rid)[1] or None

    def world_grid(self, rid):
        return ground_edges.world_grid(self.layout, rid) or None

    def cell_grounds(self, rid):
        return filled(ground_edges.cell_grounds(self.world(), self.layout, rid, blends=self.blends))

    def spans(self, rid):
        kind, lies_open = self.ground(rid)
        spans = ground_edges.land_spans(self.world(), self.layout, rid, kind, lies_open)
        return spans if any(spans) else None

    def rects(self, rid):
        return ground_edges.ground_rects(self.world(), self.layout, rid, blends=self.blends) or None

    def blend(self, rid):
        return ground_edges.blend_of(self.world(), self.layout, rid, self.blends) or None

    def around(self, rid):
        around = PackedStringArray(ground_edges.cell_room(self.layout, rid, east, south) for south in (-1, 0, 1) for east in (-1, 0, 1))
        return around if any(around) else None


def answers(asks, keys, rid):
    made = {}
    for key in keys:
        found = asks[key](rid)
        if found is not None:
            made[key] = found
    return made


def records(reads, layout, w, laid, grounds=None):
    map_layout.holes(layout, map_layout.WORLD)
    for space in layout.frames.spaces:
        map_layout.holes(layout, space)
    ground_choice.land_room_ids(layout)
    ids = [str(rid) for rid in layout.rooms]

    def batch(part):
        local = Grounds(reads, layout, w, laid, blends={})
        return [local.record(rid) for rid in part]

    by_id = {rid: rec for part, recs in piece_runner.parts("layout_grounds", ids, batch) for rid, rec in zip(part, recs, strict=True)}
    return {rid: by_id[rid] for rid in ids}


def way_records(layout, w, grounds):
    space_nesting.nested_in(layout, map_layout.WORLD)
    grounds = grounds.asking(w, None)
    return piece_runner.compute("layout_grounds", [str(rid) for rid in layout.rooms], grounds.way_record)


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
