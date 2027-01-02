from __future__ import annotations

import hashlib
import json
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.house_lab import city_crowns, fornost_baths, part_mesh

ROOT = Path(__file__).resolve().parents[1]
RES = "res://assets/house_parts/fornost_baths/"
IN_THE_POOL = "mume:10342579"


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class FornostBathsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rows = {key: row for key, row in _load("data/props/imported_pieces.json")["pieces"].items() if str(row.get("path", "")).startswith(RES)}

    def test_the_basin_is_built_as_shipped_and_catalogued_with_its_stand_in(self):
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        self.assertEqual({row["path"].removeprefix(RES).removesuffix(".glb") for row in self.rows.values()}, set(fornost_baths.PARTS))
        for key, row in self.rows.items():
            path = ROOT / row["path"].removeprefix("res://")
            raw = path.read_bytes()
            self.assertEqual(raw, fornost_baths.build(path.stem), key)
            low, high = part_mesh.bounds(part_mesh.read(path))
            np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=key)
            self.assertEqual(stand_ins[row["path"]][3], hashlib.sha256(raw).hexdigest()[:16], key)
            self.assertEqual(row["water"]["pools"], [[fornost_baths.LEVEL, fornost_baths.WATER]], key)

    def test_the_pool_is_roofed_and_its_basin_stands_within_the_walls_at_its_own_size(self):
        room = _load("data/overlays/readings.json")["rooms"][IN_THE_POOL]
        self.assertEqual(overlay_check.patch_error(room), "")
        self.assertEqual(room["environment"], "interior")
        (basin,) = room["hand"]
        self.assertEqual(overlay_check.exact_hand_error(basin), "")
        row = self.rows[basin["pieces"][0]]
        self.assertAlmostEqual(basin["height"], row["height"], places=3)
        for at, size in zip(basin["at"], (row["width"], row["depth"]), strict=True):
            self.assertLess(abs(at) + size / 2, 7.6)

    def test_a_low_hall_is_roofed_over_all_of_it_whatever_stands_above(self):
        floor = [0, 0, 0, 0, "", "", "", "", "roofed"]
        placed = {"front": (0, 0, 1, 1, 0), "hall": (0, 1, 1, 1, 0), "beside": (1, 1, 1, 1, 0), "bedroom": (0.5, 1, 0.5, 1, 1)}
        rooms = {key: [*row, *floor[5:]] for key, row in placed.items()}
        like = {"shape": "box", "role": "roof", "layer": "roof", "origin": [0, 4.6, 0], "size": [1.0, 1.5, 16.0]}
        rows = city_crowns._low_hall("front", "hall", rooms, [{**like, "part": "roof_plane"}, {**like, "part": "roof_parapet"}])
        low = {row["key"].rpartition("/")[2]: row for row in rows}
        self.assertEqual(sorted(low), ["parapet-north", "parapet-west", "slab"])
        slab = low["slab"]
        self.assertEqual([slab["origin"][0], slab["origin"][2], slab["size"][0], slab["size"][2]], [0.0, -16.0, 16.0, 16.0])
        self.assertLess(slab["origin"][1] + slab["size"][1] / 2, 0.0)

    def test_the_pool_hall_keeps_its_low_roof_under_the_floor_of_the_room_above(self):
        doc = _load("data/house_kit/fornost_crowns.json")
        crown = doc["crowns"]["3914"]
        self.assertEqual(crown["rooms"], ["3914", "3915"])
        self.assertNotIn("3915", doc["crowns"])
        low = {p["key"].rpartition("/")[2]: p for p in crown["placements"] if p["key"].startswith("roof/low-hall/")}
        slab = low.pop("slab")
        self.assertLess(slab["origin"][1] + slab["size"][1] / 2, 0.0)
        self.assertTrue(low)
        for rim in low.values():
            self.assertGreater(rim["origin"][1] + rim["size"][1] / 2, slab["origin"][1] + 1)


if __name__ == "__main__":
    unittest.main()
