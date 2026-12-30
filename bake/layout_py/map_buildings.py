"""MapBuildings (tools/found_gd/rooms/map_buildings.gd): which rooms stand as one building, its key room and its house plan (rooms and front), over
the room rules' World `w` (words, sky, overlay looks, trees) and the live layout state (frames, rects, beside). The emit's stands, house,
house_front, house_key and keeps_inside ask it."""
from __future__ import annotations

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice as choice
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index as rx
from bake.layout_py import rule_settings, space_nesting, space_schema
from bake.layout_py.godot_values import Rect2, Vector3i
from bake.room_rules import model_doors
from bake.room_rules.room_facts import look, overlay, presentation, words
from bake.room_rules.side_records import boundary, door_models, house_type, kit_house
from bake.shared import exit_rule
from bake.shared.grid import LEVEL_HEIGHT

UP = Vector3i(0, 0, 1)
HEIGHT_TOLERANCE = 0.02
SIDES = ("west", "north", "east", "south")


INT64_MAX = (1 << 63) - 1
INT64_MIN = -(1 << 63)


def to_int(text):
    value, sign, digits = 0, 1, False
    for ch in str(text):
        if "0" <= ch <= "9":
            digits = True
            value = value * 10 + (ord(ch) - 48)
        elif ch == "-" and not digits:
            sign = -1
    if not digits:
        return 0
    signed = value * sign
    return max(INT64_MIN, min(INT64_MAX, signed))


def by_id(rid):
    return to_int(rid), rid


def asked(w, rooms):
    return bool(door_models.asked_for(w, rooms)[1])


def house_inside(w, rooms):
    return any(bool(w.resolve(str(rid)).get("house_inside", False)) for rid in rooms)


def keeps_inside(w, rooms, house):
    return bool(house) and model_doors.has_inside(house.get("model", "")) and (house_inside(w, rooms) or kit_house.named_ruin(w, rooms))


def under_no_lid(w, rooms):
    if house_type.open_by_hand([w.catalogue.keys.get(room, "") for room in rooms]):
        return True
    return kit_house.named_ruin(w, rooms) and not asked(w, rooms)


def unwalled(w, layout, rooms, roof):
    return ml.space_of(layout, rooms[0]) == ml.WORLD and not roof["model_over"] and asked(w, rooms)


def ways_out(rooms_of, rooms, cells, start):
    found = []
    present = set(cells)
    for i in range(min(len(rooms), len(cells))):
        room, cell = str(rooms[i]), cells[i]
        if cell not in start or room not in rooms_of:
            continue
        exits = rooms_of[room]["exits"]
        for side in range(4):
            entry = exits.get(SIDES[side], {})
            if not exit_rule.exit_of(entry) or gm.add3i(cell, ml.OFFSETS[side]) in present:
                continue
            outward = ""
            for target in exit_rule.of_room(rooms_of, room, SIDES[side]):
                if target not in rooms:
                    outward = target
            if outward:
                found.append([cell, side, outward, "DOOR" in entry.get("flags", []), room])
    return found


def front_of(rooms_of, rooms, cells, start):
    best = []
    for way in ways_out(rooms_of, rooms, cells, start):
        if way[3] is True:
            return way
        if not best:
            best = way
    return best


def house_plan(rooms_of, rooms, cells, stands=()):
    own = []
    for room in rooms:
        if str(room) not in own:
            own.append(str(room))
    start = [cell for room, cell in zip(rooms, cells, strict=False) if str(room) in stands] if stands else cells
    return {"rooms": own, "front": front_of(rooms_of, rooms, cells, start)}


def domed(w, rid):
    if rid not in w.catalogue.rooms:
        return False
    said = w.resolve(rid).get("dome")
    if isinstance(said, bool):
        return said
    return words.rx("dome_rule.DOME_WORDS").search(words.normalize(words.joined(w.catalogue, rid))) is not None


def domes(w, rooms):
    found = []
    for room in rooms:
        if str(room) not in found and domed(w, str(room)):
            found.append(str(room))
    return found


def house_front_of(plan):
    front = plan.get("front", [])
    if not front:
        return {}
    return {"room": str(front[4]), "dir": SIDES[int(front[1])], "to": str(front[2]), "door": bool(front[3])}


