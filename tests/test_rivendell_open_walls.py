from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402


class RivendellOpenWallsTest(unittest.TestCase):
    def test_hand_wall_kit_rivendell_wall_overrides_legacy_elven_on_open_rooms(self):
        w = World({"1": {"wall_kit": "rivendell_wall"}, "2": {}}, terrains={"1": "CITY", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "rivendell_wall")
        self.assertNotEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "rivendell_wall")


if __name__ == "__main__":
    unittest.main()
