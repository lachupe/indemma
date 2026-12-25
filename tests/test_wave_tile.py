# tier: fast
# guards: tools/fbm_tile.py assets/noise/wave_tile.png assets/noise/wave_tile.png.import src/runtime/world/shaders/wave_tile.gdshaderinc
"""The water's prepared wave tile (PERF.194, tools/fbm_tile.py): the committed picture and include are what the tool builds, the
tile repeats with no seam, its slope channels are the slope of its height, it is as high, as steep and as coarse as ripples()
(water.gdshaderinc), which the water floors still work out, and the game reads it lossless with mipmaps.

    python3 -m unittest tests.test_wave_tile
"""
import hashlib
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import fbm_tile  # noqa: E402
import numpy as np  # noqa: E402

from bake.shared import noise  # noqa: E402

TILE = fbm_tile.wave_tile()
RIPPLES = ((0.55, 1.0, (0.0, 0.0)), (0.3, 2.13, (7.1, 3.3)), (0.15, 4.37, (1.7, 9.2)))


def ripples(x, y):
    value, gx, gy = np.zeros_like(x), np.zeros_like(x), np.zeros_like(x)
    for weight, step, offset in RIPPLES:
        v, nx, ny = fbm_tile.octave(x * step + offset[0], y * step + offset[1], np.eye(2, dtype=np.int64), (0, 0), 1 << 20)
        value, gx, gy = value + weight * v, gx + weight * step * nx, gy + weight * step * ny
    return value, gx, gy


class Committed(unittest.TestCase):
    def test_the_picture_is_what_the_tool_builds(self):
        self.assertTrue(np.array_equal(fbm_tile.committed_pixels(rel=fbm_tile.WAVE_PICTURE), TILE),
                        "assets/noise/wave_tile.png is stale: run python3 tools/fbm_tile.py")

    def test_the_include_is_what_the_tool_writes(self):
        self.assertEqual(fbm_tile.committed_include(rel=fbm_tile.WAVE_INCLUDE), fbm_tile.wave_include(),
                         "wave_tile.gdshaderinc is stale: run python3 tools/fbm_tile.py")

    def test_the_game_reads_it_lossless_with_mipmaps_from_its_own_path(self):
        with open(os.path.join(ROOT, fbm_tile.WAVE_PICTURE + ".import"), encoding="utf-8") as handle:
            text = handle.read()
        res = "res://" + fbm_tile.WAVE_PICTURE
        self.assertIn('source_file="%s"' % res, text)
        self.assertIn("compress/mode=0", text)
        self.assertIn("mipmaps/generate=true", text)
        dest = "wave_tile.png-%s.ctex" % hashlib.md5(res.encode()).hexdigest()
        self.assertEqual(text.count(dest), 2, "path and dest_files name the imported copy by the picture's own path")


class TheTile(unittest.TestCase):
    def test_it_repeats_with_no_seam(self):
        tile = TILE.astype(np.int32)
        inner = max(np.abs(np.diff(tile, axis=0)).max(), np.abs(np.diff(tile, axis=1)).max())
        self.assertLessEqual(np.abs(tile[0] - tile[-1]).max(), inner)
        self.assertLessEqual(np.abs(tile[:, 0] - tile[:, -1]).max(), inner)
        rng = np.random.default_rng(194)
        x, y = rng.uniform(0, fbm_tile.WAVE_SPAN, (2, 64))
        for dx, dy in ((fbm_tile.WAVE_SPAN, 0), (0, fbm_tile.WAVE_SPAN)):
            for one, other in zip(fbm_tile.waves_at(x, y), fbm_tile.waves_at(x + dx, y + dy), strict=True):
                np.testing.assert_allclose(one, other, atol=1e-9)

    def test_nothing_clips(self):
        self.assertGreater(TILE.min(), 0)
        self.assertLess(TILE.max(), 255)

    def test_g_and_b_hold_the_slope_of_the_height(self):
        rng = np.random.default_rng(194)
        row, col = rng.integers(0, fbm_tile.WAVE_SPAN * fbm_tile.WAVE_TEXELS, (2, 400))
        x, y = (col + 0.5) / fbm_tile.WAVE_TEXELS, (row + 0.5) / fbm_tile.WAVE_TEXELS
        h = 1e-4
        half_step = 0.5 / 255.0 * fbm_tile.WAVE_SLOPE
        for channel, (dx, dy) in ((1, (h, 0.0)), (2, (0.0, h))):
            exact = (fbm_tile.waves_at(x + dx, y + dy)[0] - fbm_tile.waves_at(x - dx, y - dy)[0]) / (2.0 * h)
            stored = (TILE[row, col, channel] / 255.0 - 0.5) * fbm_tile.WAVE_SLOPE
            self.assertLessEqual(np.abs(stored - exact).max(), half_step + 1e-3, channel)


class Parity(unittest.TestCase):
    def test_a_lattice_corner_holds_its_hash(self):
        ix = np.array([0.0, 3.0, 15.0, 7.0])
        iy = np.array([0.0, 11.0, 2.0, 15.0])
        value, _, _ = fbm_tile.octave(ix, iy, np.eye(2, dtype=np.int64), (0, 0))
        np.testing.assert_allclose(value, noise.cell_hash(ix.astype(np.int64), iy.astype(np.int64)), atol=1e-12)


class LikeTheRipples(unittest.TestCase):
    def test_the_waves_are_as_high_and_as_steep(self):
        rng = np.random.default_rng(194)
        there = ripples(*rng.uniform(0, 4000, (2, 200000)))
        here = [TILE[..., 0] / 255.0] + [(TILE[..., channel] / 255.0 - 0.5) * fbm_tile.WAVE_SLOPE for channel in (1, 2)]
        self.assertAlmostEqual(here[0].mean(), there[0].mean(), delta=0.02)
        self.assertAlmostEqual(here[0].std() / there[0].std(), 1.0, delta=0.1)
        for one, other in zip(here[1:], there[1:], strict=True):
            self.assertAlmostEqual(np.sqrt((one ** 2).mean()) / np.sqrt((other ** 2).mean()), 1.0, delta=0.1)


if __name__ == "__main__":
    unittest.main()
