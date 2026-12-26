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


def _piece_bounds() -> dict:
    out = {}
    for name in small_places_props.PIECES:
        mesh = part_mesh.read(small_places_props.OUT_DIR / f"{name}.glb")
        verts = mesh[0]["vertices"]
        out[f"small_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))
    return out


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

    def test_readings_keys_unique_free_centre_and_exits_and_back_panel_at_wall(self):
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
                verts = part_mesh.read(small_places_props.OUT_DIR / f"{slug}.glb")[0]["vertices"]
                yaw = math.radians(180.0 - float(it["facing"]))
                c, s = math.cos(yaw), math.sin(yaw)
                wx = verts[:, 0] * c + verts[:, 2] * s
                wz = -verts[:, 0] * s + verts[:, 2] * c
                if side == "north":
                    self.assertLess(wz.min(), -0.1, pid)
                elif side == "south":
                    self.assertGreater(wz.max(), 0.1, pid)
                elif side == "east":
                    self.assertGreater(wx.max(), 0.1, pid)
                elif side == "west":
                    self.assertLess(wx.min(), -0.1, pid)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), key)
            for ex in exits:
                ex_box = {"north": (-1.5, -8.0, 1.5, -5.5), "south": (-1.5, 5.5, 1.5, 8.0),
                          "east": (5.5, -1.5, 8.0, 1.5), "west": (-8.0, -1.5, -5.5, 1.5)}[ex]
                for _n, bmin, bmax in boxes:
                    overlap = not (float(bmax[0]) <= ex_box[0] or float(bmin[0]) >= ex_box[2]
                                   or float(bmax[2]) <= ex_box[1] or float(bmin[2]) >= ex_box[3])
                    self.assertFalse(overlap, f"{key} exit {ex} blocked by {_n}")

    def test_exteriors_brandy_hall_stock_blue_trout_and_2176(self):
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        for key in ("mume:14260689", "mume:9742238", "mume:6819468"):
            self.assertEqual(lh[key]["culture"], "hobbit")
            self.assertEqual(lh[key]["house_group"], "brandy-hall")
            self.assertEqual(lh[key]["house_model"], "res://data/house_kit/hobbit/great-burrow.json")
        self.assertEqual(lh["mume:9742238"]["materials"]["tone"], "green")
        self.assertEqual(lh["mm:17714"]["roof_state"], "unknown")
        self.assertEqual(lh["mm:17713"]["house_group"], "church-of-stock")
        self.assertEqual(lh["mm:17714"]["house_group"], "church-of-stock")
        self.assertEqual(lh["mume:887852"]["house_model"], "res://data/house_kit/hobbit/stone-cottage.json")
        self.assertEqual(lh["mume:10545844"]["house_model"], "res://data/house_kit/hobbit/stone-cottage.json")
        self.assertEqual(lh["mm:2176"]["house_model"], "res://data/house_kit/hobbit/stone-cottage.json")
        self.assertEqual(lh["mume:8925077"]["house_model"], "res://data/house_kit/plain/farmhouse-plank-old-0.0.front.json")
        gb = json.loads((ROOT / "data/house_kit/hobbit/great-burrow.json").read_text(encoding="utf-8"))
        for row in gb["placements"]:
            if row["layer"] in ("walls", "roof") and "only" in row:
                self.assertEqual(row["role"], "exterior")


if __name__ == "__main__":
    unittest.main()
