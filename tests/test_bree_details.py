from __future__ import annotations

import json
import struct
import tempfile
import unittest
from pathlib import Path

from bake.layout_py import overlay_check
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "bree_details"

PARTS = (
    ("bree_westhill_arch_pier_west", "westhill-arch-pier-west.glb", "post", 2),
    ("bree_westhill_arch_pier_east", "westhill-arch-pier-east.glb", "post", 2),
    ("bree_westhill_arch_beam", "westhill-arch-beam.glb", "arch", 2),
    ("bree_stone_passage_east", "stone-passage-east.glb", "wall", 2),
    ("bree_stone_passage_west", "stone-passage-west.glb", "wall", 2),
    ("bree_pond_pier", "pond-pier.glb", "block", 2),
)


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class BreeDetailsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for key, fname, _shape, _batch in PARTS}

    def _world_boxes(
        self,
        room_key: str,
        dims: list[float] | None = None,
        room_scale: float | None = None,
    ) -> list[tuple[str, object, object]]:
        boxes = []
        size = [1.0, 1.0] if dims is None else dims
        for item in self.readings[room_key]["hand"]:
            boxes.extend(
                bree_details.room_item_world_aabbs(
                    item,
                    size,
                    self.bounds,
                    self.rules_kinds,
                    self.imported,
                    room_scale=room_scale,
                )
            )
        return boxes

    def test_glbs_are_deterministic_watertight_single_node_with_zero_floor_clear(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            bree_details.generate(out_dir)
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
            res_path = f"res://assets/house_parts/bree_details/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/bree_details"]
        self.assertEqual(len(matching), 1)

    def test_117667_westhill_wooden_archway_clears_road_and_all_exits(self) -> None:
        key = "mume:7258631"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 3)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        west_lo, west_hi = by_name["bree_westhill_arch_pier_west"]
        east_lo, east_hi = by_name["bree_westhill_arch_pier_east"]
        beam_lo, _beam_hi = by_name["bree_westhill_arch_beam"]
        self.assertGreaterEqual(float(east_lo[0]) - float(west_hi[0]), 4.10)
        self.assertGreaterEqual(float(beam_lo[1]), 3.20)
        self.assertGreater(float(beam_lo[1]), rivendell_landmarks.STAND_HIGH)
        self.assertGreaterEqual(float(west_hi[1]), float(beam_lo[1]))
        self.assertGreaterEqual(float(east_hi[1]), float(beam_lo[1]))
        self.assertGreater(float(west_lo[2]), 6.0)
        self.assertLess(float(east_hi[2]), 8.0)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for x in (-1.5, 0.0, 1.5):
            for z in (-7.5, -4.0, 0.0, 4.0, 7.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (-7.5, 0.0, -5.33)))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (7.5, 0.0, 0.0)))

    def test_117618_stone_passage_steps_down_east_to_west_and_clears_offset_north_way(self) -> None:
        key = "mume:11144691"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertNotIn("suppress", row)
        layout_row = self.layout[key]
        dims = layout_row["size"]["cells"]
        self.assertEqual(dims, [0.75, 1.0])
        room_scale = float(layout_row["scale"])
        self.assertEqual(room_scale, 1.0)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key, dims=dims, room_scale=room_scale)
        self.assertEqual(len(boxes), 2)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        east_lo, east_hi = by_name["bree_stone_passage_east"]
        west_lo, west_hi = by_name["bree_stone_passage_west"]
        self.assertGreater(float(east_hi[0]), 6.0)
        self.assertGreaterEqual(float(east_lo[0]), 1.60)
        self.assertGreater(float(east_hi[1]), 3.05)
        self.assertLess(float(west_lo[0]), -6.0)
        self.assertLessEqual(float(west_hi[0]), -1.60)
        self.assertGreaterEqual(float(west_hi[1]), 2.0)
        self.assertGreaterEqual(float(east_lo[0]) - float(west_hi[0]), 3.20)
        east_mesh = part_mesh.read(ASSETS / "stone-passage-east.glb")
        west_mesh = part_mesh.read(ASSETS / "stone-passage-west.glb")
        east_end_top = max(
            float(s["vertices"][:, 1][s["vertices"][:, 0] > 0.5].max())
            for s in east_mesh
            if (s["vertices"][:, 0] > 0.5).any()
        )
        west_end_top = max(
            float(s["vertices"][:, 1][s["vertices"][:, 0] < -1.2].max())
            for s in west_mesh
            if (s["vertices"][:, 0] < -1.2).any()
        )
        self.assertGreaterEqual(east_end_top, 3.30)
        self.assertLessEqual(west_end_top, 1.05)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for x in (-1.1, 0.0, 1.1):
            for z in (-7.5, -4.0, 0.0, 2.2, 4.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        for pt in ((3.8, 0.0, -7.5), (2.5, 0.0, -4.0), (1.0, 0.0, -1.5)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)

    def test_117730_pond_pier_juts_from_east_bank_clear_of_water_and_arrival(self) -> None:
        key = "mume:12254511"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["landing"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 1)
        _name, lo, hi = boxes[0]
        self.assertGreaterEqual(float(lo[0]), 0.60)
        self.assertLessEqual(float(lo[0]), 1.20)
        self.assertGreater(float(hi[0]), 5.90)
        mesh = part_mesh.read(ASSETS / "pond-pier.glb")
        deck_tops = []
        for s in mesh:
            for tri in s["triangles"]:
                pts = s["vertices"][tri]
                if (
                    float(pts[:, 0].max()) < 1.80
                    and 0.34 <= float(pts[:, 1].min()) <= 0.50
                    and 0.34 <= float(pts[:, 1].max()) <= 0.50
                ):
                    deck_tops.append(float(pts[:, 1].min()))
        self.assertTrue(deck_tops)
        self.assertGreaterEqual(min(deck_tops), 0.34)
        for x in (0.0, 1.5, 3.0, 4.5, 6.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, 0.0)), x)


if __name__ == "__main__":
    unittest.main()