def house_record(w, plan, ways):
    rooms = plan["rooms"]
    front_asked = house_front_of(plan)
    choice = door_models.standing_for(w, rooms, front_asked)
    if not choice["model"]:
        return {}
    front = choice["front"]
    way = plan["front"]
    if front != front_asked:
        way = next((way for way in ways if way[4] == front["room"] and SIDES[way[1]] == front["dir"]), None)
        if way is None:
            return {}
    record = {"rooms": rooms, "model": choice["model"], "front": way}
    if stands := door_models.stand_rooms(w, rooms):
        record["house_stands"] = stands
    if model_doors.standing_house(choice["model"]):
        record["masonry_foundation"] = True
    return record


def roof_facts(w, rooms_of, rooms, cells, around):
    own, near = [], []
    for room in rooms:
        if str(room) not in own:
            own.append(str(room))
    for room in around:
        if str(room) in w.catalogue.rooms and str(room) not in near:
            near.append(str(room))
    smial = bool(own) and presentation.is_smial(w, own)
    ways = ways_out(rooms_of, rooms, cells, cells)
    house = house_record(w, house_plan(rooms_of, rooms, cells, door_models.stand_rooms(w, own)), ways)
    return {"ways": ways, "smial": smial,
            "elven_roof": presentation.nearest_named(w, near, lambda room: w.sky.stated(room, "elven_roof")),
            "culture_around": presentation.nearest_named(w, near, w.people.kit_culture),
            "house": house, "model_over": smial or bool(str(house.get("model", ""))),
            "keeps_inside": keeps_inside(w, own, house), "domes": domes(w, own)}


def records(w, layout, rooms, shelled, grouped=True):
    index = MapBuildings(w, layout, shelled, grouped)
    keys, clusters = {}, {}
    for room in rooms:
        rid = str(room)
        own = index.key_of(rid)
        if not own:
            continue
        keys[rid] = own
        if own not in clusters:
            cluster = dict(index.building(own))
            cluster["roof"] = roof_facts(w, layout.rooms, cluster["rooms"], cluster["cells"], cluster["rooms"])
            cluster["roof"]["unwalled"] = unwalled(w, layout, cluster["rooms"], cluster["roof"])
            clusters[own] = cluster
    return {"keys": keys, "clusters": clusters, "holes": hole_records(w, layout)}


def hole_records(w, layout):
    found = {}
    for frame in [ml.WORLD] + list(layout.frames.spaces):
        here = {}
        for cell in ml.holes(layout, frame):
            flanking = []
            for side in range(4):
                beyond = gm.add3i(cell, ml.OFFSETS[side])
                for room in ml.taken_by(layout, rx.cell_rect(beyond), frame, beyond[2]):
                    if room not in flanking:
                        flanking.append(room)
            here[space_nesting.hole_key(cell)] = {"flanking": flanking, "roof": roof_facts(w, layout.rooms, [], [cell], flanking)}
        if here:
            found[str(frame)] = here
    return found


