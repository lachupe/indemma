from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

from bake.layout_py import overlay_check
from tests.test_harlond_landmarks import _unsupported_and_coplanar
from tools.house_lab import forlond_civic, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
CELL_UNITS = 16.0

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


class ForlondCivicTest(unittest.TestCase):
    def test_glbs_clean_grounded_and_stand_ins_exact(self):
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for name in forlond_civic.PARTS:
            path = forlond_civic.FOLDER / f"{name}.glb"
            self.assertTrue(path.exists(), name)
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.open_edges(mesh), 0, name)
            self.assertEqual(part_mesh.turned_away(mesh), 0, name)
            self.assertEqual(_unsupported_and_coplanar(mesh), (0, 0), name)
            low = mesh[0]["vertices"].min(axis=0)
            self.assertAlmostEqual(float(low[1]), 0.0, places=3, msg=name)
            res_key = f"res://assets/house_parts/forlond_civic/{name}.glb"
            self.assertEqual(stand_ins[res_key], rivendell_landmarks.model_stand_in_row(path, STAND_IN_SHAPES[name]), name)

    def test_f1_civic_and_lore_landmarks(self):
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "mume:1573653": ({"shelf"}, ["forlond_lore_bookcase"] * 4 + ["forlond_reading_desk"] * 2),
            "mm:1763": ({"banner"}, ["forlond_lorien_standard"] + ["forlond_foyer_tree"] * 4),
            "mm:1765": ({"shelf", "table", "chair"}, ["forlond_lore_bookcase"] * 5 + ["forlond_study_table"]),
            "mume:11548067": ({"fountain"}, ["forlond_court_fountain"]),
        }
        for rk, (sups, pieces) in expected.items():
            entry = readings[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rk)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rk)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rk == "mm:1763" and item["pieces"][0] == "forlond_foyer_tree":
                    self.assertGreater(abs(x) - w_rot * 0.5, 1.5, item)
                    self.assertGreater(abs(y) - d_rot * 0.5, 1.5, item)
                if rk == "mume:11548067":
                    self.assertGreater(CELL_UNITS * 0.5 - (abs(x) + w_rot * 0.5), 5.0, item)
                    self.assertGreater(CELL_UNITS * 0.5 - (abs(y) + d_rot * 0.5), 5.0, item)

    def test_f2_shops_mail_and_garrison(self):
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "mume:15020456": ({"counter"}, ["forlond_gem_case", "forlond_gem_case"]),
            "mume:1184731": ({"shelf", "table"}, ["forlond_potion_shelf"] * 2 + ["forlond_arcane_table"] * 2),
            "mume:5460537": ({"table"}, ["forlond_mail_sorting_table", "forlond_mail_sorting_table"]),
            "mume:4433931": ({"table"}, ["forlond_garrison_bunk_partition"] * 2 + ["forlond_garrison_dining_table"]),
            "mume:11932516": ({"bed", "weapon_rack"}, ["forlond_commander_bed"] + ["forlond_commander_armory_rack"] * 2),
        }
        for rk, (sups, pieces) in expected.items():
            entry = readings[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rk)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rk)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rk == "mume:4433931":
                    self.assertGreater(abs(y) - d_rot * 0.5, 3.0, item)
                if rk == "mume:11932516":
                    self.assertGreater(y - d_rot * 0.5, -4.0, item)


if __name__ == "__main__":
    unittest.main()
