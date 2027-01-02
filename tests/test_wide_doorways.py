from __future__ import annotations

import json
import math
import sys
import unittest
from dataclasses import replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import homes, outer_homes, whole_plan  # noqa: E402

OUT = {"south": (0, 1), "north": (0, -1), "east": (1, 0), "west": (-1, 0)}
PIECES = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
WAYS = {("timber_gate", 2.9, 3.3): (1, 2.7), ("field_gate", 2.9, 3.3): (1, 2.7), ("plank", 2.9, 3.3): (2, 2.7),
        ("timber_gate", 2.0, 2.7): (1, 2.0), ("plank", 2.0, 2.7): (1, 2.0), ("kit", 2.0, 2.7): (1, 2.0)}


def barn(kind: str, wide: float, high: float, side: str = "south") -> dict:
    face = {"room": "1", "dir": side, "window": {"width": wide, "height": high}}
    row = {"states": ["open", "closed"], "leaf": {"kind": kind, "size": [wide, high]}, "faces": {"a": face, "b": face}}
    return outer_homes.operable_home_plan(homes.look_of("barn", "space:test", "a barn"), "space:test", False, ["1"], "1:south|2:north", face, row)


class WideDoorways(unittest.TestCase):
    def test_the_land_hangs_one_leaf_or_a_pair_by_the_kind_of_the_way(self) -> None:
        for (kind, wide, high), (count, across) in WAYS.items():
            with self.subTest(kind=kind, wide=wide):
                home = barn(kind, wide, high)
                leaf, = [row for row in home["placements"] if row["part"] == "door_leaf"]
                self.assertEqual(homes.leaves_of(home["look"]["door"]), count)
                self.assertEqual(leaf["size"][0], across)
                one = [across / count, *leaf["size"][1:]]
                fits = [name for name, spec in PIECES.items() if "door_leaf" in spec.get("takes", []) and "tail" not in spec and "roles" not in spec
                        and all(low <= at <= top for low, at, top in zip(spec["size"][0], one, spec["size"][1], strict=True))]
                self.assertTrue(fits)
                self.assertTrue(PIECES[fits[0]]["hung"])

    def test_the_fittings_span_the_leaf_they_hang_on_and_lie_on_both_faces(self) -> None:
        for (kind, wide, high), (count, across) in WAYS.items():
            leaf, = [row for row in barn(kind, wide, high)["placements"] if row["part"] == "door_leaf"]
            one = across / count
            for face in (-1, 1):
                rows = [row for row in leaf["fittings"] if row["at"][2] * face > 0]
                with self.subTest(kind=kind, wide=wide, face=face):
                    self.assertTrue(any(row["size"][0] >= 0.5 * one for row in rows))
                    self.assertAlmostEqual(max(row["at"][0] + row["size"][0] / 2 for row in rows), one - 0.01, places=3)

    def test_an_opening_leaf_never_meets_the_hall_behind_it(self) -> None:
        for (kind, wide, high), (count, across) in WAYS.items():
            for side, (east, south) in OUT.items():
                home = barn(kind, wide, high, side)
                flat = lambda row, east=east, south=south: (row["origin"][0] * south - row["origin"][2] * east, -(row["origin"][0] * east + row["origin"][2] * south))
                leaf, = [row for row in home["placements"] if row["part"] == "door_leaf"]
                middle, face = flat(leaf)
                hall = [row for row in home["placements"] if row["part"] == "home_dark" and not row["key"].endswith(("roof", "floor"))]
                self.assertEqual(len(hall), 3)
                for turn in range(0, 91, 5):
                    for step in range(9):
                        along = across / count * step / 8
                        for hand in (-1, 1):
                            x = middle + hand * (across / 2 - along * math.cos(math.radians(turn)))
                            z = face + along * math.sin(math.radians(turn))
                            for row in hall:
                                at = flat(row)
                                with self.subTest(kind=kind, wide=wide, side=side, turn=turn, wall=row["key"]):
                                    self.assertFalse(abs(x - at[0]) < row["size"][0] / 2 and abs(z - at[1]) < row["size"][2] / 2)

    def test_a_house_too_shallow_for_the_swing_of_one_wide_leaf_is_refused(self) -> None:
        look = replace(homes.look_of("barn", "space:test", "a barn"), front="long", depth=3.0, door="barn_gate")
        with self.assertRaisesRegex(ValueError, "needs 3.32 m behind it"):
            homes.laid(look, "space:test", "south")

    def test_an_open_passage_wider_than_a_wall_holds_is_refused_with_its_width(self) -> None:
        for wide, span in ((1.1, 2.4), (2.9, 4.0), (3.4, 4.0)):
            self.assertEqual(whole_plan.span_of(whole_plan.Way("north", 0.0, wide, 2.4)), span)
        with self.assertRaisesRegex(whole_plan.NoPlan, r"north way is 4\.00 m wide"):
            whole_plan.fit_door(whole_plan.Body(4.0, 4.0, 4.0, 4.0), whole_plan.Way("north", 0.0, 4.0, 2.41), 0)


if __name__ == "__main__":
    unittest.main()
