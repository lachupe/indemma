# tier: fast
"""FIX.1305: a ledge's course and its two legs, point by point, on made-up height grids: tests/fixtures/ledge_points.json holds each land, the way's
profile and what the planner makes of it, or that nothing stands there, and legs that are refused. The Python rule is held to it here, its Godot twin by
tests/ledge_points_smoke.gd, so the two give the same answer.

    python3 -m unittest tests.test_ledge_points
    python3 -m tests.test_ledge_points write      the fixture again from the Python rule, when the rule is meant to change
"""
import json
import math
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import vec32  # noqa: E402
from bake.side_pieces import way_clear  # noqa: E402
from bake.ways import ground_between, ledge_course, ledge_shelf  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "ledge_points.json")
STEP, LOW, COUNT = 2.0, -20.0, 29
DOORS = ((0.0, 0.0), (16.0, 0.0))


def sheer(x, _z):
    return 14.0 if x >= 8.0 else 0.0


LANDS = {
    "a sheer face": sheer,
    "a steep slope": lambda x, z: min(max((x - 6.0) * 1.8, 0.0), 9.0),
    "a face down the way": lambda x, z: 10.0 if x <= 8.0 else 0.0,
    "a pit at the foot of the first start": lambda x, z: -6.0 if x == 4.0 and z == -4.0 else sheer(x, z),
    "a rim that falls away behind one side": lambda x, z: 0.0 if x >= 10.0 and z <= -2.0 else sheer(x, z),
    "a rim that falls away on both sides": lambda x, z: 0.0 if x >= 10.0 and abs(z) >= 2.0 else sheer(x, z),
    "a boulder before the face": lambda x, z: 5.0 if x == 2.0 and z == 2.0 else sheer(x, z),
    "a narrow face": lambda x, z: 9.0 if x >= 8.0 and abs(z) < 4.0 else 0.0,
    "a trench before the face": lambda x, z: -6.0 if x == 6.0 and abs(z) >= 2.0 else sheer(x, z),
}


class Grid:
    def __init__(self, heights):
        self.heights = heights

    def at(self, x, z):
        u, w = (x - LOW) / STEP, (z - LOW) / STEP
        i, j = min(max(int(math.floor(u)), 0), COUNT - 2), min(max(int(math.floor(w)), 0), COUNT - 2)
        s, t = u - i, w - j
        a, b, c, d = self.heights[j][i], self.heights[j][i + 1], self.heights[j + 1][i], self.heights[j + 1][i + 1]
        return (a + (b - a) * s) * (1.0 - t) + (c + (d - c) * s) * t

    def at_many(self, xs, zs):
        return [self.at(x, z) for x, z in zip(xs, zs)]


def rows_of(land):
    return [[land(LOW + STEP * i, LOW + STEP * j) for i in range(COUNT)] for j in range(COUNT)]


def rounded(points):
    return [[round(n, 5) for n in p] for p in points]


def refused_legs(grid, way):
    course = [tuple(p) for p in way["course"]]
    treads = {"foot": course[1], "top": course[-2]}
    doors = {"foot": way["profile"][0], "top": way["profile"][-1]}
    if doors["foot"][1] > doors["top"][1]:
        doors = {"foot": doors["top"], "top": doors["foot"]}
    found = {}
    for name, end in treads.items():
        door = doors[name]
        count = int(math.ceil(math.hypot(end[0] - door[0], end[2] - door[2]) / 0.5))
        straight = [vec32.v3(*(door[n] + (end[n] - door[n]) * k / count for n in range(3))) for k in range(count - 1)]
        found["%s, level through the air" % name] = (name, [vec32.with_y(p, p[1] + 1.0) for p in straight])
        found["%s, level through the rock" % name] = (name, [vec32.with_y(p, p[1] - 1.0) for p in straight])
        found["%s, no leg" % name] = (name, [])
        found["%s, stopping short" % name] = (name, straight[:2])
    side = 1.0 if treads["foot"][2] > 0.0 else -1.0
    under = [vec32.v3(treads["foot"][0] - 0.3, 0.0, treads["foot"][2] - side * 0.5 * k) for k in range(8, 1, -1)]
    found["foot, under the lanes"] = ("foot", [vec32.with_y(p, grid.at(p[0], p[2])) for p in under])
    return found


