from __future__ import annotations

import hashlib
import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tests.test_harlond_h3 import _negative_volume_components
from tests.test_harlond_landmarks import _unsupported_and_coplanar
from tools.house_lab import part_mesh, rivendell_landmarks, small_places_b2_props

ROOT = Path(__file__).resolve().parents[1]

ROOM_EXITS = {
    "mm:96165": ("east", "west"),
    "mm:96166": ("east",),
    "mm:96167": (),
    "mume:8033898": ("south", "east"),
    "mume:1340670": (),
    "mume:14806673": ("west", "east"),
    "mume:9994115": ("west",),
    "mume:16594391": (),
    "mm:2473": ("west",),
}

WALL_BACK_EXPECT = {
    "small2_study_bookcase_wine": ("north", 0.0),
    "small2_study_yarn_cubbies": ("south", 180.0),
    "small2_cozy_cookie_counter": ("north", 0.0),
    "small2_candlelit_quilt_bed": ("south", 180.0),
    "small2_untidy_sink_table": ("north", 0.0),
    "small2_simple_plank_bed": ("north", 0.0),
    "small2_shed_straw_hoe": ("north", 0.0),
    "small2_old_mill_stones_chute": ("east", 90.0),
    "small2_old_mill_waterwheel": ("north", 0.0),
    "small2_sandyman_mill_workings": ("north", 0.0),
}

WALL_DIR = {
    "north": np.array((0.0, 0.0, -1.0)),
    "south": np.array((0.0, 0.0, 1.0)),
    "east": np.array((1.0, 0.0, 0.0)),
    "west": np.array((-1.0, 0.0, 0.0)),
}
WALL_FACE = 7.5


