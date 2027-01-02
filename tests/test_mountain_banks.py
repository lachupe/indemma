"""The mountains' rivers lie lowest (FIX.263) and their falls are no flat planes (FIX.264): bake/mountain/field.py.

    python3 -m unittest tests.test_mountain_banks
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.land import fine_stage  # noqa: E402
from bake.mountain import field as mountain  # noqa: E402

BOX = {"west": 0, "east": 19, "south": 0, "north": 19}


class Banks(unittest.TestCase):
    def test_the_land_rises_from_a_river_s_banks(self):
        rows = cols = 20 * mountain.MID
        # a river room of one cell at level 100 in the middle of the box
        least, owner = mountain.bank_floor(BOX, 0, 0, rows, cols, [((10, 10, 1, 1), 100.0, "8187")], 16.0 / mountain.MID)
        r = (BOX["north"] + 0.5 - 10.5) * mountain.MID - 0.5
        c = (10.5 - (BOX["west"] - 0.5)) * mountain.MID - 0.5
        r, c = int(round(r)), int(round(c))
        self.assertEqual(least[r, c], -np.inf, "the river's own rect: its bed is the planes stage's")
        beside = least[r, c + 3]
        self.assertGreater(beside, 100.0, "the bank stands over the water")
        self.assertGreater(least[r, c + 8], beside, "and rises further out")
        self.assertEqual(owner[r, c + 3], 0)
        self.assertEqual(least[r, c + 3 * mountain.MID + 6], -np.inf, "beyond BANK_REACH nothing")

    def test_a_river_s_banks_raise_no_walked_land(self):
        least, land, inside = np.full(3, 10.0, np.float32), np.full(3, 8.0, np.float32), np.ones(3, np.float32)
        lift = mountain.bank_lift(least, land, inside, np.array([0.0, 1.0, 1.0]), np.array([1.0, 0.0, 1.0]))
        self.assertEqual(lift.tolist(), [0.0, 0.0, 2.0])

    def test_a_shallow_stream_in_the_mountains_has_banks_and_a_marsh_none(self):
        def water(name, x, desc):
            return {"terrain": "SHALLOW", "name": name, "desc": desc, "x": x, "y": 10, "z": 0}
        rooms = {"1": water("A Rocky Rill", 4, "A stream runs over the stones."),
                 "2": water("A Marsh", 15, "Reeds stand in the mud of the marsh.")}
        specs = [{"id": i, "rect": (r["x"], r["y"], 1, 1), "f": 100.0} for i, r in rooms.items()]
        rivers = fine_stage.banked_rivers(rooms, specs)
        self.assertEqual([i for _, _, i in rivers], ["1"])
        side = 20 * mountain.MID
        least, _ = mountain.bank_floor(BOX, 0, 0, side, side, rivers, 16.0 / mountain.MID)
        row = int(round((BOX["north"] + 0.5 - 10.5) * mountain.MID - 0.5))
        col = [int(round((x + 0.5 + 0.5) * mountain.MID - 0.5)) + 3 for x in (4, 15)]
        self.assertGreater(least[row, col[0]], 100.0, "a hollow beside the stream is raised over its water")
        self.assertEqual(least[row, col[1]], -np.inf, "the marsh stays as it is")

    def test_a_high_stream_leaves_the_ground_round_a_lower_room_low(self):
        side = 20 * mountain.MID
        stream, low = ((6, 10, 1, 1), 100.0), ((9, 10, 1, 1), 80.0)
        least, _ = mountain.bank_floor(BOX, 0, 0, side, side, [(*stream, "1")], 16.0 / mountain.MID, rooms=[stream, low])
        row = int(round((BOX["north"] + 0.5 - 10.5) * mountain.MID - 0.5))

        def col(x):
            return int((x + 0.5) * mountain.MID)
        self.assertLess(least[row, col(9) - 1], 90.0, "beside the lower room the land is not raised to the stream")
        self.assertGreater(least[row, col(7)], 100.0, "the stream's own edge holds")
        self.assertGreater(least[row, col(6) - 1], 100.0, "and its other side")


if __name__ == "__main__":
    unittest.main()
