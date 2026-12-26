from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402


class RivendellChildWallsTest(unittest.TestCase):
    def test_hand_wall_kit_rivendell_kits_win_over_legacy_elven(self):
        w = World({"1": {"wall_kit": "rivendell_house"}, "2": {"wall_kit": "rivendell_wall"}}, terrains={"1": "INDOORS", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "rivendell_house")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "rivendell_wall")


if __name__ == "__main__":
    unittest.main()
