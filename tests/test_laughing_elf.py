"""The Laughing Elf: a bar and its inn as one house of living wood, 11 x 20 m for the people in it and 7.15 x 13 m in the village street."""
from __future__ import annotations

import copy
import itertools
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import checks, drawn_scale, living_wood, whole_houses, whole_plan, whole_record  # noqa: E402
from tools.house_lab import parts as P  # noqa: E402
from tools.house_lab.whole_plan import NoPlan, Way  # noqa: E402

BAR, INN = "1592", "1593"
SCALE = 0.65
TONES = ["7d756a", "6a5a49", "938b80"]
ROOM = [4.5, 4.5, 4.0, 4.5]

PLAN = {"size": [1.0, 1.0], "wall_top": 3.6, "body": [5.0] * 4, "inside": [4.5] * 4, "placements": [{"key": "a", "origin": [1.0, 2.0, 3.0], "size": [2.0, 2.0, 2.0], "yaw": 30.0}],
        "miniature_ground": [], "doors": [{"way": [0.0, 5.0, 2.0, 2.7], "ground": [{"key": "b", "origin": [0.0, 1.0, 5.0], "points": [[1.0, 0.0, 2.0]]}]}]}


def ground(plan: dict) -> list[dict]:
    return plan["miniature_ground"] + [row for part in plan.get("doors", ()) for row in part["ground"]]


class Trunks(unittest.TestCase):
    def wall(self, wide: float, high: float = 3.6, **more) -> dict:
        return {"key": "a-wall", "part": "wall", "shape": "box", "origin": [1.0, high / 2, -4.75], "size": [wide, high, 0.5], "yaw": 0.0, "pitch": 0.0, "material": "plank", "colour": "ffffff", **more}

    def test_a_wall_is_closed_by_trunks_side_by_side_from_floor_to_eave(self):
        made = [row for row in living_wood.upright(self.wall(4.0), "north", False, TONES) if row["part"] == "vale_log"]
        edges = sorted((row["origin"][0] - row["size"][0] / 2, row["origin"][0] + row["size"][0] / 2) for row in made)
        self.assertAlmostEqual(edges[0][0], -1.0)
        self.assertAlmostEqual(edges[-1][1], 3.0)
        for (_, end), (start, _) in itertools.pairwise(edges):
            self.assertAlmostEqual(end, start, places=3)
        self.assertEqual({(row["origin"][1], row["size"][1]) for row in made}, {(1.8, 3.6)})

    def test_neighbouring_trunks_differ_and_every_tone_is_one_of_the_form(self):
        made = [row["colour"] for row in living_wood.upright(self.wall(6.0), "north", False, TONES) if row["part"] == "vale_log"]
        self.assertTrue(set(made) <= set(TONES))
        self.assertTrue(all(one != two for one, two in itertools.pairwise(made)))

    def test_a_strip_too_narrow_or_too_low_for_a_trunk_stays_a_board(self):
        for row in (self.wall(0.4), self.wall(3.0, 0.9)):
            made, = living_wood.upright(row, "north", False, TONES)
            self.assertEqual((made["part"], made["size"]), ("wall", row["size"]))
            self.assertIn(made["colour"], TONES)

    def test_tables_need_a_wall_without_a_way_and_leave_the_middle_free(self):
        way = Way("west", 0.0, 2.0, 2.7, (0.0, 0.0, 2.0, 2.7))
        with self.assertRaisesRegex(NoPlan, "a doorway stands"):
            living_wood.tables({"west": 1}, ROOM, [way], 3.6, TONES)
        with self.assertRaisesRegex(NoPlan, "no way round"):
            living_wood.tables({"west": 4}, ROOM, [], 3.6, TONES)
        with self.assertRaisesRegex(NoPlan, "no way round"):
            living_wood.tables({"west": 1}, [2.0, 2.0, 4.0, 4.0], [], 3.6, TONES)

    def test_a_mirror_needs_a_wall_of_its_own(self):
        way = Way("east", 0.0, 2.0, 2.7, (0.0, 0.0, 2.0, 2.7))
        for ways, touch in (([way], ()), ([], ("east",))):
            with self.assertRaisesRegex(NoPlan, "mirror is on the east"):
                living_wood.mirror("east", ROOM, ways, touch)

    def test_trunks_and_their_tables_are_refused_where_no_log_wall_stands(self):
        forms = whole_plan.forms()
        for change, words in (({"wall_material": {"is": "plank", "ours": "a fixture"}}, "trunks"), ({"trunks": {"is": ["7d756a"], "ours": "a fixture"}}, "two or more")):
            with self.subTest(words=words), self.assertRaisesRegex(NoPlan, words):
                whole_record.checked(BAR, {**copy.deepcopy(forms[BAR]), **change}, None)
        bare = {name: value for name, value in copy.deepcopy(forms[BAR]).items() if name != "trunks"}
        with self.assertRaisesRegex(NoPlan, "no trunk stands"):
            whole_record.checked(BAR, bare, None)


