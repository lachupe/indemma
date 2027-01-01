from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import door_iron, part_mesh  # noqa: E402

KIT = ROOT / "data" / "house_kit"
AUTHORED = ("space:the-inner-yard", "space:beorns-hall", "space:house-12344")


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

    def test_stepped_straps_widen_at_the_hinge_and_before_their_end(self) -> None:
        leaf = door_iron.stepped({"size": [2.0, 3.0, 0.1]})
        strap = [row for row in leaf["fittings"] if row["at"][1] > 0.5 and row["at"][2] > 0]
        self.assertEqual([row["size"][1] for row in strap], [0.13, 0.28, 0.2, 0.24])
        self.assertEqual(max(strap, key=lambda row: row["size"][0]), strap[0])
        self.assertFalse([row for row in leaf["fittings"] if row.get("wood") or "material" in row])

    def test_a_marble_leaf_wears_bronze_rosettes_on_both_faces(self) -> None:
        spaces = json.loads((KIT / "outer_crowns.json").read_text(encoding="utf-8"))["spaces"]
        leaf = next(row for row in spaces["space:house-12344"]["placements"] if row["part"] == "door_leaf")
        half = leaf["size"][2] / 2
        for face in (-1, 1):
            rows = [row for row in leaf["fittings"] if row["at"][2] * face > 0]
            self.assertEqual(len(rows), 3 + door_iron.DROP[2])
            for row in rows:
                self.assertEqual(row["material"], "brass")
                self.assertLess(abs(row["at"][2]) - row["size"][2] / 2, half + 0.01)
                self.assertGreater(abs(row["at"][2]) + row["size"][2] / 2, half)
                self.assertLess(row["at"][0] + 0.08, leaf["size"][0] / 2)

    def test_the_forest_shelter_alone_has_a_cloth_under_its_straps_and_short_of_its_latch(self) -> None:
        rooms = json.loads((KIT / "room_leaves.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual(list(rooms), ["117248"])
        path = KIT / "plain" / "hut-plank-kept-0.0.blind.front.json"
        leaf = next(row for row in json.loads(path.read_text(encoding="utf-8"))["placements"] if row["part"] == "door_leaf")
        self.assertEqual(rooms["117248"], door_iron.cloth(leaf))
        self.assertEqual(leaf["face"], "front")
        outer = [row for row in leaf["fittings"] if row["at"][2] > 0]
        strap = next(row for row in outer if row["at"][1] > 0.5 and not row.get("near"))
        latch = next(row for row in outer if row["at"][1] == 0.0)
        sheets = [row for row in rooms["117248"] if row.get("material") == "cloth"]
        for row in sheets:
            out = row["at"][2] + row["size"][2] / 2
            self.assertTrue(0.04 < out < strap["at"][2] + strap["size"][2] / 2)
            self.assertLess(row["at"][0] + row["size"][0] / 2, latch["at"][0] - latch["size"][0] / 2)
        self.assertGreater(sum(row["size"][0] for row in sheets), 0.75 * leaf["size"][0])

    def test_a_kit_leaf_with_no_handle_of_its_own_carries_the_shared_ring(self) -> None:
        table = json.loads((KIT / "leaf_rings.json").read_text(encoding="utf-8"))["leaves"]
        self.assertEqual(list(table), ["res://assets/house_parts/bree/door-leaf.glb"])
        held = table["res://assets/house_parts/bree/door-leaf.glb"]
        plate = {"at": [0.0, 0.0, 0.007], "size": [0.09, 0.14, 0.026]}
        self.assertEqual(held["fittings"], [{k: v for k, v in row.items() if k != "near"} for row in door_iron.ring(0.0, door_iron.RAISED)] + [plate])
        vertices = [tuple(at) for part in part_mesh.read(ROOT / "assets" / "house_parts" / "bree" / "door-leaf.glb") for at in part["vertices"]]
        low, high = ([pick(at[axis] for at in vertices) for axis in range(3)] for pick in (min, max))
        across, up, out = held["at"]
        reach = door_iron.RING[0] + door_iron.RING[1]
        self.assertGreater(across - reach, low[0])
        self.assertLess(across + reach, 0.0)
        self.assertTrue(low[1] + high[1] * 0.4 < up < high[1] * 0.6)
        self.assertLess(out - door_iron.SUNK, high[2])
        self.assertGreater(out + held["fittings"][0]["at"][2] + door_iron.RING[1] / 2, high[2])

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
