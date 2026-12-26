import gzip
import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.blender import glb_share_picture
from tools.house_lab import ingrove_interiors as art
from tools.house_lab import part_mesh
from tools.house_lab.rivendell_landmarks import model_stand_in_row

ROOT = art.ROOT
WORLD = ROOT / "data/world"


def readings():
    return json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]


def installed(piece):
    catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
    path = ROOT / catalogue[piece]["path"].removeprefix("res://")
    return catalogue[piece], path


class IngroveInteriors(unittest.TestCase):
    def test_smithy_models_are_closed_catalogued_and_reproducible(self):
        names = ("vale_bronze_sword_bear", "vale_smith_wall_hooks")
        stands = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        with tempfile.TemporaryDirectory() as folder:
            art.generate(Path(folder))
            for name in names:
                row, path = installed(name)
                self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes())
                mesh = part_mesh.read(path)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                lo, hi = part_mesh.bounds(mesh)
                np.testing.assert_allclose(hi - lo, [row["width"], row["height"], row["depth"]], atol=.0002)
                self.assertEqual(stands[row["path"]], model_stand_in_row(path, row["stand_in"]))
        _, statue = installed("vale_bronze_sword_bear")
        document, _ = glb_share_picture.read(statue.read_bytes())
        self.assertGreater(document["materials"][0]["pbrMetallicRoughness"]["metallicFactor"], .5)

    def test_central_sword_bear_and_wall_hooks_clear_the_smithy_ways(self):
        entry = readings()["mume:13072133"]
        self.assertTrue({"statue", "weapon_rack"} <= set(entry["suppress"]))
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        bear, hooks = entry["hand"]
        self.assertEqual(bear["at"], [0.0, 0.0])
        self.assertAlmostEqual(bear["height"], 10 * .3048, delta=.01)
        self.assertEqual(hooks["anchor"], "wall")
        self.assertEqual(hooks["side"], "north")
        if not (WORLD / "edges.json.gz").is_file():
            self.skipTest("no baked edges")
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        room = edges["frames"]["space:homestead-road"]["rooms"]["9552"]
        width, depth = room[2] * 16, room[3] * 16
        self.assertEqual(room[6], 1.0)
        for item in (bear, hooks):
            piece, _ = installed(item["pieces"][0])
            scale = item["height"] / piece["height"]
            self.assertLess(piece["width"] * scale + 2.0, width)
            self.assertLess(piece["depth"] * scale + 2.0, depth)
        openings = {e["dir_a"] if e.get("a") == "9552" else e["dir_b"] for e in edges["edges"]
                    if (e.get("a") == "9552" or e.get("b") == "9552") and e.get("doorway")}
        self.assertNotIn(hooks["side"], openings)
        self.assertTrue({"south", "east"} <= openings)
        box, _ = installed("vale_bronze_sword_bear")
        self.assertGreater(width / 2 - box["width"] / 2, 1.5)
        self.assertGreater(depth / 2 - box["depth"] / 2, 1.5)


if __name__ == "__main__":
    unittest.main()
