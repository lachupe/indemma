"""Two doors of one place follow the land between them in the first solve (room_heights(), bake/inputs/way_in.py door_pairs()), on a made-up row.

    python3 -m unittest tests/test_door_heights.py
"""
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.inputs.way_in import door_pairs  # noqa: E402
from bake.land.room_heights import room_heights  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INSIDE = {"9": {"front": "2", "rooms": {"50"}}}


def row():
    """Rooms 1..5 along y 0, doors 2 and 4 with a way north into the space's room 50; the land rises only at the two ends."""
    rooms = {}
    for x in range(5):
        exits = [(direction, [str(x + 1 + step)], []) for direction, step in (("east", 1), ("west", -1))
                 if 0 <= x + step < 5]
        if x in (1, 3):
            exits.append(("north", ["50"], []))
        rooms[str(x + 1)] = {"name": "Field", "desc": "", "terrain": "FIELD", "area": "", "x": x, "y": 0, "z": 0, "exits": exits}
    return rooms


class Doors(unittest.TestCase):
    def apart(self, doors):
        with open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8") as handle:
            settings = json.load(handle)["heights"]
        ground = {0: -8.0, 4: 8.0}
        height = room_heights(row(), settings, lambda x, y: ground.get(x, 0.0), {"1", "2", "3", "4", "5"}, doors=doors)[0]
        return height["4"] - height["2"]

    def test_the_doors_of_one_space_are_paired(self):
        self.assertEqual(door_pairs(row(), {"1", "2", "3", "4", "5"}, INSIDE), [("2", "4")])

    def test_two_doors_on_level_ground_stand_level(self):
        self.assertGreater(self.apart(()), 2.0)
        self.assertLess(abs(self.apart([("2", "4")])), 0.5)


if __name__ == "__main__":
    unittest.main()
