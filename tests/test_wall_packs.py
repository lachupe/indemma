"""Whether a family of walls has its wall file (bake/room_rules/wall_packs.py): the edge step and the ways of the layout ask one module, so a
change of the edge step's own wall rules reaches no layout.

    python3 -m unittest tests.test_wall_packs
"""
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits, wall_packs  # noqa: E402

PACKS = {"natural": "rockpack", "worked": "hallpack"}


class Available(unittest.TestCase):
    def asked(self, family, files):
        with mock.patch.object(wall_kits, "packs", return_value=PACKS), \
                mock.patch.object(wall_packs.door_models, "exists", side_effect=lambda path: path in files):
            return wall_packs.available(family)

    def test_a_family_has_walls_where_its_own_pack_has_the_wall_file(self):
        wall = wall_packs.PACK_FILE % ("hallpack", wall_kits.PACK_WALL)
        self.assertTrue(self.asked("worked", {wall}))
        self.assertFalse(self.asked("natural", {wall}))

    def test_a_family_without_a_pack_asks_the_default_one(self):
        wall = wall_packs.PACK_FILE % (PACKS[wall_packs.DEFAULT_FAMILY], wall_kits.PACK_WALL)
        self.assertTrue(self.asked("living_wood", {wall}))
        self.assertFalse(self.asked("living_wood", set()))


if __name__ == "__main__":
    unittest.main()
