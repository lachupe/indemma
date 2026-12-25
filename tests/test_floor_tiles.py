# tier: fast
# guards: tools/floor_tiles.py data/render/floor_tiles.json assets/floors/* tests/floor_tiles_glsl.json src/shared/world/shaders/road_stones.gdshaderinc src/runtime/world/shaders/loose_stones.gdshaderinc
"""The floors' prepared materials (PERF.214 W1, tools/floor_tiles.py): the committed pictures are what the tool builds, each tile repeats
exactly, the tool's formulas give the values the shader's GLSL gives (tests/floor_tiles_glsl.json, drawn from the shader's own text
on a GPU driver) and its constants are the shader's.

    python3 -m unittest tests.test_floor_tiles
"""
import json
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import floor_tiles  # noqa: E402
import numpy as np  # noqa: E402

STONES = "src/shared/world/shaders/road_stones.gdshaderinc"


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def floats(text):
    return [float(v) for v in re.findall(r"-?\d+\.\d+|-?\d+", re.sub(r"vec\d", "", text))]


def constant(source, name):
    found = re.search(r"const\s+(?:float|vec\d|int)\s+%s\s*=\s*([^;]+);" % re.escape(name), source)
    assert found, name
    return floats(found.group(1))


class Wraps(unittest.TestCase):
    def test_every_tile_repeats_exactly(self):
        for name, spec in floor_tiles.MATERIALS.items():
            with self.subTest(material=name):
                period = spec["period"]
                base = floor_tiles.render(spec["draw"], period, 32)
                for origin in ((period, 0.0), (0.0, -period), (2 * period, period)):
                    shifted = floor_tiles.render(spec["draw"], period, 32, origin=origin)
                    self.assertLessEqual(np.abs(base - shifted).max(), 1e-4, origin)

    def test_every_stain_repeats_exactly(self):
        for name in floor_tiles.STAINS:
            with self.subTest(stain=name):
                draw = floor_tiles.stain_draw(name)
                base = floor_tiles.render(draw, floor_tiles.STAIN_PERIOD, 32)
                for origin in ((floor_tiles.STAIN_PERIOD, 0.0), (0.0, -floor_tiles.STAIN_PERIOD)):
                    shifted = floor_tiles.render(draw, floor_tiles.STAIN_PERIOD, 32, origin=origin)
                    self.assertLessEqual(np.abs(base - shifted).max(), 1e-4, origin)

    def test_the_unwrapped_formulas_do_not_repeat(self):
        for name in ("street_flags", "dwarven_tiles", "gravel"):
            with self.subTest(material=name):
                spec = floor_tiles.MATERIALS[name]
                one = floor_tiles.render(spec["draw"], spec["period"], 32, wrapped=False)
                two = floor_tiles.render(spec["draw"], spec["period"], 32, wrapped=False, origin=(spec["period"], 0.0))
                self.assertGreater(np.abs(one - two).max(), 0.05)


class Glsl(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(ROOT, "tests/floor_tiles_glsl.json"), encoding="utf-8") as handle:
            cls.ref = json.load(handle)
        n, step = cls.ref["n"], cls.ref["step"]
        xs = cls.ref["origin"][0] + (np.arange(n) + 0.5) * step
        ys = cls.ref["origin"][1] + (np.arange(n) + 0.5) * step
        cls.x, cls.y = np.meshgrid(xs, ys)
        cls.sp = floor_tiles.Space(8.0, False, floor_tiles.NOISE)
        cls.sine = floor_tiles.SINE_DTYPE
        floor_tiles.SINE_DTYPE = np.float32

    @classmethod
    def tearDownClass(cls):
        floor_tiles.SINE_DTYPE = cls.sine

    def test_the_street_stones_look_as_the_shader_draws_them(self):
        lays = {"street_flags": (floor_tiles.STREET_FLAGS, floor_tiles.STREET_WEAR), "setts": (floor_tiles.COBBLES, floor_tiles.STREET_WEAR),
                "field": (floor_tiles.FIELD, floor_tiles.STREET_WEAR), "flags": (floor_tiles.FLAGS, floor_tiles.TILE_WEAR),
                "broken_flags": (floor_tiles.STREET_FLAGS, floor_tiles.BROKEN_WEAR)}
        for name, (lay, wear) in lays.items():
            with self.subTest(material=name):
                rgb, h, slope = floor_tiles.stones_look(self.sp, self.x, self.y, lay, wear, self.ref["pixel"])
                ref = self.ref[name]
                self.assertLess(np.abs(rgb - np.array(ref["look"])).mean(), 0.01)
                self.assertLess(np.abs(h - np.array(ref["height"])).mean(), 0.003)
                self.assertLess(np.abs(slope[0] - np.array(ref["slope"])[..., 0]).mean(), 0.02)
                self.assertAlmostEqual(rgb.mean(), np.array(ref["look"]).mean(), delta=0.002)

    def test_the_dwarven_floors_as_the_shader_draws_them_without_their_broad_stain(self):
        pixel = 0.0094
        colour, h, tx, ty = floor_tiles.dwarven_tiles(self.sp, self.x, self.y, pixel)
        ref = self.ref["dwarven_tiles"]
        np.testing.assert_allclose(colour, np.array(ref["colour"]), atol=2e-4)
        np.testing.assert_allclose(h, np.array(ref["height"]), atol=2e-4)
        np.testing.assert_allclose(tx, np.array(ref["slope"])[..., 0], atol=2e-4)
        colour, h, _, _ = floor_tiles.dwarven_grand(self.sp, self.x, self.y, pixel)
        ref = self.ref["dwarven_grand"]
        np.testing.assert_allclose(colour, np.array(ref["colour"]), atol=2e-4)
        np.testing.assert_allclose(h, np.array(ref["height"]), atol=2e-4)

    def test_planks_and_loose_stones_as_the_shader_draws_them(self):
        pixel = 0.0094
        np.testing.assert_allclose(floor_tiles.planks(self.sp, self.x, self.y, pixel, grain=False)[0], np.array(self.ref["planks"]["colour"]), atol=2e-4)
        cover, lit, tone = floor_tiles.loose_stones(self.sp, self.x, self.y, 0.4, 0.3, pixel)
        np.testing.assert_allclose(np.dstack([cover, lit, tone]), np.array(self.ref["loose"]["values"]), atol=2e-4)


