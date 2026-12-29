#!/usr/bin/env python3
import itertools
import json
import os
import posixpath
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import hand_exits_meet as meet  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.shared import map_seed, paths  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402

CELL = 16.0
DOOR = 4.0
SPACES = {"dwarf-small-waiting-room": "space:a-waiting-room", "dwarf-small-old-tomb": "space:entrance-to-the-old-tomb",
          "dwarf-small-entrance-tomb": "space:entrance-of-a-tomb"}
PIER = 1.2
WALKWAY = 2.0
BODY = 0.5
STEP = 0.25
SEAT = 0.55
RISE = {"119483": 4.0, "119484": 8.0, "14697": 3.0, "14700": 1.5, "14701": 2.0, "103343": None, "103344": 4.0,
        "103345": 1.5, "12918": 4.0, "12919": 2.0, "12920": 2.5}
ABOVE = (("119483", "14550"), ("103343", "1514"), ("12918", "12899"))
RUINED = ("12918", "12919", "12920")
OLD = re.compile(r"^(wallkits/(?!low_walls/|eaves/)|cavekit/|dungeonkit/)")


def pieces(tree):
    if isinstance(tree, dict):
        for name, value in tree.items():
            if isinstance(value, dict) and "path" in value and "width" in value:
                yield name, value
            else:
                yield from pieces(value)


