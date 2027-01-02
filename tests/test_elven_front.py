"""The homes that keep their share of a village roof of the elves, with a carved entrance or tied drapes."""
from __future__ import annotations

import json
import unittest
from pathlib import Path

from tools.house_lab import checks, elven_front, whole_houses, whole_plan, whole_record

ROOT = Path(__file__).resolve().parents[1]
OUT = {"west": (0, -1), "east": (3, 1), "north": (2, -1), "south": (5, 1)}


class ElvenFronts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.forms = whole_plan.forms()
        cls.plans = {row["design"]: whole_houses.plan_of(row) for row in whole_houses.stored()}

    def homes(self, field: str) -> list[tuple[str, dict, dict]]:
        return [(room, form, self.plans[room]) for room, form in self.forms.items() if field in form]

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
