"""A sea cliff stands over the water at its foot (FIX.597, FIX.617): bake/land/sea_cliffs.py rows() gives the story's solve an inequality
from each cliff top's room to the room of water across its sea-cliff side, SEA_CLIFF_LEAST (SEA_CLIFF_LOW where the words say a low cliff),
more where the water stands under the sea's level."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.land import sea_cliffs  # noqa: E402


def room(x, y, terrain, desc=""):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "desc": desc, "exits": []}


class SeaCliffRows(unittest.TestCase):
    def setUp(self):
        self.rooms = {"1": room(5, 5, "FIELD", "Waves crash into the cliffs below."), "2": room(4, 5, "WATER"),
                      "3": room(5, 6, "WATER"), "4": room(9, 9, "FIELD", "A low cliff lies to the north."), "5": room(9, 10, "WATER")}

    def test_the_cliff_stands_over_the_water_across_its_side(self):
        base = {i: 0.0 for i in self.rooms}
        rows = sea_cliffs.rows({("1", "west")}, self.rooms, base, 0.0)
        self.assertEqual(rows, [("1", "2", sea_cliffs.SEA_CLIFF_LEAST)])

    def test_a_low_cliff_by_its_words(self):
        base = {i: 0.0 for i in self.rooms}
        self.assertEqual(sea_cliffs.rows({("4", "north")}, self.rooms, base, 0.0), [("4", "5", sea_cliffs.SEA_CLIFF_LOW)])

    def test_water_under_the_sea_level_asks_more(self):
        base = {i: 0.0 for i in self.rooms}
        base["3"] = -1.5
        self.assertEqual(sea_cliffs.rows({("1", "north")}, self.rooms, base, 0.0), [("1", "3", sea_cliffs.SEA_CLIFF_LEAST + 1.5)])

    def test_no_water_across_no_row(self):
        base = {i: 0.0 for i in self.rooms}
        self.assertEqual(sea_cliffs.rows({("1", "east"), ("1", "south")}, self.rooms, base, 0.0), [])


if __name__ == "__main__":
    unittest.main()
