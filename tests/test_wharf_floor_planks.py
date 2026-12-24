"""A timber wharf's floor is the house kit's weathered plank material, the boards the mud boardwalk is laid in, never plain
flat-coloured boxes ("flat orange stripes for planks", Tharbad's Landing 11576).

    python3 -m unittest tests.test_wharf_floor_planks
"""
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")


def wharf_floor_source():
    with open(os.path.join(ROOT, "src/runtime/bodies/object_bridges.gd"), encoding="utf-8") as handle:
        text = handle.read()
    start = text.index("static func build_wharf_floor")
    end = text.index("\n## ", start)
    return text[start:end]


def deck_source():
    with open(os.path.join(ROOT, "src/runtime/bodies/object_bridges.gd"), encoding="utf-8") as handle:
        text = handle.read()
    start = text.index("static func build_plank_deck")
    return text[start:text.index("\n## ", start)]


class WharfFloorPlanks(unittest.TestCase):
    def test_floor_uses_the_plank_material(self):
        self.assertIn('material_for("plank"', wharf_floor_source())

    def test_floor_has_no_flat_colour(self):
        self.assertIsNone(re.search(r"view\.material\(\s*Color", wharf_floor_source()))

    def test_pier_deck_uses_the_plank_material(self):
        self.assertIn('material_for("plank"', deck_source())

    def test_pier_deck_boards_are_not_flat_colour(self):
        boards = deck_source().split("for z:")[0]
        self.assertIsNone(re.search(r"view\.box\(", boards))


if __name__ == "__main__":
    unittest.main()
