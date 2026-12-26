from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402


class HavensChildWallsTest(unittest.TestCase):
    def test_portico_hand_kit_beats_timber_look_and_open_child_rooms_take_havens_wall(self):
        w = World(
            {"1": {"wall_kit": "havens_house", "materials": {"walls": "timber"}}, "2": {"wall_kit": "havens_wall"}},
            terrains={"1": "CITY", "2": "CITY"},
        )
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "havens_house")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "havens_wall")


if __name__ == "__main__":
    unittest.main()
