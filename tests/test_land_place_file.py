# tier: fast
import os
import struct
import sys
import tempfile
import unittest
from compression import zstd

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land_place_fixture import made_up_file  # noqa: E402

from bake.far import land_place_file as lpf  # noqa: E402

SPACE = "space:hall"
PAIR = ("9", "10")
WORDS = {"pairs": [{"a": "9", "b": "10", "exits": [["9", "north", 1]]}], "miniatures": [{"space": SPACE, "rect": [1.0, 2.0, 0.5, 0.25], "terrain": "FIELD"}]}


def noise(shape, seed):
    return np.random.default_rng(seed).integers(0, 256, shape, np.uint8)


def whole_picture(seed):
    along = np.linspace(0, 200, lpf.WHOLE)
    return np.clip(along[None, :, None] + along[:, None, None] * 0.2 + np.array([0, 10, 20]) + seed, 0, 255).astype(np.uint8)


def smooth_layers(seed):
    base = np.linspace(0, 200, lpf.SIDE)[None, :, None] + np.zeros((lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4))
    layers = np.clip(base + seed, 0, 255).astype(np.uint8)
    whole = whole_picture(seed)
    for k in range(lpf.SQUARES):
        top, left = lpf.square_of(k)
        layers[lpf.NEAR + k, ..., :3] = whole[top:top + lpf.SIDE, left:left + lpf.SIDE]
    layers[lpf.NEAR:lpf.FAR + 1, ..., 3] = 255
    layers[lpf.CLIFF, ..., 3] = 255
    return layers


def pair_patch(rect=(3, 5, 4, 2), rank=1):
    wide, high = rect[2:]
    return lpf.patch_of(lpf.PAIR, PAIR, rect, np.full((high, wide), rank, np.uint8), noise((high, wide, 4), 1), noise((high, wide, 4), 2))


def mini_patch(rect=(0, 0, 3, 2)):
    wide, high = rect[2:]
    planes = [noise((2 * high, 2 * wide, 4), n) for n in range(5)] + [noise((4 * high, 4 * wide, 4), 6), noise((2 * high, 2 * wide, 4), 7), noise((high, wide, 4, 4), 8),
                                                                      noise((high, wide, 4), 9), noise((high, wide, 4), 10)]
    return lpf.patch_of(lpf.MINIATURE, SPACE, rect, np.ones((high, wide), np.uint8), *planes)


def rooms_patch():
    owner = np.zeros((lpf.SIDE, lpf.SIDE), np.uint8)
    owner[10:20, 10:20] = 5
    near, far = noise((lpf.WHOLE, lpf.WHOLE, 3), 11), noise((lpf.SIDE, lpf.SIDE, 3), 12)
    return lpf.rooms_patch_of(owner, near, far, 255 - near, 255 - far, 1)


def tile(x, s, patches=(), codec=1):
    return lpf.tile_of(x, s, (2, 5, 7), (1, 3), smooth_layers(x), patches, codec, whole_picture(x))


