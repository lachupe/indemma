"""MAPEDIT.953, 970: a built room set off the grid holds every fine point the land inside its rectangle is drawn from, so no land rises
through its floor; a room of whole cells keeps its core (bake/inputs/rect_points.py). Made-up rectangles, no map.

    python3 -m unittest tests.test_rect_points
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.inputs import rect_points  # noqa: E402
from bake.shared.grid import FINE, fine_points  # noqa: E402

BOX = {"west": -10, "east": 10, "south": -10, "north": 10}


def centre_x(i):
    return BOX["west"] - 0.5 + (i + 0.5) / FINE


def centre_y(j):
    return BOX["north"] + 0.5 - (j + 0.5) / FINE


class RectPoints(unittest.TestCase):
    def test_whole_cells_keep_their_core(self):
        rect = (2.5, -3.5, 1.0, 1.0)
        core = fine_points(rect, BOX)
        self.assertFalse(rect_points.off_grid(rect))
        self.assertEqual(rect_points.cover(rect, BOX, core), tuple(core))

    def test_a_small_room_off_the_grid_holds_every_point_its_land_is_drawn_from(self):
        # a house miniature of 7 units at 0.438 of a cell, off the cells' lines both ways (13982 Inside a Farm House)
        for west, south in ((3.78125, -2.9375), (0.1, 0.27), (-4.6, 5.33)):
            rect = (west, south, 0.4375, 0.4375)
            self.assertTrue(rect_points.off_grid(rect))
            held = fine_points(rect, BOX)
            i0, i1, j0, j1 = rect_points.cover(rect, BOX, held)
            # every point within a point of the rectangle (a bilinear sample inside it reads only these) is held
            for i in range(i0 - 2, i1 + 2):
                for j in range(j0 - 2, j1 + 2):
                    dx = max(rect[0] - centre_x(i), 0.0, centre_x(i) - (rect[0] + rect[2]))
                    dy = max(rect[1] - centre_y(j), 0.0, centre_y(j) - (rect[1] + rect[3]))
                    near = dx * FINE < 1.0 - 1e-6 and dy * FINE < 1.0 - 1e-6
                    inside = i0 <= i < i1 and j0 <= j < j1
                    self.assertEqual(near, inside, "point (%d, %d) of %s: near %s, held %s" % (i, j, rect, near, inside))
            # and the core it had stays inside it
            self.assertTrue(i0 <= held[0] and held[1] <= i1 and j0 <= held[2] and held[3] <= j1)

    def test_a_half_cell_room_too(self):
        rect = (1.0, -0.5, 1.0, 1.0)   # a hand's room put half a cell east
        self.assertTrue(rect_points.off_grid(rect))
        i0, i1, j0, j1 = rect_points.cover(rect, BOX, fine_points(rect, BOX))
        self.assertEqual(i1 - i0, FINE + 2)

    def test_no_rect_no_change(self):
        self.assertEqual(rect_points.cover(None, BOX, (1, 2, 3, 4)), (1, 2, 3, 4))

    def test_rooms_by_their_rectangles(self):
        # a crest member put half a cell east, between two rooms of whole cells (rect_points.beside(), inside(), cells_of())
        class Ctx:
            rooms = {"m": {"rect": (0.0, -0.5, 1.0, 1.0)}, "e": {"rect": (1.0, -0.5, 1.0, 1.0)}, "n": {"rect": (0.5, 0.5, 1.0, 1.0)},
                     "w": {"rect": (-1.5, -0.5, 1.5, 1.0)}}
        ctx = Ctx()
        self.assertEqual(rect_points.cells_of(ctx, {"m": (0.5, 0.0)}), {(0, 0), (1, 0)})
        self.assertEqual(rect_points.beside(ctx, "m", "e", (0.5, 0.0), ["e", "n", "w"]), "e")
        self.assertEqual(rect_points.beside(ctx, "m", "n", (0.5, 0.0), ["e", "n", "w"]), "n")
        self.assertEqual(rect_points.beside(ctx, "m", "w", (0.5, 0.0), ["e", "n", "w"]), "w")
        self.assertIsNone(rect_points.beside(ctx, "m", "s", (0.5, 0.0), ["e", "n", "w"]))
        self.assertEqual(rect_points.side_line(ctx, "m", "e", (0.5, 0.0)), 1.0)
        import numpy as np
        inside = rect_points.inside(ctx, "m", (0.5, 0.0), np.array([0.1, 0.9, 1.1, -0.1]), np.array([0.0, 0.0, 0.0, 0.0]))
        self.assertEqual(inside.tolist(), [True, True, False, False])
        # with no rectangle, its rounded point's cell as before
        self.assertEqual(rect_points.cells_of(ctx, {"x": (3.2, 4.7)}), {(3, 5)})

    def test_world_room_cells(self):
        # a room put half a cell east stands over two cells; a room of its own cell over that one; a room of a storey over none
        rooms = {"a": {"x": 3, "y": 4, "z": 0, "rect": (3.0, 3.5, 1.0, 1.0)}, "b": {"x": 7, "y": 1, "z": 0}, "c": {"x": 9, "y": 9, "z": 1}}
        self.assertEqual(rect_points.world_room_cells(rooms), {(3, 4), (4, 4), (7, 1)})
        self.assertEqual(rect_points.world_room_cells(rooms, left_out=("a",)), {(7, 1)})

    def test_a_side_against_another_room_does_not_grow(self):
        # 110630, a quarter-cell room of the compact miniature space:cobblestone-street (found.json rects), the release verify of
        # s1122c: its neighbours west (110566), south (110560) and north (the deck 110637) hold their points; only the east grows
        box = {"west": -360, "east": 961, "south": -440, "north": 181}
        rect = (52.25, -87.75, 0.25, 0.25)
        others = [(52.0, -87.75, 0.25, 0.25), (52.25, -88.0, 0.25, 0.25), (51.5, -87.5, 1.0, 0.5), (51.5, -88.0, 0.5, 0.5)]
        held = fine_points(rect, box)
        i0, i1, j0, j1 = rect_points.cover(rect, box, held, others)
        self.assertEqual((i0, j0, j1), (held[0], held[2], held[3]), "west, north and south keep the held points")
        self.assertEqual(i1, rect_points.edge_points(rect, box)[1], "the free east side grows")
        # 13982, a house miniature inside the cell of 13984 (overlapping it: no neighbour), its north edge on 13979's cell line
        rect = (324.78125, -213.9375, 0.4375, 0.4375)
        others = [(324.5, -214.5, 1.0, 1.0), (324.5, -213.5, 1.0, 1.0), (325.5, -214.5, 1.0, 1.0)]
        held = fine_points(rect, box)
        grown = rect_points.edge_points(rect, box)
        i0, i1, j0, j1 = rect_points.cover(rect, box, held, others)
        self.assertEqual((i0, i1, j0, j1), (grown[0], grown[1], held[2], grown[3]), "all but the north side grow")


if __name__ == "__main__":
    unittest.main()
