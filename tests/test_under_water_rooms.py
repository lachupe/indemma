"""A room under the water is no part of the land (110719 Sunken Wreck, UNDERWATER, realised on 110683 Shallow Gulf's cell: stamped as one
ground tile with it, the last in id order won its points, the water bake held its plate dry and the gulf's cell rose as a bump of land; the
wreck's offset under the water was dropped as a room sinking under its land). The grid does not stamp it, heights.json rows it at its water's
level and its offset under it, and the water's bed goes down to it.

    python3 -m unittest tests.test_under_water_rooms
"""
import unittest

import collections
import types

import numpy as np

from bake.water import fall_beds
from bake.land import fine
from bake.inputs import miniature_levels as ml
from bake.water import water_verdict


def room(terrain, x=0, y=0):
    return {"terrain": terrain, "x": x, "y": y, "z": 0, "exits": []}


class UnderWaterRooms(unittest.TestCase):
    rooms = {"1": room("WATER"), "2": room("UNDERWATER"), "3": room("UNDERWATER"), "4": room("INDOORS"), "5": room("UNDERWATER")}
    realised = {"1": (0.5, 0.5, 1, 1, 0), "2": (0.5, 0.5, 1, 1, 0), "3": (4.5, 0.5, 1, 1, 0), "4": (4.5, 0.5, 1, 1, 0),
                "5": (0.5, 0.5, 1, 1, 1)}

    def test_a_room_under_the_water_on_a_room_of_water_is_not_stamped(self):
        stamped = fine.stamped_rooms(self.rooms, set(), self.realised)
        self.assertIn("1", stamped)
        self.assertNotIn("2", stamped)
        self.assertEqual(fine.under_water_of(self.rooms, set(), self.realised), {"2": "1"})

    def test_under_the_water_on_land_or_off_storey_zero_is_no_such_room(self):
        stamped = fine.stamped_rooms(self.rooms, set(), self.realised)
        self.assertIn("3", stamped)            # on a built room, not on water: the grid's as before
        self.assertNotIn("5", fine.under_water_of(self.rooms, set(), self.realised))

    def test_it_gets_a_row_at_its_water_and_stands_its_lift_under_it(self):
        levels = {"1": {"space": "s", "lift": 0}, "2": {"space": "s", "lift": -4.6}}
        held = {"1": {"floor": -0.37}}
        rows = ml.off_storey_rows({k: self.realised[k] for k in ("1", "2")}, levels, lambda east, north: 9.0, held, {"2": "1"})
        self.assertEqual(sorted(rows), ["2"])
        self.assertEqual(rows["2"]["under_water"], "1")
        self.assertAlmostEqual(rows["2"]["stand"] - rows["2"]["floor"], -4.6)
        self.assertNotIn("realised_storey", rows["2"])
        # the water's level is the room of water's floor; the room under it follows
        heights = {"rooms": {"1": dict(held["1"]), "2": rows["2"]}}
        water_verdict.levels(heights, {"rooms": {"1": 1}}, {}, [float("nan"), 0.0])
        ml.follow_water(heights["rooms"])
        self.assertEqual(heights["rooms"]["1"]["floor"], 0.0)
        self.assertEqual((heights["rooms"]["2"]["floor"], heights["rooms"]["2"]["level"]), (0.0, 0.0))
        self.assertAlmostEqual(heights["rooms"]["2"]["stand"], -4.6)

    def test_the_bed_under_it_goes_down_to_its_stand_on_the_water_only(self):
        wet = np.array([[True, True], [True, False]])
        land = np.full((2, 2), -0.5, np.float32)
        inside = lambda rects: np.array([[1.0, 0.0], [1.0, 1.0]], np.float32)
        C = types.SimpleNamespace(under_water={"2": {"rect": [0, 0, 1, 1], "host": "1", "lift": -4.6}})
        stats = collections.Counter()
        out = fall_beds.under_water_bed(land, C, wet, inside, np.zeros((2, 2), np.float32), stats)
        self.assertLessEqual(out[0, 0], -4.6)
        self.assertLessEqual(out[1, 0], -4.6)
        self.assertEqual((out[0, 1], out[1, 1]), (-0.5, -0.5))       # outside its rect, and dry land, keep their land
        self.assertEqual(stats["under_water_bed"], 2)


if __name__ == "__main__":
    unittest.main()