class Constants(unittest.TestCase):
    def test_the_street_stones_constants_are_the_shaders(self):
        stones = read(STONES)
        self.assertEqual(constant(stones, "STREET_FLAG_RATIO"), [floor_tiles.STREET_FLAG_RATIO])
        self.assertEqual(constant(stones, "STREET_STONE_WEAR"), list(floor_tiles.STREET_WEAR))
        self.assertEqual(constant(read("src/shared/world/shaders/slope_light.gdshaderinc"), "SLOPE_LIGHT_FROM"), list(floor_tiles.SLOPE_LIGHT_FROM))
        self.assertEqual(floor_tiles.MATERIALS["street_flags"]["base"], tuple(constant(stones, "STREET_FLAGS_SRGB")))
        self.assertEqual(floor_tiles.MATERIALS["setts"]["base"], tuple(constant(stones, "STREET_SETTS_SRGB")))

    def test_the_stone_sizes_and_depths_are_the_shaders(self):
        stones = read(STONES)
        sizes = re.search(r"vec2 road_stone_size\(int kind\) \{(.*?)\n\}", stones, re.S).group(1)
        self.assertEqual(floats(re.search(r"ROAD_STONES_COBBLES \? vec2\(([^)]*)\)", sizes).group(1)), list(floor_tiles.stone_size(floor_tiles.COBBLES)))
        self.assertEqual(floats(re.search(r"ROAD_STONES_FIELD \? vec2\(([^)]*)\)", sizes).group(1)), [floor_tiles.stone_size(floor_tiles.FIELD)[0]])
        self.assertEqual(floats(re.search(r": vec2\(([^)]*)\) \* road_stone_unit", sizes).group(1)), list(floor_tiles.stone_size(floor_tiles.FLAGS)))
        depth = re.search(r"float road_stone_depth\(int kind\) \{(.*?)\n\}", stones, re.S).group(1)
        self.assertEqual(floats(re.search(r"ROAD_STONES_COBBLES \? ([\d.]+)", depth).group(1)), [floor_tiles.stone_depth(floor_tiles.COBBLES)])
        self.assertEqual(floats(re.search(r"ROAD_STONES_FIELD \? ([\d.]+)", depth).group(1)), [floor_tiles.stone_depth(floor_tiles.FIELD)])
        self.assertEqual(floats(re.search(r": ([\d.]+) \* road_stone_unit", depth).group(1)), [0.06])


