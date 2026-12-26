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
ARCH_GLB = ROOT / "assets" / "house_parts" / "rivendell_landmarks" / "overgrown-arch-bay.glb"
BAN_GLB = ROOT / "assets" / "house_parts" / "rivendell_landmarks" / "overgrown-banister.glb"
ARCH_RES = "res://assets/house_parts/rivendell_landmarks/overgrown-arch-bay.glb"
BAN_RES = "res://assets/house_parts/rivendell_landmarks/overgrown-banister.glb"
ROOM_KEY = "mume:4790553"
ARCH_KEY = "rivendell_overgrown_arch_bay"
BAN_KEY = "rivendell_overgrown_banister"
CELL_UNITS = 16.0


def _room_text(file_rel: str, room_key: str) -> str:
    text = (ROOT / file_rel).read_text(encoding="utf-8")
    for block in text.split("\nroom "):
        first = block.splitlines()[0].strip() if block.splitlines() else ""
        if first == room_key or first == f"room {room_key}":
            lines = [line[1:] for line in block.splitlines() if line.startswith("|")]
            return " ".join(part.strip() for part in lines if part.strip())
    raise AssertionError(f"missing {room_key} in {file_rel}")


def _world_points(pts: np.ndarray, lo_y: float, hi_y: float, item: dict, dims: list[float]) -> np.ndarray:
    room_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1])))
    rendered_scale = (float(item["height"]) / float(hi_y - lo_y)) * room_scale
    yaw = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(yaw), math.sin(yaw)
    tx = float(item["at"][0]) * float(dims[0])
    tn = float(item["at"][1]) * float(dims[1])
    rx = (c * pts[:, 0] + s * pts[:, 2]) * rendered_scale
    rz = (-s * pts[:, 0] + c * pts[:, 2]) * rendered_scale
    return np.column_stack((tx + rx, (pts[:, 1] - lo_y) * rendered_scale, tn - rz))


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


class RivendellOvergrownArchTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_overgrown_arch.generate(out_dir)
            self.assertEqual((out_dir / ARCH_GLB.name).read_bytes(), ARCH_GLB.read_bytes())
            self.assertEqual((out_dir / BAN_GLB.name).read_bytes(), BAN_GLB.read_bytes())

    def test_meshes_are_closed_single_node_and_arch_has_clearance(self) -> None:
        for path in (ARCH_GLB, BAN_GLB):
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), path.name)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), path.name)
            lo, _hi = part_mesh.bounds(mesh)
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=path.name)

        arch_mesh = part_mesh.read(ARCH_GLB)
        pts = np.concatenate([s["vertices"] for s in arch_mesh])
        self.assertEqual(len(pts[(np.abs(pts[:, 0]) < 2.80) & (pts[:, 1] < 2.85)]), 0)
        self.assertGreaterEqual(float(pts[np.abs(pts[:, 0]) <= 1.80][:, 1].min()), 3.20)

    def test_catalogue_stand_ins_and_provenance_match(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, path, res_path, shape in (
            (ARCH_KEY, ARCH_GLB, ARCH_RES, "arch"),
            (BAN_KEY, BAN_GLB, BAN_RES, "fence"),
        ):
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = pieces[key]
            self.assertEqual(row["path"], res_path)
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))

        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        matching = [p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]
        self.assertEqual(len(matching), 1)

    def test_room_105220_preserves_materials_roof_and_passages(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        roofs = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]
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

        by_key = {}
        for key, path in ((ARCH_KEY, ARCH_GLB), (BAN_KEY, BAN_GLB)):
            mesh = part_mesh.read(path)
            lo, hi = part_mesh.bounds(mesh)
            by_key[key] = (np.concatenate([s["vertices"] for s in mesh]), float(lo[1]), float(hi[1]))

        for item in items:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            quote = re.search(r'the words: "(.+)"$', item["evidence"])
            self.assertIsNotNone(quote)
            self.assertIn(quote.group(1), room_text)
            pts, lo_y, hi_y = by_key[item["pieces"][0]]
            wpts = _world_points(pts, lo_y, hi_y, item, dims)
            wmin = wpts.min(axis=0)
            wmax = wpts.max(axis=0)
            self.assertGreaterEqual(float(wmin[0]), -7.50)
            self.assertLessEqual(float(wmax[0]), 7.50)
            self.assertGreaterEqual(float(wmin[2]), -3.50)
            self.assertLessEqual(float(wmax[2]), 3.50)
            self.assertLess(float(wmax[1]), roof_limit)
            self.assertEqual(len(wpts[(np.abs(wpts[:, 2]) <= 1.80) & (wpts[:, 1] < 2.00)]), 0)
            self.assertEqual(len(wpts[(np.abs(wpts[:, 0]) <= 1.60) & (wpts[:, 1] < 2.80)]), 0)


if __name__ == "__main__":
    unittest.main()
