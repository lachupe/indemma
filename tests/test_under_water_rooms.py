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
from bake.shared.grid import FINE, east_cells, north_cells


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
        land, out, inside, wet, stats = sunken_bed()
        self.assertTrue(np.all(out[inside & wet] <= -4.6))
        self.assertTrue(np.array_equal(out[~wet], land[~wet]))
        self.assertEqual(stats["under_water_bed"], int((out < land).sum()))

    def test_the_bed_round_it_slopes_down_and_is_not_cut_on_the_cells_lines(self):
        land, out, inside, wet, _stats = sunken_bed()
        water = np.where(wet, out, np.nan)
        for axis in (0, 1):
            self.assertLess(np.nanmax(np.abs(np.diff(water, axis=axis))), 2.0)
        rows, columns = np.nonzero(inside.any(axis=1))[0], np.nonzero(inside.any(axis=0))[0]
        west, east, north, south = columns[0], columns[-1], rows[0], rows[-1]
        borders = (out[rows, west - 1] - out[rows, west], out[rows, east + 1] - out[rows, east],
                   out[north - 1, columns] - out[north, columns], out[south + 1, columns] - out[south, columns])
        for border in borders:
            run = longest = 0
            for step in border:
                run = run + 1 if step > 1.0 else 0
                longest = max(longest, run)
            self.assertLess(longest, 6)

    def test_the_bed_meets_the_shore_as_shallow_as_any_water(self):
        land, out, _inside, wet, _stats = sunken_bed(dry_from=3 * FINE + 1)
        near, far = slice(None, -1), slice(1, None)
        for bed, ground, dry in ((out, land, ~wet), (out.T, land.T, ~wet.T)):
            for a, b in ((near, far), (far, near)):
                beside = ~dry[:, a] & dry[:, b]
                if beside.any():
                    self.assertLessEqual(float((ground[:, b] - bed[:, a])[beside].max()), 0.35)

    def test_the_ground_of_a_waded_room_stays(self):
        waded = np.zeros((5 * FINE, 5 * FINE), bool)
        waded[:, 3 * FINE + 1:4 * FINE] = True
        land, out, _inside, wet, _stats = sunken_bed(waded=waded)
        self.assertTrue(np.array_equal(out[waded], land[waded]))
        beside = wet & ~waded & np.roll(waded, -1, 1)
        self.assertLessEqual(float((np.roll(land, -1, 1) - out)[beside].max()), 0.35)


UNDER_SHORE_LAND = 0.34


def sunken_bed(dry_from=4 * FINE, waded=None):
    size = 5 * FINE
    box = {"west": 0, "east": 4, "south": 0, "north": 4}
    J, I = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    wet = I < dry_from
    land = np.where(wet, -UNDER_SHORE_LAND, 0.0).astype(np.float32)
    C = types.SimpleNamespace(box=box, under_water={"2": {"rect": [1.5, 1.5, 1.0, 1.0], "host": "1", "lift": -4.6}})
    stats = collections.Counter()
    out = fall_beds.under_water_bed(land, C, wet, I, J, np.zeros((size, size), np.float32), stats, waded)
    x, y = east_cells(box, I), north_cells(box, J)
    inside = (x > 1.5) & (x < 2.5) & (y > 1.5) & (y < 2.5)
    return land, out, inside, wet, stats


if __name__ == "__main__":
    unittest.main()
