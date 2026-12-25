"""FIX.1304: the bake seats every waymark and thicket and lays the land for it (bake/planes/small_seats.py), on made-up land.

    python3 -m unittest tests.test_small_seats
"""
import os
import unittest

import numpy as np

from bake.planes import mouth_land as ml
from bake.planes import small_seats
from bake.shared.world_io import as_folder

N = 40
FOOT = np.zeros((N, N), bool)
FOOT[18:22, 18:22] = True
SPOTS = tuple(np.meshgrid(np.linspace(18.0, 21.0, 3), np.linspace(18.0, 21.0, 3), indexing="ij"))
DRY = np.zeros((N, N), bool)


def run(land, wet=DRY, keep=DRY):
    after, seat = small_seats.pad(land.astype(float), FOOT, SPOTS, wet, keep | wet)
    return after, seat, after - land


class Pad(unittest.TestCase):
    def test_flat(self):
        after, seat, delta = run(np.full((N, N), 5.0))
        self.assertEqual((seat, np.abs(delta).max()), (5.0, 0.0))

    def test_slope_is_cut_into_the_uphill_side(self):
        land = np.tile(np.arange(N) * 0.8, (N, 1))
        after, seat, delta = run(land)
        self.assertLess(np.ptp(after[FOOT]), 0.01)
        self.assertLessEqual(seat, land[FOOT].min() + small_seats.FILL + 0.01)
        self.assertGreater(-delta.min(), delta.max())
        self.assertLessEqual(np.abs(delta).max(), np.abs(delta[FOOT]).max() + 0.01)
        self.assertLessEqual(np.abs(np.diff(after, axis=1)).max(), 0.8 + small_seats.GRADE * small_seats.POINT + 0.01)

    def test_cliff_edge_is_not_filled(self):
        land = np.full((N, N), 20.0)
        land[:, 21:] = 0.0
        after, seat, delta = run(land)
        self.assertLessEqual(delta.max(), small_seats.FILL + 0.01)
        self.assertLessEqual(seat, after[FOOT].min() + 0.01)

    def test_water_stays(self):
        land = np.tile(np.arange(N) * 0.5, (N, 1))
        wet = np.zeros((N, N), bool)
        wet[:, :20] = True
        after, seat, delta = run(land, wet=wet)
        self.assertEqual(np.abs(delta[wet]).max(), 0.0)
        self.assertLessEqual(delta.max(), small_seats.FILL + 0.01)
        self.assertGreaterEqual(seat, land[wet].max())

    def test_a_way_passing_by_stays_and_no_step_is_left(self):
        land = np.tile(np.arange(N) * 0.8, (N, 1))
        way = np.zeros((N, N), bool)
        way[23:25, :] = True
        after, seat, delta = run(land, keep=way)
        self.assertEqual(np.abs(delta[way]).max(), 0.0)
        self.assertLessEqual(np.abs(np.diff(delta, axis=0)).max(), small_seats.GRADE * small_seats.POINT + 0.01)


class CliffSide(unittest.TestCase):
    def test_a_piece_at_a_cliff_s_edge_stands_further_in(self):
        box = {"west": 0.0, "north": 4.0, "east": 4.0, "south": 0.0}
        plate = {"c": [2.0, 2.0], "f": 0.0, "kind": "flat"}
        win = (0, 40, 0, 40)
        _ex, ny = np.meshgrid(np.arange(40), small_seats.north_cells(box, np.arange(40)))
        land = np.where(ny > 2.5, -30.0, 0.0)
        extra = small_seats.step_in(land, plate, "n", box, win, "waymark", True)
        self.assertGreater(extra, 0.0)
        self.assertGreater(small_seats.sample(land, small_seats.footprint(plate, "n", box, win, "waymark", True, extra)[1]).min(), -small_seats.FILL)


class Rows(unittest.TestCase):
    def test_every_small_way_has_a_row_to_find(self):
        edges = [{"a": "1", "dir_a": "north", "b": "2", "portal": {"face": "a", "piece": "waymark", "inside": True}},
                 {"a": "3", "dir_a": "east", "portal": {"face": "a", "piece": "door", "by_space": {"s": {"piece": "thicket"}}}},
                 {"a": "4", "dir_a": "west", "portal": {"face": "a", "piece": "thicket", "model": "hand.glb"}},
                 {"a": "5", "dir_a": "up", "portal": {"face": "a", "piece": "waymark"}}]
        self.assertEqual(sorted(small_seats.ways_of(edges)), [("1", "north"), ("3", "east")])


class Baked(unittest.TestCase):
    def test_every_small_piece_of_a_baked_map_has_a_row(self):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "world")
        world = as_folder(path) if os.path.isdir(path) else None
        if world is None or not world.exists(ml.SEATS) or "markers" not in world.load(ml.SEATS):
            self.skipTest("no baked map with the markers table")
        ways = {"%s:%s" % key for key in small_seats.ways_of(ml.edges_of(world))}
        self.assertEqual(ways - set(world.load(ml.SEATS)["markers"]), set())


if __name__ == "__main__":
    unittest.main()
