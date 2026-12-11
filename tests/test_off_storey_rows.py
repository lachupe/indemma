"""A realised room of a miniature drawn on another storey than 0 has a floor (FEAT.67 small faults S2: 118069 High in a Tree and 118070 Tree
Top, a space on storey 1 over a rope bridge, had no row in heights.json: the fine grid stamps only storey 0 and the planes' solve only the
stamped, so the tree top had no platform to lay its canopy at and its four sides were drawn by nobody).

    python3 -m unittest tests.test_off_storey_rows
"""
import unittest

from bake.inputs import miniature_levels as ml
from bake.inputs import spaces


class OffStoreyRows(unittest.TestCase):
    realised = {"10": (5.5, 5.5, 1, 1, 1), "11": (5.5, 5.5, 1, 1, 1), "12": (7.5, 5.5, 1, 1, 0), "13": (9.5, 5.5, 1, 1, 1)}
    levels = {"10": {"space": "s", "lift": 0}, "11": {"space": "s", "lift": 4.6}, "12": {"space": "s", "lift": 0}}

    def rows(self, held=()):
        return ml.off_storey_rows(self.realised, self.levels, lambda east, north: 8.0, held)

    def test_every_realised_room_off_storey_zero_gets_a_floor(self):
        rows = self.rows()
        self.assertEqual(sorted(rows), ["10", "11"])        # 12 is on storey 0 (the grid's), 13 has no level entry (not a miniature's)
        for row in rows.values():
            self.assertEqual((row["floor"], row["level"], row["realised_storey"]), (8.0, 8.0, 1))

    def test_a_lifted_room_stands_over_its_floor(self):
        rows = self.rows()
        self.assertNotIn("stand", rows["10"])
        self.assertAlmostEqual(rows["11"]["stand"], 8.0 + 4.6)

    def test_a_room_with_a_row_keeps_it(self):
        self.assertEqual(sorted(self.rows(held=("10",))), ["11"])

    def test_the_side_passes_draw_it_the_storey_up_the_client_adds(self):
        floors = spaces.drawn_floors(self.rows())
        self.assertAlmostEqual(floors["10"], 8.0 + ml.STOREY)
        self.assertAlmostEqual(floors["11"], 8.0 + 4.6 + ml.STOREY)

    def test_a_room_over_a_storey_zero_room_takes_the_land_not_that_rooms_floor(self):
        realised = dict(self.realised, **{"14": (7.5, 5.5, 1, 1, 1)})
        levels = dict(self.levels, **{"14": {"space": "s", "lift": 0}})
        for under in (5.0, 20.0):
            rows = ml.off_storey_rows(realised, levels, lambda east, north: 8.0, {"12": {"floor": under}})
            self.assertEqual(rows["14"]["floor"], 8.0)


if __name__ == "__main__":
    unittest.main()
