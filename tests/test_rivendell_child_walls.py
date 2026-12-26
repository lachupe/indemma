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


class RivendellChildWallsTest(unittest.TestCase):
    def test_spec_applied_and_layout_hand_match_valid_kits(self):
        spec = json.loads((ROOT / "tools/place_by_hand/rivendell_child_walls.json").read_text(encoding="utf-8"))
        applied = json.loads((ROOT / "tools/place_by_hand/applied/rivendell-child-walls.json").read_text(encoding="utf-8"))
        self.assertEqual(len(spec["rooms"]), 28)
        self.assertEqual(len(applied), 28)
        kits = {row["fields"]["wall_kit"] for row in spec["rooms"]}
        self.assertEqual(kits, {"rivendell_house", "rivendell_wall"})
        for kit in kits:
            self.assertIn(kit, wall_kits.kits())
        rooms = {row["room"] for row in spec["rooms"]}
        for excluded in ("map:111194", "map:110120", "map:110154", "map:119846"):
            self.assertNotIn(excluded, rooms)

    def test_hand_wall_kit_rivendell_kits_win_over_legacy_elven(self):
        w = World({"1": {"wall_kit": "rivendell_house"}, "2": {"wall_kit": "rivendell_wall"}}, terrains={"1": "INDOORS", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "rivendell_house")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "rivendell_wall")


if __name__ == "__main__":
    unittest.main()
