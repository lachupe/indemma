# tier: fast
# guards: tools/floor_tiles.py data/render/floor_tiles.json assets/floors/* src/runtime/world/land_materials.gd
"""The land's materials (PERF.216, package 2): the key `land` of data/render/floor_tiles.json names, for every ground, road surface and face
family, a layer of the floors' pictures and the colours the painter drew it with; the pictures cut from the ground pack tile without a seam.

    python3 -m unittest tests.test_land_materials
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
from bake.shared import cover_codecs as cover  # noqa: E402

TEXELS = floor_tiles.TEXELS
LAYER_LIMIT = 30
NEW_LAYER_LIMIT = 10
LOOK_KEYS = {"layer", "period", "slope_scale", "base", "tint", "mean", "turn", "litter", "crop"}
ROAD_KEYS = LOOK_KEYS | {"soft", "wander", "rut", "crown", "light"}


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def mips(layer):
    out = [layer]
    while out[-1].shape[0] > 4:
        a = out[-1].astype(np.float64)
        out.append(np.rint((a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4.0).astype(np.uint8))
    return out


class Pictures(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        missing = [rel for rel in (floor_tiles.ALBEDO, floor_tiles.NORMALS) if not os.path.isfile(os.path.join(ROOT, rel))]
        if missing:
            raise AssertionError("the floors pack is not installed (missing %s): pull it with tools/store.sh" % ", ".join(missing))
        cls.albedo = np.asarray(floor_tiles.committed(floor_tiles.ALBEDO))
        cls.normals = np.asarray(floor_tiles.committed(floor_tiles.NORMALS))
        cls.land = json.loads(read(floor_tiles.TABLE))["land"]
        cls.count = cls.albedo.shape[0] // TEXELS * floor_tiles.COLUMNS
        cls.rows = [(kind, key, row) for kind in ("grounds", "roads", "faces") for key, row in cls.land[kind].items()]


class Rows(Pictures):
    def test_there_are_49_rows_in_the_ids_of_the_painter(self):
        self.assertEqual(sorted(map(int, self.land["grounds"])), list(range(cover.LAYER_COUNT)))
        self.assertEqual(sorted(map(int, self.land["roads"])), list(range(len(cover.ROAD_SURFACES))))
        self.assertEqual(sorted(map(int, self.land["faces"])), list(range(len(floor_tiles.FACE_FAMILIES))))
        self.assertEqual(len(self.rows), 49)
        self.assertEqual(len(self.land["wear"]), len(cover.ROAD_CONDITIONS))
        self.assertEqual(set(self.land["crop"]), {"colour", "spacing"})

    def test_every_row_names_a_layer_that_exists(self):
        for kind, key, row in self.rows:
            with self.subTest(row="%s %s" % (kind, key)):
                self.assertTrue(set(row) >= (ROAD_KEYS if kind == "roads" else LOOK_KEYS))
                self.assertIn(row["layer"], range(self.count))
                for name in ("base", "tint", "mean"):
                    self.assertEqual(len(row[name]), 3)
                    self.assertTrue(all(v >= 0.0 for v in row[name]))

    def test_the_layers_stay_inside_the_budget(self):
        self.assertLessEqual(self.count, LAYER_LIMIT)
        self.assertLessEqual(self.count - len(floor_tiles.MATERIALS), NEW_LAYER_LIMIT)
        self.assertEqual(self.count, len(floor_tiles.all_layer_names()))

    def test_the_rows_are_what_the_tool_writes(self):
        self.assertEqual(self.land, floor_tiles.land_table(self.albedo, self.normals))

    def test_a_ground_row_has_the_colour_the_painter_drew_that_ground_with(self):
        for key, row in self.land["grounds"].items():
            ground = int(key)
            if ground == cover.L["snow"]:
                continue
            with self.subTest(ground=cover.LAYERS[ground]):
                painter = cover.layer_colour(ground)
                self.assertTrue(np.allclose(row["mean"], painter, rtol=0.01, atol=0.0005), "%s %s" % (row["mean"], painter))

    def test_only_the_wood_floors_are_litter_and_only_the_crop_ground_is_crop(self):
        for key, row in self.land["grounds"].items():
            self.assertEqual(row["litter"], 1 if cover.LAYERS[int(key)] in ("forest_floor", "leaf_drift") else 0)
            self.assertEqual(row["crop"], 1 if cover.LAYERS[int(key)] == "tilled_soil" else 0)

    def test_a_road_row_keeps_the_roads_numbers(self):
        for key, row in self.land["roads"].items():
            spec = cover.ROAD_ROWS[cover.ROAD_SURFACES[int(key)]]
            with self.subTest(surface=cover.ROAD_SURFACES[int(key)]):
                self.assertEqual((row["soft"], row["wander"], row["rut"], row["crown"]), (spec[2], spec[3], spec[7], spec[8]))
                self.assertLess(row["light"][0], row["light"][1])


class Means(Pictures):
    def test_every_mean_is_the_true_mean_of_the_finished_layer(self):
        for kind, key, row in self.rows:
            with self.subTest(row="%s %s" % (kind, key)):
                look = floor_tiles.unpack(self.albedo, row["layer"], TEXELS)[..., :3].astype(np.float64) / 255.0 * floor_tiles.LOOK_RANGE
                mask = floor_tiles.unpack(self.normals, row["layer"], TEXELS)[..., 2:3].astype(np.float64) / 255.0
                real = (np.array(row["base"]) * (1.0 - mask) + np.array(row["tint"]) * look).mean((0, 1))
                self.assertTrue(np.all(np.abs(real - np.array(row["mean"])) < 0.5 / 255.0), "%s %s" % (real, row["mean"]))

    def test_every_mip_of_a_used_layer_keeps_its_mean_within_one_of_255(self):
        for index in sorted({row["layer"] for _, _, row in self.rows}):
            for name, sheet in (("look", self.albedo), ("slope", self.normals)):
                layer = floor_tiles.unpack(sheet, index, TEXELS)
                held = layer[..., :3].reshape(-1, 3).mean(0)
                for level, mip in enumerate(mips(layer[..., :3])):
                    with self.subTest(layer=index, picture=name, level=level):
                        self.assertLessEqual(np.abs(mip.reshape(-1, 3).mean(0) - held).max(), 1.0)

    def test_no_new_layer_is_clipped(self):
        for index in range(len(floor_tiles.MATERIALS), self.count):
            with self.subTest(layer=floor_tiles.all_layer_names()[index]):
                look = floor_tiles.unpack(self.albedo, index, TEXELS)
                slope = floor_tiles.unpack(self.normals, index, TEXELS)
                self.assertLessEqual((look[..., :3] == 255).mean(), 0.0005)
                self.assertLessEqual(np.isin(slope[..., :2], (0, 255)).mean(), 0.0005)
                self.assertTrue((slope[..., 3] == 255).all())
                self.assertTrue((slope[..., 2] == 0).all())


class Seams(Pictures):
    def test_a_new_layer_has_no_seam_at_the_tile_edge(self):
        for index in range(len(floor_tiles.MATERIALS), self.count):
            for name, sheet in (("look", self.albedo), ("slope", self.normals)):
                layer = floor_tiles.unpack(sheet, index, TEXELS)[..., :3 if name == "look" else 2].astype(np.float64)
                with self.subTest(layer=floor_tiles.all_layer_names()[index], picture=name):
                    for axis in (0, 1):
                        first, last = np.take(layer, 0, axis), np.take(layer, -1, axis)
                        across = np.abs(first - last).mean()
                        within = np.abs(np.diff(layer, axis=axis)).mean()
                        self.assertLessEqual(across, max(floor_tiles.SEAM_LIMIT * within, 2.0))


class Script(unittest.TestCase):
    def test_the_offsets_are_the_layout_of_the_rows(self):
        source = read("src/runtime/world/land_materials.gd")
        found = {name: int(value) for name, value in re.findall(r"^const (\w+): int = (\d+)$", source, re.M)}
        land = json.loads(read(floor_tiles.TABLE))["land"]
        self.assertEqual(found["GROUNDS"], 0)
        self.assertEqual(found["ROADS"], len(land["grounds"]))
        self.assertEqual(found["FACES"], found["ROADS"] + len(land["roads"]))
        self.assertEqual(found["ROWS"], found["FACES"] + len(land["faces"]))
        self.assertEqual(found["WEAR_ROWS"], len(land["wear"]))


if __name__ == "__main__":
    unittest.main()
