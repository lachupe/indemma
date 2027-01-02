"""The homes that keep their share of a village roof of the elves, with a carved entrance or tied drapes."""
from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

from tools.house_lab import checks, elven_front, parts, whole_houses, whole_plan, whole_record

ROOT = Path(__file__).resolve().parents[1]
OUT = {"west": (0, -1), "east": (3, 1), "north": (2, -1), "south": (5, 1)}
SMALL, TIDY = "112969", "113220"
STORE, ARMS = "1740", "1741"
SUPPORT = {elven_front.FORKED: "post", elven_front.LEAFED: "stem"}
CELL = float(parts.CELL)
NEAR = 0.01


class ElvenFronts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.forms = whole_plan.forms()
        cls.plans = {row["design"]: whole_houses.plan_of(row) for row in whole_houses.stored()}

    def homes(self, field: str) -> list[tuple[str, dict, dict]]:
        found = [(room, form, self.plans[room]) for room, form in self.forms.items() if field in form]
        self.assertTrue(found, f"no home says {field}")
        return found

    def slopes(self, room: str) -> list[dict]:
        return [dict(row, local={"origin": row["origin"]}) for row in self.plans[room]["placements"] if row["part"] == "roof_plane"]

    def test_the_small_and_the_tidy_house_each_have_a_plan_of_their_own(self):
        for room in (SMALL, TIDY):
            with self.subTest(room=room):
                self.assertIn(room, self.forms)
                self.assertIn(room, self.plans)
                self.assertLessEqual({"roof_kept", "entrance"}, self.forms[room].keys())
        self.assertIn("drapes", self.forms[TIDY])

    def test_each_home_under_the_one_roof_has_its_own_entrance_to_the_west(self):
        drawn = {}
        for room, party in ((SMALL, "south"), (TIDY, "north")):
            plan = self.plans[room]
            ways = {side: held["way"] for side, held in plan["frames"][whole_plan.ROOM].items() if held["way"]}
            at, sign = OUT[party]
            line = plan["size"][1] * CELL / 2
            carved = [row for row in plan["miniature_ground"] if "/entrance/" in row["key"]]
            with self.subTest(room=room):
                self.assertEqual(list(ways), ["west"])
                self.assertTrue(carved)
                self.assertLess(max(checks.extents(row)[at] * sign for row in carved), line)
                wall = plan["body"][whole_plan.Body._fields.index("west")]
                self.assertLess(max(checks.extents(row)[0] for row in carved if row["part"] != "front_arch"), -wall + 0.01)
                _, along, wide, _ = ways["west"]
                beside = {hand: next(checks.extents(row) for row in carved if row["key"].endswith(f"/{SUPPORT[self.forms[room]['entrance']['is']]}-{hand}")) for hand in ("left", "right")}
                self.assertLess(beside["left"][5], along - wide / 2)
                self.assertGreater(beside["right"][2], along + wide / 2)
            drawn[room] = {row["key"].split("/entrance/")[1] for row in carved if row["part"] != "front_arch"}
        self.assertNotEqual(self.forms[SMALL]["entrance"]["is"], self.forms[TIDY]["entrance"]["is"])
        self.assertTrue(drawn[SMALL] and drawn[TIDY])
        self.assertFalse(drawn[SMALL] & drawn[TIDY])

    def test_a_solid_wall_parts_the_two_homes(self):
        for room, party in ((SMALL, "south"), (TIDY, "north")):
            plan = self.plans[room]
            at, sign = OUT[party]
            low, high = whole_plan.Body(*plan["body"]).reach(party)
            line = plan["size"][1] * CELL / 2 - NEAR
            boxes = [checks.extents(row) for row in plan["miniature_ground"] if row["role"] in ("exterior", "solid")]
            reached = low
            for box in sorted(box for box in boxes if box[at] * sign > line and box[1] < NEAR and box[4] > plan["wall_top"] - NEAR):
                if box[0] <= reached + NEAR:
                    reached = max(reached, box[3])
            with self.subTest(room=room):
                self.assertGreaterEqual(reached, high - NEAR)

    def test_the_roof_runs_on_from_one_home_to_the_next(self):
        line = self.plans[SMALL]["size"][1] * CELL / 2
        for x in range(-8, 9):
            ends = []
            for room, z in ((SMALL, line), (TIDY, -line)):
                cuts = [cut for row in self.slopes(room) if (cut := checks.hull_section(row, float(x), z - math.copysign(NEAR, z)))]
                with self.subTest(room=room, x=x):
                    self.assertTrue(cuts)
                ends.append((min(cut[0] for cut in cuts), max(cut[1] for cut in cuts)) if cuts else (0.0, 0.0))
            with self.subTest(x=x):
                self.assertAlmostEqual(ends[0][0], ends[1][0], places=2)
                self.assertAlmostEqual(ends[0][1], ends[1][1], places=2)

    def test_the_two_shops_are_open_to_both_streets_and_closed_to_each_other(self):
        for room, party in ((STORE, "north"), (ARMS, "south")):
            plan = self.plans[room]
            held = plan["frames"][whole_plan.ROOM]
            ground = plan["miniature_ground"]
            at, sign = OUT[party]
            with self.subTest(room=room):
                self.assertEqual({side for side in held if held[side]["way"]}, {"west", "east"})
                self.assertEqual(plan["body"][whole_plan.Body._fields.index(party)], plan["size"][1] * CELL / 2)
                self.assertLessEqual(max(checks.extents(ground[i])[at] * sign for i in held[party]["rows"]), plan["size"][1] * CELL / 2 + NEAR)
                self.assertFalse([row["key"] for row in ground if "hinge" in row["key"]], "a passage that never had a leaf has no hinges")
                for side in ("west", "east"):
                    low, high = -held[side]["way"][2] / 2 + NEAR, held[side]["way"][2] / 2 - NEAR
                    inside = [row["key"] for row in (ground[i] for i in held[side]["rows"])
                              if checks.extents(row)[2] < high and checks.extents(row)[5] > low and checks.extents(row)[1] < held[side]["way"][3] - NEAR and checks.extents(row)[4] > 0.3]
                    self.assertEqual(inside, [], f"the {side} passage is free")
        self.assertNotEqual(self.forms[STORE]["wall_material"]["is"], self.forms[ARMS]["wall_material"]["is"])

    def test_the_village_roof_stays_piece_for_piece(self):
        for room, form, plan in self.homes("roof_kept"):
            seen = {row["key"]: row for row in plan["placements"]}
            for row in elven_front.share(room):
                with self.subTest(room=room, key=row["key"]):
                    if row["part"] == "gable":
                        self.assertEqual(seen[row["key"]]["colour"], form["wall_colour"]["is"])
                        self.assertAlmostEqual(checks.extents(seen[row["key"]])[4], checks.extents(row)[4], places=3)
                    else:
                        self.assertEqual(seen[row["key"]], row)

    def test_the_arch_closes_the_head_in_the_plane_of_the_leaves_alone(self):
        for room, _, plan in self.homes("entrance"):
            for side, held in plan["frames"][whole_plan.ROOM].items():
                if not held["way"]:
                    continue
                at, sign = OUT[side]
                plane = abs(held["way"][0 if at % 3 == 0 else 1])
                rows = [checks.extents(plan["miniature_ground"][i]) for i in held["rows"] if plan["miniature_ground"][i]["part"] == "front_arch"]
                with self.subTest(room=room, side=side):
                    self.assertTrue(rows)
                    self.assertLess(max(abs(box[end] * sign - plane) for box in rows for end in (at, (at + 3) % 6)), 0.06)
                    self.assertAlmostEqual(max(box[4] for box in rows), held["way"][3], places=3)

    def test_what_stands_before_the_doorway_leaves_it_free(self):
        for room, _, plan in self.homes("entrance"):
            for side, held in plan["frames"][whole_plan.ROOM].items():
                if not held["way"]:
                    continue
                at, sign = OUT[side]
                along = 2 if at % 3 == 0 else 0
                wall = plan["body"][whole_plan.Body._fields.index(side)]
                for row in plan["miniature_ground"]:
                    box = checks.extents(row)
                    if "/entrance/" in row["key"] and max(box[at] * sign, box[(at + 3) % 6] * sign) > wall + 0.01 and box[1] < held["way"][3] - 0.05:
                        with self.subTest(room=room, key=row["key"]):
                            self.assertTrue(box[along] > held["way"][2] / 2 or box[along + 3] < -held["way"][2] / 2)

    def test_every_window_of_a_draped_home_has_its_pair(self):
        for room, form, plan in self.homes("drapes"):
            panes = [row for row in plan["miniature_ground"] if row["part"] == "blind_glass"]
            ties = [row for row in plan["miniature_ground"] if row["key"].endswith("/tie")]
            with self.subTest(room=room):
                self.assertTrue(panes)
                self.assertEqual(len(ties), 2 * len(panes))
                for tie in ties:
                    cloth = [checks.extents(row) for row in plan["miniature_ground"] if row["key"].startswith(tie["key"].removesuffix("tie") + "fold-")]
                    self.assertTrue(cloth, tie["key"])
                    self.assertLess(min(box[1] for box in cloth), checks.extents(tie)[1])
                    self.assertGreater(max(box[4] for box in cloth), checks.extents(tie)[4])
                self.assertEqual({row["colour"] for row in ties}, set(form["drapes"]["is"]["colours"]))

    def test_a_kept_roof_takes_no_roof_work_of_its_own(self):
        for room, form, _ in self.homes("roof_kept"):
            with self.subTest(room=room), self.assertRaises(whole_record.NoPlan):
                whole_record.checked(room, {**form, "beams": {"is": 3, "ours": "a test"}})

    def test_a_room_under_no_village_roof_is_refused(self):
        strangers = [room for room in self.forms if room not in json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]]
        with self.assertRaises(whole_record.NoPlan):
            elven_front.share(strangers[0])


if __name__ == "__main__":
    unittest.main()
