from __future__ import annotations

import hashlib
import json
import struct
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

from tools.house_lab import fornost_inlays, part_mesh
from tools.house_lab.inlay_stones import LIFT, sheet

ROOT = Path(__file__).resolve().parents[1]
RES = "res://assets/house_parts/fornost_inlays/"


def catalogued() -> dict[str, dict]:
    pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
    return {row["path"].removeprefix(RES).removesuffix(".glb"): row for row in pieces.values() if str(row.get("path", "")).startswith(RES)}


class FornostInlaysTest(unittest.TestCase):
    def test_every_floor_picture_is_catalogued_with_its_stand_in(self):
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        rows = catalogued()
        self.assertEqual(set(rows), {path.stem for path in fornost_inlays.OUT_DIR.glob("*.glb")})
        self.assertLessEqual(set(rows), set(fornost_inlays.PARTS))
        for name, row in rows.items():
            raw = (fornost_inlays.OUT_DIR / f"{name}.glb").read_bytes()
            self.assertEqual(raw, sheet(name, row["width"], row["depth"]), name)
            low, high = part_mesh.bounds(part_mesh.read(fornost_inlays.OUT_DIR / f"{name}.glb"))
            np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=name)
            kind, corner, size, digest = stand_ins[f"{RES}{name}.glb"]
            self.assertEqual((kind, digest), (row["stand_in"], hashlib.sha256(raw).hexdigest()[:16]), name)
            np.testing.assert_allclose([corner, size], [low, high - low], atol=0.001, err_msg=name)

    def test_a_floor_picture_is_one_flat_face_clear_of_the_floor(self):
        points = part_mesh.read(fornost_inlays.OUT_DIR / "ulmo-floor-mosaic.glb")[0]
        spots, faces = points["vertices"], points["triangles"]
        flat = [face for face in faces if np.ptp(spots[face][:, 1]) < 1e-6]
        self.assertEqual(len(flat), 2)
        for face in flat:
            a, b, c = spots[face]
            self.assertGreater(np.cross(b - a, c - a)[1], 0.0)
            self.assertAlmostEqual(float(a[1]), LIFT, places=6)
        self.assertGreaterEqual(LIFT, 0.022)

    def test_the_linked_pictures_lie_beside_the_model_and_lose_stones_at_the_edge(self):
        for name in catalogued():
            raw = (fornost_inlays.OUT_DIR / f"{name}.glb").read_bytes()
            doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
            for image in doc["images"]:
                self.assertTrue((fornost_inlays.OUT_DIR / image["uri"]).is_file(), image)
                self.assertTrue((fornost_inlays.OUT_DIR / f"{image['uri']}.import").is_file(), image)
            seen = np.asarray(Image.open(fornost_inlays.OUT_DIR / f"{name}.png").convert("RGBA"))[..., 3] > 127
            self.assertGreater(seen.mean(), 0.4, name)
            self.assertLess(seen.mean(), 1.0, name)


if __name__ == "__main__":
    unittest.main()
