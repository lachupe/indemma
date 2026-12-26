from __future__ import annotations

import json
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.house_lab import part_mesh, rivendell_landmarks, rivendell_northern_open

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
CELL_UNITS = 16.0

PAV_PARTS = (
    ("rivendell_white_pavilion_platform", "white-pavilion-platform.glb", "block"),
    ("rivendell_white_pavilion_corner_ne", "white-pavilion-corner-ne.glb", "post"),
    ("rivendell_white_pavilion_corner_nw", "white-pavilion-corner-nw.glb", "post"),
    ("rivendell_white_pavilion_corner_se", "white-pavilion-corner-se.glb", "post"),
    ("rivendell_white_pavilion_corner_sw", "white-pavilion-corner-sw.glb", "post"),
    ("rivendell_white_pavilion_roof", "white-pavilion-roof.glb", "house"),
)
PAV_KEYS = [row[0] for row in PAV_PARTS]
OTHER_PARTS = (
    ("rivendell_marble_harp", "marble-harp.glb", "post"),
    ("rivendell_bridge_hedge", "bridge-hedge.glb", "bush"),
)
BAN_ENTRY = ("rivendell_overgrown_banister", "overgrown-banister.glb", "fence")
GENERATED_PARTS = (*PAV_PARTS, *OTHER_PARTS)
ALL_PARTS = (*GENERATED_PARTS, BAN_ENTRY)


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


class RivendellNorthernOpenTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_northern_open.generate(out_dir)
            for _key, fname, _shape in GENERATED_PARTS:
                self.assertEqual((out_dir / fname).read_bytes(), (LANDMARKS / fname).read_bytes(), fname)

    def test_meshes_are_closed_single_node_with_zero_floor_clear_and_pavilion_bands(self) -> None:
        for _key, fname, _shape in GENERATED_PARTS:
            path = LANDMARKS / fname
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
            self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)

        plat_lo, plat_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "white-pavilion-platform.glb"))
        self.assertAlmostEqual(float(plat_lo[1]), 0.0, places=4)
        self.assertLess(float(plat_hi[1]), rivendell_landmarks.STAND_LOW)

        roof_lo, _roof_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "white-pavilion-roof.glb"))
        self.assertGreater(float(roof_lo[1]), rivendell_landmarks.STAND_HIGH)

        for fname in ("marble-harp.glb", "bridge-hedge.glb"):
            lo, _hi = part_mesh.bounds(part_mesh.read(LANDMARKS / fname))
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

    def test_catalogue_stand_ins_and_provenance_match(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, fname, shape in GENERATED_PARTS:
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
        self.assertNotIn("rivendell_white_pavilion", pieces)
        self.assertFalse((LANDMARKS / "white-pavilion.glb").exists())
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        self.assertEqual(len([p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]), 1)

    def test_side_kinds_respect_real_exits_and_closed_neighbours(self) -> None:
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual(set(layout["mume:8138978"]["side_kinds"]), {"south"})
        self.assertEqual(set(layout["mume:9878712"]["side_kinds"]), {"south", "east"})
        self.assertNotIn("north", layout["mume:9878712"]["side_kinds"])
        self.assertEqual(set(layout["mume:1211593"]["side_kinds"]), {"west", "north", "south"})
        self.assertEqual(set(layout["mume:243347"]["side_kinds"]), {"east", "south"})
        self.assertNotIn("north", layout["mume:243347"]["side_kinds"])

    def test_placements_fit_scaled_bounds_and_stand_clear(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        pbounds = _piece_bounds()

        specs = (
            ("mume:8138978", [1.0, 1.0], 1, ("look_sky", "materials")),
            ("mume:9878712", layout["mume:9878712"]["size"]["cells"], 2, ("look_sky",)),
            ("mume:1211593", layout["mume:1211593"]["size"]["cells"], 1, ("add", "look_sky", "curated", "note")),
            ("mume:243347", layout["mume:243347"]["size"]["cells"], 4, ("add", "look_sky", "curated", "note")),
        )
        bridge_walk = imported["br1219_elven_ornate"]["walk"]
        level_min, level_max = float(bridge_walk["level"][0]), float(bridge_walk["level"][1])
        walk_half = 0.5 * float(bridge_walk["width"])
        way_shapes = json.loads((ROOT / "data/props/way_shapes.json").read_text(encoding="utf-8"))
        deck_width = float(way_shapes["deck_width"]) if "deck_width" in way_shapes else float(
            next(v["deck_width"] for v in way_shapes.values() if isinstance(v, dict) and "deck_width" in v)
        )
        for room_key, dims, count, required in specs:
            entry = readings[room_key]
            self.assertEqual(overlay_check.patch_error(entry), "", room_key)
            for field in required:
                self.assertIn(field, entry, (room_key, field))
            items = entry["hand"]
            self.assertEqual(len(items), count, room_key)
            room_text = _room_text("data/map/rooms/105.txt", room_key)
            half_w = 0.5 * float(dims[0]) * CELL_UNITS
            half_n = 0.5 * float(dims[1]) * CELL_UNITS
            room_boxes = []
            for item in items:
                self.assertEqual(overlay_check.exact_hand_error(item), "", room_key)
                scales = rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported)
                if len(item["pieces"]) > 1:
                    self.assertEqual(scales, [1.0] * len(item["pieces"]), room_key)
                else:
                    name = item["pieces"][0]
                    lo, hi = pbounds[name]
                    native_h = float(hi[1] - lo[1])
                    holder_scale = float(item["height"]) / (native_h * scales[0])
                    self.assertAlmostEqual(scales[0] * holder_scale, 1.0, places=4, msg=room_key)
                quote = re.search(r'the words: "(.+)"$', item["evidence"])
                self.assertIsNotNone(quote, room_key)
                self.assertIn(quote.group(1), room_text, room_key)
                boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, pbounds, rules_kinds, imported)
                for _name, wmin, wmax in boxes:
                    self.assertGreaterEqual(float(wmin[0]), -half_w, room_key)
                    self.assertLessEqual(float(wmax[0]), half_w, room_key)
                    self.assertGreaterEqual(float(-wmax[2]), -half_n, room_key)
                    self.assertLessEqual(float(-wmin[2]), half_n, room_key)
                    if room_key == "mume:1211593":
                        self.assertGreaterEqual(float(wmin[0]) / float(dims[0]), level_min)
                        self.assertLessEqual(float(wmax[0]) / float(dims[0]), level_max)
                        self.assertGreaterEqual(float(-wmax[2]) / float(dims[1]), -walk_half)
                        self.assertLessEqual(float(-wmin[2]) / float(dims[1]), walk_half)
                    if room_key == "mume:243347":
                        room_scale = (float(dims[0]) * float(dims[1])) ** 0.5
                        deck_half_x = 8.0 * float(dims[0])
                        deck_half_z = 0.5 * deck_width * room_scale
                        self.assertGreaterEqual(float(wmin[0]), -deck_half_x)
                        self.assertLessEqual(float(wmax[0]), deck_half_x)
                        self.assertGreaterEqual(float(wmin[2]), -deck_half_z)
                        self.assertLessEqual(float(wmax[2]), deck_half_z)
                    if room_key == "mume:9878712":
                        self.assertTrue(float(wmax[0]) < -1.60 or float(wmin[0]) > 1.60)
                        self.assertTrue(float(-wmin[2]) < -1.80 or float(-wmax[2]) > 1.80)
                room_boxes.extend(boxes)

            self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (0.0, 0.0, 0.0)), room_key)
            if room_key == "mume:8138978":
                self.assertEqual(entry["look_sky"], "open")
                self.assertEqual(items[0]["prop"], "wall_relief")
                self.assertEqual(items[0]["pieces"], PAV_KEYS)
                for x in np.linspace(-2.2, 2.2, 9):
                    for z in np.linspace(-2.2, 2.2, 9):
                        self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (float(x), 0.0, float(z))), (x, z))
                for d in np.linspace(-7.0, 7.0, 29):
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (float(d), 0.0, 0.0)), ("ew", d))
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (0.0, 0.0, float(d))), ("ns", d))
                for sx in (-3.1, 3.1):
                    for sz in (-3.1, 3.1):
                        self.assertFalse(rivendell_landmarks.stand_clear_is_free(room_boxes, (sx, 0.0, sz)), (sx, sz))
            elif room_key == "mume:9878712":
                for east in np.linspace(-1.5, 1.5, 7):
                    for north in (-3.0, 0.0, 3.0):
                        self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (float(east), 0.0, -north)))
                for east in (-2.5, 2.5):
                    self.assertFalse(rivendell_landmarks.stand_clear_is_free(room_boxes, (east, 0.0, 3.1)))
            elif room_key == "mume:1211593":
                for east in np.linspace(-3.8, 3.8, 17):
                    for north in (-0.60, 0.0, 0.08):
                        self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (float(east), 0.0, -north)), (east, north))
                self.assertFalse(rivendell_landmarks.stand_clear_is_free(room_boxes, (0.75, 0.0, -0.52)))
            elif room_key == "mume:243347":
                north_count = sum(1 for item in items if float(item["at"][1]) > 0.0)
                south_count = sum(1 for item in items if float(item["at"][1]) < 0.0)
                self.assertEqual((north_count, south_count), (2, 2))
                for east in np.linspace(-3.8, 3.8, 17):
                    for north in (-1.85, 0.0, 1.85):
                        self.assertTrue(rivendell_landmarks.stand_clear_is_free(room_boxes, (float(east), 0.0, -north)), (east, north))
                for east in (-2.1, 2.1):
                    for north in (-2.58, 2.58):
                        self.assertFalse(rivendell_landmarks.stand_clear_is_free(room_boxes, (east, 0.0, -north)), (east, north))


if __name__ == "__main__":
    unittest.main()