class Scale(unittest.TestCase):
    def test_every_metre_shrinks_and_a_turn_and_the_ways_measure_stay(self):
        made = drawn_scale.plan_at(PLAN, 0.5, (0.5, 0.5))
        self.assertEqual((made["size"], made["scale"], made["wall_top"], made["body"]), ([0.5, 0.5], 0.5, 1.8, [2.5] * 4))
        self.assertEqual(made["placements"][0], {"key": "a", "origin": [0.5, 1.0, 1.5], "size": [1.0, 1.0, 1.0], "yaw": 30.0})
        self.assertEqual(made["doors"][0]["way"], [0.0, 5.0, 2.0, 2.7])
        self.assertEqual(made["doors"][0]["ground"][0]["points"], [[0.5, 0.0, 1.0]])

    def test_a_house_at_full_scale_is_the_very_same_and_a_hearth_waits(self):
        self.assertIs(drawn_scale.plan_at(PLAN, 1.0, (1.0, 1.0)), PLAN)
        with self.assertRaisesRegex(drawn_scale.NoScale, "hearth"):
            drawn_scale.plan_at({**PLAN, "hearth": {}}, 0.5, (0.5, 0.5))


class TheInn(unittest.TestCase):
    """The two stored plans, each about the middle of its own room, the inn south of the bar."""

    @classmethod
    def setUpClass(cls):
        cls.plans = {room: json.loads((whole_houses.KIT / "whole" / f"{room}.json").read_text(encoding="utf-8")) for room in (BAR, INN)}

    def test_the_house_is_seven_by_thirteen_in_the_street_and_eleven_by_twenty_within(self):
        bar, inn = (self.plans[room]["body"] for room in (BAR, INN))
        self.assertEqual((bar[0] + bar[1], bar[2] + bar[3] + inn[2] + inn[3]), (7.15, 13.0))
        self.assertEqual(bar[:2], inn[:2])
        self.assertAlmostEqual((bar[0] + bar[1]) / SCALE, 11.0)
        self.assertAlmostEqual((bar[2] + bar[3] + inn[2] + inn[3]) / SCALE, 20.0)

    def test_the_halves_meet_at_the_line_and_neither_passes_it(self):
        half = self.plans[BAR]["size"][1] * float(P.CELL) / 2
        self.assertAlmostEqual(self.plans[BAR]["body"][3], half)
        self.assertAlmostEqual(self.plans[INN]["body"][2], half)
        for room, at, sign in ((BAR, 5, 1), (INN, 2, -1)):
            for row in self.plans[room]["placements"] + ground(self.plans[room]):
                self.assertLessEqual(checks.extents(row)[at] * sign, half + 0.01, (room, row["key"]))

    def test_each_plan_has_the_size_and_the_scale_the_hand_layer_gives_its_room(self):
        layer = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        for room, plan in self.plans.items():
            said = layer[whole_plan.forms()[room]["key"]]
            self.assertEqual((plan["size"], plan["scale"]), (said["size"]["cells"], said["scale"]))

    def test_the_way_from_north_to_south_is_open_through_both_rooms(self):
        wide, high = 2.0 * SCALE / 2 - 0.02, 2.7 * SCALE - 0.1
        for room in (BAR, INN):
            south = self.plans[room]["body"][3] if room == BAR else 0.0
            for row in self.plans[room]["placements"] + ground(self.plans[room]):
                box = checks.extents(row)
                stands = box[0] < wide and box[3] > -wide and box[1] < high and box[4] > 0.15 and box[2] < south
                self.assertFalse(stands, (room, row["key"], box))

    def test_the_tables_are_cut_from_trunks_in_the_wall_and_the_mirror_hangs_in_the_east(self):
        rows = ground(self.plans[BAR])
        tops = [row for row in rows if row["part"] == "table_top"]
        self.assertEqual(len(tops), 4)
        for top in tops:
            trunk = next(row for row in rows if row["key"] == top["key"].replace("/top", "/trunk") and row["origin"][0] * top["origin"][0] > 0)
            self.assertAlmostEqual(trunk["size"][1], self.plans[BAR]["wall_top"])
            self.assertGreater(abs(trunk["origin"][0]) + trunk["size"][0] / 2, self.plans[BAR]["inside"][0])
        self.assertEqual(len(self.plans[BAR]["stands"]), 4)
        for west, north, wide, deep in self.plans[BAR]["stands"]:
            top = next(box for box in map(checks.extents, tops) if abs(box[0] - west) < 0.01 and abs(box[2] - north) < 0.01)
            self.assertAlmostEqual(top[3], west + wide, places=2)
            self.assertAlmostEqual(top[5], north + deep, places=2)
        glass, = (row for row in ground(self.plans[INN]) if row["part"] == "mirror_glass")
        self.assertGreater(glass["origin"][0], 2.5)
        self.assertFalse([row for row in rows if row["part"] == "mirror_glass"])


if __name__ == "__main__":
    unittest.main()
