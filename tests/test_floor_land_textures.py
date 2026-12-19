# tier: fast
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.surface import land_table
from tools.release import packs


class FloorLandTexturesTest(unittest.TestCase):
    def test_ground_textures_exist_and_ship_in_ground_pack(self):
        rules = packs.load(ROOT)
        self.assertTrue(land_table.GROUND_MAPS)
        for rel_path in land_table.GROUND_MAPS.values():
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel_path)), f"missing {rel_path}")
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel_path + ".import")), f"missing {rel_path}.import")
            self.assertEqual(rules.which(rel_path), "ground")
            self.assertEqual(rules.which(rel_path + ".import"), "ground")


if __name__ == "__main__":
    unittest.main()