class MapBuildings:
    def __init__(self, w, layout, shelled, grouped=True):
        self.w, self.layout, self.shelled, self.grouped = w, layout, shelled, grouped
        self.keys, self.buildings, self.rock, self.street = {}, {}, {}, {}
        self._links = None
        w.sky.forget()

    def prepare_links(self):
        if self._links is not None:
            return self._links
        links = {}
        seen = {}
        for room in sorted(self.layout.rooms, key=by_id):
            for target in self.joined(room):
                if target not in self.layout.rooms:
                    continue
                if target not in seen.setdefault(room, set()):
                    seen[room].add(target)
                    links.setdefault(room, []).append(target)
                if room not in seen.setdefault(target, set()):
                    seen[target].add(room)
                    links.setdefault(target, []).append(room)
        self._links = links
        return links

    def _adjacent(self, room):
        return self.prepare_links().get(room, ())

    def encloses(self, rid):
        return self.w.encloses(rid)

    def stands(self, rid):
        if self.key_of(rid):
            return True
        space = ml.space_of(self.layout, rid) if rid in self.layout.rooms else ml.WORLD
        if space == ml.WORLD:
            return False
        record = ml.space(self.layout, space)
        return space_schema.legend_house(record) and space_schema.front_into(record) == rid

    def aloft(self, rid):
        return presentation.stands_aloft(self.w, rid)

    def key_of(self, rid):
        w, layout = self.w, self.layout
        if not w.catalogue.drawn(rid):
            return ""
        if rid in self.keys:
            return self.keys[rid]
        if rid not in layout.rooms or not self.housed(rid) or self.lidless(rid) or self.aloft(rid) or self.on_street(rid):
            self.keys[rid] = ""
            return ""
        found, queue, seen = [], [rid], {rid: True}
        frame = ml.space_of(layout, rid)
        while queue:
            room = queue.pop(0)
            found.append(room)
            for target in self._adjacent(room):
                if not w.catalogue.drawn(target) or target in seen:
                    continue
                seen[target] = True
                if self.housed(target) and not self.lidless(target) and ml.space_of(layout, target) == frame and not self.aloft(target) and not self.on_street(target):
                    queue.append(target)
        found.sort(key=by_id)
        if self.streets(found) and not self.sunk(found) and not self.under_rock(found):
            for room in found:
                self.keys[room] = ""
            for building in self.off_streets(found):
                if under_no_lid(w, building):
                    continue
                self.register(building)
            return self.keys[rid]
        if not self.sunk(found) and not self.under_rock(found) and not self.streets(found) and not under_no_lid(w, found):
            self.register(found)
        else:
            for room in found:
                self.keys[room] = ""
        return self.keys[rid]

    def on_street(self, rid):
        w, layout = self.w, self.layout
        if not ml.inside_instance(layout, rid):
            return False
        if rid not in self.street:
            frame = ml.space_of(layout, rid)
            found, seen = [rid], {rid}
            for room in found:
                for direction in layout.rooms[room]["exits"]:
                    for target in exit_rule.of_room(layout.rooms, room, direction):
                        if target not in seen and target in layout.rooms and w.catalogue.drawn(target) and ml.space_of(layout, target) == frame \
                                and self.housed(target):
                            seen.add(target)
                            found.append(target)
            streets = self.streets(found)
            kept = {room for building in self.off_streets(found) for room in building} if streets else set()
            for room in found:
                self.street[room] = streets and room not in kept
        return self.street[rid]

    def joined(self, room):
        layout = self.layout
        found = []
        inside = ml.inside_instance(layout, room)
        for direction in layout.rooms[room]["exits"]:
            for target in exit_rule.of_room(layout.rooms, room, direction):
                if target not in found and (not inside or self.stacked(room, target)):
                    found.append(target)
        if not inside:
            return found
        space = ml.space_of(layout, room)
        for side in range(4):
            for other in ml.beside(layout, room, side):
                if str(other) in layout.rooms and str(other) not in found and space_nesting.one_roof(layout, space, room, str(other), self.grouped):
                    found.append(str(other))
        return found

    def stacked(self, room, other):
        layout = self.layout
        return other in layout.rooms and ml.space_of(layout, other) == ml.space_of(layout, room) \
            and rx.rects_overlap(ml.rect_of(layout, room), ml.rect_of(layout, other))

    def housed(self, rid):
        hollowed = (self.w.up_a_tree(rid) and look.hollow_room(self.w, rid)) or rid in self.shelled
        if hollowed and not self.w.resolve(rid).get("building"):
            return False
        if self.encloses(rid):
            return True
        return kit_house.named_ruin(self.w, [rid]) and asked(self.w, [rid])

    def same_house_group(self, a, b):
        layout = self.layout
        if ml.space_of(layout, a) != ml.space_of(layout, b) or ml.storey_of(layout, a) != ml.storey_of(layout, b):
            return False
        ra, rb = self.w.resolve(a), self.w.resolve(b)
        group = str(ra.get("house_group", ""))
        model = str(ra.get("house_model", ""))
        return bool(group and model) and group == str(rb.get("house_group", "")) and model == str(rb.get("house_model", "")) \
            and bool(ra.get(overlay.HOUSE_MODEL_BY_HAND, False)) and bool(rb.get(overlay.HOUSE_MODEL_BY_HAND, False))

    def by_height(self, group):
        layout = self.layout
        parts, placed, neighbours = [], {}, {room: [] for room in group}
        for room in group:
            for target in self.joined(room):
                if target in neighbours:
                    neighbours[room].append(target)
                    neighbours[target].append(room)
        for first in group:
            if first in placed:
                continue
            placed[first] = True
            height = min(ml.scale_of(layout, first), 1.0)
            part, queue = [first], [first]
            while queue:
                room = queue.pop(0)
                for target in neighbours[room]:
                    if target not in placed and (abs(min(ml.scale_of(layout, target), 1.0) - height) <= HEIGHT_TOLERANCE
                                                 or self.same_house_group(room, target)):
                        placed[target] = True
                        part.append(target)
                        queue.append(target)
            parts.append(part)
        return parts

    def register(self, group):
        for whole in self.by_height(group):
            for part in self.one_footprint_per_storey(whole):
                part = sorted(part, key=by_id)
                own = part[0]
                self.buildings[own] = self.describe(own, part)
                for room in part:
                    self.keys[room] = own

    def one_footprint_per_storey(self, part):
        layout = self.layout
        if not ml.inside_instance(layout, part[0]):
            return [part]
        footprints = self.storey_footprints(part)
        footprint_of = {room: i for i, rooms in enumerate(footprints) for room in rooms}
        pieces, taken = [], {}
        for first in range(len(footprints)):
            if first in taken:
                continue
            taken[first] = True
            piece = []
            storeys = {ml.storey_of(layout, str(footprints[first][0])): True}
            queue = [first]
            while queue:
                index = queue.pop(0)
                piece.extend(footprints[index])
                for room in footprints[index]:
                    for target in self._adjacent(room):
                        if target not in footprint_of or footprint_of[target] in taken or ml.storey_of(layout, target) in storeys:
                            continue
                        taken[footprint_of[target]] = True
                        storeys[ml.storey_of(layout, target)] = True
                        queue.append(footprint_of[target])
            pieces.append(piece)
        return pieces

    def storey_footprints(self, part):
        layout = self.layout
        rooms = sorted(part, key=by_id)
        footprints, seen = [], {}
        for first in rooms:
            if first in seen:
                continue
            seen[first] = True
            footprint, queue = [first], [first]
            while queue:
                room = queue.pop()
                rect = gm.rect_grow(ml.rect_of(layout, room), ml.RECT_EPSILON)
                for other in rooms:
                    if other not in seen and ml.storey_of(layout, other) == ml.storey_of(layout, room) and gm.rect_intersects(rect, ml.rect_of(layout, other)):
                        seen[other] = True
                        footprint.append(other)
                        queue.append(other)
            footprints.append(footprint)
        return footprints

    def under_rock(self, group):
        if not group:
            return False
        if group[0] in self.rock:
            return self.rock[group[0]]
        w, rooms = self.w, self.layout.rooms
        queue = list(group)
        seen = {room: True for room in group}
        flooded, opened, rock = [], False, False
        while queue:
            room = queue.pop(0)
            flooded.append(room)
            for direction in rooms[room]["exits"]:
                for target in exit_rule.of_room(rooms, room, direction):
                    if not w.catalogue.drawn(target) or target in seen or target not in rooms:
                        continue
                    seen[target] = True
                    if self.encloses(target):
                        queue.append(target)
                        continue
                    sky = str(w.sky.look_sky(target))
                    opened = opened or sky == "open"
                    rock = rock or sky == "underground"
        result = rock and not opened
        for room in flooded:
            self.rock[room] = result
        return result

    def sunk(self, group):
        return any(self.w.sky.sky(room) == "underground" and not isinstance(self.w.resolve(room).get("building"), bool) for room in group)

    def open_way(self, rid):
        return boundary.open_way(self.w, rid)

    def streets(self, group):
        rooms = {room: True for room in group}
        most = rule_settings.of(self.layout).house_max_rooms
        if len(rooms) <= most:
            return False
        ways = {room: True for room in rooms if self.open_way(room)}
        if len(ways) * 2 > len(rooms):
            return True
        seen = {}
        layout_rooms = self.layout.rooms
        for start in ways:
            if start in seen:
                continue
            count, queue = 0, [start]
            seen[start] = True
            while queue:
                room = queue.pop(0)
                count += 1
                for direction in layout_rooms[room]["exits"]:
                    for target in exit_rule.of_room(layout_rooms, room, direction):
                        if target in ways and target not in seen:
                            seen[target] = True
                            queue.append(target)
            if count > most:
                return True
        return False

    def off_streets(self, group):
        layout_rooms = self.layout.rooms
        members = {room: True for room in group}
        rooms = {}
        for room in group:
            if self.open_way(room):
                continue
            ways = {}
            for direction in layout_rooms[room]["exits"]:
                for target in exit_rule.of_room(layout_rooms, room, direction):
                    if target in members and self.open_way(target):
                        ways[target] = True
            if len(ways) < 2:
                rooms[room] = True
        result, seen = [], {}
        for start in group:
            if start not in rooms or start in seen:
                continue
            building, queue = [], [start]
            seen[start] = True
            while queue:
                room = queue.pop(0)
                building.append(room)
                for target in self.joined(room):
                    if target in rooms and target not in seen:
                        seen[target] = True
                        queue.append(target)
            result.append(building)
        return result

    def lidless(self, rid):
        layout = self.layout
        return ml.group_of(layout, rid) != ml.WORLD and ml.scale_of(layout, rid) < 1.0 - ml.RECT_EPSILON

    def describe(self, key, rooms):
        layout = self.layout
        frame = ml.space_of(layout, key)
        cells, each = [], []
        low, high = gm.MAX3I, gm.MIN3I
        for room in rooms:
            for cell in rx.rect_cells(rx.authored_rect(layout, room), rx.authored_cell(layout, room)[2]):
                each.append(room)
                cells.append(cell)
                low, high = gm.min3i(low, cell), gm.max3i(high, cell)
        span = gm.sub3i(high, low)
        own = [self.occupied(gm.add3i(cell, UP), frame) or self.tower_above(room) for room, cell in zip(each, cells, strict=True)]
        over = [[] if held else self.over(room, self.drawn_part(room, cell)) for room, cell, held in zip(each, cells, own, strict=True)]
        eaves = [[self.eave_reaches(gm.add3i(cell, ml.OFFSETS[side]), cells, frame) for side in range(4)] for cell in cells]
        found = {"rooms": each, "cells": cells, "anchor": key, "ridge_x": span[0] >= span[1], "capped": [held or bool(rooms) for held, rooms in zip(own, over, strict=True)],
                 "eaves": eaves, "house": house_plan(layout.rooms, each, cells, door_models.stand_rooms(self.w, each))}
        return {**found, "over": over} if any(over) else found

    def tower_above(self, room):
        for upper in exit_rule.of_room(self.layout.rooms, room, "up"):
            if ml.storey_of(self.layout, upper) == ml.storey_of(self.layout, room) + 2 and self.w.catalogue.drawn(upper) and room in presentation.wall_top_under(self.w, upper):
                return True
        return False

    def drawn_part(self, room, cell):
        layout = self.layout
        authored, drawn, square = rx.authored_rect(layout, room), ml.rect_of(layout, room), rx.cell_rect(cell)
        low = [max(authored[i], square[i]) for i in (0, 1)]
        high = [min(authored[i] + authored[i + 2], square[i] + square[i + 2]) for i in (0, 1)]
        scale = [drawn[i + 2] / authored[i + 2] for i in (0, 1)]
        return Rect2(*(drawn[i] + (low[i] - authored[i]) * scale[i] for i in (0, 1)), *((high[i] - low[i]) * scale[i] for i in (0, 1)))

    def over(self, room, part):
        layout = self.layout
        frame, space, storey, raised = ml.frame_of(layout, room), ml.space_of(layout, room), ml.storey_of(layout, room), choice.raise_of(layout, room)
        found = []
        for level in (storey, storey + 1):
            for other in ml.taken_by(layout, part, frame, level, [room]):
                rise = (level - storey) * LEVEL_HEIGHT + choice.raise_of(layout, other) - raised
                if ml.space_of(layout, other) != space and rx.same_band(rise, LEVEL_HEIGHT) and self.w.catalogue.drawn(other):
                    found.append(other)
        return sorted(found, key=by_id)

    def occupied(self, cell, frame=ml.WORLD):
        return not ml.is_free(self.layout, rx.cell_rect(cell), frame, cell[2])

    def eave_reaches(self, beside, own, frame=ml.WORLD):
        if beside in own:
            return True
        if self.occupied(gm.add3i(beside, UP), frame):
            return False
        return not any(self.stops_eave(room) for room in ml.taken_by(self.layout, rx.cell_rect(beside), frame, beside[2]))

    def stops_eave(self, rid):
        return self.encloses(rid) or presentation.stands_aloft(self.w, rid)

    def building(self, key):
        return self.buildings.get(key, {})

    def plan_of(self, rid):
        if not self.stands(rid):
            return {}
        key = self.key_of(rid)
        return self.building(key).get("house", {}) if key else house_plan(self.layout.rooms, [rid], [gm.ZERO3I])

    def keeps_inside_of(self, rid):
        key = self.key_of(rid)
        if not key:
            return False
        building, rooms_of = self.building(key), self.layout.rooms
        rooms, cells = building["rooms"], building["cells"]
        house = house_record(self.w, building["house"], ways_out(rooms_of, rooms, cells, cells))
        return keeps_inside(self.w, building["house"]["rooms"], house)
