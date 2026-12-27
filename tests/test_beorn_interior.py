from __future__ import annotations

import math
import unittest
from collections import Counter

import numpy as np

from bake.layout_py.overlay_check import patch_error
from tests.test_beorn_farm import assert_levels_draw_the_full_picture, read
from tools.house_lab import beorn_hall as hall
from tools.house_lab import beorn_interior as inside
from tools.house_lab.beorn_farm import FOLDER, SUFFIX
from tools.plant_levels import Model


def model_of(name: str, level: int = 0) -> Model:
    return Model((FOLDER / f"beorn-{name}{SUFFIX[level]}.glb").read_bytes())


def vertices_of(name: str, level: int = 0) -> np.ndarray:
    model = model_of(name, level)
    primitive, = model.primitives()
    return model.read(primitive["attributes"]["POSITION"])


def placed(row: dict, size: tuple[float, float]) -> np.ndarray:
    piece = row["pieces"][0]
    name = next(name for name, key in inside.PIECES.items() if key == piece)
    source = vertices_of(name)
    source *= row["height"] / (source[:, 1].max() - source[:, 1].min())
    rad = math.radians(180.0 - row["facing"])
    c, s = math.cos(rad), math.sin(rad)
    return np.column_stack((source[:, 0] * c + source[:, 2] * s + row["at"][0] * size[0],
                            source[:, 1], -source[:, 0] * s + source[:, 2] * c - row["at"][1] * size[1]))


class HallFurniture(unittest.TestCase):
    def test_imported_models_are_rooted_painted_and_have_lighter_levels(self):
        catalog = read("data/props/imported_pieces.json")["pieces"]
        for name in inside.NAMES:
            spec = catalog[inside.PIECES[name]]
            counts = []
            for level in range(3):
                model = model_of(name, level)
                primitive, = model.primitives()
                verts = vertices_of(name, level)
                self.assertAlmostEqual(float(verts[:, 1].min()), 0.0, places=4)
                self.assertNotIn("COLOR_0", primitive["attributes"])
                self.assertIn("TEXCOORD_0", primitive["attributes"])
                counts.append(model.doc["accessors"][primitive["indices"]]["count"] // 3)
                span = np.ptp(verts, axis=0)
                if level == 0:
                    np.testing.assert_allclose(span, [spec["width"], spec["height"], spec["depth"]], atol=0.0001)
                else:
                    np.testing.assert_allclose(span[[0, 2]], [spec["width"], spec["depth"]], rtol=0.09, err_msg=name)
            self.assertGreater(counts[0], counts[1], name)
            self.assertGreater(counts[1], counts[2], name)
            models = [model_of(name, level) for level in range(3)]
            self.assertEqual(len(models[0].doc["textures"]), 1)
            assert_levels_draw_the_full_picture(self, models, [inside.build(name, level).shape for level in range(3)], name)

    def test_furniture_draws_at_the_authored_spots_with_both_ways_clear(self):
        row = read("data/overlays/readings.json")["rooms"][inside.ROOM]
        cells = tuple(read("data/overlays/layout_hand.json")["rooms"][inside.ROOM]["size"]["cells"])
        self.assertEqual(cells[1] * inside.CELL, inside.ROOM_DEPTH)
        self.assertEqual(patch_error(row), "")
        self.assertTrue({"column", "hearth", "torch", "bed"} <= set(row["suppress"]))
        self.assertEqual(row["hand"], inside.hand_rows())
        self.assertEqual(Counter(item["prop"] for item in row["hand"]), {"hall_hearth": 1, "torch_pillar": 8, "sleeping_platform": 2})
        platforms, pillars = [], []
        for item in row["hand"]:
            verts = placed(item, cells)
            self.assertLessEqual(float(np.abs(verts[:, 0]).max()), 7.651)
            self.assertLessEqual(float(np.abs(verts[:, 2]).max()), 4.651)
            self.assertGreaterEqual(float(np.abs(verts[:, 0]).min()), hall.KEEP_CLEAR - 0.001)
            if item["prop"] == "hall_hearth":
                np.testing.assert_allclose(np.ptp(verts[:, [0, 2]], axis=0), hall.HEARTH["size"], atol=0.001)
                self.assertGreaterEqual(float(verts[:, 0].min()), hall.LOUVRE_X[0])
                self.assertLessEqual(float(verts[:, 0].max()), hall.LOUVRE_X[1])
            elif item["prop"] == "torch_pillar":
                self.assertAlmostEqual(abs(item["at"][1] * cells[1]), 2.8)
                self.assertAlmostEqual(float(verts[:, 1].max()), hall.PILLAR_TOP, places=3)
                pillars.append(verts[verts[:, 1] <= hall.PLATFORM_HIGH + 0.27])
            else:
                platforms.append(verts)
                self.assertAlmostEqual(float(np.ptp(verts[:, 2])), hall.HALL_IN[3] - hall.HALL_IN[1], places=3)
        for column in pillars:
            for platform in platforms:
                self.assertTrue(column[:, 0].max() < platform[:, 0].min() or column[:, 0].min() > platform[:, 0].max())

    def test_the_hearth_and_inward_torches_have_model_authored_flame_points(self):
        catalog = read("data/props/imported_pieces.json")["pieces"]
        rows = inside.hand_rows()
        for name in ("hearth", "pillar"):
            fire = catalog[inside.PIECES[name]]["fire"]
            self.assertEqual(fire, inside.flame_of(name))
            self.assertGreater(min(fire["size"]), 0.0)
            point = np.array(fire["point"])
            verts = vertices_of(name)
            self.assertTrue(np.all(verts.min(axis=0) <= point))
            self.assertTrue(np.all(verts.max(axis=0) + 0.001 >= point))
            if name == "pillar":
                for item in rows:
                    if item["pieces"] != [inside.PIECES[name]]:
                        continue
                    signed_z = -item["at"][1] * inside.ROOM_DEPTH / inside.CELL
                    z_fire = signed_z + math.cos(math.radians(180 - item["facing"])) * point[2]
                    self.assertLess(abs(z_fire), abs(signed_z))
                    self.assertGreater(point[1], hall.BRACKET_Y)
            else:
                self.assertGreater(point[1], 0.3)
        self.assertNotIn("fire", catalog[inside.PIECES["sleeping-platform"]])


if __name__ == "__main__":
    unittest.main()
