from __future__ import annotations

import json
import os
import sys
import unittest
from pathlib import Path

ROOT = Path(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, str(ROOT))

from tools.house_lab import outer_homes, part_mesh

PEEPHOLE = 0.25


def read_json(*parts: str) -> dict:
    return json.loads(ROOT.joinpath(*parts).read_text(encoding="utf-8"))


class DoorWindow(unittest.TestCase):
    def test_a_home_that_asks_no_door_window_keeps_its_plan(self) -> None:
        plan = {"placements": [{"key": "home/door/leaf", "part": "door_leaf", "colour": "6b5138"}]}
        self.assertEqual(outer_homes.with_door_window(json.loads(json.dumps(plan)), None), plan)

    def test_only_the_homes_that_ask_hang_a_leaf_with_a_window_in_their_colour(self) -> None:
        stored = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        asked = {space: held["door_window"] for space, _, held in outer_homes.OPERABLE_HOMES if held.get("door_window")}
        hung = {space: row["colour"] for space, plan in stored.items() for row in plan["placements"]
                if row["part"] == "door_leaf" and row["key"].endswith("/peephole")}
        self.assertEqual(hung, asked)

    def test_the_windowed_piece_is_chosen_before_the_plain_one_and_its_window_is_small_and_high(self) -> None:
        pieces = read_json("data", "house_kit", "parts.json")["pieces"]
        names = list(pieces)
        self.assertEqual(pieces["door_leaf_peephole"]["tail"], "peephole")
        self.assertLess(names.index("door_leaf_peephole"), names.index("door_leaf"))
        surfaces = part_mesh.read(ROOT / "assets/house_parts" / (pieces["door_leaf_peephole"]["files"][0] + ".glb"))
        pane = next(surface["vertices"] for surface in surfaces if surface["surface"] == "accent")
        self.assertLess(max(pane.max(axis=0)[:2] - pane.min(axis=0)[:2]), PEEPHOLE)
        self.assertGreater(pane.min(axis=0)[1], 0.0)


if __name__ == "__main__":
    unittest.main()
