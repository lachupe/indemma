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
from tools.house_lab import part_mesh, rivendell_landmarks, small_places_props

ROOT = Path(__file__).resolve().parents[1]

ROOM_EXITS = {
    "mume:14260689": ("south",),
    "mume:9742238": ("north", "east", "south"),
    "mume:6819468": ("west",),
    "mume:887852": ("west",),
    "mume:10545844": ("east",),
    "mm:17713": ("north", "south"),
    "mm:17714": ("north",),
    "mume:8925077": ("south",),
}

WALL_BACK_EXPECT = {
    "small_brandy_feast_dressers": ("north", 0.0),
    "small_brandy_history_plaque": ("west", 270.0),
    "small_brandy_family_tree_wall": ("north", 0.0),
    "small_brandy_fine_settee": ("east", 90.0),
    "small_stock_shop_counter": ("east", 90.0),
    "small_stock_wares_shelves": ("north", 0.0),
    "small_stock_shirriffs_desk": ("west", 270.0),
    "small_stock_church_altar": ("east", 90.0),
    "small_stock_priest_desk": ("south", 180.0),
    "small_bluetrout_bar_sign": ("north", 0.0),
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
    for name in small_places_props.PIECES:
        mesh = part_mesh.read(small_places_props.OUT_DIR / f"{name}.glb")
        verts = mesh[0]["vertices"]
        out[f"small_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))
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


class SmallPlacesBatch1(unittest.TestCase):
    def test_every_glb_is_clean_and_registered_with_exact_stand_in(self):
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for name in small_places_props.PIECES:
            path = small_places_props.OUT_DIR / f"{name}.glb"
            self.assertTrue(path.is_file(), name)
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertEqual(_negative_volume_components(mesh), 0, name)
            self.assertEqual(_unsupported_and_coplanar(mesh), (0, 0), name)
            lo, hi = part_mesh.bounds(mesh)
            sz = [round(float(hi[i] - lo[i]), 4) for i in range(3)]
            lo_r = [round(float(lo[i]), 4) for i in range(3)]
            pid = f"small_{name.replace('-', '_')}"
            self.assertIn(pid, imported)
            res_key = f"res://assets/house_parts/small_places/{name}.glb"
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
                slug = pid.removeprefix("small_").replace("_", "-")
                mesh = part_mesh.read(small_places_props.OUT_DIR / f"{slug}.glb")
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

    def test_layout_hand_rows_pass_schema_and_great_burrow_clears_fields_quadrant(self):
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        hc = json.loads((ROOT / "data/overlays/house_census.json").read_text(encoding="utf-8"))["rooms"]
        touched = ("mume:14260689", "mume:9742238", "mume:6819468", "mume:887852",
                   "mume:10545844", "mm:17713", "mm:17714", "mume:8925077")
        for key in touched:
            row = hc[key]
            self.assertNotIn("house_model_by_hand", row, key)
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertTrue(overlay_check.valid_house_model(row["house_model"]), key)
            hand_row = lh.get(key, {})
            self.assertNotIn("house_model", hand_row, key)
            self.assertNotIn("house_group", hand_row, key)
        self.assertNotIn("mm:2176", hc)
        self.assertNotIn("mm:2176", lh)
        outer_hobbit = json.loads((ROOT / "data/house_kit/outer/hobbit.json").read_text(encoding="utf-8"))["spaces"]
        outer_homes = json.loads((ROOT / "data/house_kit/outer/homes.json").read_text(encoding="utf-8"))["spaces"]
        self.assertNotIn("space:house-2176", outer_hobbit)
        self.assertEqual(outer_homes["space:house-2176"]["key"], "home-farmhouse")
        self.assertEqual(outer_homes["space:house-2176"]["door_side"], "south")
        for key in ("mume:887852", "mume:10545844"):
            self.assertEqual(hc[key]["house_model"], "res://data/house_kit/hobbit/stone-cottage.json", key)
            self.assertEqual(overlay_check.patch_error(lh[key]), "", key)
            self.assertIn("local", lh[key], key)
            self.assertEqual(lh[key]["size"]["cells"], [0.5625, 0.75], key)
        self.assertEqual(lh["mm:17714"]["roof_state"], "unknown")
        self.assertEqual(hc["mm:17713"]["house_model"], "res://data/house_kit/hobbit/great-house.json")
        self.assertEqual(hc["mm:17714"]["house_model"], "res://data/house_kit/hobbit/great-house.json")
        for key in ("mume:14260689", "mume:9742238", "mume:6819468"):
            self.assertEqual(lh[key]["culture"], "hobbit", key)
            self.assertEqual(overlay_check.patch_error(lh[key]), "", key)
        self.assertIn("materials", lh["mume:9742238"])
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        self.assertNotIn("shelf", readings["mm:17714"].get("suppress", []))
        self.assertIn("shelf", readings["mume:14260689"].get("suppress", []))
        for lvl in ("near", "middle", "far"):
            for kind in ("roof", "walls"):
                p = ROOT / f"assets/house_parts/hobbit/great-burrow-{kind}-{lvl}.glb"
                mesh = part_mesh.read(p)
                self.assertEqual(part_mesh.turned_away(mesh), 0, p.name)
                verts = mesh[0]["vertices"]
                ne_above = verts[(verts[:, 0] > 0.0) & (verts[:, 2] < 0.0) & (verts[:, 1] > 0.0)]
                self.assertEqual(len(ne_above), 0, f"{p.name} intrudes into NE Fields quadrant")
        gb = json.loads((ROOT / "data/house_kit/hobbit/great-burrow.json").read_text(encoding="utf-8"))
        for row in gb["placements"]:
            if row["layer"] in ("walls", "roof") and "only" in row:
                self.assertEqual(row["role"], "exterior")


if __name__ == "__main__":
    unittest.main()
