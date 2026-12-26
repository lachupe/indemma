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


class HavensChildWallsTest(unittest.TestCase):
    def test_spec_applied_and_layout_hand_match_valid_kits(self):
        spec = json.loads((ROOT / "tools/place_by_hand/havens_child_walls.json").read_text(encoding="utf-8"))
        applied = json.loads((ROOT / "tools/place_by_hand/applied/havens-child-walls.json").read_text(encoding="utf-8"))
        self.assertEqual(len(spec["rooms"]), 4)
        self.assertEqual(len(applied), 4)
        expected = {
            "map:1705": ("space:inside-the-lighthouse", "havens_wall"),
            "map:1750": ("space:post-office-2", "havens_wall"),
            "map:1698": ("space:elven-village", "havens_wall"),
            "map:101442": ("space:the-ivy-covered-portico-home", "havens_house"),
        }
        seen = {}
        for row in spec["rooms"]:
            kit = row["fields"]["wall_kit"]
            self.assertIn(kit, wall_kits.kits())
            seen[row["room"]] = (row["frame"], kit)
        self.assertEqual(seen, expected)

    def test_portico_hand_kit_beats_timber_look_and_open_child_rooms_take_havens_wall(self):
        w = World(
            {"1": {"wall_kit": "havens_house", "materials": {"walls": "timber"}}, "2": {"wall_kit": "havens_wall"}},
            terrains={"1": "CITY", "2": "CITY"},
        )
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "havens_house")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked")["kit"], "havens_wall")


if __name__ == "__main__":
    unittest.main()
