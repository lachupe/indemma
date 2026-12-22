# tier: fast
# guards: tools/fbm_tile.py assets/noise/fbm_tile.png assets/noise/fbm_tile.png.import src/shared/world/shaders/fbm_tile.gdshaderinc project.godot
"""The floors' prepared noise tile (PERF.181, tools/fbm_tile.py): the committed picture and include are what the tool builds,
the tile repeats with no seam, its noise stands on the shared lattice hash (data/vocab/hash_noise.json's vectors, the shader's
cell_hash), and the game reads it lossless with mipmaps as the project default of the global `fbm_tile`.

    python3 -m unittest tests.test_fbm_tile
"""
import hashlib
import json
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import fbm_tile  # noqa: E402
import numpy as np  # noqa: E402

from bake.shared import noise  # noqa: E402

TILE = fbm_tile.tile()


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


class Committed(unittest.TestCase):
    def test_the_picture_is_what_the_tool_builds(self):
        self.assertTrue(np.array_equal(fbm_tile.committed_pixels(), TILE),
                        "assets/noise/fbm_tile.png is stale: run python3 tools/fbm_tile.py")

    def test_the_include_is_what_the_tool_writes(self):
        self.assertEqual(fbm_tile.committed_include(), fbm_tile.include(),
                         "fbm_tile.gdshaderinc is stale: run python3 tools/fbm_tile.py")

    def test_the_game_reads_it_lossless_with_mipmaps_from_its_own_path(self):
        text = read(fbm_tile.PICTURE + ".import")
        res = "res://" + fbm_tile.PICTURE
        self.assertIn('source_file="%s"' % res, text)
        self.assertIn("compress/mode=0", text)
        self.assertIn("mipmaps/generate=true", text)
        dest = "fbm_tile.png-%s.ctex" % hashlib.md5(res.encode()).hexdigest()
        self.assertEqual(text.count(dest), 2, "path and dest_files name the imported copy by the picture's own path")

    def test_the_global_defaults_to_the_tile(self):
        found = re.search(r'^fbm_tile=\{\n"type": "sampler2D",\n"value": "([^"]*)"\n\}$', read("project.godot"), re.M)
        self.assertIsNotNone(found, "project.godot [shader_globals] has no sampler2D fbm_tile")
        self.assertEqual(found.group(1), "res://" + fbm_tile.PICTURE)


class TheTile(unittest.TestCase):
    def test_it_repeats_with_no_seam(self):
        tile = TILE.astype(np.int32)
        inner = max(np.abs(np.diff(tile, axis=0)).max(), np.abs(np.diff(tile, axis=1)).max())
        self.assertLessEqual(np.abs(tile[0] - tile[-1]).max(), inner)
        self.assertLessEqual(np.abs(tile[:, 0] - tile[:, -1]).max(), inner)

    def test_every_octave_repeats_with_the_tile(self):
        rng = np.random.default_rng(181)
        x, y = rng.uniform(0, fbm_tile.SPAN, 64), rng.uniform(0, fbm_tile.SPAN, 64)
        turn = np.eye(2, dtype=np.int64)
        for _ in range(fbm_tile.OCTAVES):
            def at(px, py, t=turn):
                return fbm_tile.octave(t[0, 0] * px + t[0, 1] * py, t[1, 0] * px + t[1, 1] * py, t, (0, 0))
            for shifted in (at(x + fbm_tile.SPAN, y), at(x, y + fbm_tile.SPAN)):
                for one, other in zip(at(x, y), shifted, strict=True):
                    np.testing.assert_allclose(one, other, atol=1e-9)
            turn = fbm_tile.TURN @ turn

    def test_the_noises_never_clip_and_the_slopes_clip_in_at_most_a_thousandth(self):
        for channel in (0, 3):
            self.assertGreater(TILE[..., channel].min(), 0, channel)
            self.assertLess(TILE[..., channel].max(), 255, channel)
        for channel in (1, 2):
            self.assertLessEqual(np.isin(TILE[..., channel], (0, 255)).mean(), 0.001, channel)
        self.assertAlmostEqual(TILE[..., 0].mean() / 255.0, 0.5, delta=0.05)


class Parity(unittest.TestCase):
    def test_the_tools_hash_is_the_shared_one(self):
        with open(os.path.join(ROOT, "data", "vocab", "hash_noise.json"), encoding="utf-8") as handle:
            spec = json.load(handle)["cell_hash"]
        for a, b, salt, want in spec["vectors"]:
            self.assertEqual(int(round(float(noise.cell_hash(a, b, salt)) * spec["keep"])), want, (a, b, salt))

    def test_a_lattice_corner_holds_its_hash(self):
        ix = np.array([0.0, 3.0, 15.0, 7.0])
        iy = np.array([0.0, 11.0, 2.0, 15.0])
        value, _, _ = fbm_tile.octave(ix, iy, np.eye(2, dtype=np.int64), (0, 0))
        np.testing.assert_allclose(value, noise.cell_hash(ix.astype(np.int64), iy.astype(np.int64)), atol=1e-12)

    def test_the_shader_reads_the_tile_at_the_tools_numbers(self):
        text = fbm_tile.committed_include()
        for name, value in (("UNITS", fbm_tile.SPAN), ("TEXELS", fbm_tile.TEXELS), ("GRADIENT", fbm_tile.GRADIENT),
                            ("BIAS", fbm_tile.BIAS)):
            found = re.search(r"const float FBM_TILE_%s = ([0-9.]+);" % name, text)
            self.assertIsNotNone(found, name)
            self.assertEqual(float(found.group(1)), float(value), name)
        self.assertEqual(TILE.shape, (fbm_tile.SPAN * fbm_tile.TEXELS, fbm_tile.SPAN * fbm_tile.TEXELS, 4))


if __name__ == "__main__":
    unittest.main()