class Form(unittest.TestCase):
    def test_what_is_packed_is_read_back(self):
        for codec in (0, 1, 2):
            tiles = [tile(1, 0, [mini_patch(), pair_patch(), rooms_patch()], codec), tile(-2, 0, (), codec), tile(4, -1, [pair_patch()], codec)]
            doc = lpf.read_parts(lpf.split(tiles, WORDS, codec))
            self.assertEqual((doc.codec, doc.words, list(doc.tiles)), (codec, WORDS, [(4, -1), (-2, 0), (1, 0)]))
            for each in tiles:
                held = doc.tiles[(each.x, each.s)]
                self.assertEqual(held._replace(patches=sorted(held.patches)), each._replace(patches=sorted(each.patches)))
                self.assertEqual(lpf.pictures(codec, held).shape, (lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4))
            if codec < 2:
                self.assertTrue(np.array_equal(lpf.pictures(codec, doc.tiles[(1, 0)]), smooth_layers(1)))

    def test_the_lossy_tone_stays_near_what_was_given(self):
        held = lpf.read_parts(lpf.split([tile(1, 0, (), 2)], WORDS, 2)).tiles[(1, 0)]
        gone = np.abs(lpf.pictures(2, held)[lpf.CLIFF:lpf.FAR + 1, ..., :3].astype(np.int16) - smooth_layers(1)[lpf.CLIFF:lpf.FAR + 1, ..., :3])
        self.assertLessEqual(int(gone.max()), 4)

    def test_every_offset_lies_inside_its_part(self):
        for limit in (lpf.PART_LIMIT, 400000):
            datas = made_up_file(limit=limit)
            doc = lpf.read_parts(datas)
            data = datas[0]
            tiles, patches = struct.unpack_from("<II", data, 20)
            self.assertEqual((tiles, patches), (len(doc.tiles), sum(len(held.patches) for held in doc.tiles.values())))
            for n in range(tiles):
                x, s, offset, length, near, far = struct.unpack_from("<iiIIII", data, lpf.HEAD.size + n * lpf.TILE.size)
                part = struct.unpack_from("<H", data, lpf.HEAD.size + n * lpf.TILE.size + 30)[0]
                cliff = struct.unpack_from("<I", data, lpf.HEAD.size + n * lpf.TILE.size + 60)[0]
                self.assertLessEqual(offset + length + near + far + cliff, len(datas[part]))
                self.assertTrue(near and far and cliff)
            base = lpf.HEAD.size + tiles * lpf.TILE.size
            for n in range(patches):
                fields = lpf.PATCH.unpack_from(data, base + n * lpf.PATCH.size)
                self.assertLessEqual(fields[7] + fields[8], len(datas[fields[1]]))
            for part in datas:
                self.assertLess(len(part), limit)

    def test_the_rows_have_the_sizes_the_head_names(self):
        self.assertEqual((lpf.HEAD.size, lpf.TILE.size, lpf.PATCH.size), (64, 64, 24))

    def test_the_same_tiles_in_another_order_are_the_same_file(self):
        tiles = [tile(1, 0, [mini_patch(), pair_patch()]), tile(0, 3)]
        self.assertEqual(lpf.split(tiles, WORDS, 1), lpf.split(tiles[::-1], WORDS, 1))

    def test_a_file_cut_short_or_of_another_version_is_refused(self):
        data = lpf.split([tile(0, 0, [pair_patch()])], WORDS, 1)[0]
        rest = lpf.split([tile(0, 0, [pair_patch()])], WORDS, 1)[1:]
        for wrong in (data[:-1], data[:80], data[:4] + b"\x01" + data[5:], data[:4] + b"\x02" + data[5:], b"XXXX" + data[4:]):
            with self.assertRaises(ValueError):
                lpf.read_parts([wrong, *rest])

    def test_every_frame_holds_the_checksum_of_its_contents(self):
        held = tile(0, 0, [pair_patch(), rooms_patch()])
        for frame in (held.frame[lpf.SEALED.size:], held.patches[0].frame, held.patches[1].frame[lpf.SEALED.size:]):
            self.assertTrue(frame[4] & 4)

    def test_tiles_that_do_not_fit_the_parts_are_refused_with_what_to_raise(self):
        held = tile(0, 0)
        big = [held._replace(x=x, frame=bytes(1000)) for x in range(5)]
        with self.assertRaisesRegex(ValueError, "raise the number of parts"):
            lpf.split(big, WORDS, 1, limit=3000, parts=2)
        with self.assertRaisesRegex(ValueError, "raise the number of parts"):
            lpf.split([held._replace(frame=bytes(5000))], WORDS, 1, limit=3000, parts=4)

    def test_a_split_at_a_tiny_limit_gives_whole_tiles_in_several_parts_that_read_back_equal(self):
        tiles = [tile(x, s, [pair_patch()] if x % 2 else [mini_patch()]) for s in (0, 1) for x in range(3)]
        whole = lpf.split(tiles, WORDS, 1)
        weight = max(lpf.tile_weight(held) for held in tiles)
        parts = lpf.split(tiles, WORDS, 1, limit=3 * weight, parts=4)
        self.assertEqual(len(parts), 4)
        self.assertGreater(sum(1 for part in parts if len(part) > lpf.HEAD.size), 1)
        self.assertTrue(all(len(part) < 3 * weight for part in parts))
        self.assertEqual(parts, lpf.split(tiles[::-1], WORDS, 1, limit=3 * weight, parts=4))
        one, many = lpf.read_parts(whole), lpf.read_parts(parts)
        self.assertEqual((many.codec, many.words, many.tiles), (one.codec, one.words, one.tiles))

    def test_parts_written_to_a_folder_are_read_and_a_missing_or_spoiled_part_is_noticed(self):
        tiles = [tile(x, 0, [pair_patch()]) for x in range(4)]
        weight = max(lpf.tile_weight(held) for held in tiles)
        with tempfile.TemporaryDirectory() as folder:
            lpf.write(folder, tiles, WORDS, 1, limit=2 * weight, parts=4)
            self.assertEqual(sorted(lpf.read(folder).tiles), [(x, 0) for x in range(4)])
            second = os.path.join(folder, lpf.PART_NAME % 1)
            with open(second, "rb") as handle:
                good = handle.read()
            self.assertGreater(len(good), lpf.HEAD.size)
            with open(second, "wb") as handle:
                handle.write(good[:-1])
            with self.assertRaises(ValueError):
                lpf.read(folder)
            damaged = bytearray(good)
            damaged[lpf.HEAD.size + 40] ^= 255
            with open(second, "wb") as handle:
                handle.write(damaged)
            with self.assertRaises(zstd.ZstdError):
                for held in lpf.read(folder).tiles.values():
                    lpf.pictures(1, held)
            os.remove(second)
            with self.assertRaisesRegex(ValueError, "is missing"):
                lpf.read(folder)

    def test_a_part_of_another_place_in_the_set_is_refused(self):
        parts = lpf.split([tile(0, 0)], WORDS, 1)
        with self.assertRaises(ValueError):
            lpf.read_parts([parts[0], parts[2], parts[1], parts[3]])

    def test_pictures_that_are_not_those_written_are_refused(self):
        held = tile(0, 0)
        with self.assertRaises(ValueError):
            lpf.pictures(1, held._replace(crc=held.crc ^ 1))

    def test_laying_takes_the_highest_rank_and_the_wettest_point(self):
        other = ("9", "11")
        words = {**WORDS, "pairs": [WORDS["pairs"][0], {"a": "9", "b": "11", "exits": []}]}
        low, high = np.full((1, 1, 4), 10, np.uint8), np.full((1, 1, 4), 20, np.uint8)
        low[..., 3], high[..., 3] = 200, 30
        patches = [lpf.patch_of(lpf.PAIR, PAIR, (4, 6, 1, 1), np.array([[2]]), high, high), lpf.patch_of(lpf.PAIR, other, (4, 6, 1, 1), np.array([[1]]), low, low)]
        doc = lpf.read_parts(lpf.split([lpf.tile_of(0, 0, (), (), np.zeros((lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4)), patches, 1)], words, 1))
        way = {name: lpf.quadrants(lpf.compose(doc, (0, 0), laid)[lpf.WAYS])[0][6, 4].tolist() for name, laid in {"both": {PAIR, other}, "low": {other}, "none": set()}.items()}
        self.assertEqual(way, {"both": [20, 20, 20, 200], "low": [10, 10, 10, 200], "none": [0, 0, 0, 0]})


