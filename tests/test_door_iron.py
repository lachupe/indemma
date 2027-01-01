from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import door_iron  # noqa: E402

KIT = ROOT / "data" / "house_kit"
AUTHORED = ("space:house-15120", "space:the-inner-yard", "space:beorns-hall", "space:house-12344")


def hung() -> dict[str, tuple[dict, str]]:
    """Every door leaf of the houses of the open land, with the kind of leaf its way has."""
    found = {}
    for path in (KIT / "outer" / "homes.json", KIT / "outer_crowns.json"):
        for space, plan in json.loads(path.read_text(encoding="utf-8"))["spaces"].items():
            if space not in AUTHORED:
                found |= {f"{space} {row['key']}": (row, plan["leaf_kind"]) for row in plan["placements"] if row["part"] == "door_leaf"}
    for path in sorted((KIT / "plain").glob("*.json")):
        plan = json.loads(path.read_text(encoding="utf-8"))
        found |= {f"{path.stem} {row['key']}": (row, plan["leaf_kind"]) for row in plan["placements"] if row["part"] == "door_leaf"}
    for path in sorted((KIT / "whole_outside").glob("*.json")):
        found |= {f"{path.stem} {row['key']}": (row, "") for row in json.loads(path.read_text(encoding="utf-8"))["placements"] if row["part"] == "door_leaf"}
    return found


class DoorIron(unittest.TestCase):
    def test_every_leaf_shows_its_hinges_and_latch_on_both_faces(self) -> None:
        for name, (leaf, kind) in hung().items():
            wide, high = leaf["size"][0] / (2 if kind == door_iron.PAIRED and leaf["size"][0] > door_iron.PAIR_WIDTH else 1), leaf["size"][1]
            iron = [row for row in leaf["fittings"] if not row.get("wood")]
            for face in (-1, 1):
                with self.subTest(leaf=name, face=face):
                    rows = [row for row in iron if row["at"][2] * face > 0]
                    straps = {row["at"][1] > 0 for row in rows if row["at"][0] - row["size"][0] / 2 <= 0.02 and row["size"][0] >= wide / 3}
                    self.assertEqual(straps, {True, False})
                    latch = [row for row in rows if row["at"][0] + row["size"][0] / 2 >= wide - 0.2 and abs(row["at"][1]) < high / 8]
                    self.assertTrue(latch or leaf.get("role") == door_iron.RUINED)

    def test_no_fitting_reaches_past_the_edge_of_its_leaf(self) -> None:
        for name, (leaf, kind) in hung().items():
            wide, high = leaf["size"][0] / (2 if kind == door_iron.PAIRED and leaf["size"][0] > door_iron.PAIR_WIDTH else 1), leaf["size"][1]
            with self.subTest(leaf=name):
                for row in leaf["fittings"]:
                    turn = math.radians(row.get("turn", 0.0))
                    half = [(abs(row["size"][0] * a) + abs(row["size"][1] * b)) / 2 for a, b in ((math.cos(turn), math.sin(turn)), (math.sin(turn), math.cos(turn)))]
                    self.assertGreaterEqual(row["at"][0] - half[0], 0.0)
                    self.assertLessEqual(row["at"][0] + half[0], wide)
                    self.assertLessEqual(abs(row["at"][1]) + half[1], high / 2)

    def test_a_home_shows_no_door_that_cannot_open(self) -> None:
        for space, plan in json.loads((KIT / "outer" / "homes.json").read_text(encoding="utf-8"))["spaces"].items():
            with self.subTest(space=space):
                leaves = [row["part"] for row in plan["placements"] if "leaf" in row["part"]]
                self.assertEqual(leaves, [] if plan["leaf_kind"] == "none" else ["door_leaf"])

    def test_a_second_door_has_a_kick_board_and_a_log_house_bands_across(self) -> None:
        leaf = {"size": [1.1, 2.1, 0.09]}
        count = lambda row: sum(bool(part.get("wood")) for part in row["fittings"])
        self.assertEqual(count(door_iron.mounted(leaf, "plank")), 0)
        self.assertEqual(count(door_iron.mounted(leaf, "plank", kicked=True)), 1)
        self.assertGreater(door_iron.mounted(leaf, "banded")["fittings"][0]["size"][0], door_iron.mounted(leaf, "plank")["fittings"][0]["size"][0])


if __name__ == "__main__":
    unittest.main()
