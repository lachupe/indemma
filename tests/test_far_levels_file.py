import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tests"))
import numpy as np  # noqa: E402
import far_levels_sample  # noqa: E402
from bake.far import far_levels_file as flf, far_packed
from bake.shared import bc3  # noqa: E402
from tests.test_far_roads import SEEN  # noqa: E402


class Bc3(unittest.TestCase):
    def test_a_flat_block_decodes_to_its_colour_within_565_steps(self):
        rng = np.random.default_rng(3)
        for colour in rng.integers(0, 256, (50, 4)):
            flat = np.broadcast_to(colour.astype(np.uint8), (4, 4, 4))
            back = bc3.decode(bc3.encode(flat), 4, 4).astype(int)
            self.assertTrue((np.abs(back[..., :3] - colour[:3]) <= [4, 2, 4]).all(), (colour, back[0, 0]))
            self.assertTrue((back[..., 3] == colour[3]).all())

    def test_a_gradient_along_one_line_stays_within_a_few_steps(self):
        y, x = np.mgrid[0:64, 0:64]
        picture = np.stack([x * 4, x * 2 + 40, 255 - x * 3, y * 4], -1).astype(np.uint8)
        back = bc3.decode(bc3.encode(picture), 64, 64).astype(int)
        self.assertLessEqual(int(np.abs(back - picture).max()), 8)

    def test_the_encoder_is_integer_and_repeats_byte_for_byte(self):
        rng = np.random.default_rng(5)
        picture = rng.integers(0, 256, (32, 32, 4), dtype=np.uint8)
        self.assertEqual(bc3.encode(picture), bc3.encode(picture.copy()))
        self.assertEqual(len(bc3.encode(picture)), 32 * 32)

    def test_whole_blocks_only(self):
        with self.assertRaises(ValueError):
            bc3.encode(np.zeros((6, 8, 4), np.uint8))


