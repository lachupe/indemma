# tier: fast
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.far import land_place_file as lpf  # noqa: E402

SPACE = "space:hall"
PAIR = ("9", "10")
WORDS = {"pairs": [{"a": "9", "b": "10", "exits": [["9", "north", 1]]}], "miniatures": [{"space": SPACE, "rect": [1.0, 2.0, 0.5, 0.25], "terrain": "FIELD"}]}


def noise(shape, seed):
    return np.random.default_rng(seed).integers(0, 256, shape, np.uint8)


def pair_patch(rect=(3, 5, 4, 2), rank=1):
    wide, high = rect[2:]
    return lpf.patch_of(lpf.PAIR, PAIR, rect, np.full((high, wide), rank, np.uint8), noise((high, wide, 4), 1), noise((high, wide, 4), 2))


def mini_patch(shape, rect=(0, 0, 3, 2)):
    wide, high = rect[2:]
    fine, coarse = (2 * high, 2 * wide, 4), (high, wide, 4)
    return lpf.patch_of(lpf.MINIATURE, SPACE, rect, np.ones((high, wide), np.uint8), *(noise(fine, n) for n in range(shape.shares + 1)),
                        noise(coarse if shape.tone_texel == 2 else fine, 8), noise(coarse, 9))


def tile(shape, x, s, patches=()):
    return lpf.tile_of(shape, x, s, (2, 5, 7), noise((shape.layers, lpf.SIDE, lpf.SIDE, 4), 100 + x), patches)


class Form(unittest.TestCase):
    def test_what_is_packed_is_read_back(self):
        for shape in (lpf.Shape(3, 2), lpf.Shape(2, 1)):
            tiles = [tile(shape, 1, 0, [mini_patch(shape), pair_patch()]), tile(shape, -2, 0), tile(shape, 4, -1, [pair_patch()])]
            doc = lpf.read_file(lpf.pack_file(shape, tiles, WORDS))
            self.assertEqual((doc.shape, doc.words, list(doc.tiles)), (shape, WORDS, [(4, -1), (-2, 0), (1, 0)]))
            for each in tiles:
                held = doc.tiles[(each.x, each.s)]
                self.assertEqual(held._replace(patches=sorted(held.patches)), each._replace(patches=sorted(each.patches)))
                self.assertTrue(np.array_equal(lpf.pictures(shape, held), noise((shape.layers, lpf.SIDE, lpf.SIDE, 4), 100 + each.x)))

    def test_the_same_tiles_in_another_order_are_the_same_file(self):
        shape = lpf.Shape()
        tiles = [tile(shape, 1, 0, [mini_patch(shape), pair_patch()]), tile(shape, 0, 3)]
        self.assertEqual(lpf.pack_file(shape, tiles, WORDS), lpf.pack_file(shape, tiles[::-1], WORDS))

    def test_a_file_cut_short_or_of_another_version_is_refused(self):
        shape = lpf.Shape()
        data = lpf.pack_file(shape, [tile(shape, 0, 0, [pair_patch()])], WORDS)
        for wrong in (data[:-1], data[:80], data[:4] + b"\x02" + data[5:], b"XXXX" + data[4:]):
            with self.assertRaises(ValueError):
                lpf.read_file(wrong)

    def test_every_frame_holds_the_checksum_of_its_contents(self):
        shape = lpf.Shape()
        held = tile(shape, 0, 0, [pair_patch()])
        for frame in (held.frame, held.patches[0].frame):
            self.assertTrue(frame[4] & 4)

    def test_a_file_past_the_largest_is_refused(self):
        shape = lpf.Shape()
        held = tile(shape, 0, 0)
        with self.assertRaisesRegex(ValueError, "not under"):
            lpf.pack_file(shape, [held._replace(x=x, frame=bytes(lpf.LARGEST // 2)) for x in range(2)], WORDS)

    def test_laying_takes_the_highest_rank_and_the_wettest_point(self):
        shape = lpf.Shape()
        other = ("9", "11")
        words = {**WORDS, "pairs": [WORDS["pairs"][0], {"a": "9", "b": "11", "exits": []}]}
        low, high = np.full((1, 1, 4), 10, np.uint8), np.full((1, 1, 4), 20, np.uint8)
        low[..., 3], high[..., 3] = 200, 30
        patches = [lpf.patch_of(lpf.PAIR, PAIR, (4, 6, 1, 1), np.array([[2]]), high, high), lpf.patch_of(lpf.PAIR, other, (4, 6, 1, 1), np.array([[1]]), low, low)]
        doc = lpf.read_file(lpf.pack_file(shape, [lpf.tile_of(shape, 0, 0, (), np.zeros((shape.layers, lpf.SIDE, lpf.SIDE, 4)), patches)], words))
        way = {name: lpf.quadrants(shape, lpf.compose(doc, (0, 0), laid))[1][6, 4].tolist() for name, laid in {"both": {PAIR, other}, "low": {other}, "none": set()}.items()}
        self.assertEqual(way, {"both": [20, 20, 20, 200], "low": [10, 10, 10, 200], "none": [0, 0, 0, 0]})


class Patches(unittest.TestCase):
    def test_a_patch_that_changes_nothing_is_refused(self):
        with self.assertRaisesRegex(ValueError, "changes nothing"):
            pair_patch(rank=0)

    def test_patches_larger_than_their_tile_stop_the_bake(self):
        shape = lpf.Shape()
        whole = pair_patch((0, 0, lpf.POINTS, lpf.POINTS))
        count = shape.raw // whole.raw
        tile(shape, 0, 0, [whole] * count)
        with self.assertRaisesRegex(ValueError, "more than its own"):
            tile(shape, 0, 0, [whole] * (count + 1))

    def test_a_patch_past_the_tiles_points_is_refused(self):
        with self.assertRaisesRegex(ValueError, "outside"):
            tile(lpf.Shape(), 0, 0, [pair_patch((lpf.POINTS - 1, 0, 2, 1))])


if __name__ == "__main__":
    unittest.main()
