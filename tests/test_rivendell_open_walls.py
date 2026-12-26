from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402


class RivendellOpenWallsTest(unittest.TestCase):
    def test_spec_and_applied_entries_match_layout_hand_and_valid_kit(self):
        spec = json.loads((ROOT / "tools/place_by_hand/rivendell_open_walls.json").read_text(encoding="utf-8"))
        applied = json.loads((ROOT / "tools/place_by_hand/applied/rivendell-open-walls.json").read_text(encoding="utf-8"))
        hand = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual(len(spec["rooms"]), 7)
        self.assertEqual(len(applied), 7)
        self.assertIn("rivendell_wall", wall_kits.kits())
        riv_keys = [k for k, v in hand.items() if v.get("wall_kit") == "rivendell_wall"]
        self.assertGreaterEqual(len(riv_keys), 7)
        for row in spec["rooms"]:
            self.assertEqual(row["frame"], "space:rivendell-2")
            self.assertEqual(row["fields"], {"wall_kit": "rivendell_wall"})

    def test_hand_wall_kit_rivendell_wall_overrides_legacy_elven_on_open_rooms(self):
        w = World({"1": {"wall_kit": "rivendell_wall"}, "2": {}}, terrains={"1": "CITY", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "rivendell_wall")
        self.assertNotEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "rivendell_wall")


if __name__ == "__main__":
    unittest.main()
