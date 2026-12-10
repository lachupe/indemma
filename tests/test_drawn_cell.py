"""One answer to "where is this room drawn" (FIX.798 step 4, FIX.800 step 8): bake/inputs/rect_points.py rect_of() and drawn_cell(). A room the hand
moved (apply_positions(): its x, y) or drew over another rectangle (apply_rects(): its rect) is read where it stands, by the heights' prior and
cell index (bake/land/room_heights.py) and the water's banks (bake/land/water_rules.py), never at the cell it was authored on. Rules over records.

    python3 -m unittest tests.test_drawn_cell
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import rect_points  # noqa: E402


class DrawnCell(unittest.TestCase):
    def test_a_room_on_its_cell_is_its_cell(self):
        room = {"x": 5, "y": -3, "z": 0}
        self.assertEqual(rect_points.rect_of(room), (4.5, -3.5, 1.0, 1.0))
        self.assertEqual(rect_points.drawn_cell(room), (5.0, -3.0))
        self.assertEqual(rect_points.drawn_at(room), (5, -3))

    def test_a_drawn_rectangle_wins_over_the_cell(self):
        moved = {"x": 223, "y": -39, "z": 0, "rect": (222.0, -39.5, 1.0, 1.0)}      # 117114: half a cell west of its authored cell
        self.assertEqual(rect_points.drawn_cell(moved), (222.5, -39.0))
        wide = {"x": 10, "y": 10, "z": 0, "rect": (9.5, 9.5, 2.0, 1.0)}             # drawn over two cells
        self.assertEqual(rect_points.drawn_cell(wide), (10.5, 10.0))
        self.assertEqual(rect_points.drawn_at(wide), (11, 10))                       # half rounds up, one cell, never two

    def test_no_rect_and_no_own_cell_is_none(self):
        self.assertIsNone(rect_points.rect_of({"x": 1, "y": 1}, own=False))
        self.assertIsNone(rect_points.rect_of(None))

    def test_the_heights_read_the_drawn_cell(self):
        # the solve's prior is read where the room is drawn: a room moved half a cell takes the land there
        from bake.land import room_heights
        seen = []
        rooms = {"1": {"x": 0, "y": 0, "z": 0, "rect": (0.0, -0.5, 1.0, 1.0), "exits": [], "terrain": "FIELD", "name": "A", "desc": ""}}
        try:
            room_heights.room_heights(rooms, {}, lambda x, y: seen.append((x, y)) or 0.0, {"1"})
        except Exception:
            pass                                    # the rest of the solve needs a whole map; the prior is read first
        self.assertIn((0.5, 0.0), seen)


if __name__ == "__main__":
    unittest.main()
