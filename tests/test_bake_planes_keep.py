"""bake/planes_keep.py: the planes tiles' outcomes kept, and replayed only for the tiles the touched area does not meet
(FEAT.163 step 3).

    python3 -m unittest tests.test_bake_planes_keep
"""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake import tile_keep  # noqa: E402
from bake.planes_keep import Keep  # noqa: E402

BOX = {"west": 0, "north": 100}
CELLS = [(0, 34, 66, 100), (35, 69, 66, 100), (0, 34, 31, 65)]       # tiles_of()'s cells, x east, y up, inclusive


def quiet(_text):
    pass


class PlanesKeep(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.keep = os.path.join(self.dir, "planes")

    def touched(self, rects):
        path = os.path.join(self.dir, "touched.json")
        with open(path, "w") as handle:
            json.dump({"rooms": ["1"], "rects": rects}, handle)
        return path

    def test_every_tile_solved_and_kept_without_a_source(self):
        keep = Keep(self.keep, None, None, CELLS, BOX, quiet)
        self.assertEqual(keep.reuse, set())
        for k in range(3):
            self.assertIsNone(keep.replay(k))
            keep.save(k, ("solved", {"key": k}, {"res": [k]}, "today"))
        keep.save(0, ("failed", "error", "trace", None))            # a failed tile is never kept over a solved one
        self.assertEqual(len(os.listdir(self.keep)), 3)

    def test_untouched_tiles_replayed_in_place(self):
        first = Keep(self.keep, None, None, CELLS, BOX, quiet)
        for k in range(3):
            first.save(k, ("solved", {"key": k}, {"res": [k]}, None))
        # a touched rectangle (fine points, y down) over cells x 40..45, y 90..95: only the second tile
        rect = [40 * 8, 45 * 8, (100 - 95) * 8, (100 - 90) * 8]
        again = Keep(self.keep, self.keep, self.touched([rect]), CELLS, BOX, quiet)
        self.assertEqual(again.reuse, {0, 2})
        self.assertEqual(again.replay(0), ("solved", {"key": 0}, {"res": [0]}, None))
        self.assertIsNone(again.replay(1))

    def test_a_tile_whose_land_moved_is_solved_not_replayed(self):
        first = Keep(self.keep, None, None, CELLS, BOX, quiet)
        for k in range(3):
            first.save(k, ("solved", {"key": k}, {"res": [k]}, None), "land-%d" % k)
        again = Keep(self.keep, self.keep, self.touched([]), CELLS, BOX, quiet)
        self.assertEqual(again.replay(0, "land-0"), ("solved", {"key": 0}, {"res": [0]}, None))
        self.assertIsNone(again.replay(1, "other land"))            # outside the touched area, but the land under it moved
        self.assertEqual(again.land_moved, {1})
        with open(os.path.join(self.keep, os.listdir(self.keep)[0]), "rb") as handle:
            self.assertEqual(len(__import__("pickle").load(handle)), 4)

    def test_a_tile_never_kept_is_solved(self):
        first = Keep(self.keep, None, None, CELLS, BOX, quiet)
        first.save(0, ("solved", {}, {}, None))
        again = Keep(self.keep, self.keep, self.touched([]), CELLS, BOX, quiet)
        self.assertEqual(again.reuse, {0})

    def test_replayed_into_another_folder_is_kept_there(self):
        first = Keep(self.keep, None, None, CELLS, BOX, quiet)
        first.save(2, ("solved", {"a": 1}, {"b": 2}, None))
        other = os.path.join(self.dir, "other")
        again = Keep(other, self.keep, self.touched([]), CELLS, BOX, quiet)
        self.assertIsNotNone(again.replay(2))
        self.assertEqual(os.listdir(other), ["tile_0_34_31_65.pkl"])


class Sealed(unittest.TestCase):
    """bake/tile_keep.py: a planes keep is replayed only by the bake after the one that sealed it, and only with a touched area."""

    def args(self, root, **kw):
        import argparse
        a = argparse.Namespace(out=os.path.join(root, "world"), surface="release", story_shifts_only=False, surface_tiles=None,
                               planes_tiles=os.path.join(root, "planes"), planes_tiles_from=None, touched=None)
        for k, v in kw.items():
            setattr(a, k, v)
        return a

    def test_seal_then_replay_then_unsealed(self):
        root = tempfile.mkdtemp()
        os.makedirs(os.path.join(root, "world"))
        os.makedirs(os.path.join(root, "planes"))
        with open(os.path.join(root, "world", "heights.json"), "w") as handle:
            handle.write("{}")
        touched = os.path.join(root, "touched.json")
        with open(touched, "w") as handle:
            json.dump({"rects": []}, handle)
        tile_keep.seal_tiles(self.args(root))                    # the bake that made the world seals its keep
        later = self.args(root, planes_tiles_from=os.path.join(root, "planes"), touched=touched)
        tile_keep.tile_keep_of(later)                           # (fine_field: the heights.json the world held)
        self.assertEqual(tile_keep.planes_flags(later)[2:4], ["--tiles-from", os.path.join(root, "planes")])
        # the keep is unsealed now (this bake's tiles are not yet whole): a bake after a failed one solves every tile
        again = self.args(root, planes_tiles_from=os.path.join(root, "planes"), touched=touched)
        tile_keep.tile_keep_of(again)
        self.assertEqual(tile_keep.planes_flags(again), ["--tiles-keep", os.path.join(root, "planes")])

    def test_no_touched_area_no_replay(self):
        root = tempfile.mkdtemp()
        os.makedirs(os.path.join(root, "world"))
        later = self.args(root, planes_tiles_from=os.path.join(root, "planes"), touched=os.path.join(root, "none.json"))
        tile_keep.tile_keep_of(later)
        self.assertIsNone(tile_keep.planes_keep_of(later)["from"])


class MovedPlanes(unittest.TestCase):
    """FEAT.223 J5: the kept room planes; a tile under a room whose plane moved is solved again and the touched file says so."""
    PLANES = {"7": (10.0, 0.1, 0.2), "8": (12.0, 0.0, 0.0)}
    CORES = {"7": [0, 15, 472, 487], "8": [300, 310, 100, 110]}      # room 7: cells x 0-1, y 40-41 (tiles 0 and 2 within the margin)

    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.keep = os.path.join(self.dir, "planes")
        first = Keep(self.keep, None, None, CELLS, BOX, quiet, planes=self.PLANES, cores=self.CORES)
        for k in range(3):
            first.save(k, ("solved", {"key": k}, {"res": [k]}, None))
        self.touched = os.path.join(self.dir, "touched.json")
        with open(self.touched, "w") as handle:
            json.dump({"rooms": [], "rects": []}, handle)

    def again(self, planes, cores=None):
        return Keep(self.keep, self.keep, self.touched, CELLS, BOX, quiet, planes=planes, cores=cores or self.CORES)

    def test_planes_are_kept(self):
        with open(os.path.join(self.keep, "room_planes.json")) as handle:
            self.assertEqual(json.load(handle)["7"], [10.0, 0.1, 0.2])

    def test_unmoved_planes_replay_everything(self):
        self.assertEqual(self.again(dict(self.PLANES)).reuse, {0, 1, 2})
        near = {"7": (10.0 + 5e-5, 0.1, 0.2), "8": self.PLANES["8"]}
        self.assertEqual(self.again(near).reuse, {0, 1, 2})

    def test_a_moved_plane_solves_its_tiles_and_goes_into_touched(self):
        moved = {"7": (10.001, 0.1, 0.2), "8": self.PLANES["8"]}
        self.assertEqual(self.again(moved).reuse, {1})
        with open(self.touched) as handle:
            self.assertEqual(len(json.load(handle)["rects"]), 1)

    def test_a_moved_room_without_a_core_replays_nothing(self):
        moved = {"7": (10.001, 0.1, 0.2), "8": self.PLANES["8"]}
        self.assertEqual(self.again(moved, {"8": self.CORES["8"]}).reuse, set())

    def test_no_kept_planes_replays_nothing(self):
        os.remove(os.path.join(self.keep, "room_planes.json"))
        self.assertEqual(self.again(dict(self.PLANES)).reuse, set())


if __name__ == "__main__":
    unittest.main()
