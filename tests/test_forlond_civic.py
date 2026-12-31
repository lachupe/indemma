from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tests import havens_models
from tests.test_harlond_landmarks import _unsupported_and_coplanar
from tools.house_lab import bree_details, forlond_civic, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]

STAND_IN_SHAPES = {
    "lore-bookcase": "block",
    "reading-desk": "block",
    "lorien-standard": "panel",
    "foyer-tree": "broadleaf",
    "study-table": "block",
    "court-fountain": "block",
    "gem-case": "block",
    "potion-shelf": "block",
    "arcane-table": "block",
    "mail-sorting-table": "block",
    "garrison-bunk-partition": "block",
    "garrison-dining-table": "block",
    "commander-bed": "block",
    "commander-armory-rack": "panel",
}


def _piece_bounds() -> dict:
    out = {}
    for name in forlond_civic.PARTS:
        mesh = part_mesh.read(forlond_civic.FOLDER / f"{name}.glb")
        verts = mesh[0]["vertices"]
        out[f"forlond_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))
    return out


def _negative_volume_components(mesh: list[dict]) -> int:
    v, t = mesh[0]["vertices"], mesh[0]["triangles"]
    keys = [tuple(np.round(p, 5)) for p in v]
    by_k: dict[tuple, list[int]] = {}
    for ti, tri in enumerate(t):
        for vi in tri:
            by_k.setdefault(keys[vi], []).append(ti)
    seen = [False] * len(t)
    neg = 0
    for s in range(len(t)):
        if seen[s]:
            continue
        st, comp = [s], []
        seen[s] = True
        while st:
            ti = st.pop()
            comp.append(ti)
            for vi in t[ti]:
                for nx in by_k[keys[vi]]:
                    if not seen[nx]:
                        seen[nx] = True
                        st.append(nx)
        ct = v[t[comp]]
        vol = float(np.einsum("ij,ij->i", ct[:, 0], np.cross(ct[:, 1], ct[:, 2])).sum() / 6.0)
        if vol <= 0.0:
            neg += 1
    return neg


class ForlondCivicTest(unittest.TestCase):
    def test_glbs_clean_grounded_and_stand_ins_exact(self):
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for name in forlond_civic.PARTS:
            path = forlond_civic.FOLDER / f"{name}.glb"
            self.assertTrue(path.exists(), name)
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.open_edges(mesh), 0, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertEqual(_negative_volume_components(mesh), 0, name)
            self.assertEqual(_unsupported_and_coplanar(mesh), (0, 0), name)
            low = mesh[0]["vertices"].min(axis=0)
            self.assertAlmostEqual(float(low[1]), 0.0, places=3, msg=name)
            res_key = f"res://assets/house_parts/forlond_civic/{name}.glb"
            self.assertEqual(stand_ins[res_key], rivendell_landmarks.model_stand_in_row(path, STAND_IN_SHAPES[name]), name)

    def _assert_rooms(self, expected: dict):
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        bounds = havens_models.installed_bounds(_piece_bounds(), catalogue)
        back_checked = {
            "forlond_lore_bookcase",
            "forlond_potion_shelf",
            "forlond_commander_armory_rack",
            "forlond_commander_bed",
            "forlond_garrison_bunk_partition",
            "forlond_mail_sorting_table",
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
                item_boxes = bree_details.room_item_world_aabbs(item, dims, bounds, rules, catalogue)
                for _n, bmin, bmax in item_boxes:
                    self.assertGreaterEqual(float(bmin[0]), -half_x + 0.05, (rk, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[0]), half_x - 0.05, (rk, item, bmin, bmax))
                    self.assertGreaterEqual(float(bmin[2]), -half_y + 0.05, (rk, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[2]), half_y - 0.05, (rk, item, bmin, bmax))
                boxes.extend(item_boxes)
                if item["anchor"] == "wall":
                    self.assertEqual(item["facing"], 0)
                    self.assertGreaterEqual(item["off"], row["depth"] / 2)
                    continue
                piece = item["pieces"][0]
                if piece in back_checked:
                    glb_name = piece.removeprefix("forlond_").replace("_", "-") + ".glb"
                    verts = part_mesh.read(forlond_civic.FOLDER / glb_name)[0]["vertices"]
                    yaw = math.radians(180.0 - float(item["facing"]))
                    c, s = math.cos(yaw), math.sin(yaw)
                    bz = float(verts[:, 2].max())
                    bx_w, bz_w = s * bz, c * bz
                    ax, ay = item["at"]
                    if piece == "forlond_mail_sorting_table":
                        if ay > 0:
                            self.assertLess(bz_w, -0.1, item)
                        else:
                            self.assertGreater(bz_w, 0.1, item)
                    elif ax > 5.0:
                        self.assertGreater(bx_w, 0.1, item)
                    elif ax < -5.0 and piece != "forlond_commander_bed":
                        self.assertLess(bx_w, -0.1, item)
                    elif ay > 4.0:
                        self.assertLess(bz_w, -0.1, item)
                    elif ay < -5.0:
                        self.assertGreater(bz_w, 0.1, item)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), (rk, boxes))
            for ex in exits:
                limit = half_x if ex in ("east", "west") else half_y
                for frac in (0.15, 0.35, 0.55, 0.75, 0.90):
                    d = limit * frac
                    pt = {"east": (d, 0.0, 0.0), "west": (-d, 0.0, 0.0), "north": (0.0, 0.0, -d), "south": (0.0, 0.0, d)}[ex]
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), (rk, ex, pt))

    def test_f1_civic_and_lore_landmarks(self):
        self._assert_rooms({
            "mume:1573653": ({"shelf"}, ["forlond_lore_bookcase"] * 4 + ["forlond_reading_desk"] * 2, [1.0, 1.0], ("south",)),
            "mm:1763": ({"banner"}, ["forlond_lorien_standard"] + ["forlond_foyer_tree"] * 4, [1.0, 1.0], ("north", "south", "east")),
            "mm:1765": ({"shelf", "table", "chair"}, ["forlond_lore_bookcase"] * 5 + ["forlond_study_table"], [1.0, 1.0], ("north",)),
            "mume:11548067": ({"fountain"}, ["forlond_court_fountain"], [1.0, 1.0], ("north", "east", "west")),
        })

    def test_f2_shops_mail_and_garrison(self):
        self._assert_rooms({
            "mume:15020456": ({"counter"}, ["forlond_gem_case", "forlond_gem_case"], [1.0, 1.0], ("south", "west")),
            "mume:1184731": ({"shelf", "table"}, ["forlond_potion_shelf"] * 2 + ["forlond_lore_bookcase"] + ["forlond_arcane_table"] * 2, [1.0, 1.0], ("east",)),
            "mume:5460537": ({"table"}, ["forlond_mail_sorting_table", "forlond_mail_sorting_table"], [1.0, 1.0], ("west",)),
            "mume:4433931": ({"table"}, ["forlond_garrison_bunk_partition"] * 2 + ["forlond_garrison_dining_table"], [1.0, 1.0], ("east", "west")),
            "mume:11932516": ({"bed", "weapon_rack"}, ["forlond_commander_bed"] + ["forlond_commander_armory_rack"] * 2, [1.0, 1.0], ("east",)),
        })


if __name__ == "__main__":
    unittest.main()
