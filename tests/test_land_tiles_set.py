# tier: fast
# guards: src/runtime/world/land_materials.gd tools/land_tiles_set.py tools/land_tiles_rows.py tools/land_tiles.py bake/land_painter/stone_tile.gdshader src/runtime/world/shaders/land_near.gdshaderinc tools/land_pack_check.gd
"""The land's whole material set (PERF.216, package 2 rework, contract section 3) on made-up drawings: the layers and their mips, the rows of
land_tiles.json, the two faults of today's painter kept in one place each, and the shader text the stone drawing patches. The real drawing needs
the graphics chip and is run by hand.

    python3 -m unittest tests.test_land_tiles_set
"""
import json
import os
import re
import struct
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import floor_tiles  # noqa: E402
import land_tiles  # noqa: E402
import land_tiles_gl  # noqa: E402
import land_tiles_rows as rows  # noqa: E402
import land_tiles_set as made  # noqa: E402
import numpy as np  # noqa: E402

from bake.far import land_drawn  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402
from tests.test_far_roads import run as shader_value  # noqa: E402

SIZE = 32
PALETTE = {"grass_color": (0.4, 0.42, 0.35), "meadow_color": (0.42, 0.43, 0.36)}


class Fake:
    def __call__(self, layer, scale, pixel, period, fine, broad, size, road=False, square=False):
        r = np.random.default_rng(layer * 7 + size + int(road))
        base = 1.0 + 0.3 * r.random((size, size, 1)) - 0.15
        return base * np.array([1.0, 0.95, 0.9]), (r.random((size, size, 2)) - 0.5) * 0.4, 0.3 + 0.4 * r.random((size, size))

    def stone(self, kind, period, pixel, wear, grain, size):
        r = np.random.default_rng(kind * 1000 + size)
        a = np.zeros((size, size, 4))
        a[..., :3] = (0.05 + 0.02 * np.log2(size + 1)) * (0.8 + 0.4 * r.random((size, size, 1)))
        b = np.zeros((size, size, 4))
        b[..., :2] = (r.random((size, size, 2)) - 0.5) * 0.4
        b[..., 2] = r.random((size, size))
        return a, b

    def rock(self, layer):
        return (np.random.default_rng(3).random((64, 64, 4)) * 255).astype(np.uint8)


