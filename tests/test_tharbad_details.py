from __future__ import annotations

import json
import struct
import tempfile
import unittest
from pathlib import Path

from bake.layout_py import overlay_check
from tools.house_lab import part_mesh, rivendell_landmarks, tharbad_details

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "tharbad_details"

PARTS = (
    ("tharbad_gloomy_window_lower", "gloomy-window-lower.glb", "wall", 1),
    ("tharbad_gloomy_window_upper", "gloomy-window-upper.glb", "wall", 1),
    ("tharbad_alley_west_gate", "alley-west-gate.glb", "wall", 2),
)


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class TharbadDetailsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for key, fname, _shape, _batch in PARTS}

    def _world_boxes(self, room_key: str, dims: list[float] | None = None) -> list[tuple[str, object, object]]:
        boxes = []
        size = [1.0, 1.0] if dims is None else dims
        for item in self.readings[room_key]["hand"]:
            boxes.extend(tharbad_details.wall_anchor_world_aabbs(item, size, self.bounds, self.rules_kinds, self.imported))
        return boxes

    def test_glbs_are_deterministic_watertight_single_node_with_zero_floor_clear(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            tharbad_details.generate(out_dir)
            for _key, fname, _shape, _batch in PARTS:
                path = ASSETS / fname
                self.assertEqual((out_dir / fname).read_bytes(), path.read_bytes(), fname)
                mesh = part_mesh.read(path)
                doc = _header(path)
                self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
                attrs = doc["meshes"][0]["primitives"][0]["attributes"]
                self.assertIn("TEXCOORD_0", attrs, fname)
                self.assertIn("COLOR_0", attrs, fname)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
                self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        for key, fname, shape, _batch in PARTS:
            path = ASSETS / fname
            res_path = f"res://assets/house_parts/tharbad_details/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/tharbad_details"]
        self.assertEqual(len(matching), 1)

    def test_11542_gloomy_windows_sit_under_feat692_roof_with_clear_street(self) -> None:
        key = "mume:2728974"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(self.layout[key]["doorway_kits"], {"south": "tharbad_town"})
        walks = _load("data/house_kit/roof_walks.json")["rooms"]
        self.assertEqual(walks["mume:159377"]["room"], "11582")
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
            own = self.rules_kinds[item["prop"]].get("pieces", [])
            for idx in range(len(item["pieces"])):
                if idx < len(own):
                    self.assertFalse(set(own[idx]) & set(rivendell_landmarks.EXACT_PIECE_KEYS))
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 4)
        lower = [b for b in boxes if b[0] == "tharbad_gloomy_window_lower"]
        upper = [b for b in boxes if b[0] == "tharbad_gloomy_window_upper"]
        self.assertEqual((len(lower), len(upper)), (2, 2))
        self.assertEqual(sorted(round(0.5 * (float(b[1][0]) + float(b[2][0])), 2) for b in lower), [-2.0, 2.0])
        self.assertEqual(sorted(round(0.5 * (float(b[1][0]) + float(b[2][0])), 2) for b in upper), [-2.0, 2.0])
        for _name, lo, hi in lower:
            self.assertGreaterEqual(float(lo[1]), 1.2)
            self.assertLessEqual(float(hi[1]), 4.15)
            self.assertLess(float(lo[2]), 8.0)
            self.assertGreater(float(hi[2]), 8.0)
        for _name, lo, hi in upper:
            self.assertGreater(float(lo[1]), 4.15)
            self.assertLess(float(hi[1]), 9.20)
            self.assertGreater(float(lo[0]), -7.0)
            self.assertLess(float(hi[0]), 7.0)
            self.assertGreater(float(lo[2]), 8.0)
            self.assertLess(float(lo[2]), 9.0)
            self.assertGreater(float(hi[2]), 9.0)
        for x in (-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5):
            for z in (-4.0, -2.0, 0.0, 2.0, 4.0):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))

    def test_11502_west_gate_ties_into_block_a_house_and_clears_alley(self) -> None:
        key = "mume:2264877"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        sides = _load("data/overlays/sides_hand.json")["lines"]
        self.assertIn("11502 west", sides["tharbad-house-fills-block-a"]["sides"])
        plots = _load("data/house_kit/street_plots.json")
        design = plots["mume:3061762"]["design"]
        self.assertEqual(design, "white_house")
        house = _load("data/house_kit/ring_houses.json")[design]
        shutters = [p for p in house["placements"] if p["key"].startswith("east/6-10/shutter-")]
        self.assertEqual(len(shutters), 2)
        shutter_end = 0.85 * max(abs(p["origin"][2]) + p["size"][0] / 2 for p in shutters)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 1)
        _name, lo, hi = boxes[0]
        self.assertLess(float(lo[0]), -9.20)
        self.assertGreater(float(hi[0]), -8.00)
        self.assertLess(float(hi[0]), -7.40)
        self.assertAlmostEqual(float(lo[1]), 0.0, places=4)
        self.assertLess(float(hi[1]), 4.15)
        mesh = part_mesh.read(ASSETS / "alley-west-gate.glb")
        pier_xs = []
        leaf_xs = []
        for surface in mesh:
            for tri in surface["triangles"]:
                pts = surface["vertices"][tri]
                if float(pts[:, 2].min()) < -0.50:
                    pier_xs.extend(float(v) for v in pts[:, 0])
                if 0.12 <= float(pts[:, 1].min()) < 3.11 and 0.15 < float(pts[:, 1].max()) <= 3.12 and abs(float(pts[:, 0].mean())) < 1.40:
                    leaf_xs.append(float(pts[:, 2].min()))
        self.assertTrue(pier_xs)
        self.assertGreater(min(abs(x) for x in pier_xs), max(1.42, shutter_end))
        self.assertTrue(leaf_xs)
        self.assertGreater(-8.0 + min(leaf_xs), -8.30)
        for x in (-4.5, -2.5, 0.0, 2.5, 4.5):
            for z in (-7.5, -4.0, 0.0, 4.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))


if __name__ == "__main__":
    unittest.main()
