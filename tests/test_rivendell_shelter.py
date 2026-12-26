from __future__ import annotations

import json
import math
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.house_lab import part_mesh, rivendell_landmarks, rivendell_shelter

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
ROOM_KEY = "mume:15829273"
CELL_UNITS = 16.0

PARTS = (
    ("rivendell_wayside_shelter_plinth", "wayside-shelter-plinth.glb", "block"),
    ("rivendell_wayside_shelter_back", "wayside-shelter-back.glb", "bench"),
    ("rivendell_wayside_shelter_col_outer_w", "wayside-shelter-col-outer-w.glb", "post"),
    ("rivendell_wayside_shelter_col_inner_w", "wayside-shelter-col-inner-w.glb", "post"),
    ("rivendell_wayside_shelter_col_inner_e", "wayside-shelter-col-inner-e.glb", "post"),
    ("rivendell_wayside_shelter_col_outer_e", "wayside-shelter-col-outer-e.glb", "post"),
    ("rivendell_wayside_shelter_roof", "wayside-shelter-roof.glb", "house"),
)
PIECE_KEYS = [row[0] for row in PARTS]


def _room_text(file_rel: str, room_key: str) -> str:
    text = (ROOT / file_rel).read_text(encoding="utf-8")
    for block in text.split("\nroom "):
        first = block.splitlines()[0].strip() if block.splitlines() else ""
        if first == room_key or first == f"room {room_key}":
            lines = [line[1:] for line in block.splitlines() if line.startswith("|")]
            return " ".join(part.strip() for part in lines if part.strip())
    raise AssertionError(f"missing {room_key} in {file_rel}")


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _piece_bounds() -> dict[str, tuple[np.ndarray, np.ndarray]]:
    return {key: part_mesh.bounds(part_mesh.read(LANDMARKS / fname)) for key, fname, _shape in PARTS}


class RivendellShelterTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_shelter.generate(out_dir)
            for _key, fname, _shape in PARTS:
                self.assertEqual((out_dir / fname).read_bytes(), (LANDMARKS / fname).read_bytes(), fname)

    def test_meshes_are_closed_single_node_with_zero_floor_clear_and_high_roof(self) -> None:
        total_tris = 0
        for _key, fname, _shape in PARTS:
            path = LANDMARKS / fname
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
            self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
            total_tris += part_mesh.triangles(mesh)
        self.assertGreaterEqual(total_tris, 500)
        self.assertLessEqual(total_tris, 8000)

        p_lo, p_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "wayside-shelter-plinth.glb"))
        self.assertAlmostEqual(float(p_lo[1]), 0.0, places=4)
        self.assertLess(float(p_hi[1]) * math.sqrt(0.5), rivendell_landmarks.STAND_LOW)

        r_lo, _r_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "wayside-shelter-roof.glb"))
        self.assertGreater(float(r_lo[1]) * math.sqrt(0.5), rivendell_landmarks.STAND_HIGH)

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, fname, shape in PARTS:
            path = LANDMARKS / fname
            res_path = f"res://assets/house_parts/rivendell_landmarks/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = pieces[key]
            self.assertEqual(row["path"], res_path)
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        self.assertNotIn("rivendell_wayside_shelter", pieces)
        self.assertFalse((LANDMARKS / "wayside-shelter.glb").exists())
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        matching = [p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]
        self.assertEqual(len(matching), 1)
        self.assertIn("glb", matching[0]["imported_formats"])

    def test_placement_is_valid_stand_clear_and_clear_of_road_and_doors(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        entry = readings[ROOM_KEY]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertEqual(len(entry["hand"]), 1)
        item = entry["hand"][0]
        self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertEqual(item["prop"], "wall_relief")
        self.assertEqual(item["pieces"], PIECE_KEYS)
        self.assertEqual(item["facing"], 180.0)
        self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported), [1.0] * len(PIECE_KEYS))
        quote = re.search(r'the words: "(.+)"$', item["evidence"])
        self.assertIsNotNone(quote)
        self.assertIn(quote.group(1), _room_text("data/map/rooms/101.txt", ROOM_KEY))

        dims = layout[ROOM_KEY]["size"]["cells"]
        half_w = 0.5 * float(dims[0]) * CELL_UNITS
        half_n = 0.5 * float(dims[1]) * CELL_UNITS
        boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, _piece_bounds(), rules_kinds, imported)
        self.assertEqual(len(boxes), len(PARTS))
        for _name, wmin, wmax in boxes:
            self.assertGreaterEqual(float(wmin[0]), -half_w)
            self.assertLessEqual(float(wmax[0]), half_w)
            self.assertGreaterEqual(float(-wmax[2]), -half_n)
            self.assertLessEqual(float(-wmin[2]), half_n)
            self.assertTrue(float(-wmax[2]) > 1.80 or float(-wmin[2]) < -1.80)
            self.assertLess(float(-wmin[2]), 3.40)
            self.assertTrue(float(wmin[0]) > 2.20 or float(wmax[0]) < -2.20)

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for east in np.linspace(-7.0, 7.0, 15):
            for north in (-1.8, 0.0, 1.8):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (float(east), 0.0, -north)), (east, north))
        for north in np.linspace(-3.5, 3.5, 15):
            for east in (-2.2, 0.0, 2.2):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (east, 0.0, -float(north))), (east, north))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (5.0, 0.0, -2.25)))
        self.assertFalse(rivendell_landmarks.stand_clear_is_free(boxes, (5.0, 0.0, -2.85)))
        room_scale = math.sqrt(float(dims[0]) * float(dims[1]))
        for cx in rivendell_shelter.FRONT_COLS:
            self.assertFalse(
                rivendell_landmarks.stand_clear_is_free(boxes, (5.0 + cx * room_scale, 0.0, -(2.6 - rivendell_shelter.FRONT_Z * room_scale))),
                cx,
            )


if __name__ == "__main__":
    unittest.main()
