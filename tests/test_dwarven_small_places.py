#!/usr/bin/env python3
import itertools
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import hand_exits_meet as meet  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402

CELL = 16.0
DOOR = 4.0
SPECS = ("dwarf-small-waiting-room", "dwarf-small-old-tomb", "dwarf-small-entrance-tomb")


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
        cls.places = {name: [move["room"][4:] for move in load("tools", "place_by_hand", name + ".json")["rooms"]]
                      for name in SPECS}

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

    def test_hand_things_stand_inside_their_room_and_clear_of_its_doors(self):
        for name, ids in self.places.items():
            for id in ids:
                box = self.box(id)
                doors = []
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
                        doors.append((x * CELL, y * CELL))
                for item in self.readings.get(self.rooms[id].key, {}).get("hand", []):
                    x, y = item["at"]
                    self.assertLess(abs(x), box.w * CELL / 2 - 1.0, (name, id, item["at"]))
                    self.assertLess(abs(y), box.h * CELL / 2 - 1.0, (name, id, item["at"]))
                    for door in doors:
                        self.assertGreater(((x - door[0]) ** 2 + (y - door[1]) ** 2) ** 0.5, DOOR, (name, id, item["at"]))

    def test_the_hand_lines_load(self):
        for ids in self.places.values():
            for id in ids:
                self.assertEqual(overlay_check.hand_error(self.readings.get(self.rooms[id].key, {}).get("hand", [])), "", id)

    def test_the_hall_is_grand_and_its_table_fits_it(self):
        hall = self.box("119484")
        self.assertEqual((hall.w, hall.h), (1.5, 1.5))
        hand = self.readings[self.rooms["119484"].key]["hand"]
        boards = sorted(item["at"][0] for item in hand if item["prop"] == "table:feast")
        self.assertTrue(all(round(b - a, 3) == 2.5 for a, b in zip(boards, boards[1:])))
        self.assertGreater((boards[-1] - boards[0] + 2.5) / (hall.w * CELL), 0.6)
        self.assertEqual(sum(1 for item in hand if item["prop"].startswith("throne")), 1)

    def test_the_tomb_holds_five_coffins_in_one_line(self):
        hand = self.readings[self.rooms["103344"].key]["hand"]
        self.assertEqual(len(hand), 5)
        self.assertEqual({item["at"][1] for item in hand}, {0.0})


if __name__ == "__main__":
    unittest.main()
