from __future__ import annotations

import json
import math
import unittest

from tools.house_lab import checks, whole_houses, whole_plan, whole_size


def drawn(value: float, reach: float) -> float:
    return math.copysign(reach - (7.5 - abs(value)) if abs(value) > 6.5 else abs(value) * (reach - 1) / 6.5, value)


class Provisions(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pieces = json.loads((whole_plan.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
        cls.plans = [(whole_houses.plan_of(row), whole_size.shown_in({}, whole_size.hand_rooms()[row["key"]]))
                     for row in whole_houses.stored() if whole_plan.choice(whole_plan.forms()[row["design"]], "provisions")]

    def test_jars_rest_on_boards_clear_of_the_stove_pipe(self):
        self.assertTrue(self.plans)
        for plan, items in self.plans:
            boards = [checks.extents(p) for p in plan["miniature_ground"] if p["part"] == "spice_shelf"]
            self.assertEqual([item["prop"] for item in items if item["prop"].split("@")[0] in ("stove", "hearth")], ["stove@east"])
            stove, middle = plan["hearth"]["at"]
            pipe = (stove + 0.2 + 0.18, middle + 0.22)
            stack = next(checks.extents(p) for p in plan["placements"] if p["part"] == "chimney")
            for axis, at in zip((0, 2), pipe, strict=True):
                self.assertLess(stack[axis], at - 0.07)
                self.assertGreater(stack[axis + 3], at + 0.07)
            self.assertTrue(all(b[5] < pipe[1] - 0.07 or b[2] > pipe[1] + 0.07 for b in boards))
            jars = [item for item in items if item["prop"] == "pot"]
            self.assertTrue(jars)
            for item in jars:
                self.assertEqual((item["anchor"], item["side"]), ("wall", "east"))
                _, east, north, south = plan["inside"]
                x = drawn(whole_plan.CELL / 2 - item["off"], east)
                z = drawn(whole_plan.CELL * (item["along"] - 0.5), south if item["along"] > 0.5 else north)
                piece = self.pieces[item["pieces"][0]]
                radius = math.hypot(piece["width"], piece["depth"]) * item["height"] / piece["height"] / 2
                self.assertTrue(any(b[0] <= x - radius and x + radius <= b[3] and b[2] <= z - radius and z + radius <= b[5] and abs(b[4] - item["up"]) < 0.001 for b in boards))

    def test_rugs_and_hanging_meat_leave_an_open_approach(self):
        for plan, items in self.plans:
            rugs = []
            for item in items:
                if item["prop"] != "rug":
                    continue
                self.assertEqual((item["anchor"], item["facing"]), ("floor", 90.0))
                piece = self.pieces[item["pieces"][0]]
                scale = item["height"] / piece["height"]
                x, z = item["at"]
                west, east, north, south = plan["inside"]
                x, z = drawn(x, east if x >= 0 else west), drawn(-z, north if z >= 0 else south)
                half, deep = piece["depth"] * scale / 2, piece["width"] * scale / 2
                self.assertGreaterEqual(abs(x) - half, 0.9)
                self.assertTrue(-west + half < x < east - half and -north + deep < z < south - deep)
                self.assertTrue(all(abs(x - a) > half + w or abs(z - b) > deep + d for a, b, w, d in rugs))
                rugs.append((x, z, half, deep))
            self.assertGreater(len(rugs), 1)
            meats = [p for p in plan["miniature_ground"] if p["part"] == "haunch"]
            self.assertTrue(meats)
            for meat in meats:
                self.assertGreater(min(p[1] for p in meat["points"]) + meat["origin"][1], 2.2)
                self.assertGreater(abs(meat["origin"][0]) - meat["size"][0] / 2, 0.9)
