"""Block B9: the materials census (tools/materials_census.py) on made-up rooms: stated against drawn, rules and not the map's numbers.

    python3 -m unittest tests.test_materials_census
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import materials_census as M  # noqa: E402

TABLES = {"FLOOR_KINDS": {"planks": 1, "cobbles": 4, "tiles": 5, "marble": 6}}


def classes(name, desc, owner, terrain, said=None, tone=""):
    return {(c, m) for c, m, _ in M.classify(M.stated(name, desc, said, terrain), owner, "", terrain, tone, TABLES)}


class StatedTest(unittest.TestCase):
    def test_words(self):
        self.assertIn("ice", M.stated("A Crevasse", "The walls are ice.", None))
        self.assertIn("frozen_pool", M.stated("A Lake", "A frozen lake lies here.", None))
        self.assertIn("hewn_stone", M.stated("A Hall", "Hewn walls.", None, "CAVERN"))
        self.assertNotIn("hewn_stone", M.stated("A Mine", "An old mine.", None))
        self.assertEqual(M.stated("Room", "Nothing here.", None), {})


class DrawnTest(unittest.TestCase):
    def test_ice(self):
        self.assertEqual(classes("Crevasse", "Glacier walls.", "natural", "CAVERN"), {("stated_not_drawn", "ice")})
        self.assertEqual(classes("Slope", "A glacier looms.", "land", "MOUNTAINS"), {("met", "ice")})
        self.assertEqual(classes("Path", "The path is icy.", "land", "FIELD"), {("stated_not_drawn", "ice")})

    def test_hewn(self):
        self.assertEqual(classes("Hall", "Hewn walls.", "natural", "CAVERN"), {("stated_not_drawn", "hewn_stone")})
        self.assertEqual(classes("Hall", "Hewn walls.", "rough", "CAVERN"), {("met", "hewn_stone")})
        self.assertEqual(classes("Door", "A carved door.", "land", "FIELD"), set())

    def test_pale(self):
        self.assertEqual(classes("Cave", "The cave walls are limestone.", "natural", "CAVERN", tone="pale"), {("met", "pale_rock")})
        self.assertEqual(classes("Cave", "The cave walls are limestone.", "natural", "CAVERN"), {("stated_not_drawn", "pale_rock")})

    def test_floor(self):
        # a stated floor is laid on every terrain (bake/room_floors.py), but not under the shell, the water or a hand's street
        self.assertEqual(classes("Street", "", "land", "FIELD", {"floor": "cobbles"}), {("met", "floor:cobbles")})
        self.assertEqual(classes("Street", "", "land", "CITY", {"floor": "cobbles"}), {("met", "floor:cobbles")})
        self.assertEqual(classes("Room", "", "built", "INDOORS", {"floor": "planks"}), {("met", "floor:planks")})
        self.assertEqual(classes("Street", "", "land", "CITY", {"floor": "planks"}), {("met", "floor:planks")})
        self.assertEqual(classes("Cave", "", "natural", "CAVERN", {"floor": "planks"}), {("stated_not_drawn", "floor:planks")})
        self.assertEqual(classes("Ford", "", "land", "SHALLOW", {"floor": "planks"}), {("stated_not_drawn", "floor:planks")})

if __name__ == "__main__":
    unittest.main()