def _piece_bounds() -> dict:
    out = {}
    for name in small_places_b2_props.PIECES:
        mesh = part_mesh.read(small_places_b2_props.OUT_DIR / f"{name}.glb")
        verts = mesh[0]["vertices"]
        out[f"small2_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))
    return out


def _back_panel_areas(mesh: list[dict], facing_deg: float, side: str) -> tuple[float, float, float]:
    verts = mesh[0]["vertices"]
    faces = mesh[0]["triangles"]
    yaw = math.radians(180.0 - facing_deg)
    c, s = math.cos(yaw), math.sin(yaw)
    rot = np.column_stack((verts[:, 0] * c + verts[:, 2] * s, verts[:, 1], -verts[:, 0] * s + verts[:, 2] * c))
    wdir = WALL_DIR[side]
    proj = rot @ wdir
    w_min, w_max = float(proj.min()), float(proj.max())
    band = max(0.08, 0.15 * (w_max - w_min))
    tris = rot[faces]
    cross = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    areas = 0.5 * np.linalg.norm(cross, axis=1)
    norms = cross / np.maximum(2.0 * areas[:, None], 1e-12)
    cent_proj = tris.mean(axis=1) @ wdir
    back_area = float(areas[(cent_proj >= w_max - band) & (norms @ wdir > 0.7)].sum())
    front_area = float(areas[(cent_proj <= w_min + band) & (norms @ (-wdir) > 0.7)].sum())
    return back_area, front_area, w_max


class SmallPlacesBatch2(unittest.TestCase):
    def test_every_glb_is_clean_and_registered_with_exact_stand_in(self):
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for name in small_places_b2_props.PIECES:
            path = small_places_b2_props.OUT_DIR / f"{name}.glb"
            self.assertTrue(path.is_file(), name)
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertEqual(_negative_volume_components(mesh), 0, name)
            self.assertEqual(_unsupported_and_coplanar(mesh), (0, 0), name)
            lo, hi = part_mesh.bounds(mesh)
            sz = [round(float(hi[i] - lo[i]), 4) for i in range(3)]
            lo_r = [round(float(lo[i]), 4) for i in range(3)]
            pid = f"small2_{name.replace('-', '_')}"
            self.assertIn(pid, imported)
            res_key = f"res://assets/house_parts/small_places_b2/{name}.glb"
            self.assertEqual(imported[pid]["path"], res_key)
            self.assertIn(res_key, stand_ins)
            entry = stand_ins[res_key]
            self.assertEqual(entry[1], lo_r, name)
            self.assertEqual(entry[2], sz, name)
            self.assertEqual(entry[3], hashlib.sha256(path.read_bytes()).hexdigest()[:16], name)

    def test_readings_keys_unique_free_centre_exits_and_back_panel_flush_to_wall(self):
        raw_text = (ROOT / "data/overlays/readings.json").read_text(encoding="utf-8")
        readings = json.loads(raw_text)["rooms"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        bounds = _piece_bounds()
        for key, exits in ROOM_EXITS.items():
            self.assertEqual(raw_text.count(f'"{key}":'), 1, f"duplicate or missing key {key}")
            row = readings[key]
            self.assertEqual(overlay_check.patch_error(row), "", key)
            boxes = []
            for it in row["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(it), "", (key, it))
                if it.get("anchor", "floor") != "floor":
                    continue
                item_boxes = rivendell_landmarks.exact_item_world_aabbs(it, [1.0, 1.0], bounds, rules, catalogue)
                for _n, bmin, bmax in item_boxes:
                    self.assertGreaterEqual(float(bmin[0]), -7.95, (key, it, bmin, bmax))
                    self.assertLessEqual(float(bmax[0]), 7.95, (key, it, bmin, bmax))
                    self.assertGreaterEqual(float(bmin[2]), -7.95, (key, it, bmin, bmax))
                    self.assertLessEqual(float(bmax[2]), 7.95, (key, it, bmin, bmax))
                boxes.extend(item_boxes)
                pid = it["pieces"][0]
                if pid not in WALL_BACK_EXPECT:
                    continue
                side, expected_facing = WALL_BACK_EXPECT[pid]
                self.assertEqual(float(it["facing"]), expected_facing, pid)
                slug = pid.removeprefix("small2_").replace("_", "-")
                mesh = part_mesh.read(small_places_b2_props.OUT_DIR / f"{slug}.glb")
                back_area, front_area, reach = _back_panel_areas(mesh, float(it["facing"]), side)
                self.assertGreater(back_area, front_area, f"{pid} back panel must face {side} wall")
                flipped_back, flipped_front, _ = _back_panel_areas(mesh, (float(it["facing"]) + 180.0) % 360.0, side)
                self.assertLess(flipped_back, flipped_front, f"{pid} 180-deg flip must fail back-at-wall check")
                wx, wz = float(it["at"][0]), -float(it["at"][1])
                wall_pos = float(np.array((wx, 0.0, wz)) @ WALL_DIR[side]) + reach
                self.assertLessEqual(abs(WALL_FACE - wall_pos), 0.15, f"{pid} stands too far off {side} wall ({wall_pos:.3f})")
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), key)
            for ex in exits:
                ex_box = {"north": (-1.5, -8.0, 1.5, -5.5), "south": (-1.5, 5.5, 1.5, 8.0),
                          "east": (5.5, -1.5, 8.0, 1.5), "west": (-8.0, -1.5, -5.5, 1.5)}[ex]
                for _n, bmin, bmax in boxes:
                    overlap = not (float(bmax[0]) <= ex_box[0] or float(bmin[0]) >= ex_box[2]
                                   or float(bmax[2]) <= ex_box[1] or float(bmin[2]) >= ex_box[3])
                    self.assertFalse(overlap, f"{key} exit {ex} blocked by {_n}")

    def test_layout_hand_rows_pass_schema(self):
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        hc = json.loads((ROOT / "data/overlays/house_census.json").read_text(encoding="utf-8"))["rooms"]
        for key in ("mm:96165", "mm:96166"):
            row = hc[key]
            self.assertNotIn("house_model_by_hand", row, key)
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertTrue(overlay_check.valid_house_model(row["house_model"]), key)
            self.assertNotIn(key, lh, key)
        for key in ("mm:96167", "mume:8033898", "mume:1340670", "mume:14806673"):
            row = lh[key]
            self.assertNotIn("house_model_by_hand", row, key)
            self.assertEqual(overlay_check.patch_error(row), "", key)
        self.assertEqual(hc["mm:96165"]["house_model"], "res://data/house_kit/hobbit/great-house.json")
        self.assertEqual(hc["mm:96166"]["house_model"], "res://data/house_kit/hobbit/great-house.json")
        self.assertNotIn("house_group", lh["mm:96167"])
        self.assertNotIn("house_model", lh["mm:96167"])
        self.assertNotIn("mm:96167", hc)
        self.assertEqual(lh["mm:96167"]["roof_state"], "unknown")


if __name__ == "__main__":
    unittest.main()
