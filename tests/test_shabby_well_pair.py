"""The bar and the stable by the shabby well: split boards, the sign under the eave, the rusty trough and the shelter of the yard."""
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import checks, fort_courts, split_boards, whole_plan, whole_record, yard_shelter  # noqa: E402

BAR, STABLE = "21418", "21419"
SOUTH = whole_plan.Way("south", 0.0, 2.0, 2.7, (0.0, -8.0, 2.0, 2.7), True)
WEST = whole_plan.Way("west", 0.0, 2.0, 2.7, (-8.0, 0.0, 2.0, 2.7))
WAYS = {BAR: ([SOUTH._replace(leaf=False)], ("west",)), STABLE: ([SOUTH, WEST], ("east",))}


def made(room: str, **more) -> dict:
    ways, touch = WAYS[room]
    form = whole_plan.forms()[room]
    with mock.patch.dict(whole_plan.forms(), {room: {**form, **{name: {"is": value, "ours": "a fixture"} for name, value in more.items()}}}):
        return whole_plan.inside(room, (1.0, 1.0), ways, [], touch)


def box_of(row: dict) -> tuple:
    return checks.extents(row)


class Pair(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bar, cls.stable = made(BAR), made(STABLE)

    def side(self, plan: dict, name: str) -> list[dict]:
        return [plan["miniature_ground"][at] for at in plan["frames"][whole_plan.ROOM][name]["rows"]]

    def test_both_are_as_deep_and_share_one_line(self):
        self.assertEqual([self.bar["body"][0], self.stable["body"][1]], [8.0, 8.0])
        self.assertEqual(self.bar["body"][2:], self.stable["body"][2:])
        self.assertAlmostEqual(sum(self.bar["body"][2:]), 12.8)
        for plan, side, sign in ((self.bar, "west", -1), (self.stable, "east", 1)):
            reach = [box_of(row)[0 if sign < 0 else 3] * sign for row in plan["placements"] + plan["miniature_ground"]]
            self.assertLessEqual(max(reach), 8.01, side)

    def test_the_bar_has_one_light_and_a_sign_clear_of_door_light_and_eave(self):
        glass = [row for row in self.bar["placements"] + self.bar["miniature_ground"] if row["part"] == "blind_glass"]
        self.assertEqual([row["key"].split("/")[0] for row in glass], ["south"])
        hook, = [row for row in self.bar["miniature_ground"] if row["part"] == "inn_sign"]
        self.assertGreater(hook["origin"][1] - 1.42, 2.0)
        self.assertLess(hook["origin"][0] + 1.25, -1.0)
        self.assertTrue([row for row in self.side(self.bar, "south") if row["part"] == "sign_emblem"])
        with self.assertRaisesRegex(whole_plan.NoPlan, "sign is on the south: under this eave"):
            made(BAR, tall=3.6)
        with self.assertRaisesRegex(whole_plan.NoPlan, "sign is on the north: no doorway"):
            made(BAR, sign={"side": "north", "emblem": "tankard"})

    def test_daylight_falls_through_the_free_walls_of_the_stable_alone(self):
        for side in ("west", "north", "south"):
            gaps = split_boards.gaps(whole_plan.forms()[STABLE]["key"], side, whole_plan.Body(*self.stable["body"]), self.stable["wall_top"], "scattered")
            rows = [box_of(row) for row in self.stable["miniature_ground"]]
            at, across = (2, 0) if side == "west" else (0, 2)
            sign = -1 if side in ("west", "north") else 1
            line = whole_plan.Body(*self.stable["body"]).line(side)
            through = 0
            for gap in gaps:
                along, up = (gap.low + gap.high) / 2, gap.foot + 0.1
                hit = [box for box in rows if box[at] < along < box[at + 3] and box[1] < up < box[4] and max(box[across] * sign, box[across + 3] * sign) > line - 1.0]
                through += not hit
            with self.subTest(side=side):
                self.assertGreater(through, 4)
        east = [row["key"] for row in self.side(self.stable, "east")]
        self.assertFalse([key for key in east if "/split-" in key])
        self.assertFalse([row for row in self.stable["miniature_ground"] if row["part"] == "blind_glass"])

    def test_no_piece_of_a_split_wall_is_lost_or_doubled(self):
        row = whole_plan.box("south", "a-board", "wall", 1.0, 1.8, 8.3, (4.0, 3.6, 0.08), "plank")
        gaps = [split_boards.Gap(0.0, 0.1, 0.5, 2.0), split_boards.Gap(1.5, 1.6, 1.0, 3.0), split_boards.Gap(2.97, 3.2, 1.0, 2.0)]
        pieces = split_boards.cut(row, "south", gaps)
        area = sum(piece["size"][0] * piece["size"][1] for piece in pieces)
        self.assertAlmostEqual(area, 4.0 * 3.6 - 0.1 * 1.5 - 0.1 * 2.0)
        self.assertEqual(len({piece["key"] for piece in pieces}), len(pieces))
        self.assertEqual(split_boards.cut(row, "south", gaps[2:]), [row])

    def test_boards_split_only_where_the_wall_is_of_boards_and_holds_no_hearth(self):
        for more, words in (({"wall_material": {"is": "plaster", "ours": "a fixture"}}, "only a wall of boards"), ({"hearth": {"is": "north", "ours": "a fixture"}}, "hearth needs a wall")):
            with self.subTest(words=words), self.assertRaisesRegex(whole_plan.NoPlan, words):
                whole_record.checked(STABLE, {**whole_plan.forms()[STABLE], **more})

    def test_the_trough_leaves_both_ways_and_the_middle_free(self):
        rows = [box_of(row) for row in self.stable["miniature_ground"] if row["part"].startswith("trough")]
        self.assertGreater(min(box[0] for box in rows), 1.05)
        for at, words in (([0.0, 4.0], "blocks the way south"), ([-4.0, 0.0], "blocks the way west"), ([7.0, 2.0], "no way round")):
            with self.subTest(at=at), self.assertRaisesRegex(whole_plan.NoPlan, words):
                made(STABLE, trough={"at": at, "long": 2.0})


class Shelter(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.court = json.loads(fort_courts.OUT.read_text(encoding="utf-8"))[yard_shelter.YARD]
        cls.rows = [row for course in cls.court["courses"] for row in course["placements"]]

    def test_it_leans_on_the_stable_and_has_one_line_of_posts(self):
        wall = 16.0 - made(STABLE)["body"][0]
        reach = max(box_of(row)[3] for row in self.rows)
        self.assertAlmostEqual(reach, wall, delta=0.1)
        posts = [row for row in self.rows if row["key"].startswith("post/")]
        self.assertGreater(len(posts), 2)
        self.assertLess(max(row["origin"][0] for row in posts) - min(row["origin"][0] for row in posts), 0.1)
        self.assertEqual([course.get("side") for course in self.court["courses"]], ["east"])

    def test_the_passage_stays_open_and_one_walks_under_the_roof(self):
        self.assertGreater(min(box_of(row)[2] for row in self.rows), 1.7)
        self.assertGreater(min(box_of(row)[1] for row in self.rows if row["key"].split("/")[0] in ("rafter", "roof", "beam", "ledger")), 2.05)

    def test_bench_and_bed_stand_under_its_roof(self):
        roof = [box_of(row) for row in self.rows if row["key"].startswith("roof/")]
        rooms = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        hand = rooms["mume:3825296"]["hand"]
        self.assertEqual({line["prop"] for line in hand}, {"workbench", "bed"})
        for line in hand:
            x, z = line["at"]
            with self.subTest(prop=line["prop"]):
                self.assertTrue(min(box[0] for box in roof) < x - 0.6 and x + 0.4 < max(box[3] for box in roof))
                self.assertTrue(min(box[2] for box in roof) < z - 1.0 and z + 1.0 < max(box[5] for box in roof))


if __name__ == "__main__":
    unittest.main()