class Patches(unittest.TestCase):
    def test_a_patch_that_changes_nothing_is_refused(self):
        with self.assertRaisesRegex(ValueError, "changes nothing"):
            pair_patch(rank=0)

    def test_patches_larger_than_their_tile_stop_the_bake(self):
        whole = pair_patch((0, 0, lpf.POINTS, lpf.POINTS))
        count = lpf.TILE_RAW // whole.raw
        tile(0, 0, [whole] * count)
        with self.assertRaisesRegex(ValueError, "more than its own"):
            tile(0, 0, [whole] * (count + 1))

    def test_a_patch_past_the_tiles_points_is_refused(self):
        with self.assertRaisesRegex(ValueError, "outside"):
            tile(0, 0, [pair_patch((lpf.POINTS - 1, 0, 2, 1))])

    def test_a_miniature_takes_185_bytes_a_point_and_the_rooms_patch_16_a_texel(self):
        self.assertEqual(mini_patch((0, 0, 3, 2)).raw, 185 * 6)
        self.assertEqual(rooms_patch().raw, 16 * lpf.SIDE * lpf.SIDE)
        self.assertEqual(lpf.planes_of(rooms_patch())[1].shape, (528, 528, 3))

    def test_a_rooms_patch_holds_its_pictures_only_where_a_room_owns_the_texel(self):
        owner = np.zeros((lpf.SIDE, lpf.SIDE), np.uint8)
        owner[10:20, 10:20] = 5
        near, far = noise((lpf.WHOLE, lpf.WHOLE, 3), 11), noise((lpf.SIDE, lpf.SIDE, 3), 12)
        base_near, base_far = whole_picture(1), noise((lpf.SIDE, lpf.SIDE, 3), 13)
        elsewhere_near, elsewhere_far = 255 - near, 255 - far
        elsewhere_near[20:40, 20:40], elsewhere_far[10:20, 10:20] = near[20:40, 20:40], far[10:20, 10:20]
        held = lpf.rooms_patch_of(owner, near, far, base_near, base_far, 1)
        self.assertEqual(held, lpf.rooms_patch_of(owner, elsewhere_near, elsewhere_far, base_near, base_far, 1))
        said, whole, coarse = lpf.planes_of(held)
        self.assertTrue(np.array_equal(said, owner))
        self.assertTrue(np.array_equal(whole[20:40, 20:40], near[20:40, 20:40]))
        self.assertTrue(np.array_equal(coarse[10:20, 10:20], far[10:20, 10:20]))

    def test_the_pictures_without_loss_keep_colours_under_a_zero_alpha(self):
        held = tile(0, 0)
        pictures = lpf.pictures(1, held)
        self.assertTrue(np.array_equal(pictures[list(lpf.FRAME_AT)], smooth_layers(0)[list(lpf.FRAME_AT)]))

    def test_a_rooms_patch_must_be_the_whole_tile(self):
        small = rooms_patch()._replace(rect=(0, 0, 4, 4))
        with self.assertRaisesRegex(ValueError, "whole tile"):
            tile(0, 0, [small])


if __name__ == "__main__":
    unittest.main()
