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
        code = {os.path.relpath(path, ROOT) for entry in (kinds.DRAWN_BY, kinds.WRITTEN_BY) for path in manifest.code_files(entry, stop=manifest.NO_BYTES)}
        for rel in (*sorted(code), *kinds.SHADERS, kinds.LAYOUT):
            target = os.path.join(self.root, rel)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copy(os.path.join(ROOT, rel), target)

    def key(self):
        return kinds.drawing_key(self.root), kinds.writing_key(self.root)

    def append(self, rel, text):
        with open(os.path.join(self.root, rel), "a", encoding="utf-8") as handle:
            handle.write(text)

    def test_the_picture_stamp_follows_produce_and_the_layout(self):
        before = self.key()
        self.append(os.path.join(kinds.FOLDER, "produce.py"), "\nLEAST_STEPS = 0.5\n")
        self.assertNotEqual(self.key()[0], before[0])
        again = self.key()
        self.append(kinds.LAYOUT, "\n")
        self.assertNotEqual(self.key()[0], again[0])
        self.assertNotEqual(self.key()[1], again[1])

    def test_the_file_stamp_follows_file_py(self):
        before = self.key()
        self.append(os.path.join(kinds.FOLDER, "file.py"), "\nEXTRA = 1\n")
        self.assertNotEqual(self.key()[1], before[1])

    def test_the_picture_stamp_follows_the_reader_of_the_numbers(self):
        before = self.key()
        self.append(os.path.join("bake", "shared", "game_file.py"), "\nEXTRA = 1\n")
        self.assertNotEqual(self.key()[0], before[0])

    def test_both_stamps_hold_the_versions(self):
        before = self.key()
        with mock.patch.object(manifest, "versions", return_value="another numpy"), mock.patch.object(manifest, "_KEYS", {}):
            after = self.key()
        self.assertNotEqual(after[0], before[0])
        self.assertNotEqual(after[1], before[1])


if __name__ == "__main__":
    unittest.main()
