import json
import tempfile
import unittest
from collections import Counter
from pathlib import Path
from unittest.mock import patch

import numpy as np
from PIL import Image

from tools.house_lab import bree_crowns, bree_dome, bree_small
from tools.house_lab.small_form import placed, small_form

ROOT = Path(__file__).resolve().parents[1]


class BreeDomeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        all_crowns = json.loads(bree_crowns.OUT_PATH.read_text())["crowns"]
        cls.crowns = {rid: all_crowns[rid] for rid, look in bree_crowns.LOOKS["own"].items() if "dome" in look}
        cls.materials = json.loads((ROOT / "data/house_kit/materials.json").read_text())

    def test_authored_domes_are_hollow_and_watertight(self):
        self.assertTrue(self.crowns)
        for rid, crown in self.crowns.items():
            spec = bree_crowns.LOOKS["own"][rid]["dome"]
            dome = crown["dome"]
            self.assertEqual(dome["bounds"], bree_dome.roof_bounds(crown["miniature_ground"]))
            self.assertGreater(dome["spring"], crown["wall_top"])
            self.assertEqual(dome["material"], spec["covering"])
            cap = [row for row in crown["placements"] if row["key"].startswith("dome/cap-")]
            self.assertTrue(cap)
            edges = Counter()
            points = []
            for row in cap:
                vertices = [tuple(round(v, 4) for v in point) for point in placed(row, row["points"])]
                points.extend(vertices)
                for face in row["faces"]:
                    for a, b in zip(face, face[1:] + face[:1], strict=True):
                        edges[tuple(sorted((vertices[a], vertices[b])))] += 1
            self.assertEqual(set(edges.values()), {2}, rid)
            heights = [p[1] for p in points]
            self.assertAlmostEqual(min(heights), dome["spring"] - 0.16, places=4)
            self.assertAlmostEqual(max(heights), dome["spring"] + dome["rise"], places=4)
            x0, z0, x1, z1 = dome["bounds"]
            centre = [(x0 + x1) / 2, (z0 + z1) / 2]
            centre_y = [y for x, y, z in points if abs(x - centre[0]) < 0.0001 and abs(z - centre[1]) < 0.0001]
            self.assertAlmostEqual(min(centre_y), dome["spring"] + dome["rise"] - 0.16, places=4)
            drums = [row for row in crown["placements"] if row["key"].startswith("dome/drum-")]
            self.assertEqual(len(drums), 4)
            for row in drums:
                self.assertGreaterEqual(row["origin"][1] - row["size"][1] / 2, crown["wall_top"] - 0.051)
                self.assertAlmostEqual(row["origin"][1] + row["size"][1] / 2, dome["spring"], places=5)
                self.assertLessEqual(min(row["size"][0], row["size"][2]), 0.321)
            self.assertEqual(crown["small"], small_form(crown["miniature_ground"] + crown["placements"]))

    def test_domes_are_preserved_by_all_miniature_levels(self):
        scale = 0.045
        for rid, crown in self.crowns.items():
            data = {"scale": scale, "materials": self.materials, "crowns": {rid: crown}}
            with patch.object(bree_small, "crown_pose", return_value=(0.0, 1.0, 0.0)), patch.object(bree_small, "ground_height", return_value=1.0):
                summary = bree_small.crown_summary(data, rid, crown)
                levels = [bree_small.MeshBuilder() for _ in range(3)]
                bree_small.add_houses_lod0(levels[0], data, 100.0)
                bree_small.add_houses_lod1(levels[1], data)
                bree_small.add_houses_lod2(levels[2], data)
            dome = summary["dome"]
            spring, peak = dome["spring"], dome["spring"] + dome["rise"]
            x0, z0, x1, z1 = dome["bounds"]
            for level in levels:
                vertices = np.asarray(level.verts)
                self.assertAlmostEqual(vertices[:, 1].max(), peak, delta=0.001)
                upper = vertices[:, 1] > spring + 0.01
                self.assertTrue(np.allclose(np.array(level.cols)[upper, :3], summary["roof"], atol=0.002))
                self.assertTrue(np.all(np.asarray(level.norms)[upper, 1] > 0.0))
            triangles = np.asarray(levels[0].verts).reshape(-1, 3, 3)
            triangles = triangles[np.min(triangles[:, :, 1], axis=1) >= spring - 0.001]
            area = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0])[:, 1].sum() / 2
            self.assertAlmostEqual(area, (x1 - x0) * (z1 - z0), delta=0.001)

    def test_named_high_windows_and_clay_crown_metadata(self):
        clay = self.crowns["117696"]
        self.assertTrue(clay["hillside_crown"])
        stone = self.crowns["117681"]
        self.assertNotIn("hillside_crown", stone)
        panes = [row for row in stone["miniature_ground"] if row["part"] == "blind_glass"]
        self.assertEqual(Counter(row["yaw"] for row in panes), {90.0: 2, 270.0: 2})
        self.assertEqual(len(stone["small"]["panes"]), 4)
        for row in panes:
            y = row["origin"][1]
            width, height, _ = row["size"]
            self.assertGreaterEqual(y - height / 2, 2.6)
            self.assertLessEqual(y + height / 2, 3.8)
            self.assertLessEqual(width, 0.9)
            self.assertLessEqual(height, 1.0)

    def test_the_red_clay_coating_is_reproducible_and_named_on_the_dome(self):
        overlays = json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]
        self.assertTrue(overlays["mume:15065860"]["dome"])
        self.assertTrue(overlays["mume:9449823"]["dome"])
        row = json.loads((ROOT / "data/props/murals.json").read_text())["ceilings"]["mume:15065860"]
        self.assertEqual(ROOT / row["picture"].removeprefix("res://"), bree_dome.CLAY_PICTURE)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "clay.png"
            bree_dome.make_clay_picture(path)
            self.assertEqual(path.read_bytes(), bree_dome.CLAY_PICTURE.read_bytes())
        tone = np.asarray(Image.open(bree_dome.CLAY_PICTURE)).mean(axis=(0, 1))
        self.assertGreater(tone[0], 2 * tone[1])
        self.assertGreater(tone[0], 2 * tone[2])


if __name__ == "__main__":
    unittest.main()
