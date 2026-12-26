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
GLB = ROOT / "assets" / "house_parts" / "rivendell_landmarks" / "carved-archway.glb"
RES_PATH = "res://assets/house_parts/rivendell_landmarks/carved-archway.glb"
ROOM_KEY = "mume:5247016"
PIECE_KEY = "rivendell_carved_archway"
CELL_UNITS = 16.0


def _room_text(file_rel: str, room_key: str) -> str:
    text = (ROOT / file_rel).read_text(encoding="utf-8")
    blocks = text.split("\nroom ")
    for block in blocks:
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


class RivendellArchwayTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "carved-archway.glb"
            rivendell_archway.generate(out)
            self.assertEqual(out.read_bytes(), GLB.read_bytes())

    def test_mesh_is_closed_single_node_with_clear_walkthrough(self) -> None:
        mesh = part_mesh.read(GLB)
        doc = _header(GLB)
        self.assertEqual(len(doc["meshes"]), 1)
        self.assertEqual(len(doc["nodes"]), 1)
        self.assertEqual(len(doc["materials"]), 1)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        tris = part_mesh.triangles(mesh)
        self.assertGreaterEqual(tris, 1000)
        self.assertLessEqual(tris, 10000)
        lo, hi = part_mesh.bounds(mesh)
        self.assertAlmostEqual(float(lo[1]), 0.0, places=4)
        pts = np.concatenate([s["vertices"] for s in mesh])
        blocked = pts[(np.abs(pts[:, 0]) < 3.40) & (pts[:, 1] < 3.60)]
        self.assertEqual(len(blocked), 0)
        mid_soffit = pts[np.abs(pts[:, 0]) <= 2.20]
        self.assertGreaterEqual(float(mid_soffit[:, 1].min()), 4.00)

    def test_catalogue_stand_in_and_provenance_match_glb(self) -> None:
        mesh = part_mesh.read(GLB)
        lo, hi = part_mesh.bounds(mesh)
        size = hi - lo
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        row = pieces[PIECE_KEY]
        self.assertEqual(row["path"], RES_PATH)
        self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
        self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
        self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        self.assertEqual(stand_ins[RES_PATH], rivendell_landmarks.model_stand_in_row(GLB, "arch"))
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        matching = [p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]
        self.assertEqual(len(matching), 1)
        self.assertIn("glb", matching[0]["imported_formats"])

    def test_bays_curve_east_and_south_clear_of_walls_doors_and_corridor(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        entry = readings[ROOM_KEY]
        self.assertEqual(overlay_check.patch_error(entry), "")
        items = entry["hand"]
        self.assertEqual(len(items), 5)
        room_text = _room_text("data/map/rooms/105.txt", ROOM_KEY)
        dims = layout[ROOM_KEY]["size"]["cells"]
        half_w = 0.5 * float(dims[0]) * CELL_UNITS
        half_n = 0.5 * float(dims[1]) * CELL_UNITS
        mesh = part_mesh.read(GLB)
        lo, hi = part_mesh.bounds(mesh)
        pts = np.concatenate([s["vertices"] for s in mesh])

        centres = []
        for item in items:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["pieces"], [PIECE_KEY])
            quote = re.search(r'the words: "(.+)"$', item["evidence"])
            self.assertIsNotNone(quote)
            self.assertIn(quote.group(1), room_text)
            wpts = _world_points(pts, float(lo[1]), float(hi[1]), item, dims)
            wmin = wpts.min(axis=0)
            wmax = wpts.max(axis=0)
            self.assertGreaterEqual(float(wmin[0]), -7.30)
            self.assertLessEqual(float(wmax[0]), 7.30)
            self.assertGreaterEqual(float(wmin[0]), -half_w)
            self.assertLessEqual(float(wmax[0]), half_w)
            self.assertGreaterEqual(float(wmin[2]), -39.30)
            self.assertLessEqual(float(wmax[2]), 39.30)
            self.assertGreaterEqual(float(wmin[2]), -half_n)
            self.assertLessEqual(float(wmax[2]), half_n)
            self.assertTrue(float(wmax[2]) <= -10.0 or float(wmin[2]) >= 10.0)
            corridor = wpts[(np.abs(wpts[:, 0]) <= 2.20) & (wpts[:, 1] < 3.60)]
            self.assertEqual(len(corridor), 0)
            centres.append((float(item["at"][0]) * float(dims[0]), float(item["at"][1]) * float(dims[1])))

        by_north = sorted(centres, key=lambda pair: pair[1], reverse=True)
        easts = [pair[0] for pair in by_north]
        self.assertTrue(all(easts[i] < easts[i + 1] for i in range(len(easts) - 1)))

    def test_every_pier_base_corner_seats_without_air_gap_on_ramp(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout_doc = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))
        room_layout = layout_doc["rooms"][ROOM_KEY]
        dims = room_layout["size"]["cells"]
        centre_cell_y = float(room_layout["local"]["at"][1])
        ramp = layout_doc["spaces"]["space:rivendell-2"]["hillside"]["ramps"][ROOM_KEY]
        mesh = part_mesh.read(GLB)
        lo, hi = part_mesh.bounds(mesh)
        pts = np.concatenate([s["vertices"] for s in mesh])
        base_pts = pts[pts[:, 1] <= 0.01]
        self.assertGreaterEqual(len(base_pts), 8)
        for item in readings[ROOM_KEY]["hand"]:
            holder_north = float(item["at"][1]) * float(dims[1])
            holder_y = _ramp_height(holder_north, centre_cell_y, ramp)
            wpts = _world_points(base_pts, float(lo[1]), float(hi[1]), item, dims)
            for row in wpts:
                ground_y = _ramp_height(float(row[2]), centre_cell_y, ramp)
                gap = holder_y - ground_y
                self.assertLessEqual(gap, 0.0, (item["at"], item["facing"], row.tolist(), gap))
                self.assertGreaterEqual(gap, -0.14, (item["at"], item["facing"], row.tolist(), gap))


if __name__ == "__main__":
    unittest.main()
