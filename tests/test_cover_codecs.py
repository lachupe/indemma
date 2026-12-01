"""The cover codecs (FEAT.288, bake/cover_codecs.py): the generated GDScript and shader include are what the module makes, and carry the same
numbers (parsed back from their text); the bytes pack and split back; the kinds fit their bit fields; every layer a table names exists.

    PYTHONHASHSEED=0 python3 -m unittest tests.test_cover_codecs
"""
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake import cover_codecs as cc, land_codecs as lc  # noqa: E402
import gen_cover_codecs as gen  # noqa: E402


def numbers(text):
    return [float(x) for x in re.findall(r"-?\d+\.\d+(?:e-?\d+)?", text)]


class Codecs(unittest.TestCase):
    def test_generated_files_are_current(self):
        for path, text in gen.files():
            with open(path, encoding="utf-8") as handle:
                self.assertEqual(handle.read(), text, "%s is stale: run tools/gen_cover_codecs.py" % os.path.relpath(path, ROOT))

    def test_tables_in_gdscript_and_shader_equal_python(self):
        # the shader reads the GDScript's tables as the rows of a texture (CoverCodecs.tables_texture(), FIX.572): the GDScript carries the
        # numbers, the shader each table's row (its place in SHADER_TABLES) and width
        gd = open(gen.GD_PATH, encoding="utf-8").read()
        inc = open(gen.INC_PATH, encoding="utf-8").read()
        order = re.search(r"const SHADER_TABLES: Array = \[(.*?)\]", gd).group(1).split(", ")
        for row, (name, rows) in enumerate(gen.tables().items()):
            want = [float(x) for row_values in rows for x in row_values]
            gd_block = re.search(r"const %s_TABLE: Array = \[(.*?)\n\]" % name, gd, re.S).group(1)
            self.assertEqual(numbers(gd_block), want, name)
            self.assertTrue(all(len(r) == gen.WIDTH[name] for r in rows), name)
            self.assertEqual(order[row], "%s_TABLE" % name, name)
            self.assertEqual(int(re.search(r"const int COVER_%s_ROW = (\d+)" % name, inc).group(1)), row, name)
            self.assertEqual(int(re.search(r"const int COVER_%s_WIDTH = (\d+)" % name, inc).group(1)), gen.WIDTH[name])

    def test_kinds_fit_their_fields(self):
        self.assertLessEqual(len(cc.BASE_KINDS), 32)
        self.assertLessEqual(len(cc.ACCENT_KINDS), cc.ACCENT_KIND_MASK + 1)
        self.assertEqual(len(cc.SIZES), cc.ACCENT_SIZE_MASK + 1)
        self.assertLessEqual(len(cc.STATES), cc.STATE_MASK + 1)
        self.assertLessEqual(len(cc.ROAD_SURFACES), cc.ROAD_SURFACE_MASK + 1)
        self.assertEqual(len(cc.ROAD_CONDITIONS), cc.ROAD_CONDITION_MASK + 1)
        self.assertLessEqual(len(cc.ROCK_FAMILIES), 16)
        fields = [cc.STATE_MASK, cc.BLOOM_BIT, cc.VARIANT_MASK << cc.VARIANT_SHIFT]
        self.assertEqual(fields[0] & fields[1] | fields[1] & fields[2] | fields[0] & fields[2], 0)
        self.assertEqual(cc.ACCENT_KIND_MASK | (cc.ACCENT_SIZE_MASK << cc.ACCENT_SIZE_SHIFT) | cc.ACCENT_SEEDED, 255)
        self.assertEqual(len(set(cc.BASE_KINDS)), len(cc.BASE_KINDS))
        self.assertEqual(len(set(cc.ACCENT_KINDS)), len(cc.ACCENT_KINDS))

    def test_every_layer_named_exists(self):
        self.assertEqual(len(cc.LAYERS), 28)
        self.assertEqual(len(set(cc.LAYERS)), 28)
        for layer in [r["layer_a"] for r in cc.BASE_ROWS] + [r["layer_b"] for r in cc.BASE_ROWS] + [r["layer"] for r in cc.ACCENT_ROWS] \
                + [r["layer"] for r in cc.ROAD_SURFACE_ROWS] + [r["layer"] for r in cc.FLOOR_ROWS] + [r["layer"] for r in cc.ROCK_ROWS]:
            self.assertTrue(-1 <= layer < cc.LAYER_COUNT)
        self.assertTrue(all(r["layer_a"] >= 0 for r in cc.BASE_ROWS))

    def test_soft_rock_families_keep_faces_bin_numbers(self):
        names = {"bank": "bank", "clay": "clay", "sandstone": "sandstone", "ice": "ice", "chalk": "chalk"}
        for n, name in enumerate(lc.SOFT_ORDER_NAMES):
            self.assertEqual(cc.ROCK_FAMILIES[n], names[name])

    def test_existing_ground_layers_keep_their_places(self):
        import importlib.util
        spec = importlib.util.spec_from_file_location("pack_ground", os.path.join(ROOT, "assets", "ground", "pack_ground.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        old = ["Grass004", "Grass001", "Grass003", "Ground037", "Ground023", "ScatteredLeaves009", "Ground103", "Ground079S", "Ground106",
               "Ground054", "Ground068", "Ground086"]
        self.assertEqual(mod.LAYERS[:12], old)
        self.assertEqual(cc.LAYERS[:12], ("grass_wild", "grass_short", "grass_lush", "worn_ground", "forest_floor", "leaf_drift", "packed_earth",
                                          "gravel", "mud", "sand", "heath_moss", "stony"))
        self.assertEqual(len(mod.LAYERS), cc.LAYER_COUNT)
        self.assertIsNone(mod.LAYERS[-1])     # the spare layer has no picture
        self.assertEqual(cc.LAYER_COUNT % mod.COLUMNS, 0)

    def test_base_texel_round_trips(self):
        rng = np.random.default_rng(3)
        ka = rng.integers(0, len(cc.BASE_KINDS), 500)
        kb = rng.integers(0, len(cc.BASE_KINDS), 500)
        share = rng.integers(0, 256, 500) / 255.0
        state = rng.integers(0, len(cc.STATES), 500)
        bloom = rng.integers(0, 2, 500).astype(bool)
        variant = rng.integers(0, 4, 500)
        got = cc.split_base(cc.pack_base(ka, kb, share, state, bloom, variant))
        for a, b in zip(got, (ka, kb, share, state, bloom, variant)):
            self.assertTrue(np.allclose(a, b))

    def test_region_texel_round_trips_and_leaves_its_spare_bits_clear(self):
        rng = np.random.default_rng(4)
        ka = rng.integers(0, len(cc.BASE_KINDS), 500)
        kb = rng.integers(0, len(cc.BASE_KINDS), 500)
        share = rng.integers(0, 256, 500) / 255.0
        patch = rng.integers(0, len(cc.PATCHES), 500)
        tex = cc.pack_region(ka, kb, share, patch)
        for a, b in zip(cc.split_region(tex), (ka, kb, share, patch)):
            self.assertTrue(np.allclose(a, b))
        self.assertFalse((tex[..., :2].astype(int) & ~cc.KIND_MASK).any())
        self.assertFalse((tex[..., 3].astype(int) & ~cc.PATCH_MASK).any())
        self.assertEqual(cc.specs()["cover"]["texels_per_cell"], cc.TEXELS_PER_CELL)
        self.assertLess(cc.REGION_TEXEL, cc.TEXELS_PER_CELL)

    def test_patches_grow_with_the_readings_sureness_and_never_pass_a_room(self):
        sizes = [float(cc.patch_weight(p, np.linspace(0, 1, 101)).sum()) for p in range(len(cc.PATCHES))]
        self.assertEqual(sizes[cc.PATCH_NONE], 0.0)
        self.assertTrue(sizes[cc.PATCH_FILLED] < sizes[cc.PATCH_LOW] < sizes[cc.PATCH_PLAIN] < sizes[cc.PATCH_WHOLE])
        for p in range(1, len(cc.PATCHES)):
            self.assertEqual(float(cc.patch_weight(p, 1.0 - cc.PATCH_NOISE[1])), 0.0)       # never reaches the next room's middle
        self.assertAlmostEqual(float(cc.patch_weight(cc.PATCH_WHOLE, 0.5)), 0.5)             # whole-room words: half and half at a side
        self.assertTrue(0.7 <= cc.PATCH_ROWS[cc.PATCH_PLAIN][0] + cc.PATCH_ROWS[cc.PATCH_PLAIN][1] <= 0.9)    # a plain reading's patch about 0.4 round

    def test_the_far_fade(self):
        self.assertEqual(float(cc.far_fade(0.0)), 0.0)
        self.assertEqual(float(cc.far_fade(80.0)), 0.0)                    # none within the play camera's reach
        self.assertAlmostEqual(float(cc.far_fade(200.0)), 0.3, delta=0.02)
        self.assertAlmostEqual(float(cc.far_fade(1000.0)), 0.5, delta=0.02)    # never past half: the far land keeps its variety
        d = np.linspace(0.0, 600.0, 601)
        self.assertTrue(np.all(np.diff(cc.far_fade(d)) >= 0.0))

    def test_row_step_rides_in_the_kinds_top_bits(self):
        rng = np.random.default_rng(5)
        ka = rng.integers(0, len(cc.BASE_KINDS), 500)
        kb = rng.integers(0, len(cc.BASE_KINDS), 500)
        row = rng.integers(0, cc.ROW_STEPS, 500)
        tex = cc.pack_base(ka, kb, 0.5, 0, False, 0, row)
        a, b, _share, _state, _bloom, _variant = cc.split_base(tex)
        self.assertTrue((a == ka).all() and (b == kb).all())
        self.assertTrue((cc.split_row(tex) == row).all())
        self.assertLessEqual(len(cc.BASE_KINDS), cc.KIND_MASK + 1)
        self.assertEqual(cc.ROW_STEPS, 1 << (2 * (8 - cc.ROW_SHIFT)))
        self.assertTrue((cc.split_row(cc.pack_base(ka, kb, 0.5, 0)) == 0).all())

    def test_row_step_of_a_direction(self):
        self.assertEqual(cc.row_step(1, 0), 0)
        self.assertEqual(cc.row_step(-1, 0), 0)                 # either sense
        self.assertEqual(cc.row_step(0, 1), cc.ROW_STEPS // 2)
        self.assertEqual(cc.row_step(1, 1), cc.ROW_STEPS // 4)
        for step in range(cc.ROW_STEPS):
            a = float(cc.row_angle(step))
            self.assertEqual(cc.row_step(np.cos(a), np.sin(a)), step)

    def test_crop_rows_one_a_crop_kind_their_layers_and_tints_held(self):
        first, last = cc.crop_range()
        self.assertEqual([r["name"] for r in cc.CROP_ROW_ROWS], list(cc.BASE_KINDS[first:last + 1]))
        for r in cc.CROP_ROW_ROWS:
            self.assertTrue(0 <= r["layer"] < cc.LAYER_COUNT and 0 <= r["layer_harvested"] < cc.LAYER_COUNT, r["name"])
            self.assertTrue(0.0 <= r["ridge"] < 1.0, r["name"])
            self.assertGreater(r["spacing"], 0.0)
            for t in (r["tint"], r["tint_harvested"]):
                self.assertLessEqual(max(abs(x - 1.0) for x in t), cc.TINT_CAP_MOST, r["name"])
        drawn = [r for r in cc.CROP_ROW_ROWS if r["ridge"] > 0]
        self.assertTrue(all(0.8 <= r["spacing"] <= 1.2 for r in drawn))      # visible stripes from the game camera, about a unit apart
        self.assertEqual([r["name"] for r in cc.CROP_ROW_ROWS if r["ridge"] == 0], ["orchard"])    # an orchard is a grid on grass

    def test_accent_and_road_bytes_round_trip(self):
        for kind in range(len(cc.ACCENT_KINDS)):
            for size in range(4):
                for seeded in (False, True):
                    self.assertEqual([int(x) for x in cc.split_accent(cc.accent_byte(kind, size, seeded))], [kind, size, int(seeded)])
        # the road bits ride in the region texel beside its kinds and patch class, each read back as written, none touching another
        for surface in range(len(cc.ROAD_SURFACES)):
            for cond in range(len(cc.ROAD_CONDITIONS)):
                t = cc.pack_region(cc.KIND_MASK, 7, 0.4, cc.PATCH_MASK, surface, cond)
                self.assertEqual([int(x) for x in cc.split_road(t)], [surface, cond])
                a, b, share, patch = cc.split_region(t)
                self.assertEqual((int(a), int(b), int(patch)), (cc.KIND_MASK, 7, cc.PATCH_MASK))
                again = cc.set_road(cc.pack_region(3, 4, 0.5, 2), surface, cond)
                self.assertEqual([int(x) for x in cc.split_road(again)], [surface, cond])
                self.assertEqual([int(x) for x in cc.split_region(again)[:2]] + [int(cc.split_region(again)[3])], [3, 4, 2])
        self.assertEqual(cc.pack_region(0, 0, 0.0, 0).tolist(), [0, 0, 0, 0])      # surface 0: no road the bake knows

    def test_road_rows(self):
        # the road bits clear of the region kind's (R) and the patch class's (A), inside a byte
        self.assertEqual((cc.ROAD_CONDITION_MASK << cc.ROAD_CONDITION_SHIFT) & cc.KIND_MASK, 0)
        self.assertEqual((cc.ROAD_SURFACE_MASK << cc.ROAD_SURFACE_SHIFT) & cc.PATCH_MASK, 0)
        self.assertLessEqual(max(cc.ROAD_CONDITION_MASK << cc.ROAD_CONDITION_SHIFT, cc.ROAD_SURFACE_MASK << cc.ROAD_SURFACE_SHIFT), 255)
        for r in cc.ROAD_SURFACE_ROWS:
            self.assertTrue(0 <= r["layer"] < cc.LAYER_COUNT, r["name"])
            self.assertLessEqual(max(abs(x - 1.0) for x in r["tint"]), cc.TINT_CAP, r["name"])
            self.assertTrue(0.0 < r["edge"] <= 0.6 and r["scale"] > 0.0 and r["ruts"] in (0, 1, 2), r["name"])
            if r["paved"]:
                self.assertLessEqual(r["edge"], 0.15, r["name"])     # a paved road's edge is hard
        for row in cc.ROAD_CONDITION_ROWS:
            self.assertEqual(len(row), 4)
        self.assertEqual(list(cc.ROAD_BANDS), sorted(cc.ROAD_BANDS))

    def test_state_and_bloom_rules(self):
        tint = (1.0, 0.8, 0.6)
        for state in cc.STATES:
            out = cc.state_tint(tint, state)
            self.assertEqual(len(out), 3)
            self.assertTrue((out >= 0).all())
        self.assertTrue(np.allclose(cc.state_tint(tint, "growing"), tint))
        self.assertTrue(cc.state_tint(tint, "burnt").sum() < sum(tint))
        flower = cc.A["wildflowers"]
        self.assertAlmostEqual(cc.accent_strength(flower, 3, True), 2 * cc.accent_strength(flower, 3, False))
        self.assertEqual(cc.accent_strength(cc.A["bushes"], 0, True), 0.0)
        shares = list(cc.SIZE_SHARE)
        self.assertEqual(shares, sorted(shares))

    def test_floors_rock_and_roads(self):
        self.assertEqual(cc.floor_layer("flagstones", "elven"), cc.L["elven_paving"])
        self.assertEqual(cc.floor_layer("flagstones", "dwarven"), cc.L["flagstones"])
        self.assertEqual(cc.floor_layer("unknown", "mannish"), -1)
        self.assertEqual(set(cc.ROCK_FROM_LC3.values()) - set(cc.ROCK_FAMILIES), set())
        self.assertEqual(len(cc.ROCK_TINT_ROWS), len(cc.ROCK_TINTS))
        self.assertTrue(cc.ROAD_BANDS[0] < cc.ROAD_BANDS[1] < cc.ROAD_BANDS[2])


if __name__ == "__main__":
    unittest.main()
