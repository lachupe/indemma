from __future__ import annotations

import hashlib
import json
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.house_lab import fornost_gatehouse, part_mesh

ROOT = Path(__file__).resolve().parents[1]
RES = "res://assets/house_parts/fornost_gatehouse/"
ABOVE_THE_GATE = "mume:4294321"


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class FornostGatehouseTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rows = {key: row for key, row in _load("data/props/imported_pieces.json")["pieces"].items() if str(row.get("path", "")).startswith(RES)}
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.room = _load("data/overlays/readings.json")["rooms"][ABOVE_THE_GATE]
        cls.hand = {item["pieces"][0]: item for item in cls.room["hand"]}

    def test_every_piece_is_built_as_shipped_and_catalogued_with_its_stand_in(self):
        self.assertEqual({row["path"].removeprefix(RES).removesuffix(".glb") for row in self.rows.values()}, {*fornost_gatehouse.PARTS, fornost_gatehouse.GLIMPSE})
        for key, row in self.rows.items():
            path = ROOT / row["path"].removeprefix("res://")
            raw = path.read_bytes()
            self.assertEqual(raw, fornost_gatehouse.build(path.stem), key)
            low, high = part_mesh.bounds(part_mesh.read(path))
            np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=key)
            kind, corner, size, digest = self.stand_ins[row["path"]]
            self.assertEqual((kind, digest), (row["stand_in"], hashlib.sha256(raw).hexdigest()[:16]), key)
            np.testing.assert_allclose([corner, size], [low, high - low], atol=0.001, err_msg=key)
            self.assertAlmostEqual(float(low[1]), 0.0, places=5)

    def test_one_pot_hangs_on_its_axis_and_the_rule_adds_no_second(self):
        self.assertEqual(overlay_check.patch_error(self.room), "")
        self.assertIn("cauldron", self.room["suppress"])
        pot = self.hand["fornost_oil_pot"]
        self.assertEqual(overlay_check.exact_hand_error(pot), "")
        self.assertAlmostEqual(pot["height"], self.rows["fornost_oil_pot"]["height"], places=3)

    def test_the_passage_below_shows_through_the_bars_under_the_lip_of_the_pot(self):
        bars, below, pot = (self.hand[name] for name in ("fornost_barred_opening", "fornost_passage_below", "fornost_oil_pot"))
        for item in (bars, below):
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual((item["at"], item["facing"]), (bars["at"], pot["facing"]))
        self.assertLess(below["height"], fornost_gatehouse.BARS_AT - 0.03)
        for name in (fornost_gatehouse.GLIMPSE, f"{fornost_gatehouse.GLIMPSE}-normal"):
            self.assertTrue((fornost_gatehouse.OUT_DIR / f"{name}.png.import").is_file(), name)
        wide, deep = fornost_gatehouse.HOLE
        points = np.concatenate([part["vertices"] for part in part_mesh.read(fornost_gatehouse.OUT_DIR / "oil-pot-on-its-axis.glb")])
        rim = points[(abs(points[:, 0]) < 0.05) & (points[:, 1] > 1.0)]
        lip = pot["at"][1] - float(rim[:, 2].max())
        self.assertLess(abs(lip - bars["at"][1]), deep / 2)
        frame = points[points[:, 1] < 0.17]
        self.assertGreaterEqual(pot["at"][1] - float(frame[:, 2].max()), bars["at"][1] + self.rows["fornost_barred_opening"]["depth"] / 2)


if __name__ == "__main__":
    unittest.main()
