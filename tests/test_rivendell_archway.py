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
from tools.house_lab import part_mesh, rivendell_archway, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
ROOM_KEY = "mume:5247016"
CELL_UNITS = 16.0

PARTS = (
    ("rivendell_carved_archway_pier_west", "carved-archway-pier-west.glb", "post"),
    ("rivendell_carved_archway_pier_east", "carved-archway-pier-east.glb", "post"),
    ("rivendell_carved_archway_span", "carved-archway-span.glb", "arch"),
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


def _world_points(pts: np.ndarray, lo_y: float, hi_y: float, item: dict, dims: list[float]) -> np.ndarray:
    yaw = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(yaw), math.sin(yaw)
    scale = float(item["height"]) / float(hi_y - lo_y)
    tx = float(item["at"][0]) * float(dims[0])
    tn = float(item["at"][1]) * float(dims[1])
    rx = (c * pts[:, 0] + s * pts[:, 2]) * scale
    rz = (-s * pts[:, 0] + c * pts[:, 2]) * scale
    return np.column_stack((tx + rx, (pts[:, 1] - lo_y) * scale, tn - rz))


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _ramp_height(world_north: float, room_centre_cell_y: float, ramp: list[list[float]]) -> float:
    cell_y = room_centre_cell_y + world_north / CELL_UNITS
    if cell_y <= float(ramp[0][0]):
        return float(ramp[0][1])
    for i in range(len(ramp) - 1):
        y0, h0 = float(ramp[i][0]), float(ramp[i][1])
        y1, h1 = float(ramp[i + 1][0]), float(ramp[i + 1][1])
        if cell_y <= y1:
            t = (cell_y - y0) / max(y1 - y0, 1e-9)
            return h0 + (h1 - h0) * t
    return float(ramp[-1][1])


def _piece_bounds() -> dict[str, tuple[np.ndarray, np.ndarray]]:
    return {key: part_mesh.bounds(part_mesh.read(LANDMARKS / fname)) for key, fname, _shape in PARTS}


class RivendellArchwayTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_archway.generate(out_dir)
            for _key, fname, _shape in PARTS:
                self.assertEqual((out_dir / fname).read_bytes(), (LANDMARKS / fname).read_bytes(), fname)

    def test_meshes_are_closed_single_node_with_zero_floor_clear_and_high_span(self) -> None:
        total_tris = 0
        for _key, fname, _shape in PARTS:
            path = LANDMARKS / fname
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
            self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
            total_tris += part_mesh.triangles(mesh)
        self.assertGreaterEqual(total_tris, 1000)
        self.assertLessEqual(total_tris, 10000)

        s_lo, s_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "carved-archway-span.glb"))
        self.assertGreater(float(s_lo[1]), rivendell_landmarks.STAND_HIGH)
        self.assertAlmostEqual(float(s_hi[1]), 6.20, places=3)

        for fname in ("carved-archway-pier-west.glb", "carved-archway-pier-east.glb"):
            lo, _hi = part_mesh.bounds(part_mesh.read(LANDMARKS / fname))
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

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
        self.assertNotIn("rivendell_carved_archway", pieces)
        self.assertFalse((LANDMARKS / "carved-archway.glb").exists())
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        matching = [p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]
        self.assertEqual(len(matching), 1)
        self.assertIn("glb", matching[0]["imported_formats"])

    def test_bays_curve_east_and_south_clear_for_stand_clear_and_ramp(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout_doc = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        room_layout = layout_doc["rooms"][ROOM_KEY]
        entry = readings[ROOM_KEY]
        self.assertEqual(overlay_check.patch_error(entry), "")
        items = entry["hand"]
        self.assertEqual(len(items), 5)
        room_text = _room_text("data/map/rooms/105.txt", ROOM_KEY)
        dims = room_layout["size"]["cells"]
        half_w = 0.5 * float(dims[0]) * CELL_UNITS
        half_n = 0.5 * float(dims[1]) * CELL_UNITS
        centre_cell_y = float(room_layout["local"]["at"][1])
        ramp = layout_doc["spaces"]["space:rivendell-2"]["hillside"]["ramps"][ROOM_KEY]
        pbounds = _piece_bounds()
        pier_meshes = [
            np.concatenate([s["vertices"] for s in part_mesh.read(LANDMARKS / fname)])
            for fname in ("carved-archway-pier-west.glb", "carved-archway-pier-east.glb")
        ]

        all_boxes = []
        centres = []
        for item in items:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
            self.assertEqual(item["pieces"], PIECE_KEYS)
            self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported), [1.0] * len(PIECE_KEYS))
            quote = re.search(r'the words: "(.+)"$', item["evidence"])
            self.assertIsNotNone(quote)
            self.assertIn(quote.group(1), room_text)
            tx = float(item["at"][0]) * float(dims[0])
            tn = float(item["at"][1]) * float(dims[1])
            holder_y = _ramp_height(tn, centre_cell_y, ramp)
            boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, pbounds, rules_kinds, imported, holder_y=holder_y)
            self.assertEqual(len(boxes), len(PARTS))
            for _name, wmin, wmax in boxes:
                self.assertGreaterEqual(float(wmin[0]), -7.30)
                self.assertLessEqual(float(wmax[0]), 7.30)
                self.assertGreaterEqual(float(wmin[0]), -half_w)
                self.assertLessEqual(float(wmax[0]), half_w)
                self.assertGreaterEqual(float(-wmax[2]), -39.30)
                self.assertLessEqual(float(-wmin[2]), 39.30)
                self.assertGreaterEqual(float(-wmax[2]), -half_n)
                self.assertLessEqual(float(-wmin[2]), half_n)
                self.assertTrue(float(-wmin[2]) <= -10.0 or float(-wmax[2]) >= 10.0)
            all_boxes.extend(boxes)
            centres.append((tx, tn))

            yaw = math.radians(180.0 - float(item["facing"]))
            c, s = math.cos(yaw), math.sin(yaw)
            for px in (-4.1, 4.1):
                wx = tx + c * px + s * rivendell_archway.Z_SHIFT
                wz = -tn - s * px + c * rivendell_archway.Z_SHIFT
                self.assertFalse(
                    rivendell_landmarks.stand_clear_is_free(boxes, (wx, _ramp_height(-wz, centre_cell_y, ramp), wz)),
                    (tx, tn, px),
                )

            for pier_pts in pier_meshes:
                base_pts = pier_pts[pier_pts[:, 1] <= 0.01]
                self.assertGreaterEqual(len(base_pts), 4)
                wpts = _world_points(base_pts, 0.0, 6.2, item, dims)
                for row in wpts:
                    ground_y = _ramp_height(float(row[2]), centre_cell_y, ramp)
                    gap = holder_y - ground_y
                    self.assertLessEqual(gap, 0.0, (item["at"], item["facing"], row.tolist(), gap))
                    self.assertGreaterEqual(gap, -0.14, (item["at"], item["facing"], row.tolist(), gap))

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (0.0, _ramp_height(0.0, centre_cell_y, ramp), 0.0)))
        for _tx, tn in centres:
            for east in (-2.0, -1.0, 0.0, 1.0, 2.0):
                for off_n in (-0.7, 0.0, 0.7):
                    north = tn + off_n
                    gy = _ramp_height(north, centre_cell_y, ramp)
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (east, gy, -north)), (east, north))

        by_north = sorted(centres, key=lambda pair: pair[1], reverse=True)
        easts = [pair[0] for pair in by_north]
        self.assertTrue(all(easts[i] < easts[i + 1] for i in range(len(easts) - 1)))


if __name__ == "__main__":
    unittest.main()