class Committed(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        missing = [rel for rel in (floor_tiles.ALBEDO, floor_tiles.NORMALS, floor_tiles.STAIN, floor_tiles.ALBEDO + ".import",
                                   floor_tiles.NORMALS + ".import", floor_tiles.STAIN + ".import")
                   if not os.path.isfile(os.path.join(ROOT, rel))]
        if missing:
            raise AssertionError("the floors pack is not installed (missing %s): pull it with tools/store.sh, or write it with python3 tools/floor_tiles.py"
                                 % ", ".join(missing))
        cls.albedo = np.asarray(floor_tiles.committed(floor_tiles.ALBEDO))
        cls.normals = np.asarray(floor_tiles.committed(floor_tiles.NORMALS))
        cls.committed_stain = np.asarray(floor_tiles.committed(floor_tiles.STAIN))
        cls.stain_raw = {name: floor_tiles.stain_channels(name) for name in floor_tiles.STAINS}
        layers = []
        for name, c in cls.stain_raw.items():
            if name in floor_tiles.RAW_STAINS:
                rgba = np.clip(c, 0.0, 1.0)
            else:
                norm = np.dstack([c[..., :3] / c[..., :3].mean((0, 1)), c[..., 3]])
                rgba = np.dstack([np.clip(norm[..., :3] / floor_tiles.LOOK_RANGE, 0.0, 1.0), np.clip(norm[..., 3], 0.0, 1.0)])
            layers.append(np.rint(rgba * 255.0).astype(np.uint8))
        rows = -(-len(layers) // floor_tiles.COLUMNS)
        cls.stain = np.zeros((rows * floor_tiles.STAIN_TEXELS, floor_tiles.COLUMNS * floor_tiles.STAIN_TEXELS, 4), np.uint8)
        for index, layer in enumerate(layers):
            r, c_ = divmod(index, floor_tiles.COLUMNS)
            cls.stain[r * floor_tiles.STAIN_TEXELS:(r + 1) * floor_tiles.STAIN_TEXELS, c_ * floor_tiles.STAIN_TEXELS:(c_ + 1) * floor_tiles.STAIN_TEXELS] = layer
        cls.built_table = floor_tiles.table(cls.albedo, cls.normals)
        cls.saved_table = json.loads(read(floor_tiles.TABLE))

    def test_the_pictures_are_what_the_tool_builds(self):
        rows = -(-len(floor_tiles.MATERIALS) // floor_tiles.COLUMNS)
        want_shape = (rows * floor_tiles.TEXELS, floor_tiles.COLUMNS * floor_tiles.TEXELS, 4)
        self.assertEqual(self.albedo.shape, want_shape)
        self.assertEqual(self.normals.shape, want_shape)
        idx = np.arange(0, floor_tiles.TEXELS, 32)
        for index, (name, spec) in enumerate(floor_tiles.MATERIALS.items()):
            period = spec["period"]
            mid = (idx + 0.5) * (period / floor_tiles.TEXELS)
            x, y = np.meshgrid(mid, mid)
            sp = floor_tiles.Space(period, True, floor_tiles.NOISE)
            floor_tiles.LOT[:] = spec.get("lot", (0, 0))
            try:
                out = spec["draw"](sp, x, y, period / floor_tiles.TEXELS).astype(np.float32)
            finally:
                floor_tiles.LOT[:] = (0, 0)
            out[..., :3] *= np.array(floor_tiles.GAIN.get(name, (1.0, 1.0, 1.0)), dtype=np.float32)
            if name in floor_tiles.JOINT_SHADE:
                out[..., :3] *= (1.0 - floor_tiles.JOINT_SHADE[name] * (1.0 - floor_tiles.smoothstep(*floor_tiles.JOINT_HEIGHTS, out[..., 3])))[..., None]
            look, slope = floor_tiles.encode(out, len(idx))
            got_a = floor_tiles.unpack(self.albedo, index, floor_tiles.TEXELS)[np.ix_(idx, idx)]
            got_n = floor_tiles.unpack(self.normals, index, floor_tiles.TEXELS)[np.ix_(idx, idx)]
            self.assertTrue(np.array_equal(got_a, look), "%s is stale in %s: run python3 tools/floor_tiles.py" % (name, floor_tiles.ALBEDO))
            self.assertTrue(np.array_equal(got_n, slope), "%s is stale in %s: run python3 tools/floor_tiles.py" % (name, floor_tiles.NORMALS))
        self.assertTrue(np.array_equal(self.committed_stain, self.stain), "%s is stale: run python3 tools/floor_tiles.py" % floor_tiles.STAIN)

    def test_the_table_and_imports_are_what_the_tool_writes(self):
        self.assertEqual(self.saved_table, self.built_table)
        rows = self.albedo.shape[0] // floor_tiles.TEXELS
        for rel in (floor_tiles.ALBEDO, floor_tiles.NORMALS):
            self.assertEqual(read(rel + ".import"), floor_tiles.import_text(rel, rows))
        self.assertEqual(read(floor_tiles.STAIN + ".import"), floor_tiles.import_text(floor_tiles.STAIN, self.stain.shape[0] // floor_tiles.STAIN_TEXELS))

    def test_the_stains_keep_the_mean_of_today(self):
        for name in floor_tiles.STAINS:
            with self.subTest(stain=name):
                tile = self.stain_raw[name][..., :3].mean((0, 1))
                today = np.mean([floor_tiles.stain_full(name, wrapped=False, origin=(500.0 + 64.0 * i, 700.0 + 64.0 * j), texels=64)[..., :3].mean((0, 1))
                                 for i in range(3) for j in range(3)], axis=0)
                self.assertLess(np.abs(tile - today).max(), 0.04)

    def test_every_material_line_names_a_layer_and_at_most_one_stain(self):
        lines = self.built_table["materials"]
        self.assertEqual(set(lines), set(floor_tiles.RAW))
        for name, entry in lines.items():
            with self.subTest(material=name):
                self.assertIn(entry["layer"], range(len(floor_tiles.MATERIALS)))
                self.assertIn(entry["stain"], range(-1, len(floor_tiles.STAINS)))
                for key in ("base", "tint"):
                    self.assertEqual(set(entry[key]), {"ground", "colour"})
                    self.assertEqual(len(entry[key]["colour"]), 3)

    def test_every_slot_kind_and_road_style_names_a_material_row(self):
        table = self.saved_table
        for group in ("kinds", "road_styles"):
            self.assertTrue(table[group])
            for number, name in table[group].items():
                self.assertIn(name, table["materials"], "%s %s" % (group, number))
        self.assertEqual(sorted(table["road_styles"]), ["0", "1", "2", "3"])
        for kind in ("0", "1", "2", "3", "4", "5"):
            self.assertIn(kind, table["kinds"])

    def test_the_worn_rows_are_the_plain_rows_with_their_own_stain(self):
        table = self.saved_table
        self.assertEqual(table["worn"], {"grass": "grass_worn", "earth": "earth_worn", "sand": "sand_worn", "gravel": "gravel_worn"})
        layers = table["stain"]["layers"]
        for plain, worn in table["worn"].items():
            with self.subTest(row=worn):
                self.assertEqual(table["materials"][worn]["layer"], table["materials"][plain]["layer"])
                self.assertNotEqual(table["materials"][worn]["stain"], table["materials"][plain]["stain"])
                self.assertEqual(table["materials"][worn]["stain"], layers["stain_worn_grass" if plain == "grass" else "stain_worn_earth"])
                self.assertIn("mean", table["materials"][worn])
        self.assertIn("stain_feet", layers)

    def test_the_feet_layer_holds_the_raw_fields(self):
        layer = floor_tiles.unpack(self.stain, list(floor_tiles.STAINS).index("stain_feet"), floor_tiles.STAIN_TEXELS).astype(float) / 255.0
        full = self.stain_raw["stain_feet"]
        self.assertLess(np.abs(layer - np.clip(full, 0.0, 1.0)).max(), 1.0 / 255.0 + 1e-6)
        self.assertGreater(layer[..., :4].std((0, 1)).min(), 0.05)

    def test_the_mean_row_is_the_pictures_real_mean(self):
        table = self.saved_table
        ground = np.array([0.32, 0.40, 0.23])
        names = list(floor_tiles.MATERIALS)
        for name, row in table["materials"].items():
            index = names.index(next(k for k, v in table["layers"].items() if v["layer"] == row["layer"]))
            look = floor_tiles.unpack(self.albedo, index, floor_tiles.TEXELS)[..., :3] / 255.0 * floor_tiles.LOOK_RANGE
            mask = floor_tiles.unpack(self.normals, index, floor_tiles.TEXELS)[..., 2:3] / 255.0
            base = ground * row["base"]["ground"] + np.array(row["base"]["colour"])
            tint = ground * row["tint"]["ground"] + np.array(row["tint"]["colour"])
            real = (base * (1.0 - mask) + tint * look).mean((0, 1))
            share = np.array(row["mean"]["ground"])
            held = ground * share + np.array(row["mean"]["colour"])
            self.assertTrue(np.all(np.abs(real - held) < 0.5 / 255.0), "%s %s %s" % (name, real, held))

    def test_the_layers_are_in_range(self):
        for index, name in enumerate(floor_tiles.MATERIALS):
            look = floor_tiles.unpack(self.albedo, index, floor_tiles.TEXELS)
            slope = floor_tiles.unpack(self.normals, index, floor_tiles.TEXELS)
            with self.subTest(material=name):
                self.assertLessEqual(np.isin(look[..., :3], 255).mean(), 0.0005)
                self.assertLessEqual(np.isin(slope[..., :2], (0, 255)).mean(), 0.0005)
                self.assertTrue((slope[..., 3] == 255).all())


if __name__ == "__main__":
    unittest.main()
