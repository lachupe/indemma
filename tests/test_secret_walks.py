# tier: fast
import os
import pickle
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.paint import paint_tiles, secret_walks, surface_paint  # noqa: E402
from bake.shared import ctx  # noqa: E402
from bake.shared.store import Store  # noqa: E402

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
    C.paint_land = np.zeros((SIDE, SIDE), np.float32)
    C.paint_paths = paths
    _window, paint, ways = surface_paint.paint_tile(((0, SIDE, 0, SIDE), [], list(range(len(paths))), laid))
    return np.concatenate([paint, ways], -1)


def apart(paths):
    painted(paths)
    _window, paint, ways, secrets = surface_paint.paint_tile_apart(((0, SIDE, 0, SIDE), [], list(range(len(paths)))))
    return np.concatenate([paint, ways], -1), {patch.pair: patch for patch in secrets}


def laid(base, patches):
    out, rank = base.copy(), np.zeros(base.shape[:2], np.uint8)
    for patch in patches:
        j0, j1, i0, i1 = patch.window
        at = (slice(j0, j1), slice(i0, i1))
        wins, there = patch.rank > rank[at], patch.rank > 0
        for channel in secret_walks.WAY:
            out[at][..., channel][wins] = patch.points[..., channel][wins]
        out[at][..., secret_walks.WET][there] = np.maximum(out[at][..., secret_walks.WET], patch.points[..., secret_walks.WET])[there]
        rank[at] = np.maximum(rank[at], patch.rank)
    return out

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

    def test_a_room_and_a_run_out_that_another_walk_makes_stay(self):
        line = straight((32, 4), (32, 60), 113)
        base, whole = painted([route(line, [(0, 56, NORTH_SOUTH)])]), painted([route(line)])
        self.assertTrue((base[32:60, 32, 1] < 64).all())
        self.assertTrue(np.array_equal(base[34:, 32], whole[34:, 32]))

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


CROSSED = (route(straight((32, 4), (32, 60), 113), [(0, 56, NORTH_SOUTH), (56, 112, SOUTH_ON)]),
           route(straight((4, 30), (60, 34), 113), [(0, 112, ("5", "6"))], kind=0.65),
           route(straight((8, 8), (56, 50), 113), kind=0.4))


