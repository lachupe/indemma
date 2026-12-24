import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.floor_pictures import kinds, produce  # noqa: E402
from bake.shared import manifest  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIDES = [1.0, 0.0, 0.0, 0.0]


class NeedsAPicture(unittest.TestCase):
    def test_a_land_room_with_only_land_sides_needs_one(self):
        self.assertTrue(produce.needs_a_picture({"terrain_type": 0, "land_sides": SIDES}, {"deviation": 0.0}))

    def test_a_footprint_cell_with_only_land_sides_needs_one(self):
        cell = {"terrain_type": 0, "land_sides": SIDES, "map_origin": [0.0, 0.0], "road_widths": [0.0] * 4}
        self.assertTrue(produce.needs_a_picture(cell, {"deviation": 0.0}))

    def test_a_room_with_no_side_and_equal_grounds_needs_none(self):
        self.assertFalse(produce.needs_a_picture({"terrain_type": 0, "land_sides": [0.0] * 4}, {"deviation": 0.0}))
        self.assertFalse(produce.needs_a_picture({"terrain_type": 0}, {"deviation": 0.0}))


class Stamps(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root, True)
        for rel in (*kinds.SHADERS, kinds.LAYOUT):
            target = os.path.join(self.root, rel)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copy(os.path.join(ROOT, rel), target)

    def test_the_picture_stamp_follows_each_shader_and_the_layout(self):
        for rel in (*kinds.SHADERS, kinds.LAYOUT):
            before = kinds.drawing_key(self.root)
            with open(os.path.join(self.root, rel), "a", encoding="utf-8") as handle:
                handle.write("\n")
            self.assertNotEqual(kinds.drawing_key(self.root), before, rel)

    def test_the_stamp_holds_the_versions(self):
        before = kinds.drawing_key(self.root)
        with mock.patch.object(manifest, "versions", return_value="another numpy"):
            self.assertNotEqual(kinds.drawing_key(self.root), before)


if __name__ == "__main__":
    unittest.main()