class Set(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.flat = land_tiles.cover_tables()
        cls.noise = (np.random.default_rng(5).random((256, 256, 4)) * 255).astype(np.uint8)
        cls.land = made.LandSet(Fake(), cls.noise, cls.flat, PALETTE, SIZE)
        cls.tables = cls.land.tables()

    def test_layers_are_the_contracts_count_with_all_their_mips(self):
        self.assertEqual(len(self.land.layers), 17 + 4 + 1 + 1 + 14 + 12)
        for look, slope in self.land.layers:
            self.assertEqual([a.shape[0] for a in look], [SIZE >> m for m in range(6)])
            self.assertEqual([a.shape[0] for a in slope], [SIZE >> m for m in range(6)])
            self.assertEqual(look[0].dtype, np.uint8)

    def test_the_rock_row_is_the_one_land_materials_names(self):
        import re
        with open(os.path.join(ROOT, "src/runtime/world/land_materials.gd"), encoding="utf-8") as handle:
            source = handle.read()
        named = int(re.search(r"^const ROCK_TILE: int = (\d+)$", source, re.M).group(1))
        self.assertEqual(named, self.land.rock)
        self.assertEqual(named, made.GROUND_ROWS + len(cc.CROP_KINDS))
        self.assertEqual([len(self.tables[k]) for k in ("tiles", "means", "spots", "ways", "bases", "flat")], [64, 64, 75, len(cc.ROAD_SURFACES) * 24, 6, 2])

    def test_grounds_keep_mean_one_at_every_mip(self):
        for n in range(len(made.KEPT)):
            for a in self.land.layers[n][0]:
                self.assertAlmostEqual(float(a[..., :3].mean()), land_tiles.LOOK_SPAN, delta=1.5)

    def test_stone_mips_are_what_was_drawn_at_that_pixel(self):
        fake = Fake()
        n = self.land.rows[self.land.stone_row["field", "worn"]][0]
        look = self.land.layers[n][0]
        means = [float(a[..., :3].mean()) for a in look]
        self.assertGreater(abs(means[0] - means[-2]), 1.0)
        a, _ = fake.stone(7, 0.27 * 32, 0.27 * 32 / 8, made.STONE_WEARS["worn"], 0.45, 8)
        want = np.clip(a[..., :3] * land_tiles.DRAWN_OVER * land_tiles.LOOK_SPAN, 0, 255).round().astype(np.uint8)
        self.assertTrue(np.array_equal(look[2][..., :3], want))

    def test_rows_fit_and_point_into_the_layers(self):
        tiles = np.array(self.tables["tiles"])
        self.assertEqual(tiles.shape, (64, 4))
        used = [r for r in self.land.rows if r[1] > 0]
        for r in used:
            self.assertLess(r[0], len(self.land.layers))
        for k, name in enumerate(cc.LAYERS):
            if name in made.REMOVED:
                self.assertEqual(tuple(tiles[k]), (0, 0, 0, 0))
            else:
                self.assertAlmostEqual(1 / tiles[k][1], land_tiles.PERIOD, places=3)

    def test_crops_hold_a_whole_number_of_rows(self):
        for k, name in enumerate(cc.CROP_KINDS):
            row = self.land.rows[made.CROP_ROW_FIRST + k]
            spacing = cc._CROP_ROWS[name][0]
            if cc._CROP_ROWS[name][1] <= 0:
                continue
            self.assertAlmostEqual(1 / row[1] / spacing, round(1 / row[1] / spacing), places=4)
            self.assertAlmostEqual(1 / row[1], land_tiles.PERIOD, delta=spacing)
            self.assertEqual(self.land.means[made.CROP_ROW_FIRST + k][3], 1.0)

    def test_a_turned_field_names_a_row_of_its_own_spacing(self):
        for name in land_drawn.STRIPED:
            ids = land_drawn.CROP_IDS[cc.CROP_KINDS.index(name)]
            for way in range(1, land_drawn.ROW_WAYS):
                layer, scale = self.land.rows[ids[way]][:2]
                across = 2 ** 0.5 if way % 2 else 1.0
                held = 1 / scale / (cc._CROP_ROWS[name][0] * across)
                self.assertAlmostEqual(held, round(held), places=4)
                self.assertLess(layer, len(self.land.layers))
                self.assertEqual(self.land.means[ids[way]][3], 1.0)

    def test_rows_run_their_way_and_the_picture_repeats(self):
        size, count, share = 64, 6, 0.4
        along = {0: (1, 0), 1: (1, 1), 2: (0, 1), 3: (-1, 1)}
        for way, (dx, dz) in along.items():
            mask = made.ridge_mask(way, share, count, size)[..., 0]
            self.assertTrue(np.allclose(np.roll(mask, (dz, dx), (0, 1)), mask), way)
            self.assertFalse(np.allclose(np.roll(mask, (dx, -dz), (0, 1)), mask), way)
            self.assertAlmostEqual(float(mask.mean()), share, places=2)

    def test_rock_and_white_stone_periods(self):
        self.assertAlmostEqual(1 / self.land.rows[self.land.rock][1], 13.0)
        white = self.land.rows[self.land.way_row["white_stone"]]
        self.assertAlmostEqual(1 / white[1], 14.0)

    def test_every_way_names_a_row(self):
        ways = np.array(self.tables["ways"]).reshape(len(cc.ROAD_SURFACES), 4, 6, 4)
        count = len(self.land.rows)
        for s in range(len(cc.ROAD_SURFACES)):
            for c in range(4):
                self.assertLess(ways[s, c, 0, 0], count)
                self.assertGreaterEqual(ways[s, c, 0, 0], made.CROP_ROW_FIRST)
        self.assertEqual(len(self.land.stone_row), 14)

    def test_json_shapes(self):
        shapes = {"tiles": (64, 4), "means": (64, 4), "spots": (75, 4), "ways": (len(cc.ROAD_SURFACES) * 24, 4), "bases": (6, 4), "flat": (2,)}
        for key, shape in shapes.items():
            self.assertEqual(np.array(self.tables[key]).shape, shape, key)
        json.dumps(self.tables)

    def test_the_shader_and_the_pack_check_hold_every_way_row(self):
        held = len(cc.ROAD_SURFACES) * len(cc.ROAD_CONDITIONS) * 6
        for rel, pattern in (("src/runtime/world/shaders/land_near.gdshaderinc", r"uniform vec4 way_row\[(\d+)\];"),
                             ("tools/land_pack_check.gd", r'&"way_row": (\d+)'), ("tools/land_pack_check.gd", r"uniform vec4 way_row\[(\d+)\];")):
            with open(os.path.join(ROOT, rel)) as handle:
                self.assertEqual([int(n) for n in re.findall(pattern, handle.read())], [held], rel)

    def test_street_stone_colours_follow_the_one_constant(self):
        flags = np.array(rows.shader_constant(rows.ROAD_STONES, "STREET_FLAGS_SRGB"))
        ways = np.array(self.tables["ways"]).reshape(len(cc.ROAD_SURFACES), 4, 6, 4)
        s = cc.ROAD_SURFACES.index("flagstones")
        light = ways[s, 0, 1, 3]
        self.assertAlmostEqual(light, float(flags @ rows.LUMA), places=4)

    def test_a_paved_road_is_drawn_the_colour_of_the_floor_and_not_near_black(self):
        ways = np.array(self.tables["ways"]).reshape(-1, 4, 6, 4)
        want = {"flagstones": floor_tiles.MATERIALS["street_flags"]["base"], "setts": floor_tiles.MATERIALS["setts"]["base"],
                "dwarven_tiles": tuple(floor_tiles.DWARVEN_TILE)}
        for name, floor in want.items():
            row = ways[cc.ROAD_SURFACES.index(name), 0, 1]
            drawn = row[:3] * row[3]
            self.assertTrue(np.allclose(drawn, floor, atol=0.01), name)
            self.assertGreater(drawn.mean(), 0.3, name)

    def test_dark_setts_are_the_setts_as_they_were_drawn_dark_at_the_same_size(self):
        ways = np.array(self.tables["ways"]).reshape(len(cc.ROAD_SURFACES), 4, 6, 4)
        dark, setts = cc.ROAD_SURFACES.index("dark_setts"), cc.ROAD_SURFACES.index("setts")
        row = ways[dark, 0, 1]
        self.assertTrue(np.allclose(row[:3] * row[3], [0.173, 0.162, 0.137], atol=0.002))
        self.assertTrue(np.allclose(row[:3] * row[3], np.array(rows.shader_constant(rows.ROAD_STONES, "STREET_SETTS_SRGB")) ** 2.2, atol=0.002))
        for c in range(4):
            self.assertEqual(ways[dark, c, 0, 0], ways[setts, c, 0, 0])
            self.assertEqual(ways[dark, c, 5, 1], ways[setts, c, 5, 1])

    def test_cover_mean_drawn_is_the_shaders(self):
        colours = self.land.colours
        want = rows.encoded(colours.layers[5][:3]) if rows.mean_drawn_encodes() else colours.layers[5][:3]
        self.assertTrue(np.allclose(colours.cover_mean_drawn(5), want))

    def test_stone_cells_repeat_across_each_side_of_the_tile(self):
        text = land_tiles.stone_fitted(land_tiles_gl.flat(land_tiles.STONE_SHADER))
        for period, nominal, count in ((8.0, 0.27, 30), (9.0, 2.0, 5), (1.0, 4.0, 1)):
            unit = shader_value(text, "stone_fit", nominal, stone_period=period)
            self.assertAlmostEqual(unit * count, period)
            for column in (-count - 1, -1, 0, count - 1, count, 2 * count + 1):
                self.assertEqual(shader_value(text, "stone_wrap", column, unit, stone_period=period), column % count)

    def test_raw_and_pack_make_one_array_per_picture(self):
        with tempfile.TemporaryDirectory() as out:
            land_tiles.write_raw(self.land, out, os.path.join(out, "land_tiles.json"))
            os.makedirs(os.path.join(out, "encoded"))
            for n in range(len(self.land.layers)):
                for m in range(6):
                    for name in land_tiles.raw_names(n, m):
                        with open(os.path.join(out, "encoded", name + ".bc7"), "wb") as handle:
                            handle.write(bytes(land_tiles.block_count(SIZE >> m) * 16))
            land_tiles.pack(out, os.path.join(out, "look.dds"), os.path.join(out, "slope.dds"))
            with open(os.path.join(out, "look.dds"), "rb") as handle:
                data = handle.read()
            with open(os.path.join(out, "land_tiles.json"), encoding="utf-8") as handle:
                told = json.load(handle)
            self.assertEqual(struct.unpack_from("<I", data, 140)[0], 49)
            self.assertEqual(len(data), 148 + 49 * sum(land_tiles.block_count(SIZE >> m) for m in range(6)) * 16)
            self.assertEqual(told["flat"], self.tables["flat"])


if __name__ == "__main__":
    unittest.main()
