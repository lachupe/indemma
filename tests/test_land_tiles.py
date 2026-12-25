# tier: fast
# guards: tools/land_tiles.py bake/land_painter/ground_tile.gdshader
"""The land's ground tiles (PERF.216, package 2 rework): the post-drawing of a ground (division by its soft copy, mean 1, bytes) on a made-up
drawing, and the form of the array file (a DX10 array, every layer with its own mips). The drawing itself needs the graphics chip and is run by hand.

    python3 -m unittest tests.test_land_tiles
"""
import os
import struct
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import land_tiles  # noqa: E402
import numpy as np  # noqa: E402


def made_up(layer, scale, pixel, period, fine, broad, size):
    t = (np.arange(size) + 0.5) / size
    x, y = np.meshgrid(t, t)
    tone = 1.0 + 0.5 * np.sin(2 * np.pi * x) * np.cos(2 * np.pi * y)
    grain = 1.0 + 0.2 * np.sin(2 * np.pi * 17 * x + layer) * np.sin(2 * np.pi * 23 * y)
    rgb = np.stack([tone * grain, tone * grain * 0.9, tone * grain * 0.8], -1)
    return rgb, np.zeros((size, size, 2)), 0.5 + 0.2 * grain - 0.2


class Ground(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tiles = land_tiles.GroundTiles(made_up, 128)

    def test_a_ground_is_held_to_mean_one(self):
        ratio, _, _ = self.tiles.picture(3)
        self.assertLess(np.abs(ratio.mean((0, 1)) - 1.0).max(), 1e-9)

    def test_the_tones_spacing_is_divided_out(self):
        ratio, _, _ = self.tiles.picture(3)
        coarse = land_tiles.soft(ratio, land_tiles.TONE_UNIT * 4, land_tiles.PERIOD)
        raw = land_tiles.soft(made_up(3, 0, 0, 0, 0, 0, 128)[0], land_tiles.TONE_UNIT * 4, land_tiles.PERIOD)
        self.assertLess(coarse.std(), raw.std() * 0.5)

    def test_the_bytes_hold_the_ratio_and_the_height(self):
        look, slope, row = self.tiles.tile(5)
        ratio, _, height = self.tiles.picture(5)
        self.assertEqual((look.dtype, look.shape, slope.shape), (np.uint8, (128, 128, 4), (128, 128, 4)))
        self.assertLess(np.abs(look[..., :3] / land_tiles.LOOK_SPAN - ratio).max(), 1.0 / land_tiles.LOOK_SPAN + 1e-9)
        self.assertEqual(row["layer"], 5)
        self.assertAlmostEqual(row["height"], float(height.mean()))
        self.assertTrue((slope[..., 0] == 128).all() or (slope[..., 0] == 127).all())


class Form(unittest.TestCase):
    def chains(self, layers, side):
        out = []
        for layer in range(layers):
            level = np.full((side, side, 4), 20 + 60 * layer, np.uint8)
            out.append(land_tiles.box_mips(level))
        return out

    def test_every_layer_has_all_its_mips_down_to_one_texel(self):
        for chain in self.chains(2, 64):
            self.assertEqual([m.shape[0] for m in chain], [64, 32, 16, 8, 4, 2, 1])

    def test_a_mip_keeps_the_mean_within_one(self):
        rng = np.random.default_rng(1)
        level = rng.integers(0, 256, (64, 64, 4), dtype=np.uint8)
        held = level.reshape(-1, 4).mean(0)
        for mip in land_tiles.box_mips(level):
            self.assertLessEqual(np.abs(mip.reshape(-1, 4).mean(0) - held).max(), 1.0)

    def test_the_array_file_is_a_dx10_array_of_blocks_in_layer_then_mip_order(self):
        chains = self.chains(3, 16)

        def encode(level):
            return bytes([level[0, 0, 0]]) * (land_tiles.block_count(level.shape[0]) * land_tiles.BLOCK)

        data = land_tiles.dds_array(chains, encode)
        self.assertEqual(data[:4], b"DDS ")
        self.assertEqual(data[84:88], b"DX10")
        height, width, linear, depth, mips = struct.unpack_from("<5I", data, 12)
        self.assertEqual((height, width, mips), (16, 16, 5))
        dxgi, dimension, misc, layers, _ = struct.unpack_from("<5I", data, 128)
        self.assertEqual((dxgi, dimension, layers), (land_tiles.DXGI_BC7, 3, 3))
        per_layer = sum(land_tiles.block_count(16 >> m) * land_tiles.BLOCK for m in range(5))
        self.assertEqual(len(data), 148 + 3 * per_layer)
        first = [data[148 + layer * per_layer] for layer in range(3)]
        self.assertEqual(first, [20, 80, 140])

    def test_a_block_of_the_wrong_size_is_refused(self):
        with self.assertRaises(AssertionError):
            land_tiles.dds_array(self.chains(1, 16), lambda level: b"\0")


if __name__ == "__main__":
    unittest.main()