def made():
    cases = []
    for name, land in LANDS.items():
        heights = rows_of(land)
        grid = Grid(heights)
        ends = [vec32.v3(x, grid.at(x, z), z) for x, z in DOORS]
        way = ground_between.between(grid, ends[0], ends[1], True, "ledge")
        case = {"name": name, "heights": heights, "profile": rounded(way["profile"]), "face": list(way["face"]),
                "course": rounded(way.get("course") or []), "legs": [rounded(leg) for leg in way.get("legs") or []],
                "shelf": rounded(ledge_shelf.room(way.get("course") or []))}
        if name == "a sheer face":
            case["refused"] = {word: {"end": end, "leg": rounded(leg)} for word, (end, leg) in refused_legs(grid, way).items()}
        cases.append(case)
    return {"_about": "Made by python3 -m tests.test_ledge_points write; read by it and by tests/ledge_points_smoke.gd. heights[j][i] is the land at "
                      "x = low + step * i, z = low + step * j, straight between.", "low": LOW, "step": STEP, "cases": cases}


def written(doc):
    return json.dumps(doc, separators=(",", ":")).replace('{"name"', '\n{"name"') + "\n"


def met(course):
    """For each turn, how far the lower lane is walked without a figure's height free: no rock of the lane above ends beside it (BODY) nor over it (HEAD_ROOM)."""
    points, room = ledge_shelf._frame(course), ledge_shelf.room(course)
    ends = ledge_shelf._turns(points)
    found = []
    for lane in range(len(ends) - 2):
        low, high = range(ends[lane], ends[lane + 1] + 1), range(ends[lane + 1] + 1, ends[lane + 2] + 1)
        length = 0.0
        for i, j in ((i, j) for i in low for j in high if abs(points[i][0] - points[j][0]) < 0.001):
            beside = points[i][1] - points[j][1] - room[j][1] >= ledge_shelf.BODY - 0.001
            above = points[j][2] - points[i][2] - min(room[j][2], 1.25) >= ledge_shelf.HEAD_ROOM - 0.001
            if not beside and not above:
                length += abs(points[i][0] - points[i - 1][0] if i else points[1][0] - points[0][0])
        found.append(length)
    return found


