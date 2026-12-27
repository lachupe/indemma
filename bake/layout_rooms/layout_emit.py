"""The layout step's emit (layer 10 of the layout, FEAT.599): what 3l stores of the laid-out map, read from the live layout state the
port's layers leave (bake/layout_py). One room view a room (room_of: the fields bake/room_rules/room_facts/layout.py reads), one record a
frame's space, the front stairs, the settle sections (storeys, land) and the elevation records, as JSON text gives them: every float as
Godot's JSON.stringify writes it (godot_json)."""
from __future__ import annotations

import math
from collections.abc import Mapping

from bake.layout_py import (elevation_read, ground_choice, land_read, layout_land, map_layout as ml, rect_index as rx, space_doors,
                            space_schema, water_flow)
from bake.layout_py import godot_math as gm
from bake.layout_py import ground_edges, map_buildings, map_elevation, map_presentation, rule_views, town_hill
from bake.layout_py.godot_values import GodotObject, Vector3i
from bake.room_rules.room_facts import layout as room_layout
from bake.shared import exit_rule, piece_runner, store as store_mod, plate_rim
from bake.ways import kinds, plate_fit
from bake.shared import vec32 as v32
from bake.shared import grid

SCHEMA = 14
SIDES = ("west", "north", "east", "south")
DIRECTIONS = ("west", "north", "east", "south", "up", "down")
VERTICAL = ("up", "down")
STACK_REACH = 3
PALISADE_RING_FAMILIES = ("patch", "enclosed")
DIGITS = 14
MAX_DECIMALS = 32


def godot_float(value):
    if value == 0.0:
        return 0.0
    if math.isnan(value) or math.isinf(value):
        return value
    places = min(MAX_DECIMALS, max(1, DIGITS - math.floor(math.log10(abs(value)))))
    return float("%.*f" % (places, value))


