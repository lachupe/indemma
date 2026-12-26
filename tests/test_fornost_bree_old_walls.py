from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.edges import kit_face
from bake.layout_py import overlay_check
from bake.room_rules.room_facts import presentation
from bake.side_pieces import side_kits

ROOT = Path(__file__).resolve().parents[1]


class _FakeStep:
    def __init__(self, patch):
        self._patch = patch

    def resolve(self, _rid):
        return self._patch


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
        balcony = rooms["mume:3000869"]
        self.assertEqual(overlay_check.patch_error(balcony), "")
        self.assertEqual(balcony.get("wall_kit"), "bree_stone")
        west = presentation.SIDES.index("west")
        self.assertEqual(presentation.hand_rail(balcony, west), "rivendell_wood_rail")
        for side in range(len(presentation.SIDES)):
            if side != west:
                self.assertEqual(presentation.hand_rail(balcony, side), "")
        self.assertIn("rivendell_wood_rail", side_kits.CRESTS)
        crest, low = kit_face.crest_of(_FakeStep(balcony), "117695", west, {"kit": "bree_stone"}, {}, False, [])
        self.assertEqual((crest, low), ("rivendell_wood_rail", kit_face.RAIL_LOW))

        mill_road = rooms["mume:9896707"]
        self.assertEqual(overlay_check.patch_error(mill_road), "")
        self.assertNotIn("wall_kits_by_side", mill_road)

        fences = json.loads((ROOT / "data/house_kit/street_fences.json").read_text(encoding="utf-8"))
        market_fence = fences["117084:west|117614:east"]
        self.assertTrue(market_fence.get("open"))
        self.assertGreaterEqual(market_fence["height"], 1.5)
        self.assertLessEqual(market_fence["height"], 1.9)

        by_side = {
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
