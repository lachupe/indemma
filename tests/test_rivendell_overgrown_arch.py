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
from tools.house_lab import part_mesh, rivendell_landmarks, rivendell_overgrown_arch

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
ROOM_KEY = "mume:4790553"
CELL_UNITS = 16.0

ARCH_PARTS = (
    ("rivendell_overgrown_arch_pier_west", "overgrown-arch-pier-west.glb", "post"),
    ("rivendell_overgrown_arch_pier_east", "overgrown-arch-pier-east.glb", "post"),
    ("rivendell_overgrown_arch_span", "overgrown-arch-span.glb", "arch"),
)
ARCH_KEYS = [row[0] for row in ARCH_PARTS]
BAN_ENTRY = ("rivendell_overgrown_banister", "overgrown-banister.glb", "fence")
ALL_PARTS = (*ARCH_PARTS, BAN_ENTRY)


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
    return {key: part_mesh.bounds(part_mesh.read(LANDMARKS / fname)) for key, fname, _shape in ALL_PARTS}


class RivendellOvergrownArchTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_overgrown_arch.generate(out_dir)
            for _key, fname, _shape in ALL_PARTS:
                self.assertEqual((out_dir / fname).read_bytes(), (LANDMARKS / fname).read_bytes(), fname)

    def test_meshes_are_closed_single_node_with_zero_floor_clear_and_high_span(self) -> None:
        for _key, fname, _shape in ALL_PARTS:
            path = LANDMARKS / fname
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
            self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)

        for fname in ("overgrown-arch-pier-west.glb", "overgrown-arch-pier-east.glb", "overgrown-banister.glb"):
            lo, _hi = part_mesh.bounds(part_mesh.read(LANDMARKS / fname))
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

        s_lo, _s_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "overgrown-arch-span.glb"))
        self.assertGreater(float(s_lo[1]) * math.sqrt(0.5), rivendell_landmarks.STAND_HIGH)

    def test_catalogue_stand_ins_and_provenance_match(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, fname, shape in ALL_PARTS:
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
        self.assertNotIn("rivendell_overgrown_arch_bay", pieces)
        self.assertFalse((LANDMARKS / "overgrown-arch-bay.glb").exists())
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        self.assertEqual(len([p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]), 1)

    def test_room_105220_preserves_materials_roof_and_stand_clear(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        roofs = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        entry = readings[ROOM_KEY]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertIn("materials", entry)
        items = entry["hand"]
        self.assertEqual(len(items), 6)

        room_text = _room_text("data/map/rooms/105.txt", ROOM_KEY)
        dims = layout[ROOM_KEY]["size"]["cells"]
        room_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1])))
        gable_min = min(
            float(p["origin"][1]) - 0.5 * float(p["size"][1])
            for p in roofs["105220"]["placements"]
            if p["part"] == "gable"
        )
        roof_limit = gable_min * room_scale
        pbounds = _piece_bounds()

        all_boxes = []
        for item in items:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
            self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported), [1.0] * len(item["pieces"]))
            quote = re.search(r'the words: "(.+)"$', item["evidence"])
            self.assertIsNotNone(quote)
            self.assertIn(quote.group(1), room_text)
            boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, pbounds, rules_kinds, imported)
            for _name, wmin, wmax in boxes:
                self.assertGreaterEqual(float(wmin[0]), -7.50)
                self.assertLessEqual(float(wmax[0]), 7.50)
                self.assertGreaterEqual(float(-wmax[2]), -3.50)
                self.assertLessEqual(float(-wmin[2]), 3.50)
                self.assertLess(float(wmax[1]), roof_limit)
            all_boxes.extend(boxes)

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (0.0, 0.0, 0.0)))
        for east in np.linspace(-6.5, 6.5, 27):
            for north in (-1.6, -0.8, 0.0, 0.8, 1.6):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (float(east), 0.0, -north)), (east, north))
        for east in (-4.6, 4.6):
            for north in (-2.5, 2.5):
                self.assertFalse(rivendell_landmarks.stand_clear_is_free(all_boxes, (east, 0.0, -north)), (east, north))
        for east in (-4.6, 4.6):
            for north in (-3.0, 3.0):
                self.assertFalse(rivendell_landmarks.stand_clear_is_free(all_boxes, (east, 0.0, -north)), (east, north))


if __name__ == "__main__":
    unittest.main()