def plain(value, number=float):
    if isinstance(value, bool) or value is None or isinstance(value, (int, str)):
        return value
    if isinstance(value, float):
        return number(value)
    if isinstance(value, dict):
        return {str(key): plain(item, number) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [plain(item, number) for item in value]
    raise TypeError("no JSON text for %r" % type(value))


def godot_json(value):
    return plain(value, godot_float)


def strs(values):
    return [str(value) for value in values]


def parent_of(layout, frame):
    return str(ml.space(layout, frame).get("parent", ml.WORLD))


def family_of(layout, space):
    return str(ml.space(layout, space).get("family", ""))


def settlement_of(layout, rid):
    space = ml.space_of(layout, rid)
    while space != ml.WORLD and family_of(layout, space) not in PALISADE_RING_FAMILIES:
        space = parent_of(layout, space)
    return space


def side_door(layout, rid, side):
    door = layout.doors.side_doors.get(rid, {}).get(side, {})
    return {} if bool(door.get("marker", False)) else door


def footprints(layout, frame):
    return layout.claimed.cells.get(frame, {})


def house_model(layout, space):
    record = layout.frames.spaces.get(space)
    return isinstance(record, dict) and bool(record.get("entry", {}).get("house_model", False))


def flow_of(catalogue, layout, rid, beside=None, flows=None):
    if flows is None:
        flows = water_flow.field(catalogue, layout)
    if rid in flows:
        own = flows[rid]
        return v32.mul((own[0], own[1]), own[2])
    total = (0.0, 0.0)
    for side in range(4):
        for other in (ml.beside(layout, rid, side) if beside is None else beside[side]):
            if other in flows:
                there = flows[other]
                total = v32.add(total, v32.mul((there[0], there[1]), there[2]))
    return v32.div(total, 2.0) if v32.length(total) > 0.001 else (0.0, 0.0)


def deck_banks(layout, rid):
    if not ml.is_deck(layout, rid):
        return []
    banks = layout.land.decks[rid][0]
    return [str(banks[0]), str(banks[1])]


def space_record(layout, space):
    record = ml.space(layout, space)
    return {"space": str(space), "family": str(record.get("family", "")), "display": str(record.get("display", "")),
            "door_look": str(record.get("door_look", "")), "front_to": str(ml.front_way(layout, space).get("to", "")),
            "members": strs(record.get("members", [])), "front": str(record.get("front", {}).get("room", "")),
            "claimed": strs(record.get("claimed", [])), "has_claimed": "claimed" in record, "origin": str(record.get("origin", "")),
            "legend_house": space_schema.legend_house(record), "legend_garden": bool(record.get("legend_garden", False)), "house_model": house_model(layout, space)}


def front_view(front):
    return {"room": str(front.get("room", "")), "to": str(front.get("to", "")), "dir": str(front.get("dir", ""))}


def frame_space(layout, frame):
    record = ml.space(layout, frame)
    found = space_record(layout, frame)
    front = ml.front_way(layout, frame) if frame in layout.frames.spaces else {}
    found["has_display"] = "display" in record
    found["icon"] = str(record.get("icon", ""))
    found["front_way"] = front_view(front)
    found["footprints"] = [[cell[0], cell[1], cell[2]] for cell in footprints(layout, frame)]
    return found


def seed_of(layout, space):
    number = space_schema.number_of(layout, space)
    return str(number) if number >= 0 else space


def entered_space(layout, space):
    record = ml.space(layout, space)
    entered = {"icon": str(record.get("icon", "")), "icon_by": str(record.get("icon_by", "")), "kind": str(record.get("kind", "")),
               "display": str(record.get("display", "")), "has_model": "model" in record, "dark": bool(record.get("dark", False)),
               "name": str(record.get("name", "")), "storeys": int(record.get("storeys", 0)), "inside": bool(record.get("inside", False)),
               "footprint_by": str(record.get("footprint_by", "")), "seed": seed_of(layout, space),
               "members": strs(record.get("members", [])), "front": front_view(ml.front_way(layout, space))}
    fit = record.get("front_fit")
    if isinstance(fit, dict) and "size" in fit:
        size = space_schema.fit_units(record, gm.ZERO2)
        entered["fit"] = [size[0], size[1]]
        if "at" in fit:
            entered["at"] = [float(fit["at"][0]), float(fit["at"][1])]
        entered["facing"] = float(fit.get("facing", 0.0))
    for field in ("model_height", "model_scale"):
        if field in record:
            entered[field] = float(record[field])
    if "model_shift" in record:
        entered["model_shift"] = [float(record["model_shift"][0]), float(record["model_shift"][1])]
    return entered


def stacked_rooms(layout, rid, side):
    rect = ml.rect_of(layout, rid)
    storey = ml.storey_of(layout, rid)
    frame = ml.frame_of(layout, rid)
    offset = ml.OFFSETS[side]
    shift = gm.v2(max(offset[0], 0.0) * rect[2] + min(offset[0], 0.0) * 0.5, max(offset[1], 0.0) * rect[3] + min(offset[1], 0.0) * 0.5)
    probe = gm.rect2(gm.add2((rect[0], rect[1]), shift), gm.v2(rect[2] if offset[0] == 0 else 0.5, rect[3] if offset[1] == 0 else 0.5))
    found = []
    for other_storey in range(storey - STACK_REACH, storey + STACK_REACH + 1):
        if other_storey == storey:
            continue
        for other in ml.taken_by(layout, probe, frame, other_storey) + (ml.taken_by(layout, rect, frame, other_storey) if other_storey > storey else []):
            found.append(other)
    return found


def path_view(record):
    crossings = [[crossing.cell[0], crossing.cell[1], crossing.side, crossing.offset] for crossing in record.crossings]
    return {"from": record.props["from"], "to": record.to, "pivot": record.pivot, "dir": record.dir, "kind": record.kind, "river": record.river,
            "enter_side": record.enter_side, "crossings": crossings, "steep": record.steep, "climb": record.climb}


def portal_view(layout, found):
    into = str(found.get("space", found.get("id", "")))
    portal = {"dir": str(found.get("dir", "")), "space": into, "look": str(found.get("look", "")), "icon": str(found.get("icon", "")),
              "model": str(found.get("model", "")), "by": str(found.get("by", "")), "into": entered_space(layout, into)}
    if "hand_front" in found:
        portal["hand_front"] = found["hand_front"]
    elif found.get("front") and portal["look"] == "door" and portal["into"]["footprint_by"] == "none" and portal["dir"] in SIDES:
        rid, side = found["room"], SIDES.index(portal["dir"])
        across = [far for direction in VERTICAL for far in ml.of_room(layout, rid, direction)
                  if far in ml.beside(layout, rid, side) and (town_hill.stands(layout, rid) or town_hill.stands(layout, far))]
        if len(across) == 1:
            portal["hill_across"] = across[0]
    return portal


def parents_of(layout, space):
    parents = []
    up = space
    for _ in range(64):
        if up == ml.WORLD:
            break
        up = parent_of(layout, up)
        parents.append(str(up))
    return parents


def sides(each):
    return [each(side) for side in range(4)]


def around_of(layout, rid):
    frame, cell = ml.frame_of(layout, rid), ml.cell_of(layout, rid)
    return [list(ml.rooms_at(layout, frame, gm.add3i(cell, Vector3i(x, y, 0)))) for y in range(-1, 2) for x in range(-1, 2) if x != 0 or y != 0]


def footprint_beside(layout, rid, side):
    if ml.frame_of(layout, rid) != ml.WORLD:
        return {}
    printed = footprints(layout, ml.WORLD).get(gm.add3i(ml.cell_of(layout, rid), ml.OFFSETS[side]))
    return space_record(layout, str(printed)) if printed is not None else {}


def steps_of(catalogue, layout, rid, beside=None):
    frame, cell = ml.frame_of(layout, rid), ml.cell_of(layout, rid)
    steps = {}
    for direction in DIRECTIONS:
        side = SIDES.index(direction) if direction in SIDES else -1
        each = {}
        for target in exit_rule.of_room(catalogue.rooms, rid, direction):
            if side >= 0:
                adjacent = rx.adjacent(layout, rid, target, side)
            else:
                adjacent = ml.frame_of(layout, rid) == ml.frame_of(layout, target) \
                    and gm.sub3i(ml.cell_of(layout, target), cell) == Vector3i(0, 0, 1 if direction == "up" else -1)
            rise = rx.room_transform(layout, target, frame, cell)[10] - rx.room_transform(layout, rid, frame, cell)[10]
            if side >= 0 and target in (ml.beside(layout, rid, side) if beside is None else beside[side]):
                gap = town_hill.side_gap(layout, rid, target, side)
                rise = rise if gap is None else gap
            each[target] = {"adjacent": adjacent, "rise": rise}
        if each:
            steps[direction] = each
    return steps


def eased_of(layout, rid, beside=None):
    eased = []
    for side in range(4):
        for other in (ml.beside(layout, rid, side) if beside is None else beside[side]):
            if str(other) not in eased and elevation_read.eased_between(layout, rid, str(other)):
                eased.append(str(other))
    return eased


def under_of(layout, rid):
    space = ml.space_of(layout, rid)
    return list(ml.taken_by(layout, rx.rect_in(layout, rid, space), space, ml.cell_of(layout, rid)[2] - 1))


def level_of(layout, rid):
    space = ml.space_of(layout, rid)
    return [[other, ground_choice.room_floor(layout, other)]
            for other in ml.taken_by(layout, rx.rect_in(layout, rid, space), space, ml.cell_of(layout, rid)[2], [rid])]


def settlement_record(layout, rid):
    village = settlement_of(layout, rid)
    return space_record(layout, village) if village != ml.WORLD else {}


def world_of(layout, rid):
    placed = rx.room_transform(layout, rid)
    return [placed[9], placed[11], placed[0], placed[2], placed[6], placed[8]]


def own_record(layout, rid):
    return ml.space(layout, ml.space_of(layout, rid))


class Emit:
    def __init__(self, catalogue, overlay, readers):
        self.catalogue = catalogue
        self.overlay = overlay
        self.layout = catalogue.layout
        self.readers = readers
        layout, r = self.layout, readers
        self.fields = {
            "deck_over": lambda rid: layout_land.deck_over(layout, rid),
            "under_bridge": lambda rid: land_read.under_bridge(layout, rid),
            "river_under": lambda rid: ml.river_under(layout, rid),
            "deck_banks": lambda rid: deck_banks(layout, rid),
            "flow": lambda rid: list(flow_of(catalogue, layout, rid)),
            "by_cell": lambda rid: elevation_read.by_cell(layout, rid),
            "cell_rooms": lambda rid: [rid if east == 0 and south == 0 else r.cell_room(rid, east, south) for south in range(-1, 2) for east in range(-1, 2)],
            "settlement": lambda rid: settlement_record(layout, rid),
            "frame": lambda rid: str(ml.frame_of(layout, rid)),
            "space": lambda rid: str(ml.space_of(layout, rid)),
            "family": lambda rid: family_of(layout, ml.space_of(layout, rid)),
            "walls": lambda rid: str(own_record(layout, rid).get("entry", {}).get("walls", "")),
            "parents": lambda rid: parents_of(layout, ml.space_of(layout, rid)),
            "group": lambda rid: str(ml.group_of(layout, rid)),
            "cell": lambda rid: list(ml.cell_of(layout, rid)),
            "centre": lambda rid: list(ml.centre_of(layout, rid)),
            "size": lambda rid: list(ml.dims_of(layout, rid)),
            "scale": lambda rid: ml.scale_of(layout, rid),
            "realised": lambda rid: ml.realised(layout, rid),
            "floor": lambda rid: ground_choice.room_floor(layout, rid),
            "beside": lambda rid: sides(lambda side: list(ml.beside(layout, rid, side))),
            "around": lambda rid: around_of(layout, rid),
            "side_door": lambda rid: sides(lambda side: bool(side_door(layout, rid, side))),
            "door_only": lambda rid: sides(lambda side: ml.door_only(layout, rid, side)),
            "outer_portal": lambda rid: sides(lambda side: str(space_doors.outer_portal(layout, rid, side))),
            "inner_footprint": lambda rid: sides(lambda side: bool(space_doors.inner_footprint(layout, rid, side))),
            "side_models": lambda rid: list(ml.side_models_of(layout, rid).keys()),
            "incoming": lambda rid: list(layout.frames.incoming.get(rid, [])),
            "steps": lambda rid: steps_of(catalogue, layout, rid),
            "paths": lambda rid: [path_view(path) for path in ml.paths_touching(layout, rid)],
            "under": lambda rid: under_of(layout, rid),
            "level": lambda rid: level_of(layout, rid),
            "side_door_inside": lambda rid: sides(lambda side: bool(side_door(layout, rid, side).get("inside", False))),
            "homes": lambda rid: sides(lambda side: space_record(layout, ml.door_only(layout, rid, side)) if ml.door_only(layout, rid, side) else {}),
            "edge_rooms": lambda rid: sides(lambda side: [strs(ml.rooms_at(layout, ml.frame_of(layout, rid), edge)) for edge in ml.edge_cells(layout, rid, side)]),
            "stacked": lambda rid: sides(lambda side: stacked_rooms(layout, rid, side)),
            "footprint_beside": lambda rid: sides(lambda side: footprint_beside(layout, rid, side)),
            "raised_face": lambda rid: sides(lambda side: r.raised_face(rid, side)),
            "portals": lambda rid: [portal_view(layout, found) for found in layout.doors.portals_from.get(rid, [])],
            "eased": lambda rid: eased_of(layout, rid),
            "fall_cell": lambda rid: rid in layout.falls,
            "authored_storey": lambda rid: rx.authored_cell(layout, rid)[2],
            "stands": lambda rid: r.stands(rid),
            "house": lambda rid: strs(r.plan_of(rid).get("rooms", [])),
            "house_front": lambda rid: map_buildings.house_front_of(r.plan_of(rid)),
            "house_key": lambda rid: r.key_of(rid),
            "keeps_inside": lambda rid: r.keeps_inside(rid),
            "is_deck": lambda rid: ml.is_deck(layout, rid),
            "fronts_from": lambda rid: rid in layout.frames.fronts_from,
            "has_side_doors": lambda rid: rid in layout.doors.side_doors,
            "own_space": lambda rid: space_record(layout, ml.space_of(layout, rid)),
            "space_door_only": lambda rid: space_schema.door_only(own_record(layout, rid)),
            "front_way": lambda rid: front_view(ml.front_way(layout, ml.space_of(layout, rid))),
            "world": lambda rid: world_of(layout, rid),
        }

    def holds(self, rid, name):
        if name == "own_size":
            return rid in self.layout.rects.sizes
        if name == "ways":
            return any(direction in self.catalogue.rooms[rid]["exits"] for direction in VERTICAL)
        if name == "grounds_differ":
            return ml.frame_of(self.layout, rid) != ml.WORLD
        return name in self.fields

    def field(self, rid, name):
        if name == "own_size":
            return True
        if name == "ways":
            return {direction: self.readers.way_of(rid, direction) for direction in VERTICAL if direction in self.catalogue.rooms[rid]["exits"]}
        if name == "grounds_differ":
            return self.readers.grounds_differ(rid)
        return self.fields[name](rid)

    def room_of(self, rid, flows=None):
        layout = self.layout
        beside = [list(ml.beside(layout, rid, side)) for side in range(4)]
        over = {
            "beside": beside,
            "flow": list(flow_of(self.catalogue, layout, rid, beside, flows)),
            "eased": eased_of(layout, rid, beside),
            "steps": steps_of(self.catalogue, layout, rid, beside),
        }
        view = {name: over[name] if name in over else made(rid) for name, made in self.fields.items()}
        for name in ("own_size", "ways"):
            if self.holds(rid, name):
                view[name] = self.field(rid, name)
        return view

    def rooms(self, only=None):
        layout = self.layout
        ml.build_incoming(layout)
        self.readers.buildings.prepare_links()
        flows = water_flow.field(self.catalogue, layout)
        ids = [str(key) for key in (self.catalogue.rooms if only is None else only)]

        def emit_one(rid):
            view = self.room_of(rid, flows=flows)
            frame = ml.frame_of(layout, rid)
            if frame != ml.WORLD:
                view["grounds_differ"] = self.field(rid, "grounds_differ")
            return rid, store_mod.Encoded(store_mod.canon(godot_json(view))), frame

        batches = [made for _, made in piece_runner.parts("layout_rooms", ids, lambda part: [emit_one(rid) for rid in part])]
        rooms, spaces = {}, {}
        for batch in batches:
            for rid, view, frame in batch:
                rooms[rid] = view
                if frame != ml.WORLD and str(frame) not in spaces:
                    spaces[str(frame)] = frame_space(layout, frame)
        return rooms, spaces


def elevation_of(layout):
    records = []
    for group in layout.elevation_groups:
        if not bool(group["raised"]):
            continue
        for pair in group["pairs"]:
            words = pair.get("words", ["none"])
            if str(words[0]) == "none":
                continue
            sentence = str(pair.get("sentence_lower", "")) or str(pair.get("sentence_upper", ""))
            records.append({"upper": str(pair["upper"]), "lower": str(pair["lower"]), "group_kind": str(group["kind"]), "word": str(words[0]),
                            "step": float(pair.get("step", words[1])), "found": str(words[2]), "where": str(words[3]), "sentence": sentence,
                            "step_by": str(pair.get("step_by", ""))})
    return gm.sorted_by(records, lambda a, b: [int(a["lower"]), int(a["upper"])] < [int(b["lower"]), int(b["upper"])])


def settle_of(catalogue, layout):
    surface_ids = []
    land = {}
    for rid in catalogue.rooms:
        if ml.frame_of(layout, rid) != ml.WORLD or ml.realised(layout, rid):
            continue
        surface_ids.append(rid)
        land[rid] = ground_choice.at_cell(layout, ml.cell_of(layout, rid))
    under_bridges = layout.land.under
    under = [[rid, str(entry[0]), str(entry[1]), str(entry[2])] for rid, entry in under_bridges.items()]
    decks = {rid: [[str(banks[0]), str(banks[1]), int(banks[2])] for banks in pairs] for rid, pairs in layout.land.decks.items()}
    bridges = list(layout.land.bridges.keys())
    asked = {}
    for rid in bridges:
        asked[rid] = True
    for rid in decks:
        asked[rid] = True
    for rid in under_bridges:
        asked[str(under_bridges[rid][0])] = True
    afloat = [rid for rid in asked if layout_land.afloat_by_hand(layout, rid)]
    over = [rid for rid in asked if layout_land.over_by_hand(layout, rid)]
    frames, spaces = {}, {}
    for bridge in asked:
        if bridge not in catalogue.rooms:
            continue
        for direction in ml.HORIZONTAL:
            for bank in exit_rule.of_room(layout.rooms, bridge, direction):
                if ml.frame_of(layout, bank) == ml.WORLD and not ml.realised(layout, bank):
                    continue
                space = ml.space_of(layout, bank)
                frames[bank] = str(space)
                if str(space) in spaces:
                    continue
                record = ml.space(layout, space)
                level = record.get("level", {})
                claims = footprints(layout, record.get("parent", ml.WORLD))
                cells = [[cell[0], cell[1], cell[2]] for cell, holder in claims.items() if holder == space]
                spaces[str(space)] = {"floor": str(level.get("floor", "")), "land": float(level.get("land", 0.0)), "cells": cells,
                                      "front_room": space_schema.front_room(record), "miniature": ml.miniature_space(layout, space)}
    house_floors = [rid for rid in surface_ids if ground_choice.house(catalogue, layout, rid)]
    built_floors = [rid for rid in catalogue.rooms if ml.hand_built_floor(layout, rid)]
    return {"storeys": layout.storey_rule,
            "land": {"bridges": bridges, "decks": decks, "under": under, "afloat": afloat, "over_by_hand": over, "frames": frames, "spaces": spaces,
                     "house_floors": house_floors, "built_floors": built_floors, "land": land, "way_down_reach": plate_fit.small_plate_reach(), "way_hole_margin": plate_rim.HOLE_MARGIN}}


class Readers:
    def __init__(self, catalogue, overlay, layout):
        self.layout, self.world = layout, None
        self.view = rule_views.Reads(catalogue, overlay, layout).catalogue

    def raised_face(self, rid, side):
        return map_presentation.raised_face(self.view, self.layout, rid, side)

    def cell_room(self, rid, east, south):
        return ground_edges.cell_room(self.layout, rid, east, south)

    def attach(self, world):
        self.world = world
        self.buildings = map_buildings.MapBuildings(world, self.layout, map_elevation.shelled(self.view))

    def stands(self, rid):
        return self.buildings.stands(rid)

    def key_of(self, rid):
        return self.buildings.key_of(rid)

    def plan_of(self, rid):
        return self.buildings.plan_of(rid)

    def keeps_inside(self, rid):
        return self.buildings.keeps_inside_of(rid)

    def grounds_differ(self, rid):
        return bool(ground_edges.cell_grounds(self.world, self.layout, rid))

    def way_of(self, rid, direction):
        return kinds.way_of(self.world, rid, direction)


class LiveRoom(Mapping):
    def __init__(self, emit, rid):
        self.emit, self.rid = emit, rid
        self.made, self.at = {}, None

    def __getitem__(self, name):
        if not self.emit.holds(self.rid, name):
            raise KeyError(name)
        now = ml.version_stamp(self.emit.layout)
        if now != self.at:
            self.made, self.at = {}, now
        if name not in self.made:
            self.made[name] = plain(self.emit.field(self.rid, name))
        return self.made[name]

    def names(self):
        return (name for name in list(self.emit.fields) + ["own_size", "ways", "grounds_differ"] if self.emit.holds(self.rid, name))

    def __iter__(self):
        return iter(list(self.names()))

    def __len__(self):
        return sum(1 for _ in self.names())

    def __bool__(self):
        return any(True for _ in self.names())


class LiveSpaces(Mapping):
    def __init__(self, layout):
        self.layout = layout

    def __getitem__(self, space):
        if space not in self.layout.frames.spaces:
            raise KeyError(space)
        return plain(frame_space(self.layout, space))

    def __iter__(self):
        return iter(self.layout.frames.spaces)

    def __len__(self):
        return len(self.layout.frames.spaces)


class LiveLayout(room_layout.Layout):
    def __init__(self, emit):
        self.emit = emit
        self.at = ml.version_stamp(emit.layout)
        room_layout.Layout.__init__(self, {str(rid): LiveRoom(emit, str(rid)) for rid in emit.catalogue.rooms}, True, False, LiveSpaces(emit.layout))

    @property
    def paths_drawn(self):
        return bool(self.emit.layout.paths_drawn)

    @paths_drawn.setter
    def paths_drawn(self, value):
        pass

    @property
    def has_elevation(self):
        return ml.has_elevation(self.emit.layout)

    @has_elevation.setter
    def has_elevation(self, value):
        pass

    @property
    def framed_sides(self):
        return self.emit.layout.framed_sides

    @framed_sides.setter
    def framed_sides(self, value):
        pass

    def beside_stamp(self):
        return ml.version_stamp(self.emit.layout)

    def fresh(self):
        now = ml.version_stamp(self.emit.layout)
        if now != self.at:
            self._spaces, self._frames, self.at = None, None, now

    def space_rooms(self, space):
        self.fresh()
        return room_layout.Layout.space_rooms(self, space)

    def frame_rooms(self, frame):
        self.fresh()
        return room_layout.Layout.frame_rooms(self, frame)