class Patches(unittest.TestCase):
    def test_all_laid_equals_every_walk_in(self):
        base, secrets = apart(CROSSED)
        whole = painted([{**path, "cuts": []} for path in CROSSED])
        self.assertEqual(sorted(secrets), [NORTH_SOUTH, SOUTH_ON, ("5", "6")])
        self.assertTrue(np.array_equal(laid(base, secrets.values()), whole))
        self.assertTrue(np.array_equal(laid(base, list(secrets.values())[::-1]), whole))

    def test_a_lone_pair_laid_is_the_paint_with_its_walk_in(self):
        base, secrets = apart(CROSSED)
        for pair, patch in secrets.items():
            self.assertTrue(np.array_equal(laid(base, [patch]), painted(CROSSED, frozenset([pair]))), pair)

    def test_a_pair_that_changes_nothing_has_no_patch(self):
        road = route(straight((32, 4), (32, 60), 113), kind=0.65)
        hidden = route(straight((32, 20), (32, 40), 41), [(0, 40, NORTH_SOUTH)], kind=0.65)
        base, secrets = apart([road, hidden])
        self.assertEqual(secrets, {})
        self.assertTrue(np.array_equal(base, painted([road])))

    @staticmethod
    def one_point(*values):
        out = np.zeros((len(values), 1, 1, 8), np.uint8)
        for k, (distance, kind) in enumerate(values):
            out[k, 0, 0, [secret_walks.DISTANCE, 2]] = distance, kind
        return out

    def test_no_order_far_from_every_path_takes_the_value_of_every_walk_in(self):
        base, one, two, whole = self.one_point((255, 0), (255, 1), (255, 2), (255, 3))
        held, rank = secret_walks.ranked(base, np.stack([one, two]), whole)
        self.assertTrue(np.array_equal(held[int(rank[:, 0, 0].argmax())], whole))

    def test_no_order_where_a_path_shows_stops_the_bake_and_names_the_pairs(self):
        base, one, two, whole = self.one_point((255, 0), (90, 1), (255, 2), (90, 3))
        with self.assertRaisesRegex(ValueError, "1/2, 2/3"):
            secret_walks.patches((0, 1, 0, 1), base, [NORTH_SOUTH, SOUTH_ON], [one, two], whole)

    def test_a_kept_tile_gives_its_patches_back(self):
        base, secrets = apart(CROSSED)
        raw = zlib.decompress(paint_tiles.tile_bytes(base[..., :4], base[..., 4:], list(secrets.values())))
        for patch in paint_tiles.secrets_of(raw[base.size:]):
            self.same(patch, secrets[patch.pair])

    def test_the_piece_holds_the_patch_and_the_exits_of_its_pair(self):
        base, secrets = apart(CROSSED)
        exits = [("1", "south", True), ("2", "north", False)]
        patch, said = secret_walks.unpack("1/2", secret_walks.pack(secrets[NORTH_SOUTH], exits))
        self.same(patch, secrets[NORTH_SOUTH])
        self.assertEqual(said, [["1", "south", 1], ["2", "north", 0]])

    def test_a_pair_over_two_tiles_is_one_patch(self):
        base = np.zeros((4, 8, 8), np.uint8)
        parts = [secret_walks.Patch(NORTH_SOUTH, (1, 2, 1, 3), np.full((1, 2, 8), 7, np.uint8), np.ones((1, 2), np.uint8)),
                 secret_walks.Patch(NORTH_SOUTH, (2, 4, 5, 6), np.full((2, 1, 8), 9, np.uint8), np.ones((2, 1), np.uint8))]
        whole = secret_walks.joined(parts, lambda window: base[window[0]:window[1], window[2]:window[3]])[NORTH_SOUTH]
        self.assertEqual(whole.window, (1, 4, 1, 6))
        self.assertEqual(int(whole.rank.sum()), 4)
        self.assertTrue(((whole.points == 0).all(-1) == (whole.rank == 0)).all())

    def same(self, patch, other):
        self.assertEqual((tuple(patch.pair), tuple(patch.window)), (tuple(other.pair), tuple(other.window)))
        self.assertTrue(np.array_equal(patch.points, other.points) and np.array_equal(patch.rank, other.rank))


ROOMS = {"9": {"exits": [("north", ["10"], []), ("down", ["11"], [])]},
         "10": {"exits": [("south", ["9"], []), ("east", ["11"], ["NO_EXIT"])]},
         "11": {"exits": [("up", ["9"], [])]}}


class Rule(unittest.TestCase):
    def test_no_paint_is_made_or_shipped_without_the_answers_which_ways_are_secret(self):
        from bake.paint import paint_stage
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "pieces.sqlite")
            store = Store(path)
            self.addCleanup(store.close)
            inputs = os.path.join(folder, "inputs.pkl")
            with open(inputs, "wb") as handle:
                pickle.dump({}, handle)
            with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": path}), mock.patch.object(paint_stage, "run") as painted_by:
                for kind, other in ((secret_walks.FACE_KIND, secret_walks.DOOR_KIND), (secret_walks.DOOR_KIND, None)):
                    with self.assertRaisesRegex(RuntimeError, "no %s " % kind):
                        paint_stage.main([folder, "--inputs", inputs])
                    with store.tx() as tx:
                        tx.put(kind, "9:north" if other is None else "side", {"faces": {}}, "edges")
                with self.assertRaisesRegex(RuntimeError, "no paint.secret piece"):
                    secret_walks.read(store.reader())
            painted_by.assert_not_called()

    def pairs(self, faces, doors):
        return secret_walks.secret_pairs(secret_walks.secret_answers(faces, doors), ROOMS)

    def test_the_secret_answer_is_the_games(self):
        def games(face, door):
            if face is not None:
                return face
            return bool(door)

        for face in (None, False, True):
            for door in (None, False, True):
                faces = {} if face is None else {("9", "north"): face}
                doors = {} if door is None else {("9", "north"): door}
                said = secret_walks.secret_answers(faces, doors)
                self.assertEqual(said.get(("9", "north"), False), games(face, door), (face, door))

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
