"""The edge of an open shaft (bake/cave_shell/shaft_edge.py): one outline round voids that touch, uneven, never far from the cells' own."""
import unittest
from unittest import mock

import numpy as np

from bake.cave_shell import mesh, shaft_edge, zones

LEFT, RIGHT = (0.0, 0.0, 16.0, 16.0), (16.0, 0.0, 48.0, 16.0)


class Trail:
    centre, half = (24.0, 8.0), (8.0, 8.0)


class Storey:
    shaft = shaft_edge.ShaftEdge([LEFT])

    def without_shaft(self):
        return lambda px, py: 17.0 - px


class ShaftEdge(unittest.TestCase):
    def test_voids_that_touch_have_no_rock_between_them(self):
        ys = np.linspace(5.0, 11.0, 13)
        self.assertLess(float(shaft_edge.ShaftEdge([LEFT, RIGHT])(np.full_like(ys, 16.0), ys).max()), 0.0)

    def test_the_edge_stays_near_the_cells_and_goes_both_ways(self):
        shaft = shaft_edge.ShaftEdge([(0.0, 0.0, 160.0, 160.0)])
        xs = np.linspace(8.0, 152.0, 400)
        self.assertLess(float(shaft(xs, np.full_like(xs, shaft_edge.JUT + 0.1)).max()), 0.0)
        self.assertGreater(float(shaft(xs, np.full_like(xs, -shaft_edge.BITE - 0.1)).min()), 0.0)
        on_line = shaft(xs, np.zeros_like(xs))
        self.assertLess(float(on_line.min()), -0.4)
        self.assertGreater(float(on_line.max()), 0.4)

    def test_the_loops_close_round_the_shaft_with_it_on_their_left(self):
        shaft = shaft_edge.ShaftEdge([LEFT, RIGHT, (80.0, 0.0, 96.0, 16.0)])
        loops = shaft.loops()
        self.assertEqual(len(loops), 2)
        for loop in loops:
            here = np.array(loop)
            after = np.roll(here, -1, axis=0)
            self.assertGreater(float((here[:, 0] * after[:, 1] - after[:, 0] * here[:, 1]).sum()), 0.0)
            self.assertLess(float(np.hypot(*(after - here).T).max()), 2.0 * shaft_edge.APART + 0.3)
            self.assertLess(float(np.abs(shaft(here[:, 0], here[:, 1])).max()), 0.2)

    def test_a_ring_of_voids_has_an_inner_and_an_outer_loop(self):
        ring = [(16.0 * x, 16.0 * y, 16.0 * x + 16.0, 16.0 * y + 16.0) for x in range(3) for y in range(3) if (x, y) != (1, 1)]
        areas = []
        for loop in shaft_edge.ShaftEdge(ring).loops():
            here = np.array(loop)
            after = np.roll(here, -1, axis=0)
            areas.append(float((here[:, 0] * after[:, 1] - after[:, 0] * here[:, 1]).sum()))
        self.assertEqual([area > 0.0 for area in sorted(areas)], [False, True])

    def test_rock_that_holds_to_nothing_round_the_shaft_is_gone(self):
        def strip(x0, x1):
            return np.array([(x0, 0.0, -4.0), (x1, 0.0, -4.0), (x0, 0.0, -12.0), (x1, 0.0, -12.0)]), None, np.array([(0, 1, 2), (1, 3, 2)])
        trail, lip = strip(18.0, 30.0), strip(-1.0, -0.2)
        kept = mesh.without_lips({"floor": trail, "rim": lip}, Storey())
        self.assertEqual(sorted(kept), ["floor"])
        self.assertEqual(len(kept["floor"][2]), 2)

    def test_nobody_stands_where_the_drop_bites_into_the_trail(self):
        class Bare(Storey):
            def __call__(self, px, py):
                return np.full(np.shape(px), -8.0)
        with mock.patch.object(zones.pits, "on", return_value=[]):
            rows, stand = zones.floor_mask(Bare(), Trail)
        spots = np.array([(16.5 + i, 15.5 - j) for j, row in enumerate(rows) for i, cell in enumerate(row) if cell == "1"])
        self.assertGreaterEqual(float(Storey.shaft(spots[:, 0], spots[:, 1]).min()), zones.CLEAR)
        self.assertLess(len(spots), 256)
        self.assertGreater(float(Storey.shaft(np.array([24.0 + stand[0]]), np.array([8.0 - stand[1]]))[0]), zones.CLEAR)

    def test_a_place_without_a_shaft_has_no_edge(self):
        none = shaft_edge.ShaftEdge([])
        self.assertFalse(none)
        self.assertEqual(none.loops(), [])
        self.assertGreater(float(none(np.zeros(1), np.zeros(1))[0]), 1e6)


if __name__ == "__main__":
    unittest.main()
