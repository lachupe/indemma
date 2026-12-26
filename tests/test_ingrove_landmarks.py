from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.layout_py import overlay_check  # noqa: E402
from tests.test_lorien_guard_walls import _room_keys  # noqa: E402


class IngroveLandmarksTest(unittest.TestCase):
    def test_9562_mirrored_hallway_and_9573_bear_cage_preserved(self):
        keys = _room_keys({"9562", "9573"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        hall_pieces = [p for h in readings[keys["9562"]].get("hand", []) for p in h.get("pieces", [])]
        self.assertEqual(hall_pieces.count("vale_hall_mirror"), 4)
        self.assertEqual(len({p for p in hall_pieces if p.startswith("vale_guest_door_")}), 6)
        trap_pieces = [p for h in readings[keys["9573"]].get("hand", []) for p in h.get("pieces", [])]
        self.assertIn("vale_bear_cage", trap_pieces)

    def test_ingrove_guardroom_living_room_and_chieftain_dressing_clear_ways(self):
        keys = _room_keys({"9549", "9561", "9568"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        pieces_db = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]

        g_hand = readings[keys["9549"]].get("hand", [])
        self.assertEqual(len(g_hand), 1)
        self.assertEqual(overlay_check.exact_hand_error(g_hand[0]), "")
        self.assertEqual(g_hand[0]["anchor"], "ceiling")
        self.assertIn(g_hand[0]["pieces"][0], pieces_db)
        gx, gy = g_hand[0]["at"]
        self.assertFalse(3.8 <= gx <= 5.7 and 2.45 <= gy <= 5.25)

        l_hand = readings[keys["9561"]].get("hand", [])
        l_pieces = {p for h in l_hand for p in h.get("pieces", [])}
        self.assertTrue({"single_hearth_stone", "mural_man-tall-portrait-regal-woman", "bmh_fur_armchair", "bmh_crimson_drapery"} <= l_pieces)
        hearth = next(h for h in l_hand if h["prop"] == "hearth")
        portrait = next(h for h in l_hand if h["prop"] == "mural")
        drapery = next(h for h in l_hand if h["prop"] == "crimson_drapery")
        self.assertEqual((portrait["anchor"], portrait["side"], portrait["facing"]), ("wall", "east", 0.0))
        self.assertAlmostEqual((portrait["along"] - .5) * 16, -hearth["at"][1])
        self.assertGreaterEqual(portrait["up"], hearth["height"])
        self.assertEqual((drapery["anchor"], drapery["side"], drapery["facing"]), ("wall", "south", 0.0))
        for item in l_hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            for p in item["pieces"]:
                self.assertIn(p, pieces_db)
            if "at" in item:
                x, y = item["at"]
                in_stair = 0.59 <= x <= 5.34 and 3.95 <= y <= 6.35
                blocks_west = x < -6.2 and abs(y) < 1.8
                self.assertFalse(in_stair or blocks_west, item)

        c_hand = readings[keys["9568"]].get("hand", [])
        self.assertIn("cage", readings[keys["9568"]].get("suppress", []))
        self.assertTrue(any("bmh_axe_rack" in h.get("pieces", []) for h in c_hand))
        for item in c_hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            self.assertEqual(item["anchor"], "ceiling")
            for p in item["pieces"]:
                self.assertIn(p, pieces_db)
            x, y = item["at"]
            blocks_south = abs(x) < 1.8 and y < -6.2
            blocks_east = x > 6.2 and abs(y) < 1.8
            self.assertFalse(blocks_south or blocks_east, item)


if __name__ == "__main__":
    unittest.main()
