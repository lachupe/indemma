from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh, rivendell_landmarks, tharbad_vessel

ROOT = tharbad_vessel.ROOT
MODEL = tharbad_vessel.MODEL
PIECE = "tharbad_merchant_vessel"


class TharbadVesselTest(unittest.TestCase):
    def test_native_model_is_reproducible_closed_and_within_budget(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / MODEL.name
            tharbad_vessel.generate(path)
            self.assertEqual(MODEL.read_bytes(), path.read_bytes())
        mesh = part_mesh.read(MODEL)
        self.assertEqual(len(mesh), 1)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        self.assertLessEqual(part_mesh.triangles(mesh), 8000)
        lo, hi = part_mesh.bounds(mesh)
        size = hi - lo
        self.assertGreater(float(size[2]), 2.4 * float(size[0]))
        self.assertLess(float(size[2]), 7.0)
        self.assertGreater(tharbad_vessel.WATERLINE - float(lo[1]), 0.3)
        self.assertGreater(float(hi[1]) - tharbad_vessel.WATERLINE, 3.5)

    def test_hull_and_furled_canvas_match_a_shallow_draft_vessel(self):
        surface = part_mesh.read(MODEL)[0]
        points, tones = surface["vertices"], surface["tones"][:, :3]
        tar = points[np.linalg.norm(tones - tharbad_vessel.TAR, axis=1) < 0.025]
        self.assertLess(float(tar[:, 1].min()), tharbad_vessel.WATERLINE)
        self.assertGreater(float(tar[:, 1].max()), tharbad_vessel.WATERLINE)
        self.assertGreater(float(np.ptp(tar[:, 2])), 5.5)
        canvas = points[np.linalg.norm(tones - tharbad_vessel.CANVAS, axis=1) < 0.04]
        self.assertGreater(float(canvas[:, 1].min()), 3.0)
        self.assertGreater(float(np.ptp(canvas[:, 0])), 1.8)
        self.assertLess(float(np.ptp(canvas[:, 1])), 0.4)
        self.assertLess(float(np.ptp(canvas[:, 2])), 0.4)

    def test_catalogue_and_provenance_match_model_geometry(self):
        relative = MODEL.relative_to(ROOT).as_posix()
        resource = f"res://{relative}"
        piece = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"][PIECE]
        self.assertEqual(piece["path"], resource)
        lo, hi = part_mesh.bounds(part_mesh.read(MODEL))
        np.testing.assert_allclose([piece["width"], piece["height"], piece["depth"]], hi - lo, atol=0.0001)
        models = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        self.assertEqual(models[resource], rivendell_landmarks.model_stand_in_row(MODEL, "ship"))
        provenance = json.loads((ROOT / "data/asset-provenance.json").read_text())["packs"]
        recorded = [item for item in provenance if item.get("imported") == relative]
        self.assertEqual(len(recorded), 1)
        self.assertTrue(recorded[0]["redistribution_allowed"])


if __name__ == "__main__":
    unittest.main()