class LedgePoints(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(FIXTURE, encoding="utf-8") as handle:
            cls.cases = json.load(handle)["cases"]

    def near(self, got, wanted, said):
        self.assertEqual(len(got), len(wanted), said)
        for a, b in zip(got, wanted):
            self.assertLess(max(abs(p - q) for p, q in zip(a, b)), 0.002, said)

    def way(self, case):
        return {"profile": [vec32.v3(*p) for p in case["profile"]], "face": case["face"], "faces": [case["face"]]}

    def test_the_planner_makes_the_fixtures_points(self):
        for case in self.cases:
            course, legs = ledge_course.planned(Grid(case["heights"]).at, self.way(case))
            self.near(course, case["course"], case["name"])
            self.near(ledge_shelf.room(course), case["shelf"], case["name"])
            self.assertEqual(len(legs), len(case["legs"]), case["name"])
            for got, wanted in zip(legs, case["legs"]):
                self.near(got, wanted, case["name"])

    def test_every_leg_is_on_the_land_from_a_door_to_its_tread(self):
        for case in self.cases:
            if not case["course"]:
                continue
            at = Grid(case["heights"]).at
            self.assertTrue(ledge_course.holds(at, case["course"], case["legs"], 0.001), case["name"])
            self.assertEqual(sorted(leg[0] for leg in case["legs"]), sorted([case["profile"][0], case["profile"][-1]]), case["name"])
            for leg, end in zip(case["legs"], (case["course"][1], case["course"][-2])):
                for p in leg:
                    self.assertAlmostEqual(at(p[0], p[2]), p[1], 2, case["name"])
                self.assertLess(math.hypot(leg[-1][0] - end[0], leg[-1][2] - end[2]), 1.3, case["name"])

    def test_lanes_start_elsewhere_or_nowhere_where_the_land_carries_no_leg(self):
        by_name = {case["name"]: case for case in self.cases}
        for name in ("a pit at the foot of the first start", "a rim that falls away behind one side", "a rim that falls away on both sides",
                     "a trench before the face"):
            grid = Grid(by_name[name]["heights"])
            first = ledge_course.zigzag(grid.at, *ledge_course._frame(self.way(by_name[name]))[:4])
            self.assertTrue(ledge_course.ledge_whole(first) and ledge_course.against_face(grid.at, first), name)
            self.assertNotEqual(rounded(first), by_name[name]["course"], name)
        self.assertEqual([case["name"] for case in self.cases if not case["course"]], ["a rim that falls away on both sides"])

    def test_the_shelf_between_two_treads_stands_against_the_face_too(self):
        case = next(case for case in self.cases if case["name"] == "a boulder before the face")
        at = Grid(case["heights"]).at
        first = ledge_course.zigzag(at, *ledge_course._frame(self.way(case))[:4])
        for p in first[1:-1]:
            self.assertLessEqual(at(p[0], p[2]) - p[1], ledge_course.BURIED_MOST)
            self.assertLessEqual(p[1] - max(at(p[0] + u, p[2]) for u in ledge_course.BEHIND + (3.05,)), ledge_course.HANGING_MOST)
        self.assertTrue(ledge_course.ledge_whole(first))
        self.assertFalse(ledge_course.against_face(at, first))
        shelf = [p for p, _out in ledge_course.walked_shelf(case["course"])]
        self.assertLessEqual(max(math.dist(a, b) for a, b in zip(shelf, shelf[1:])), 0.75)
        self.assertTrue(ledge_course.against_face(at, case["course"], 0.001))

    def test_a_leg_through_rock_air_or_the_shelf_is_refused(self):
        case = next(case for case in self.cases if "refused" in case)
        at = Grid(case["heights"]).at
        for word, refused in case["refused"].items():
            end = case["course"][1 if refused["end"] == "foot" else -2]
            self.assertFalse(ledge_course.leg_walks(at, case["course"], refused["leg"], end), word)
            legs = [refused["leg"], case["legs"][1]] if refused["end"] == "foot" else [case["legs"][0], refused["leg"]]
            self.assertFalse(ledge_course.holds(at, case["course"], legs), word)

    def test_a_figure_stands_free_on_every_tread_but_where_two_short_lanes_meet(self):
        turns = 0
        for case in self.cases:
            if not case["course"]:
                continue
            found = met(case["course"])
            turns += len(found)
            if case["name"] == "a narrow face":
                self.assertGreater(len(found), 1)
                self.assertLess(max(found), 1.6, case["name"])
            else:
                self.assertEqual(sum(found), 0.0, case["name"])
        self.assertGreater(turns, 10)

    def test_the_shelf_a_leg_keeps_clear_of_is_the_one_drawn(self):
        with open(os.path.join(ROOT, "src", "runtime", "rooms", "ground_way_builder.gd"), encoding="utf-8") as handle:
            drawn = handle.read()
        self.assertEqual(float(re.search(r"^const LEDGE_HALF: float = ([0-9.]+)$", drawn, re.M).group(1)), ledge_course.SHELF_OUT)
        self.assertEqual(float(re.search(r"^const LEDGE_UNDER := Vector3\(([0-9.]+),", drawn, re.M).group(1)), ledge_course.SHELF_UNDER)
        self.assertEqual(way_clear.HEAD_ROOM, ledge_course.HEAD_ROOM)


if __name__ == "__main__":
    if sys.argv[1:] == ["write"]:
        with open(FIXTURE, "w", encoding="utf-8") as out:
            out.write(written(made()))
    else:
        unittest.main()
