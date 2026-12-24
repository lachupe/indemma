# tier: fast
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.paint import secret_walks, surface_paint  # noqa: E402
from bake.shared import ctx  # noqa: E402

NORTH_SOUTH = ("1", "2")
SOUTH_ON = ("2", "3")
SIDE = 64


def route(points, cuts=(), kind=0.2):
    line = np.array(points, np.float64)
    return {"line": line, "kind": np.full(len(line), kind), "half": np.ones(len(line)), "water": False, "cuts": list(cuts)}


def straight(start, end, samples):
    return np.linspace(start, end, samples)


def painted(paths, laid=frozenset()):
    C = ctx.fork_context()
    C.install({})
    C.plates, C.rooms, C.rivers = [], {}, None
    C.paint_area = (0, SIDE, 0, SIDE)
    C.paint_class_fine = np.zeros((SIDE, SIDE), np.float32)
    C.paint_paths = paths
    _window, paint, ways = surface_paint.paint_tile(((0, SIDE, 0, SIDE), [], list(range(len(paths))), laid))
    return np.concatenate([paint, ways], -1)



class Cuts(unittest.TestCase):
    def test_the_ends_of_a_route_own_what_runs_out_past_their_room(self):
        pairs = [NORTH_SOUTH, SOUTH_ON]
        self.assertEqual(surface_paint._cuts(pairs, [5, 20, 40], 45, {NORTH_SOUTH: []}), [(0, 20, NORTH_SOUTH)])
        self.assertEqual(surface_paint._cuts(pairs, [5, 20, 40], 45, {SOUTH_ON: []}), [(20, 45, SOUTH_ON)])
        self.assertEqual(surface_paint._cuts(pairs, [5, 20, 40], 45, {}), [])


class Base(unittest.TestCase):
    def test_a_route_of_secret_pairs_alone_leaves_nothing(self):
        lone = route(straight((32, 10), (32, 50), 81), [(0, 40, NORTH_SOUTH), (40, 80, SOUTH_ON)])
        self.assertTrue(np.array_equal(painted([lone]), painted([])))

    def test_no_way_point_lies_on_a_secret_pairs_own_line(self):
        line = straight((32, 4), (32, 60), 113)
        base = painted([route(line, [(0, 56, NORTH_SOUTH)])])
        self.assertTrue((base[4:28, 32, 1] == 255).all())
        self.assertTrue((base[34:58, 32, 1] < 64).all())

    def test_a_road_through_the_same_cells_stays(self):
        secret = route(straight((32, 4), (32, 60), 113), [(0, 112, NORTH_SOUTH)])
        road = route(straight((4, 32), (60, 32), 113), kind=0.65)
        self.assertTrue(np.array_equal(painted([secret, road]), painted([road])))

    def test_every_other_path_keeps_its_points(self):
        line = straight((32, 4), (32, 60), 113)
        cut = [(0, 56, NORTH_SOUTH)]
        base, whole = painted([route(line, cut)]), painted([route(line, cut)], frozenset([NORTH_SOUTH]))
        nearest_is_kept = np.zeros((SIDE, SIDE), bool)
        nearest_is_kept[34:] = True
        self.assertTrue(np.array_equal(base[nearest_is_kept], whole[nearest_is_kept]))


class Laid(unittest.TestCase):
    def test_every_pair_laid_is_the_route_without_cuts(self):
        line = np.concatenate([straight((10, 10), (32, 32), 60), straight((32, 32), (54, 12), 60)[1:]])
        cuts = [(0, 59, NORTH_SOUTH), (59, 118, SOUTH_ON)]
        road = route(straight((4, 40), (60, 28), 113), kind=0.65)
        self.assertTrue(np.array_equal(painted([route(line, cuts), road], frozenset([NORTH_SOUTH, SOUTH_ON])), painted([route(line), road])))


class Rule(unittest.TestCase):
    ROOMS = {"9": {"exits": [("north", ["10"], []), ("down", ["11"], [])]},
             "10": {"exits": [("south", ["9"], []), ("east", ["11"], ["NO_EXIT"])]},
             "11": {"exits": [("up", ["9"], [])]}}

    def pairs(self, faces, doors):
        return secret_walks.secret_pairs(secret_walks.secret_answers(faces, doors), self.ROOMS)

    def test_the_face_of_a_side_answers_before_the_door(self):
        self.assertEqual(self.pairs({("9", "north"): False}, {("9", "north"): True}), {})

    def test_one_secret_direction_makes_the_pair_secret_and_names_every_exit(self):
        self.assertEqual(self.pairs({("9", "north"): False, ("10", "south"): True}, {}), {("9", "10"): [("9", "north", False), ("10", "south", True)]})

    def test_a_way_up_or_down_asks_the_door(self):
        self.assertEqual(self.pairs({}, {("11", "up"): True}), {("9", "11"): [("9", "down", False), ("11", "up", True)]})

    def test_no_exit_is_no_way(self):
        self.assertEqual(self.pairs({("10", "east"): True}, {}), {})


if __name__ == "__main__":
    unittest.main()