class FarLevelsFile(unittest.TestCase):
    def test_the_chain_stops_at_the_last_mip_where_the_apron_holds_a_whole_texel(self):
        for apron, tile, mips in ((4, 256, 3), (2, 8, 2), (8, 16, 4), (4, 4, 3), (0, 256, 1)):
            shape = {"texel": 2.0, "tile": tile, "passes": 1, "apron": apron}
            self.assertEqual(flf.mips_of(shape), mips, (apron, tile))
            last = (apron >> (mips - 1), tile >> (mips - 1))
            self.assertTrue(apron == 0 or (last[0] >= 1 and last[0] << (mips - 1) == apron and last[1] << (mips - 1) == tile))
            self.assertFalse(apron % (1 << mips) == 0 and apron >= (1 << mips) and tile % (1 << mips) == 0)

    def test_each_mip_is_the_box_of_the_one_above_and_decodes_within_the_encoder_tolerance(self):
        shape = flf.level(2, 16, 1, 4)
        side = flf.side_of(shape)
        drawn = np.random.default_rng(7).integers(0, 256, (side, side, 4), dtype=np.uint8)
        chain = far_packed.mip_chain(shape, drawn)
        self.assertEqual([len(m) for m in chain], flf.mip_sides(shape))
        for above, below in zip(chain, chain[1:], strict=False):
            sums = above.astype(int).reshape(len(below), 2, len(below), 2, 4).sum((1, 3))
            self.assertTrue((below.astype(int) == (sums + 2) // 4).all())
        y, x = np.mgrid[0:side, 0:side]
        drawn = np.stack([x * 9, x * 4 + 40, 255 - x * 6, y * 9], -1).astype(np.uint8)
        chain = far_packed.mip_chain(shape, drawn)
        data = far_packed.encode_pass(shape, drawn)
        self.assertEqual(len(data), flf.pass_bytes(shape))
        for made, back in zip(chain, flf.mips_in(shape, data), strict=True):
            self.assertEqual(back.shape, made.shape)
            self.assertLessEqual(int(np.abs(back.astype(int) - made.astype(int)).max()), 8)

    def test_a_road_one_texel_wide_stays_seen_on_every_mip(self):
        shape = flf.level(8, 64, 3, 4)
        side = flf.side_of(shape)
        across = np.arange(side)
        down = np.round(20 + 0.4 * across).astype(int)
        drawn = np.zeros((3, side, side, 4), np.uint8)
        drawn[2, down, across, 1] = 230
        data = flf.passes_of(shape, far_packed.pack_drawn(shape, drawn.tobytes()))[2]
        for mip, back in enumerate(flf.mips_in(shape, data)):
            self.assertGreater(int(back[down >> mip, across >> mip, 1].min()), SEEN * 255, "mip %d" % mip)

    def test_all_but_the_road_share_is_the_box_on_every_mip(self):
        shape = flf.level(8, 64, 3, 4)
        side = flf.side_of(shape)
        drawn = np.random.default_rng(11).integers(0, 256, (3, side, side, 4), dtype=np.uint8)
        for boxed, mip in zip(far_packed.mip_chain(shape, drawn[2]), far_packed.mip_chain(shape, drawn[2], 1), strict=True):
            np.testing.assert_array_equal(mip[..., [0, 2, 3]], boxed[..., [0, 2, 3]])
            self.assertTrue((mip[..., 1] >= boxed[..., 1]).all())
        plain = b"".join(far_packed.encode_pass(shape, drawn[k]) for k in (0, 1))
        self.assertTrue(b"".join(flf.passes_of(shape, far_packed.pack_drawn(shape, drawn.tobytes()))[:2]) == plain)

    def test_a_mip_of_a_side_off_the_blocks_takes_whole_blocks(self):
        shape = flf.level(2, 8, 1, 2)
        self.assertEqual(flf.mip_sides(shape), [12, 6])
        self.assertEqual(flf.pass_bytes(shape), (9 + 4) * bc3.BLOCK_BYTES)

    def test_tiles_are_keyed_in_absolute_world_units(self):
        shape = flf.level(2, 256, 3, 4)
        self.assertEqual(flf.tile_of(shape, 0.0, 511.9), (0, 0))
        self.assertEqual(flf.tile_of(shape, -0.1, 512.0), (-1, 1))
        self.assertEqual(flf.tile_of(shape, -512.0, -512.1), (-1, -2))

    def test_written_tiles_read_back_and_empty_tiles_are_absent(self):
        with tempfile.TemporaryDirectory() as folder:
            made = far_levels_sample.sample(folder)
            levels, blobs = flf.read(folder)
            self.assertEqual(levels, far_levels_sample.LEVELS)
            self.assertEqual(sorted(blobs), sorted(far_levels_sample.TILES))
            for row in made["tiles"]:
                shape = levels[row["level"]]
                passes = flf.passes_of(shape, blobs[(row["level"], *row["tile"])])
                self.assertEqual(len(passes), shape["passes"])
            self.assertEqual(len(made["parts"]), flf.PARTS)

    def test_every_part_stays_under_its_limit_and_the_split_keeps_every_tile(self):
        with tempfile.TemporaryDirectory() as folder:
            limit = far_levels_sample.SPLIT
            parts = far_levels_sample.sample(folder, limit)["parts"]
            sizes = [os.path.getsize(os.path.join(folder, part["file"])) for part in parts]
            self.assertTrue(all(size < limit for size in sizes), sizes)
            self.assertGreater(sum(1 for part in parts if part["tiles"]), 1)
            self.assertEqual(sorted(flf.read(folder)[1]), sorted(far_levels_sample.TILES))

    def test_tiles_that_fit_no_part_are_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(ValueError):
                far_levels_sample.sample(folder, 100)

    def test_an_apron_that_breaks_the_blocks_is_refused(self):
        with self.assertRaises(ValueError):
            flf.level(2, 256, 3, 1)

    def test_the_default_limit_is_under_100_mb(self):
        self.assertLess(flf.PART_LIMIT, 100 * 1000 * 1000)

    def test_a_tile_of_the_wrong_shape_is_refused(self):
        shape = flf.level(2, 8, 2, 2)
        with self.assertRaises(ValueError):
            flf.blob_of(shape, [b"\0" * flf.pass_bytes(shape)])

    def test_a_part_out_of_place_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            far_levels_sample.sample(folder, far_levels_sample.SPLIT)
            first, second = (os.path.join(folder, flf.PART_NAME % n) for n in (0, 1))
            os.rename(first, first + ".x")
            os.rename(second, first)
            os.rename(first + ".x", second)
            with self.assertRaises(ValueError):
                flf.read(folder)


class Hold(unittest.TestCase):
    LEVELS = [flf.level(2, 8, 3, 4), flf.level(8, 8, 2, 4)]

    def blobs(self, alpha_shift=0, shifted=(0, 1)):
        out = {}
        for key in ((0, 0, 0), (0, 1, 0), (1, -1, 2)):
            shape = self.LEVELS[key[0]]
            side = flf.side_of(shape)
            passes = []
            for bake_pass in range(shape["passes"]):
                picture = np.zeros((side, side, 4), np.uint8)
                picture[..., 3] = 100 + 10 * bake_pass + (alpha_shift if (key[0], bake_pass) == shifted else 0)
                passes.append(far_packed.encode_pass(shape, picture))
            out[key] = flf.blob_of(shape, passes)
        return out

    def test_a_draw_within_the_tolerance_holds_and_names_its_level_and_pass(self):
        held, said, worst = flf.hold_blobs(self.LEVELS, self.blobs(), self.LEVELS, self.blobs(flf.TOLERANCE))
        self.assertTrue(held, said)
        self.assertEqual(worst[(0, 1)], flf.TOLERANCE)
        self.assertEqual(sorted(worst), [(0, 0), (0, 1), (0, 2), (1, 0), (1, 1)])
        self.assertEqual(sum(worst.values()), flf.TOLERANCE)

    def test_a_channel_over_the_tolerance_fails(self):
        held, said, worst = flf.hold_blobs(self.LEVELS, self.blobs(), self.LEVELS, self.blobs(flf.TOLERANCE + 1, (1, 1)))
        self.assertFalse(held, said)
        self.assertEqual(worst[(1, 1)], flf.TOLERANCE + 1)

    def test_a_missing_tile_fails(self):
        short = self.blobs()
        del short[(0, 1, 0)]
        held, said, _worst = flf.hold_blobs(self.LEVELS, self.blobs(), self.LEVELS, short)
        self.assertFalse(held, said)

    def test_hold_reads_two_folders(self):
        with tempfile.TemporaryDirectory() as one, tempfile.TemporaryDirectory() as two:
            flf.write(one, self.LEVELS, self.blobs())
            flf.write(two, self.LEVELS, self.blobs(flf.TOLERANCE + 1))
            self.assertFalse(flf.hold(one, two)[0])
            flf.write(two, self.LEVELS, self.blobs(flf.TOLERANCE))
            self.assertTrue(flf.hold(one, two)[0])


if __name__ == "__main__":
    unittest.main()
