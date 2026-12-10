import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tests"))
import numpy as np  # noqa: E402
import far_levels_sample  # noqa: E402
from bake import bc3, far_levels_file as flf  # noqa: E402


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
    def test_tiles_are_keyed_in_absolute_world_units(self):
        shape = flf.level(2, 256, 3, 4)
        self.assertEqual(flf.tile_of(shape, 0.0, 511.9), (0, 0))
        self.assertEqual(flf.tile_of(shape, -0.1, 512.0), (-1, 1))
        self.assertEqual(flf.tile_of(shape, -512.0, -512.1), (-1, -2))

    def test_written_tiles_read_back_and_empty_tiles_are_absent(self):
        with tempfile.TemporaryDirectory() as folder:
            made = far_levels_sample.sample(folder)
            spec = made["spec"]
            blobs = flf.read(folder, spec)
            self.assertEqual(sorted(blobs), sorted(far_levels_sample.TILES))
            for row in made["tiles"]:
                shape = spec["levels"][row["level"]]
                passes = flf.passes_of(shape, blobs[(row["level"], *row["tile"])])
                self.assertEqual(len(passes), shape["passes"])
            self.assertEqual(len(spec["parts"]), flf.PARTS)

    def test_every_part_stays_under_its_limit_and_the_split_keeps_every_tile(self):
        with tempfile.TemporaryDirectory() as folder:
            limit = 1400
            spec = far_levels_sample.sample(folder, limit)["spec"]
            sizes = [os.path.getsize(os.path.join(folder, part["file"])) for part in spec["parts"]]
            self.assertTrue(all(size < limit for size in sizes), sizes)
            self.assertGreater(sum(1 for part in spec["parts"] if part["tiles"]), 1)
            self.assertEqual(sorted(flf.read(folder, spec)), sorted(far_levels_sample.TILES))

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
            spec = far_levels_sample.sample(folder)["spec"]
            spec["parts"] = list(reversed(spec["parts"]))
            with self.assertRaises(ValueError):
                flf.read(folder, spec)


if __name__ == "__main__":
    unittest.main()
