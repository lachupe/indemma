# tier: fast
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land_place_fixture import MOUTH, MOUTH_BOX, TILES, Land, hill_land, mouth_shape  # noqa: E402

from bake.far import far_levels, land_found, land_place, land_shown  # noqa: E402
from bake.far import land_place_file as lpf  # noqa: E402

HOME = (0, 0)
BOX = {"west": -4, "north": 4, "east": 35, "south": -35}


def made(mouths, hill=None):
    hill = hill or hill_land()
    land = Land()
    founds = {key: hill.tile(key) for key in TILES} if mouths else {}
    held = tuple(land_place.palettes({key: land_place.summary(key, land.tile(key), (), what, founds.get(key)) for key in TILES})
                 for what in (land_place.GROUNDS, land_place.SPOTS))
    return land, hill, held, founds


def tiles_of(mouths, hill=None):
    from land_place_fixture import blank_at, no_home, painted, points_at, weaker_far
    land, hill, held, founds = made(mouths, hill)
    return [land_place.built(key, land.tile(key), land_place.neighbours(held, key), *points_at(painted(), key), no_home(), blank_at(key), [], [], weaker_far,
                             land_place.accent_look, 1, founds.get(key), mouths) for key in TILES]


def read(tiles):
    return lpf.read_parts(lpf.split(tiles, land_place.words_of(tiles, {}, []), 1))


class Mouth(unittest.TestCase):
    def test_unfound_the_file_is_the_plain_one_and_found_it_shows_the_found_drawing(self):
        plain = read(tiles_of([]))
        doc = read(tiles_of([(MOUTH, mouth_shape())]))
        self.assertEqual([row["key"] for row in doc.words["mouths"]], [MOUTH])
        self.assertNotIn("mouths", plain.words)
        hill = hill_land()
        _land, _hill, held, founds = made([(MOUTH, mouth_shape())])
        for key in TILES:
            unfound = lpf.compose(doc, key, set())
            found = lpf.compose(doc, key, {MOUTH})
            if not any(patch.kind == lpf.MOUTH for patch in doc.tiles[key].patches):
                np.testing.assert_array_equal(unfound, found)
        x0, y0, wide, high = MOUTH_BOX
        left, top = lpf.corner_of(HOME)
        at = (slice(y0 - top, y0 - top + high), slice(x0 - left, x0 - left + wide))
        fine_at = tuple(slice(2 * part.start, 2 * part.stop) for part in at)
        unfound, found = lpf.compose(doc, HOME, set()), lpf.compose(doc, HOME, {MOUTH})
        drawn = hill.tile(HOME)
        np.testing.assert_array_equal(found[(lpf.FAR,) + fine_at][..., :3], drawn.far[fine_at])
        self.assertTrue((unfound[(lpf.FAR,) + fine_at][..., :3] != drawn.far[fine_at]).any())
        near = tuple(slice(4 * part.start, 4 * part.stop) for part in at)
        np.testing.assert_array_equal(lpf.near_crop(found, (0, 0), (lpf.WHOLE, lpf.WHOLE))[near], drawn.near[near])

    def test_the_found_drawing_is_read_only_where_a_mouth_is(self):
        with mock.patch.object(land_place, "tile_layers", side_effect=AssertionError("drawn")):
            self.assertEqual(land_place.mouth_patches((9, 9), None, None, None, None, None, None, [(MOUTH, mouth_shape())]), [])
        with self.assertRaises(RuntimeError):
            land_place.mouth_patches(HOME, None, None, None, None, None, None, [(MOUTH, mouth_shape())])

    def test_a_changed_point_goes_to_one_mouth_the_nearest_and_none_past_the_reach(self):
        changed = np.zeros((lpf.POINTS, lpf.POINTS), bool)
        changed[50, 10:60] = True
        one = (np.array([18]), np.array([48]))
        two = (np.array([28]), np.array([48]))
        shares = dict(land_found.shares(HOME, changed, [("a", one), ("b", two)]))
        self.assertFalse((shares["a"] & shares["b"]).any())
        left, _top = lpf.corner_of(HOME)
        columns = {name: np.flatnonzero(mine.any(0)) for name, mine in shares.items()}
        self.assertEqual((int(columns["a"][0]), int(columns["a"][-1])), (max(10, 18 - left - land_found.REACH), 23 - left))
        self.assertEqual((int(columns["b"][0]), int(columns["b"][-1])), (24 - left, 28 - left + land_found.REACH))


PATCH = {"h": "10:12=20,21;11:12=22", "c": "10:12=5,0", "f": "3:4=200/9"}


class FoundDrawing(unittest.TestCase):
    def test_the_points_and_faces_of_the_found_draw_hold_every_mouth_and_the_plain_ones_stay(self):
        heights, cuts = np.full((320, 320), 15.0, np.float32), np.zeros((320, 320), np.uint8)
        points = land_shown.Points(BOX, heights, cuts, None, None)
        found = land_found.points_found(points, {"a:north": PATCH, "b:east": {"h": "40:40=3"}})
        self.assertEqual([float(found.heights[10, 12]), float(found.heights[10, 13]), float(found.heights[11, 12]), float(found.heights[40, 40])], [20, 21, 22, 3])
        self.assertEqual([int(found.cuts[10, 12]), int(found.cuts[10, 13])], [5, 0])
        self.assertEqual(float(heights[10, 12]), 15.0)
        faces = np.zeros((80, 80, 2), np.uint8)
        self.assertEqual(land_found.faces_found(faces, {"a:north": PATCH})[3, 4].tolist(), [200, 9])
        self.assertFalse(faces.any())

    def test_a_tile_is_drawn_again_once_however_many_mouths_it_holds_and_only_where_one_is(self):
        near = far_levels.NearLand.__new__(far_levels.NearLand)
        near.box, near.tiles = BOX, [(0, 0), (1, 0), (5, 5)]
        near.points = land_shown.Points(BOX, np.full((320, 320), 15.0, np.float32), np.zeros((320, 320), np.uint8), None, None)
        near.grids = {"faces": far_levels.Grid(np.zeros((80, 80, 2), np.uint8), -4, -4, 2)}
        self.assertIsNone(near.with_found({}))
        found = near.with_found({"a:north": {"h": "60:60=3"}, "b:east": {"h": "70:70=3"}})
        self.assertEqual(found.tiles, [(0, 0)])
        self.assertEqual(float(near.points.heights[60, 60]), 15.0)


if __name__ == "__main__":
    unittest.main()