def files_of(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for name, held in value.items():
            if name not in ("size", "pair", "single"):
                yield from files_of(held)
    elif isinstance(value, list):
        for held in value:
            yield from files_of(held)


def from_rect(point, rect):
    x, y = point
    west, south, east, north = rect
    return (max(west - x, 0.0, x - east) ** 2 + max(south - y, 0.0, y - north) ** 2) ** 0.5


def from_line(start, end, rect):
    return min(from_rect((start[0] + (end[0] - start[0]) * i / 400.0, start[1] + (end[1] - start[1]) * i / 400.0), rect)
               for i in range(401))


def walkable(start, end, half, rects):
    def cell(point):
        return tuple(round(max(-half[i] + BODY, min(half[i] - BODY, point[i])) / STEP) for i in (0, 1))

    goal, reached = cell(end), {cell(start)}
    todo = list(reached)
    while todo:
        x, y = todo.pop()
        if (x, y) == goal:
            return True
        for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            point = (near[0] * STEP, near[1] * STEP)
            if near in reached or any(abs(point[i]) > half[i] - BODY + 1e-6 for i in (0, 1)):
                continue
            if all(from_rect(point, rect) >= BODY for rect in rects):
                reached.add(near)
                todo.append(near)
    return False


def load(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


class DwarvenSmallPlaces(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms = meet.map_rooms()
        cls.layer = load("data", "overlays", "layout_hand.json")
        cls.readings = load("data", "overlays", "readings.json")["rooms"]
        cls.members = meet.space_members()
        cls.sizes = dict(pieces(load("data", "props", "imported_pieces.json")))
        cls.words = {str(room.id): {"name": room.first("name", ""), "description": room.first("description", "")}
                     for room in map_seed.read_cached(paths.map_path()).rooms}
        cls.places = {name: [move["room"][4:] for move in load("tools", "place_by_hand", name + ".json")["rooms"]]
                      for name in SPACES}

    def frame(self, id):
        return next(name for name, ids in self.places.items() if id in ids)

    def box(self, id):
        entry = self.layer["rooms"][self.rooms[id].key]
        return meet.spot(self.rooms[id], entry, self.members).held

    def ways(self, ids):
        for id in ids:
            for direction, targets in self.rooms[id].exits:
                for target in targets:
                    if target in ids:
                        yield id, direction, target

    def test_rooms_do_not_overlap(self):
        for name, ids in self.places.items():
            for a, b in itertools.combinations(ids, 2):
                one, two = self.box(a), self.box(b)
                if one.storey != two.storey:
                    continue
                across = meet.overlap(one.west(), one.east(), two.west(), two.east())
                along = meet.overlap(one.south(), one.north(), two.south(), two.north())
                self.assertFalse(across > 1e-6 and along > 1e-6, (name, a, b))

    def test_every_way_inside_a_place_meets_on_one_floor_with_a_door_width(self):
        for name, ids in self.places.items():
            for a, direction, b in self.ways(ids):
                self.assertIn(direction, meet.LEVEL, (name, a, b))
                one, two = self.box(a), self.box(b)
                self.assertTrue(meet.beside(one, two, direction), (name, a, direction, b))
                self.assertEqual(one.storey * LEVEL_HEIGHT, two.storey * LEVEL_HEIGHT, (name, a, b))
                if direction in ("east", "west"):
                    shared = meet.overlap(one.south(), one.north(), two.south(), two.north())
                else:
                    shared = meet.overlap(one.west(), one.east(), two.west(), two.east())
                self.assertGreaterEqual(shared * CELL, DOOR, (name, a, b))

    def hand(self, id):
        return self.readings.get(self.rooms[id].key, {}).get("hand", [])

    def footprint(self, item):
        x, y = item["at"]
        width = depth = PIER
        if "pieces" in item:
            piece = self.sizes[item["pieces"][0]]
            scale = item["height"] / piece["height"]
            width, depth = piece["width"] * scale, piece["depth"] * scale
            if item["facing"] % 180 == 90:
                width, depth = depth, width
        return (x - width / 2, y - depth / 2, x + width / 2, y + depth / 2)

    def half(self, id):
        box = self.box(id)
        return (box.w * CELL / 2, box.h * CELL / 2)

    def doors(self, id, ids):
        box = self.box(id)
        out = []
        for direction, targets in self.rooms[id].exits:
            if direction not in meet.LEVEL:
                continue
            for target in targets:
                if target not in ids:
                    continue
                other = self.box(target)
                if direction in ("east", "west"):
                    x = (box.east() if direction == "east" else box.west()) - box.x
                    y = (max(box.south(), other.south()) + min(box.north(), other.north())) / 2 - box.y
                else:
                    x = (max(box.west(), other.west()) + min(box.east(), other.east())) / 2 - box.x
                    y = (box.north() if direction == "north" else box.south()) - box.y
                out.append((x * CELL, y * CELL))
        return out

    def test_hand_things_stand_inside_their_room_and_clear_of_its_doors(self):
        for name, ids in self.places.items():
            for id in ids:
                half = self.half(id)
                for item in self.hand(id):
                    rect = self.footprint(item)
                    for i in (0, 1):
                        self.assertGreater(rect[i], -half[i] + 0.5, (name, id, item["at"]))
                        self.assertLess(rect[i + 2], half[i] - 0.5, (name, id, item["at"]))
                    for door in self.doors(id, ids):
                        self.assertGreaterEqual(from_rect(door, rect), WALKWAY, (name, id, item["at"]))

    def test_every_pair_of_ways_has_a_route(self):
        for name, ids in self.places.items():
            for id in ids:
                rects = [self.footprint(item) for item in self.hand(id)]
                for one, two in itertools.combinations(self.doors(id, ids), 2):
                    self.assertTrue(walkable(one, two, self.half(id), rects), (name, id, one, two))

    def test_fallen_stone_lies_clear_of_the_straight_line_between_ways(self):
        for name, ids in self.places.items():
            for id in ids:
                for one, two in itertools.combinations(self.doors(id, ids), 2):
                    for item in self.hand(id):
                        if item["prop"] == "rubble":
                            self.assertGreaterEqual(from_line(one, two, self.footprint(item)), WALKWAY, (name, id, item["at"]))

    def test_the_ceilings_stand_at_their_heights(self):
        for id, rise in RISE.items():
            self.assertEqual(self.readings.get(self.rooms[id].key, {}).get("ceiling_rise"), rise, id)

    def test_no_room_hangs_above_another(self):
        ids = [id for held in self.places.values() for id in held]
        for id in ids:
            self.assertEqual(self.box(id).storey, 0, id)
        pairs = [(self.box(a), self.box(b), a, b) for a, b in itertools.combinations(ids, 2) if self.frame(a) == self.frame(b)]
        for low, high in ABOVE:
            spot = meet.spot(self.rooms[high], self.layer["rooms"].get(self.rooms[high].key), self.members)
            if spot is not None and spot.held is not None:
                pairs.append((self.box(low), spot.held, low, high))
        for one, two, a, b in pairs:
            across = meet.overlap(one.west(), one.east(), two.west(), two.east())
            along = meet.overlap(one.south(), one.north(), two.south(), two.north())
            self.assertFalse(across > 1e-6 and along > 1e-6, (a, b))

    def test_every_room_of_these_places_is_fitted_with_the_dwarven_kit(self):
        kit = load("data", "props", "wall_kits.json")["kits"]["dwarven"]
        for name, ids in self.places.items():
            for id in ids:
                space = SPACES[name]
                held = space in kit["fitted_halls"] or self.rooms[id].key in kit["fitted_rooms"].get(space, [])
                self.assertTrue(held, (name, id))

    def test_no_side_of_these_places_names_an_old_wall_piece(self):
        if not hasattr(wall_kits, "dwarven_wall"):
            self.skipTest("waits for the general dwarven rule of fix/no-old-kits-1229")
        for ids in self.places.values():
            for id in ids:
                asked = "dwarven_ruined" if id in RUINED else "dwarven"
                kit = wall_kits.renewed("worked", asked, "", {}, "dwarven", self.words[id])[0]
                rows = [wall_kits.row(kit), wall_kits.row(wall_kits.natural_face("dwarven", self.words[id]["name"]))]
                files = [wall_kits.kit_file(file) for row in rows
                         for part in ("files", "pillar_parts", "variants", "own_leaf") for file in files_of(row.get(part, {}))
                         if "/" in file]
                for side in ("north", "east", "south", "west"):
                    with self.subTest(room=id, side=side, kit=kit):
                        self.assertTrue(files)
                        self.assertEqual([file for file in files if OLD.match(posixpath.normpath(file))], [])

    def test_the_hand_lines_load(self):
        for ids in self.places.values():
            for id in ids:
                self.assertEqual(overlay_check.hand_error(self.readings.get(self.rooms[id].key, {}).get("hand", [])), "", id)

    def test_the_smaller_chamber_keeps_the_hidden_door_centred(self):
        outer, inner = self.box("14701"), self.box("14700")
        self.assertLessEqual(inner.w * inner.h, outer.w * outer.h * .6)
        self.assertEqual(inner.w, inner.h)
        self.assertEqual(inner.west(), outer.east())
        self.assertEqual(inner.y, outer.y)
        room = next(room for room in map_seed.read_cached(paths.map_path()).rooms if room.id == 14701)
        way = next(way for way in room.exits if "14700" in way.to)
        self.assertEqual(way.dir, "east")
        self.assertIn("HIDDEN", way.door_flags)

    def test_looted_tomb_keeps_the_body_outside_its_wooden_coffin(self):
        reading = self.readings[self.rooms["12919"].key]
        self.assertTrue({"sarcophagus", "corpse"}.issubset(reading["suppress"]))
        coffin, = [item for item in reading["hand"] if item["prop"] == "sarcophagus"]
        body, = [item for item in reading["hand"] if item["prop"].startswith("corpse")]
        self.assertIn("wooden", self.sizes[coffin["pieces"][0]]["what"])
        a, b = self.footprint(coffin), self.footprint(body)
        self.assertTrue(a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1])

    def test_the_hall_is_grand_lit_from_above_and_its_board_fills_it(self):
        hall = self.box("119484")
        self.assertEqual((hall.w, hall.h), (1.25, 1.25))
        reading = self.readings[self.rooms["119484"].key]
        self.assertFalse(reading.get("daylight"))
        lamp = reading["lamp"]
        self.assertTrue(overlay_check.valid_lamp(lamp))
        self.assertTrue(lamp["dark"])
        self.assertEqual(lamp["from"], "above")
        self.assertEqual(lamp["kind"], "lamp")
        red, green, blue = bytes.fromhex(lamp["tint"][1:])
        self.assertGreaterEqual(blue, green)
        self.assertGreaterEqual(green, red)
        half = self.half("119484")
        hand = [item for item in self.hand("119484") if item["prop"] != "column"]
        for item in hand:
            rect = self.footprint(item)
            for i in (0, 1):
                self.assertGreaterEqual(rect[i] + 0.001, -half[i] + WALKWAY, item["at"])
                self.assertLessEqual(rect[i + 2] - 0.001, half[i] - WALKWAY, item["at"])
        boards = sorted(self.footprint(item) for item in hand if item["prop"] == "table:feast")
        for one, two in zip(boards, boards[1:]):
            self.assertLess(abs(two[0] - one[2]), 0.05)
        self.assertGreaterEqual((boards[-1][2] - boards[0][0]) / (2 * half[0] - 2 * WALKWAY), 0.85)
        benches = [self.footprint(item) for item in hand if item["prop"] == "bench"]
        self.assertGreater(sum(rect[2] - rect[0] for rect in benches) / SEAT, 50)
        self.assertEqual(sum(1 for item in hand if item["prop"].startswith("throne")), 1)

    def test_the_tomb_holds_five_coffins_in_one_line(self):
        hand = self.readings[self.rooms["103344"].key]["hand"]
        self.assertEqual(len(hand), 5)
        self.assertEqual({item["at"][1] for item in hand}, {0.0})


if __name__ == "__main__":
    unittest.main()
