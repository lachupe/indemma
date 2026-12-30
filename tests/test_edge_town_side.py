"""bake/edges/accents.py closure(): a city's own wall stays told as one in the edge record."""
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from bake.edges import accents  # noqa: E402


class Floors:
    def terrain_of(self, rid):
        return "CITY"

    def natural_terrain(self, rid):
        return ""


class Sky:
    def indoor(self, rid):
        return False


class World:
    land = None
    floors = Floors()
    sky = Sky()


def told(said):
    with mock.patch.object(accents.boundary, "boundary", return_value=said), \
            mock.patch.object(accents.boundary, "named_opening", return_value=""):
        return accents.closure(World(), "11535", 2)


class TownSide(unittest.TestCase):
    def test_a_town_side_is_recorded(self):
        self.assertIs(told({"kind": "stone", "town_side": True})["town_side"], True)

    def test_nothing_else_gains_a_key(self):
        plain = told({"kind": "stone"})
        self.assertNotIn("town_side", plain)
        self.assertEqual(told({"kind": "stone", "town_side": False}), plain)
        self.assertEqual(told({"kind": "stone", "town_side": True}), dict(plain, town_side=True))


if __name__ == '__main__':
    unittest.main()
