from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.layout_py import overlay_check

ROOT = Path(__file__).resolve().parents[1]


class FornostBreeOldWallsTest(unittest.TestCase):
    def test_fornost_tier1_civic_and_street_wall_kits(self):
        rooms = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        whole = {
            "mume:14535130": "fornost_house",
            "mume:8477976": "fornost_house",
            "mm:116184": "old_stone_blind",
            "mm:116183": "old_stone_blind",
        }
        for rk, kit in whole.items():
            entry = rooms[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            self.assertEqual(entry.get("wall_kit"), kit, rk)

        by_side = {
            "mume:14639368": {"west": "fornost_house"},
            "mume:1621419": {"east": "fornost_house"},
            "mume:7902069": {"north": "fornost_house"},
            "mume:13888254": {"west": "fornost_house"},
            "mume:6147533": {"north": "fornost_house", "east": "fornost_house"},
        }
        for rk, sides in by_side.items():
            entry = rooms[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            self.assertEqual(entry.get("wall_kits_by_side"), sides, rk)

    def test_bree_tier1_civic_and_street_wall_kits(self):
        rooms = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual(overlay_check.patch_error(rooms["mume:3000869"]), "")
        self.assertEqual(rooms["mume:3000869"].get("wall_kit"), "bree_stone")

        by_side = {
            "mume:9896707": {"west": "bree_board"},
            "mume:6790524": {"east": "bree_board_blind"},
            "mume:10263419": {"south": "bree_house"},
            "mume:15151292": {"south": "bree_board"},
            "mume:12508776": {"east": "bree_house"},
            "mume:15525201": {"north": "bree_house", "south": "bree_house"},
            "mume:8339377": {"north": "bree_house"},
        }
        for rk, sides in by_side.items():
            entry = rooms[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            self.assertEqual(entry.get("wall_kits_by_side"), sides, rk)


if __name__ == "__main__":
    unittest.main()
