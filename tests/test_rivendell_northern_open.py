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
from tools.house_lab import part_mesh, rivendell_landmarks, rivendell_northern_open

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
PAV_GLB = LANDMARKS / "white-pavilion.glb"
HARP_GLB = LANDMARKS / "marble-harp.glb"
HEDGE_GLB = LANDMARKS / "bridge-hedge.glb"
BAN_GLB = LANDMARKS / "overgrown-banister.glb"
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


class RivendellNorthernOpenTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_northern_open.generate(out_dir)
            for path in (PAV_GLB, HARP_GLB, HEDGE_GLB):
                self.assertEqual((out_dir / path.name).read_bytes(), path.read_bytes(), path.name)

    def test_meshes_are_closed_single_node_and_pavilion_stays_open(self) -> None:
        for path in (PAV_GLB, HARP_GLB, HEDGE_GLB):
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), path.name)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), path.name)
            lo, _hi = part_mesh.bounds(mesh)
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=path.name)

        pav_pts = np.concatenate([s["vertices"] for s in part_mesh.read(PAV_GLB)])
        cardinal_blocked = pav_pts[
            ((np.abs(pav_pts[:, 0]) < 2.70) | (np.abs(pav_pts[:, 2]) < 2.70))
            & (pav_pts[:, 1] > 0.16)
            & (pav_pts[:, 1] < 2.85)
        ]
        self.assertEqual(len(cardinal_blocked), 0)

    def test_catalogue_stand_ins_and_provenance_match(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, path, shape in (
            ("rivendell_white_pavilion", PAV_GLB, "house"),
            ("rivendell_marble_harp", HARP_GLB, "post"),
            ("rivendell_bridge_hedge", HEDGE_GLB, "bush"),
        ):
            res_path = f"res://assets/house_parts/rivendell_landmarks/{path.name}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = pieces[key]
            self.assertEqual(row["path"], res_path)
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))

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

    def test_placements_fit_scaled_bounds_and_keep_ways_clear(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        cache = {}
        for key, path in (
            ("rivendell_white_pavilion", PAV_GLB),
            ("rivendell_overgrown_banister", BAN_GLB),
            ("rivendell_marble_harp", HARP_GLB),
            ("rivendell_bridge_hedge", HEDGE_GLB),
        ):
            mesh = part_mesh.read(path)
            lo, hi = part_mesh.bounds(mesh)
            cache[key] = (np.concatenate([s["vertices"] for s in mesh]), float(lo[1]), float(hi[1]))

        specs = (
            ("mume:8138978", [1.0, 1.0], 1, ("materials",)),
            ("mume:9878712", layout["mume:9878712"]["size"]["cells"], 2, ("look_sky",)),
            ("mume:1211593", layout["mume:1211593"]["size"]["cells"], 1, ("add", "look_sky", "curated", "note")),
            ("mume:243347", layout["mume:243347"]["size"]["cells"], 5, ("add", "look_sky", "curated", "note")),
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
            for item in items:
                self.assertEqual(overlay_check.exact_hand_error(item), "", room_key)
                quote = re.search(r'the words: "(.+)"$', item["evidence"])
                self.assertIsNotNone(quote, room_key)
                self.assertIn(quote.group(1), room_text, room_key)
                pts, lo_y, hi_y = cache[item["pieces"][0]]
                wpts = _world_points(pts, lo_y, hi_y, item, dims)
                self.assertGreaterEqual(float(wpts[:, 0].min()), -half_w, room_key)
                self.assertLessEqual(float(wpts[:, 0].max()), half_w, room_key)
                self.assertGreaterEqual(float(wpts[:, 2].min()), -half_n, room_key)
                self.assertLessEqual(float(wpts[:, 2].max()), half_n, room_key)
                if room_key == "mume:1211593":
                    self.assertEqual(len(wpts[np.abs(wpts[:, 2]) < 1.50]), 0)
                if room_key == "mume:243347":
                    self.assertEqual(len(wpts[np.abs(wpts[:, 0]) < 2.50]), 0)
                    self.assertEqual(len(wpts[(wpts[:, 0] < 0.0) & (wpts[:, 2] < -4.0)]), 0)
                if room_key == "mume:9878712":
                    self.assertEqual(len(wpts[np.abs(wpts[:, 0]) < 1.60]), 0)
                    self.assertEqual(len(wpts[np.abs(wpts[:, 2]) < 1.80]), 0)


if __name__ == "__main__":
    unittest.main()
