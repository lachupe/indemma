"""A room without a ceiling of its own: what one sees through the holes of its roof from within is the sky one sees in them from above."""
from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import checks, open_roof, whole_plan, whole_record  # noqa: E402
from tools.house_lab.whole_openings import SIDES  # noqa: E402

ROOM = "21422"
STEP = 0.1
FAR = 60.0
TONGUE = 4
EYES = ((0.0, 1.7, 0.0), (4.5, 1.7, 4.5), (-4.5, 1.7, -4.5), (-4.5, 1.0, 3.0), (3.0, 1.0, -4.5))
BARE = {"bare_rafter", "bare_batten"}


def planes_of(row: dict) -> list[tuple[float, ...]]:
    """The outward planes (x, y, z, distance) of a convex piece."""
    if row["shape"] == "box":
        low, high = (checks.extents(row)[at:at + 3] for at in (0, 3))
        return [(*(float(sign) if axis == at else 0.0 for axis in range(3)), sign * (high if sign > 0 else low)[at]) for at in range(3) for sign in (1, -1)]
    points = [tuple(row["origin"][at] + point[at] for at in range(3)) for point in row["points"]]
    middle = [sum(point[at] for point in points) / len(points) for at in range(3)]
    found = []
    for face in row["faces"]:
        a, b, c = (points[at] for at in face[:3])
        u, v = [b[at] - a[at] for at in range(3)], [c[at] - a[at] for at in range(3)]
        n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
        size = math.sqrt(sum(part * part for part in n))
        if size < 1e-9:
            continue
        n = [part / size for part in n]
        reach = sum(n[at] * a[at] for at in range(3))
        if sum(n[at] * middle[at] for at in range(3)) > reach:
            n, reach = [-part for part in n], -reach
        found.append((*n, reach))
    return found


def meets(planes: list[tuple[float, ...]], start: tuple, way: tuple) -> bool:
    near, far = 0.0, FAR
    for plane in planes:
        over = sum(plane[at] * start[at] for at in range(3)) - plane[3]
        pace = sum(plane[at] * way[at] for at in range(3))
        if abs(pace) < 1e-12:
            if over > 0:
                return False
        elif pace > 0:
            far = min(far, -over / pace)
        else:
            near = max(near, -over / pace)
        if near > far:
            return False
    return True


