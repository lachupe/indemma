from __future__ import annotations

import hashlib
import json
import struct
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

from bake.layout_py import overlay_check
from tools.house_lab import fornost_laundry, part_mesh

ROOT = Path(__file__).resolve().parents[1]
RES = "res://assets/house_parts/fornost_laundry/"
STREET = "mume:10609179"
HEAD_ROOM = 2.4


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class FornostLaundryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rows = {key: row for key, row in _load("data/props/imported_pieces.json")["pieces"].items() if str(row.get("path", "")).startswith(RES)}
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.street = _load("data/overlays/readings.json")["rooms"][STREET]

    def test_every_line_is_built_as_shipped_and_catalogued_with_its_stand_in(self):
        self.assertEqual({row["path"].removeprefix(RES).removesuffix(".glb") for row in self.rows.values()}, set(fornost_laundry.PARTS))
        for key, row in self.rows.items():
            path = ROOT / row["path"].removeprefix("res://")
            raw = path.read_bytes()
            self.assertEqual(raw, fornost_laundry.build(path.stem), key)
            low, high = part_mesh.bounds(part_mesh.read(path))
            np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=key)
            kind, corner, size, digest = self.stand_ins[row["path"]]
            self.assertEqual((kind, digest), (row["stand_in"], hashlib.sha256(raw).hexdigest()[:16]), key)
            np.testing.assert_allclose([corner, size], [low, high - low], atol=0.001, err_msg=key)
            self.assertAlmostEqual(float(low[1]), 0.0, places=5)

    def test_the_cloths_are_cut_out_of_one_linked_picture_pair(self):
        for row in self.rows.values():
            raw = (ROOT / row["path"].removeprefix("res://")).read_bytes()
            doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
            self.assertEqual({image["uri"] for image in doc["images"]}, set(fornost_laundry.PICTURES))
        for name in fornost_laundry.PICTURES:
            self.assertTrue((fornost_laundry.OUT_DIR / f"{name}.import").is_file(), name)
        seen = np.asarray(Image.open(fornost_laundry.OUT_DIR / fornost_laundry.PICTURES[0]).convert("RGBA"))[..., 3] > 127
        x0, y0, x1, y1 = fornost_laundry.CELLS["shirt"]
        self.assertGreater(seen[y0:y1, x0:x1].mean(), 0.3)
        self.assertLess(seen[y0:y1, x0:x1].mean(), 0.7)

    def test_the_washing_hangs_over_heads_and_its_ropes_reach_the_house_fronts(self):
        self.assertEqual(overlay_check.patch_error(self.street), "")
        self.assertIn("clothesline", self.street["suppress"])
        over = 0
        for item in self.street["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            made = self.rows[item["pieces"][0]]
            self.assertAlmostEqual(item["height"], made["height"], places=3)
            self.assertGreaterEqual(item["up"], HEAD_ROOM)
            if item["side"] == "west":
                over += 1
                self.assertEqual(item["facing"] % 180, 0, "a rope over the road runs along the wall line it is measured from")
                self.assertGreaterEqual(made["width"], 15.4)
                self.assertLessEqual(made["width"], 16.1)
        self.assertGreaterEqual(over, 2)


if __name__ == "__main__":
    unittest.main()
