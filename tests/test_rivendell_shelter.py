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
GLB = ROOT / "assets" / "house_parts" / "rivendell_landmarks" / "wayside-shelter.glb"
RES_PATH = "res://assets/house_parts/rivendell_landmarks/wayside-shelter.glb"
ROOM_KEY = "mume:15829273"
PIECE_KEY = "rivendell_wayside_shelter"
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


def _world_box(lo: np.ndarray, hi: np.ndarray, item: dict, dims: list[float]) -> tuple[np.ndarray, np.ndarray]:
    yaw = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(yaw), math.sin(yaw)
    scale = float(item["height"]) / float(hi[1] - lo[1])
    tx = float(item["at"][0]) * float(dims[0])
    tn = float(item["at"][1]) * float(dims[1])
    corners = []
    for x in (lo[0], hi[0]):
        for y in (lo[1], hi[1]):
            for z in (lo[2], hi[2]):
                rx = (c * x + s * z) * scale
                rz = (-s * x + c * z) * scale
                corners.append((tx + rx, y * scale, tn - rz))
    arr = np.array(corners, dtype=np.float64)
    return arr.min(axis=0), arr.max(axis=0)


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


class RivendellShelterTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "wayside-shelter.glb"
            rivendell_shelter.generate(out)
            self.assertEqual(out.read_bytes(), GLB.read_bytes())

    def test_mesh_is_closed_single_node_and_open_in_front(self) -> None:
        mesh = part_mesh.read(GLB)
        doc = _header(GLB)
        self.assertEqual(len(doc["meshes"]), 1)
        self.assertEqual(len(doc["nodes"]), 1)
        self.assertEqual(len(doc["materials"]), 1)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        tris = part_mesh.triangles(mesh)
        self.assertGreaterEqual(tris, 500)
        self.assertLessEqual(tris, 8000)
        lo, hi = part_mesh.bounds(mesh)
        self.assertAlmostEqual(float(lo[1]), 0.0, places=4)
        pts = np.concatenate([s["vertices"] for s in mesh])
        blocked = pts[(np.abs(pts[:, 0]) < 0.40) & (pts[:, 2] > 0.35) & (pts[:, 1] > 0.55) & (pts[:, 1] < 2.10)]
        self.assertEqual(len(blocked), 0)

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
        self.assertEqual(stand_ins[RES_PATH], rivendell_landmarks.model_stand_in_row(GLB, "house"))
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        matching = [p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]
        self.assertEqual(len(matching), 1)
        self.assertIn("glb", matching[0]["imported_formats"])

    def test_placement_is_valid_quoted_and_clear_of_road_and_doors(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        entry = readings[ROOM_KEY]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertEqual(len(entry["hand"]), 1)
        item = entry["hand"][0]
        self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertEqual(item["pieces"], [PIECE_KEY])
        self.assertEqual(item["facing"], 180.0)
        quote = re.search(r'the words: "(.+)"$', item["evidence"])
        self.assertIsNotNone(quote)
        self.assertIn(quote.group(1), _room_text("data/map/rooms/101.txt", ROOM_KEY))

        dims = layout[ROOM_KEY]["size"]["cells"]
        half_w = 0.5 * float(dims[0]) * CELL_UNITS
        half_n = 0.5 * float(dims[1]) * CELL_UNITS
        lo, hi = part_mesh.bounds(part_mesh.read(GLB))
        wmin, wmax = _world_box(lo, hi, item, dims)
        self.assertGreaterEqual(float(wmin[0]), -half_w)
        self.assertLessEqual(float(wmax[0]), half_w)
        self.assertGreaterEqual(float(wmin[2]), -half_n)
        self.assertLessEqual(float(wmax[2]), half_n)
        self.assertTrue(float(wmin[2]) > 1.80 or float(wmax[2]) < -1.80)
        self.assertLess(float(wmax[2]), 3.40)
        self.assertTrue(float(wmin[0]) > 2.20 or float(wmax[0]) < -2.20)


if __name__ == "__main__":
    unittest.main()
