from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.layout_py import overlay_check
from tests.test_harlond_landmarks import _unsupported_and_coplanar
from tools.house_lab import harlond_civic, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]

STAND_IN_SHAPES = {
    "marble-bar": "block",
    "pub-table": "block",
    "watch-stand": "block",
    "rope-loom": "block",
    "rope-coils": "block",
    "deeds-map-board": "panel",
    "deeds-table": "block",
}


def _piece_bounds() -> dict:
    out = {}
    for name in harlond_civic.PARTS:
        mesh = part_mesh.read(harlond_civic.FOLDER / f"{name}.glb")
        verts = mesh[0]["vertices"]
        out[f"harlond_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))
    return out


class HarlondCivicTest(unittest.TestCase):
    def test_glbs_clean_grounded_and_stand_ins_exact(self):
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for name in harlond_civic.PARTS:
            path = harlond_civic.FOLDER / f"{name}.glb"
            self.assertTrue(path.exists(), name)
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.open_edges(mesh), 0, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertEqual(_unsupported_and_coplanar(mesh), (0, 0), name)
            low = mesh[0]["vertices"].min(axis=0)
            self.assertAlmostEqual(float(low[1]), 0.0, places=3, msg=name)
            res_key = f"res://assets/house_parts/harlond_civic/{name}.glb"
            self.assertEqual(stand_ins[res_key], rivendell_landmarks.model_stand_in_row(path, STAND_IN_SHAPES[name]), name)

    def test_h1_pub_watch_ropeworks_and_deeds(self):
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        bounds = _piece_bounds()

        expected = {
            "mm:1706": ({"counter", "table"}, ["harlond_marble_bar", "harlond_pub_table", "harlond_pub_table"], [1.0, 1.0], ()),
            "mume:13511193": (set(), ["harlond_watch_stand", "harlond_watch_stand"], [1.0, 1.0], ()),
            "mume:14664883": ({"rope"}, ["harlond_rope_loom", "harlond_rope_coils", "harlond_rope_coils"], [1.0, 1.0], ("east",)),
            "mume:9025062": ({"wall_painting", "table", "chair"}, ["harlond_deeds_map_board"] * 4 + ["harlond_deeds_table"], [0.5, 1.0], ("west",)),
        }
        for rk, (sups, pieces, dims, exits) in expected.items():
            entry = readings[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rk)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rk)
            boxes = []
            half_x, half_y = 8.0 * dims[0], 8.0 * dims[1]
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                item_boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, bounds, rules, catalogue)
                for _n, bmin, bmax in item_boxes:
                    self.assertGreaterEqual(float(bmin[0]), -half_x + 0.05, (rk, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[0]), half_x - 0.05, (rk, item, bmin, bmax))
                    self.assertGreaterEqual(float(bmin[2]), -half_y + 0.05, (rk, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[2]), half_y - 0.05, (rk, item, bmin, bmax))
                boxes.extend(item_boxes)
                piece = item["pieces"][0]
                if piece in ("harlond_marble_bar", "harlond_rope_coils", "harlond_deeds_map_board"):
                    import math

                    glb_name = piece.removeprefix("harlond_").replace("_", "-") + ".glb"
                    verts = part_mesh.read(harlond_civic.FOLDER / glb_name)[0]["vertices"]
                    yaw = math.radians(180.0 - float(item["facing"]))
                    c, s = math.cos(yaw), math.sin(yaw)
                    wx = c * verts[:, 0] + s * verts[:, 2]
                    wz = -s * verts[:, 0] + c * verts[:, 2]
                    ax, ay = item["at"]
                    if piece == "harlond_marble_bar":
                        rail_z = float(wz[(verts[:, 1] > 0.16) & (verts[:, 1] < 0.28)].mean())
                        self.assertGreater(rail_z, 0.0, item)
                    elif piece == "harlond_rope_coils":
                        rack_mask = verts[:, 1] > 0.9
                        if ax < -5.0:
                            self.assertLess(float(wx[rack_mask].mean()), -0.2, item)
                        elif ay < -5.0:
                            self.assertGreater(float(wz[rack_mask].mean()), 0.2, item)
                    elif piece == "harlond_deeds_map_board":
                        back_x = float(s * verts[:, 2].max())
                        back_z = float(c * verts[:, 2].max())
                        if ax > 5.0:
                            self.assertGreater(back_x, 0.05, item)
                        elif ay > 5.0:
                            self.assertLess(back_z, -0.05, item)
                        elif ay < -5.0:
                            self.assertGreater(back_z, 0.05, item)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), (rk, boxes))
            for ex in exits:
                limit = half_x if ex in ("east", "west") else half_y
                for frac in (0.15, 0.35, 0.55, 0.75, 0.90):
                    d = limit * frac
                    pt = {"east": (d, 0.0, 0.0), "west": (-d, 0.0, 0.0), "north": (0.0, 0.0, -d), "south": (0.0, 0.0, d)}[ex]
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), (rk, ex, pt))


if __name__ == "__main__":
    unittest.main()