class TheOpenRoof(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plan = json.loads((ROOT / "data/house_kit/whole" / f"{ROOM}.json").read_text(encoding="utf-8"))
        cls.form = whole_plan.forms()[ROOM]
        cls.body = whole_plan.Body(*cls.plan["body"])
        cls.solids = [(row, planes_of(row)) for row in cls.plan["placements"] + cls.plan["miniature_ground"] if row["shape"] in ("box", "hull")]
        cls.inner = min(cls.plan["inside"])
        count = int(cls.inner / STEP)
        cls.spots = [(x * STEP, z * STEP) for x in range(-count, count + 1) for z in range(-count, count + 1)]
        cls.torn = {spot for spot in cls.spots if not cls.over(spot, BARE)}
        cls.sky = {spot for spot in cls.torn if not cls.over(spot, set())}

    @classmethod
    def over(cls, spot, skipped):
        return any(meets(planes, (spot[0], cls.plan["wall_top"] + 0.1, spot[1]), (0.0, 1.0, 0.0)) for row, planes in cls.solids if row["layer"] == "roof" and row["part"] not in skipped)

    def test_the_holes_go_through_and_keep_off_the_walls(self):
        left = {(round(x / STEP), round(z / STEP)) for x, z in self.torn}
        holes = []
        while left:
            edge, hole = [left.pop()], []
            while edge:
                x, z = edge.pop()
                hole.append((x, z))
                beside = {at for at in left if max(abs(at[0] - x), abs(at[1] - z)) <= TONGUE}
                left -= beside
                edge += beside
            holes.append(hole)
        self.assertGreaterEqual(len(holes), 1)
        for hole in holes:
            self.assertGreater(len(hole) * STEP * STEP, 0.5)
        self.assertLess(max(max(abs(x), abs(z)) for x, z in self.torn), self.inner - 0.4)
        self.assertGreater(len(self.sky), len(self.torn) / 2)

    def test_no_look_from_within_gets_out_but_through_a_hole(self):
        out = 0
        for eye in EYES:
            for turn in range(0, 360, 4):
                for lift in range(4, 90, 4):
                    flat = math.cos(math.radians(lift))
                    way = (flat * math.cos(math.radians(turn)), math.sin(math.radians(lift)), flat * math.sin(math.radians(turn)))
                    wall = min((self.inner - math.copysign(1, way[at]) * eye[at]) / abs(way[at]) if abs(way[at]) > 1e-9 else FAR for at in (0, 2))
                    if eye[1] + wall * way[1] < self.plan["wall_top"] - 0.3 or any(meets(planes, eye, way) for _, planes in self.solids):
                        continue
                    out += 1
                    pitch = math.tan(math.radians(self.form["roof_pitch"]["is"]))
                    ridge = self.plan["wall_top"] + self.body.line("north") * pitch
                    at = min((ridge - eye[1] - side * eye[2] * pitch) / rise for side in (1, -1) if (rise := way[1] + side * way[2] * pitch) > 1e-9)
                    spot = (eye[0] + at * way[0], eye[2] + at * way[2])
                    self.assertTrue(any(math.dist(spot, torn) < 3 * STEP for torn in self.torn), (eye, turn, lift, spot))
        self.assertGreater(out, 20)

    def test_the_light_in_the_gable_is_cut_through_the_wall(self):
        side = self.form["gable_light"]["is"]
        sign = SIDES[side][1]
        high = self.plan["wall_top"] + open_roof.LIGHT_OVER + open_roof.LIGHT_HIGH / 2
        for along in (-0.3, 0.0, 0.3):
            self.assertEqual({row["part"] for row, planes in self.solids if meets(planes, (sign * self.inner, high, along), (sign, 0.0, 0.0))}, {"blind_glass"})
        self.assertIn("gable", {row["part"] for row, planes in self.solids if meets(planes, (-sign * self.inner, high, 0.0), (-sign, 0.0, 0.0))})

    def test_the_house_has_as_many_openings_as_the_one_it_replaces(self):
        panes = [row for row in self.plan["miniature_ground"] if row["part"] == "blind_glass"]
        self.assertEqual({side: sum(row["key"].startswith(f"{side}/") for row in panes) for side in SIDES}, self.form["windows"]["is"])
        self.assertEqual(sum(row["part"] == "blind_glass" for row in self.plan["placements"]), int(bool(self.form.get("gable_light", {}).get("is"))))
        self.assertEqual([row["key"].split("/")[0] for row in self.plan["miniature_ground"] if row["part"] == "gate" and row["key"].endswith("/lintel")], [side for side, frame in self.plan["frames"]["0.0"].items() if frame["way"]])

    def test_the_house_keeps_within_its_room(self):
        for row in self.plan["placements"] + self.plan["miniature_ground"]:
            box = checks.extents(row)
            self.assertLess(max(abs(box[at]) for at in (0, 2, 3, 5)), 8.0, row["key"])


class Refusals(unittest.TestCase):
    BODY = whole_plan.Body(6.0, 6.0, 6.0, 6.0)

    def form(self, **fields):
        return {"roof_form": {"is": "gable"}, "roof_ends": {"is": "gable"}, "roof_pitch": {"is": 38}, **{name: {"is": value} for name, value in fields.items()}}

    def test_only_a_gable_roof_shows_its_rafters(self):
        for fields in ({"roof_form": "low"}, {"roof_ends": "hip"}, {"roof_broken": "half0"}):
            with self.subTest(fields=fields), self.assertRaisesRegex(whole_plan.NoPlan, "ceiling"):
                open_roof.opened(self.form(**fields), self.BODY, 3.4, "x", [])

    def test_the_rafters_reach_from_the_ridge_to_the_wall_whichever_way_it_runs(self):
        for axis in ("x", "z"):
            rows = [row for row in open_roof.opened(self.form(roof_broken="holed0"), self.BODY, 3.4, axis, [{"part": "bare_rafter"}]) if row["part"] == "bare_rafter"]
            across = 2 if axis == "x" else 0
            for row in rows:
                box = checks.extents(row)
                self.assertAlmostEqual(min(abs(box[across]), abs(box[across + 3])), 0.0)
                self.assertGreater(max(abs(box[across]), abs(box[across + 3])), 5.0)

    def test_a_light_needs_a_gable_end_and_room_in_it(self):
        gable = {"key": "g", "part": "gable", "origin": [5.5, 5.0, 0.0]}
        with self.assertRaisesRegex(whole_plan.NoPlan, "no gable end"):
            open_roof.lit([gable], self.BODY, "north", 3.4, 38)
        with self.assertRaisesRegex(whole_plan.NoPlan, "too low"):
            open_roof.lit([gable], self.BODY, "east", 3.4, 15)

    def test_the_fields_take_no_other_value(self):
        for field, wrong in (("ceiling", "boards"), ("gable_light", "up")):
            self.assertFalse(whole_record.FIELDS[field][0](wrong))


if __name__ == "__main__":
    unittest.main()
