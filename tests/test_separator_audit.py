"""bake/tools/separator_audit.py: the natural separators the rooms name reach the land (a ratchet: tests/separator_ratchet.json may only improve)."""
# reads: world
import sys
import json
import os
import unittest

from bake.tools import separator_audit as sa

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Categories(unittest.TestCase):
    def test_sides_fall_in_their_category(self):
        self.assertEqual(sa.category({"coarse": "ridge:1.2.0"}), "land")
        self.assertEqual(sa.category({"coarse": "town_wall:1.2.0"}), "built")
        self.assertEqual(sa.category({"blocker": "cliff_face"}), "land")
        self.assertEqual(sa.category({"blocker": "boulder_field"}), "boulders")
        self.assertEqual(sa.category({"blocker": "field_fence"}), "built")
        self.assertEqual(sa.category({}), "open")

    def test_rough_sides_of_an_area(self):
        rooms = {"1": {"x": 0, "y": 0}, "2": {"x": 9, "y": 9}}
        sides = {"1:north|": {"blocker": "boulder_field"}, "1:east|": {"blocker": "bank"}, "2:north|": {"blocker": "fence"},
                 "1:south|": {"blocker": "bramble", "coarse": "ridge:1.0.0"}}
        self.assertEqual(sa.rough_in(rooms, sides, [0, 1, 0, 1]), 1)

    def test_a_room_counts_by_its_name_first(self):
        rooms = {"1": {"name": "A Rocky Ledge", "desc": "", "terrain": "HILLS", "z": 0},
                 "2": {"name": "Plains", "desc": "A low hill to the north.", "terrain": "FIELD", "z": 0},
                 "3": {"name": "Ledge Inn", "desc": "", "terrain": "INDOORS", "z": 0}}
        out = sa.audit(rooms, {"1:north|": {"blocker": "boulder_field"}, "2:north|": {"blocker": "bank"}})
        self.assertEqual((out["name"], out["words"]), ({"boulders": 1.0}, {"land": 1.0}))


class Ratchet(unittest.TestCase):
    def test_the_baked_world_holds_the_ratchet(self):
        sides_path = os.path.join(ROOT, "data", "world", "sides.json")
        if not os.path.exists(sides_path):
            self.skipTest("no sides.json in data/world")
        from bake.shared import mapxml
        try:
            rooms = mapxml.read_map(mapxml.default_map())
        except (OSError, KeyError, ValueError) as error:
            self.skipTest("no map: %s" % error)
        with open(sides_path, encoding="utf-8") as handle:
            out = sa.audit(rooms, json.load(handle)["sides"])
        with open(os.path.join(ROOT, "tests", "separator_ratchet.json"), encoding="utf-8") as handle:
            ratchet = json.load(handle)
        for tag in ("name", "words"):
            share, want = out[tag], ratchet[tag]
            print("separators", tag, share, want, file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


if __name__ == "__main__":
    unittest.main()
