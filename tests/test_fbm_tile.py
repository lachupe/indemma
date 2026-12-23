# tier: fast
# guards: tools/fbm_tile.py assets/noise/fbm_tile.png assets/noise/fbm_tile.png.import src/runtime/world/shaders/fbm_tile.gdshaderinc src/runtime/world/shaders/terrain_body.gdshaderinc src/*.gd tests/*.gd tools/*.gd
"""The floors' prepared noise tile (PERF.181, tools/fbm_tile.py): the committed picture and include are what the tool builds,
the tile repeats with no seam, its slope channels are the slope of its noise, its noise stands on the shared cell_hash, and the
game reads it lossless with mipmaps. Each of the three floor shaders draws its rock from it. No script but RoomAttach makes a floor material, so none is made without the tile
(RoomAttach.ground_material binds it).

    python3 -m unittest tests.test_fbm_tile
"""
import hashlib
import os
import re
import subprocess
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import fbm_tile  # noqa: E402
import numpy as np  # noqa: E402
import shader_inputs  # noqa: E402

from bake.shared import noise  # noqa: E402

TILE = fbm_tile.tile()
FACTORY = "src/runtime/rooms/room_attach.gd"
FLOOR_SHADERS = ("src/runtime/world/shaders/terrain_floor.gdshader", "src/runtime/world/shaders/terrain_floor_cut.gdshader", "src/runtime/world/shaders/terrain_water.gdshader",
                 "src/runtime/world/shaders/terrain_bottom.gdshader")
ROCK_SHADERS = FLOOR_SHADERS[2:]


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

    def test_g_and_b_hold_the_slope_of_the_noise_the_tool_draws(self):
        rng = np.random.default_rng(181)
        row, col = rng.integers(0, fbm_tile.SPAN * fbm_tile.TEXELS, (2, 400))
        x, y = (col + 0.5) / fbm_tile.TEXELS, (row + 0.5) / fbm_tile.TEXELS
        h = 1e-4
        half_step = 0.5 / 255.0 * fbm_tile.GRADIENT
        for channel, (dx, dy) in ((1, (h, 0.0)), (2, (0.0, h))):
            exact = (fbm_tile.fbm_at(x + dx, y + dy, (0, 0))[0] - fbm_tile.fbm_at(x - dx, y - dy, (0, 0))[0]) / (2.0 * h)
            stored_bytes = TILE[row, col, channel]
            kept = (stored_bytes > 0) & (stored_bytes < 255)
            stored = (stored_bytes[kept] / 255.0 - 0.5) * fbm_tile.GRADIENT
            exact = exact[kept]
            self.assertGreater(kept.sum(), 390, channel)
            self.assertLessEqual(np.abs(stored - exact).max(), half_step + 1e-3, channel)
            self.assertGreater(np.corrcoef(exact, stored)[0, 1], 0.99, channel)
            self.assertTrue(0.97 <= (exact * stored).sum() / (exact * exact).sum() <= 1.03, channel)


class Parity(unittest.TestCase):
    def test_a_lattice_corner_holds_its_hash(self):
        ix = np.array([0.0, 3.0, 15.0, 7.0])
        iy = np.array([0.0, 11.0, 2.0, 15.0])
        value, _, _ = fbm_tile.octave(ix, iy, np.eye(2, dtype=np.int64), (0, 0))
        np.testing.assert_allclose(value, noise.cell_hash(ix.astype(np.int64), iy.astype(np.int64)), atol=1e-12)


class FloorShaders(unittest.TestCase):
    def test_every_floor_shader_draws_its_rock_from_the_tile_and_no_other_noise(self):
        for path in ROCK_SHADERS:
            for family in shader_inputs.FAMILIES:
                with self.subTest(shader=path, family=family):
                    code = shader_inputs.preprocess(os.path.join(ROOT, path), {}, family)
                    self.assertEqual(len(re.findall(r"\buniform\s+sampler2D\s+fbm_tile\b", code)), 1)
                    found = shader_inputs.functions_of(code)
                    self.assertIn("rock_floor", shader_inputs.reachable(found, ("fragment",)))
                    rock = shader_inputs.reachable(found, ("rock_floor",))
                    self.assertIn("fbm_tile_at", rock)
                    self.assertEqual(sorted(name for name in rock if "noise" in name or name == "road_fbm"), [])


class FloorMaterials(unittest.TestCase):
    def test_no_script_but_the_factory_makes_a_floor_material(self):
        names = [re.escape("res://" + path) for path in FLOOR_SHADERS]
        names += [re.escape(read(path + ".uid").strip()) for path in FLOOR_SHADERS]
        loads = re.compile(r'load\(\s*"(%s)"' % "|".join(names))
        made = re.compile(r"(\.shader\s*=(?!=)|set_shader\(|of_shader\(|shaded(_with)?\()\s*(RoomAttach\.)?((LAND|LAND_CUT|WATER|BOTTOM)_FLOOR\b|floor_shader\()")
        listed = subprocess.run(["git", "ls-files", "-z", "--", "src/*.gd", "tests/*.gd", "tools/*.gd"], cwd=ROOT, capture_output=True,
                                check=True).stdout.decode().split("\0")
        found = []
        for rel in filter(None, listed):
            if rel == FACTORY or not os.path.exists(os.path.join(ROOT, rel)):
                continue
            for number, line in enumerate(read(rel).splitlines(), 1):
                if loads.search(line) or made.search(line):
                    found.append("%s:%d: %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "make floor materials with RoomAttach.ground_material, which binds the noise tile")


if __name__ == "__main__":
    unittest.main()
