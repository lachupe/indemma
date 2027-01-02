"""The town houses whose upper storeys stay when the ground storey is drawn from one plan (`crown_kept`)."""
from __future__ import annotations

import copy
import json
import unittest
from pathlib import Path
from unittest import mock

from bake.shared.grid import LEVEL_HEIGHT
from tools.house_lab import checks, kept_storeys, shared_place, whole_houses, whole_plan, whole_record

ROOT = Path(__file__).resolve().parents[1]
BAKERY = "3882"
TOWN = ("3860", "3882", "3887", "3888", "3924", "3925")
SIDES = {"west": (0, -1), "east": (3, 1), "north": (2, -1), "south": (5, 1)}
NEAR = 0.005


class KeptStoreys(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.form = whole_plan.forms()[BAKERY]
        cls.plan = whole_houses.plan_of(next(row for row in whole_houses.stored() if row["rooms"] == [BAKERY]))
        cls.crown = json.loads((ROOT / "data/house_kit/fornost_crowns.json").read_text(encoding="utf-8"))["crowns"][BAKERY]
        cls.above = [row for row in cls.crown["placements"] if not row.get("ground")]
        cls.body = whole_plan.Body(**cls.form["body"]["is"])

    def test_every_row_over_the_seam_stays_piece_for_piece_one_storey_up(self):
        self.assertEqual(len(self.plan["placements"]), len(self.above))
        for kept, row in zip(self.plan["placements"], self.above, strict=True):
            with self.subTest(key=row["key"]):
                self.assertEqual({**kept, "origin": row["origin"]}, row)
                self.assertEqual([kept["origin"][0], kept["origin"][2]], [row["origin"][0], row["origin"][2]])
                self.assertAlmostEqual(kept["origin"][1], row["origin"][1] + LEVEL_HEIGHT, places=4)

    def test_its_windows_and_its_chimney_are_all_there_and_the_windows_say_their_storey(self):
        parts = [row["part"] for row in self.plan["placements"]]
        for part, count in (("blind_glass", 3), ("window_hood", 3), ("shutter", 6), ("chimney", 1), ("chimney_cap", 1), ("chimney_pot", 1)):
            with self.subTest(part=part):
                self.assertEqual(parts.count(part), count)
        self.assertEqual({row["key"].split("/")[0] for row in self.plan["placements"] if row["part"] == "blind_glass"}, {"s1"})

    def test_the_old_ground_storey_is_drawn_no_more(self):
        self.assertFalse([row["key"] for row in self.plan["placements"] if row.get("ground")])
        keys = [row["key"] for row in self.plan["placements"] + self.plan["miniature_ground"]]
        self.assertEqual(len(keys), len(set(keys)))
        self.assertFalse([row["key"] for row in self.plan["miniature_ground"] if checks.extents(row)[4] > LEVEL_HEIGHT + NEAR])
        self.assertFalse([row["key"] for row in self.plan["placements"] if checks.extents(row)[1] < LEVEL_HEIGHT - NEAR and not row["key"].startswith("roof/")])

    def test_the_two_storeys_meet_on_one_line_and_one_height(self):
        ground = [checks.extents(row) for row in self.plan["miniature_ground"] if row["part"] in ("wall", "base_course", "storey_course", "quoin") and row["role"] not in ("interior", "detail")]
        upper = [checks.extents(row) for row in self.plan["placements"] if row["part"] == "base_course" and row["role"] == "exterior"]
        for side, (at, sign) in SIDES.items():
            with self.subTest(side=side):
                self.assertAlmostEqual(max(box[at] * sign for box in ground), max(box[at] * sign for box in upper), places=2)
        self.assertAlmostEqual(max(checks.extents(row)[4] for row in self.plan["miniature_ground"]), min(box[1] for box in upper), places=2)

    def test_it_is_one_stone_from_the_street_to_the_eaves(self):
        tone = {row["colour"] for row in self.above if row["part"] in ("base_course", "quoin")}
        self.assertEqual(len(tone), 1)
        outside = [row for row in self.plan["miniature_ground"] if row["part"] in ("wall", "wall_half", "base_course", "storey_course", "quoin") and row["role"] != "interior" and "/reveal-" not in row["key"]]
        framed = [row for row in self.plan["miniature_ground"] if row["part"] == "gate" and "/reveal-" not in row["key"]]
        self.assertEqual(len(framed), 3)
        self.assertFalse([row["key"] for row in self.plan["miniature_ground"] if row["part"] == "post_outside"])
        self.assertEqual({(row["material"], row["colour"]) for row in outside + framed}, {("stone", *tone)})

    def test_a_party_wall_is_flush_and_has_no_window(self):
        for side in ("west", "north"):
            at, sign = SIDES[side]
            with self.subTest(side=side):
                self.assertLessEqual(max(checks.extents(row)[at] * sign for row in self.plan["miniature_ground"]), 8.0 + NEAR)
        self.assertFalse([row["key"] for row in self.plan["miniature_ground"] if row["part"] == "blind_glass"])

    def test_the_corner_of_two_party_walls_leaves_no_stub_and_no_gap_in_the_room(self):
        west, north = self.plan["inside"][0], self.plan["inside"][2]
        corner = [checks.extents(row) for row in self.plan["miniature_ground"] if row["part"] in ("wall", "wall_half", "plain_end", "base_course")]
        self.assertFalse([box for box in corner if box[0] < -7.0 and box[2] < -7.0 and box[3] > -west + NEAR and box[5] > -north + NEAR and box[3] < 0 and box[5] < 0])
        for step in range(20):
            along = 7.02 + step * 0.048
            for x, z in ((-along, -north - 0.01), (-west - 0.01, -along)):
                with self.subTest(x=x, z=z):
                    self.assertTrue(any(box[0] - NEAR <= x <= box[3] + NEAR and box[2] - NEAR <= z <= box[5] + NEAR for box in corner))

    def test_each_of_the_six_town_houses_has_a_clean_seam(self):
        for room in TOWN:
            with self.subTest(room=room):
                below, above = kept_storeys.parted(room)
                self.assertTrue(below and above)
                self.assertEqual(len(below) + len(above), len(kept_storeys.crowns()[room]["placements"]))

    def test_walls_that_miss_the_storey_over_them_are_refused(self):
        with self.assertRaisesRegex(whole_plan.NoPlan, "tall is 4.2"):
            kept_storeys.covered(BAKERY, self.body, 4.2)
        with self.assertRaisesRegex(whole_plan.NoPlan, "body east is 8.46"):
            kept_storeys.covered(BAKERY, self.body._replace(east=8.46), LEVEL_HEIGHT)

    def test_a_crown_that_cannot_be_kept_is_refused(self):
        for room, why in (("1390", "no town crown"), ("3914", "no town crown"), ("3858", "board")):
            with self.subTest(room=room), self.assertRaisesRegex(whole_plan.NoPlan, why):
                kept_storeys.parted(room)
        crossed = copy.deepcopy(kept_storeys.crowns())
        next(row for row in crossed[BAKERY]["placements"] if row["part"] == "quoin" and row.get("ground"))["size"][1] += 1.0
        with mock.patch.object(kept_storeys, "crowns", return_value=crossed), self.assertRaisesRegex(whole_plan.NoPlan, "cross the seam"):
            kept_storeys.parted(BAKERY)

    def test_a_form_has_no_roof_of_its_own_beside_the_kept_one(self):
        with self.assertRaisesRegex(whole_plan.NoPlan, "chimney belongs to a roof of its own"):
            whole_record.checked(BAKERY, {**self.form, "chimney": {"is": "east", "ours": "a trial"}})

    def test_a_town_house_of_two_storeys_has_to_keep_them(self):
        building = shared_place.Building(BAKERY, "space:fornost-erain", "fornost_crown", {"west": "flush", "north": "flush"})
        shared_place.within_plot(building, self.plan)
        bare = {BAKERY: {name: row for name, row in self.form.items() if name != "crown_kept"}}
        with mock.patch.object(whole_plan, "forms", return_value=bare), self.assertRaisesRegex(shared_place.NoRow, "does not keep them"):
            shared_place.within_plot(building, self.plan)


if __name__ == "__main__":
    unittest.main()
