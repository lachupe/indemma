# tier: fast
"""FIX.1305: a ledge's course and its two legs, point by point, on made-up height grids: tests/fixtures/ledge_points.json holds each land, the way's
profile and what the planner makes of it, or that nothing stands there, and legs that are refused. The Python rule is held to it here, its Godot twin by
tests/ledge_points_smoke.gd, so the two give the same answer.

    python3 -m unittest tests.test_ledge_points
    python3 -m tests.test_ledge_points write      the fixture again from the Python rule, when the rule is meant to change
"""
import itertools
import json
import math
import os
import re
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import vec32  # noqa: E402
from bake.side_pieces import way_clear  # noqa: E402
from bake.ways import ground_between, ledge_course, ledge_shelf  # noqa: E402
from tests import ledge_walk  # noqa: E402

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
    "a tall face whose foot and rim slope along it": lambda x, z: 15.0 + 0.3 * z if x >= 8.0 else 0.3 * z,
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
        return [self.at(x, z) for x, z in zip(xs, zs, strict=True)]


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
    lip = treads["foot"][0] - 1.0
    beside = [vec32.v3(lip, 0.0, treads["foot"][2] - side * 0.5 * k) for k in range(8, 0, -1)] + [vec32.v3(lip, 0.0, treads["foot"][2])]
    found["foot, over the lip of the first lane"] = ("foot", [vec32.with_y(p, grid.at(p[0], p[2])) for p in beside])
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
                "shelf": [], "cuts": [], "walk": {}}
        if case["course"]:
            course, legs = [tuple(p) for p in case["course"]], case["legs"]
            case["shelf"] = rounded(ledge_shelf.room(course, legs))
            case["cuts"] = [[round(n, 4) for p in points for n in p] for _along, _room, points in ledge_walk.cuts(course, legs)]
            case["walk"] = {part: round(got["body"], 2) for part, got in ledge_walk.sweep(course, legs).items()}
        if name == "a sheer face":
            case["refused"] = {word: {"end": end, "leg": rounded(leg)} for word, (end, leg) in refused_legs(grid, way).items()}
        cases.append(case)
    return {"_about": "Made by python3 -m tests.test_ledge_points write; read by it and by tests/ledge_points_smoke.gd. heights[j][i] is the land at "
                      "x = low + step * i, z = low + step * j, straight between.", "low": LOW, "step": STEP, "cases": cases}


def written(doc):
    return json.dumps(doc, separators=(",", ":")).replace('{"name"', '\n{"name"') + "\n"


class LedgePoints(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(FIXTURE, encoding="utf-8") as handle:
            cls.cases = json.load(handle)["cases"]

    def near(self, got, wanted, said):
        self.assertEqual(len(got), len(wanted), said)
        for a, b in zip(got, wanted, strict=True):
            self.assertLess(max(abs(p - q) for p, q in zip(a, b, strict=True)), 0.002, said)

    def way(self, case):
        return {"profile": [vec32.v3(*p) for p in case["profile"]], "face": case["face"], "faces": [case["face"]]}

    def test_the_planner_makes_the_fixtures_points(self):
        for case in self.cases:
            course, legs = ledge_course.planned(Grid(case["heights"]).at, self.way(case))
            self.near(course, case["course"], case["name"])
            self.near(ledge_shelf.room(course, legs), case["shelf"], case["name"])
            self.near([[n for p in points for n in p] for _along, _room, points in ledge_walk.cuts(course, legs)], case["cuts"], case["name"])
            self.assertEqual(len(legs), len(case["legs"]), case["name"])
            for got, wanted in zip(legs, case["legs"], strict=True):
                self.near(got, wanted, case["name"])

    def test_a_course_never_falls_on_its_way_from_the_first_tread_to_the_last(self):
        for case in self.cases:
            course, _legs = ledge_course.planned(Grid(case["heights"]).at, self.way(case))
            heights = [p[1] for p in course[1:-1]]
            self.assertEqual(heights, sorted(heights), case["name"])

    def test_every_leg_is_on_the_land_from_a_door_to_its_tread(self):
        for case in self.cases:
            if not case["course"]:
                continue
            at = Grid(case["heights"]).at
            self.assertTrue(ledge_course.holds(at, case["course"], case["legs"], 0.001), case["name"])
            self.assertEqual(sorted(leg[0] for leg in case["legs"]), sorted([case["profile"][0], case["profile"][-1]]), case["name"])
            for leg, end in zip(case["legs"], (case["course"][1], case["course"][-2]), strict=True):
                for p in leg:
                    self.assertAlmostEqual(at(p[0], p[2]), p[1], 2, case["name"])
                self.assertLess(math.hypot(leg[-1][0] - end[0], leg[-1][2] - end[2]), 1.3, case["name"])

    def test_lanes_start_elsewhere_or_nowhere_where_the_land_carries_no_leg(self):
        by_name = {case["name"]: case for case in self.cases}
        for name, stands in (("a pit at the foot of the first start", True), ("a rim that falls away behind one side", False),
                             ("a rim that falls away on both sides", False), ("a trench before the face", True)):
            grid = Grid(by_name[name]["heights"])
            first = ledge_course.zigzag(grid.at, *ledge_course._frame(self.way(by_name[name]))[:4])
            self.assertTrue(ledge_course.ledge_whole(first), name)
            self.assertEqual(ledge_course.against_face(grid.at, first), stands, "%s: rock out of the back of a thin crest" % name)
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
        self.assertLessEqual(max(math.dist(a, b) for a, b in itertools.pairwise(shelf)), 0.75)
        self.assertTrue(ledge_course.against_face(at, case["course"], 0.001))

    def test_a_leg_through_rock_air_or_the_shelf_is_refused(self):
        case = next(case for case in self.cases if "refused" in case)
        at = Grid(case["heights"]).at
        for word, refused in case["refused"].items():
            end = case["course"][1 if refused["end"] == "foot" else -2]
            self.assertFalse(ledge_course.leg_walks(at, case["course"], refused["leg"], end), word)
            legs = [refused["leg"], case["legs"][1]] if refused["end"] == "foot" else [case["legs"][0], refused["leg"]]
            self.assertFalse(ledge_course.holds(at, case["course"], legs), word)

    def test_the_walk_from_door_to_door_is_free_of_the_drawn_rock(self):
        for case in self.cases:
            if not case["course"]:
                continue
            walk = self.swept(case)
            for part in ledge_walk.PARTS:
                self.assertLessEqual(walk[part]["land"], ledge_course.BURIED_MOST, (case["name"], part))
                if part == "shelf":
                    self.assertLessEqual(walk[part]["body"], 5.6 if case["name"] == "a narrow face" else 0.0, case["name"])
                    continue
                self.assertEqual(walk[part]["middle"], 0.0, (case["name"], part))
                self.assertLessEqual(walk[part]["body"] - walk[part]["low"], 0.001, (case["name"], part))
                self.assertLessEqual(walk[part]["top"], ledge_course.BURIED_MOST, (case["name"], part))

    def test_the_sweep_finds_rock_that_is_not_cut_clear_of_the_walk(self):
        case = next(case for case in self.cases if case["name"] == "a sheer face")
        whole = ledge_shelf.room
        for name, room in (("lanes only", lambda course, _legs: whole(course)), ("uncut", lambda course, _legs: [(0.0,) + (ledge_shelf.FREE,) * 5] * (len(course) - 2))):
            with mock.patch.object(ledge_walk.ledge_shelf, "room", room):
                walk = self.swept(case)
            self.assertGreater(walk["step off"]["low"] + walk["top leg"]["low"], 0.3, name)

    def test_every_facet_of_the_shelf_faces_away_from_its_rock(self):
        for case in self.cases:
            if not case["course"]:
                continue
            course = [tuple(p) for p in case["course"]]
            for _along, _room, points in ledge_walk.cuts(course, case["legs"]):
                self.assertGreater(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1], strict=True)), 0.0, case["name"])
            _out, found = ledge_walk.facets(course, case["legs"])
            seen, wrong, bare = ledge_walk.judged(course, case["legs"], found)
            self.assertGreater(seen, 0, case["name"])
            self.assertEqual((wrong, bare), ([], []), case["name"])
            at = next(n for n, (_i, corners, _points) in enumerate(found) if len({ring for ring, _corner in corners}) > 1)
            i, corners, points = found[at]
            turned = found[:at] + [(i, [corners[k] for k in (0, 2, 1)], [points[k] for k in (0, 2, 1)])] + found[at + 1:]
            self.assertEqual(len(ledge_walk.judged(course, case["legs"], turned)[1]), 1, case["name"])
            self.assertEqual(len(ledge_walk.judged(course, case["legs"], found[:at] + found[at + 1:])[2]), 1, case["name"])
            strip = [row for row in found if row[0] != 5]
            self.assertGreater(len(ledge_walk.judged(course, case["legs"], strip)[2]), 0, case["name"])

    def test_the_rock_is_closed_from_every_side(self):
        for case in self.cases:
            if not case["course"]:
                continue
            course = [tuple(p) for p in case["course"]]
            _out, found = ledge_walk.facets(course, case["legs"])
            _rays, back, none, unseen = ledge_walk.hollow(course, case["legs"], found)
            self.assertEqual((back, none, unseen), (0, 0, 0), case["name"])
            ends = {i for i, corners, _points in found if len({ring for ring, _corner in corners}) == 1}
            self.assertEqual(ends, ledge_walk.ends_of(course), case["name"])
            turn = sorted(ends)[1]
            holed = [row for row in found if row[0] != turn or len({ring for ring, _corner in row[1]}) > 1]
            self.assertGreater(ledge_walk.hollow(course, case["legs"], holed)[1], 0, case["name"])

    def test_an_end_covers_its_section_and_no_more(self):
        for case in self.cases:
            course = [tuple(p) for p in case["course"]]
            ends = {i for i, corners, _points in ledge_walk.facets(course, case["legs"])[1] if len({ring for ring, _corner in corners}) == 1} if course else ()
            for points in (ledge_walk.cuts(course, case["legs"])[i][2] for i in ends):
                area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1], strict=True))
                laid = 0.0
                for a, b, c in (tuple(points[k] for k in ear) for ear in ledge_walk.ears(points)):
                    laid += abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]))
                self.assertAlmostEqual(laid, area, 3, case["name"])

    def test_a_lane_that_jumps_out_of_the_face_is_refused(self):
        case = next(case for case in self.cases if case["name"] == "a sheer face")
        course = [tuple(p) for p in case["course"]]
        self.assertTrue(ledge_course.even(course))
        x, y, z = course[5]
        self.assertFalse(ledge_course.even(course[:5] + [(x - ledge_course.JUT_MOST - 0.1, y, z)] + course[6:]))

    def swept(self, case):
        return ledge_walk.sweep([tuple(p) for p in case["course"]], case["legs"], Grid(case["heights"]).at)

    def test_the_shelf_a_leg_keeps_clear_of_is_the_one_drawn(self):
        with open(os.path.join(ROOT, "src", "runtime", "rooms", "ground_way_builder.gd"), encoding="utf-8") as handle:
            drawn = handle.read()
        self.assertEqual(float(re.search(r"^const LEDGE_HALF: float = ([0-9.]+)$", drawn, re.M).group(1)), ledge_course.SHELF_OUT)
        back = re.search(r"\[-\(WayShape\.ledge_into\(\) \+ ([0-9.]+)\), -([0-9.]+)\]", drawn)
        self.assertAlmostEqual(ledge_walk.INTO + float(back.group(1)), ledge_course.BEHIND[-1])
        self.assertEqual(float(back.group(2)), ledge_course.BACK_TOP)
        self.assertGreater(ledge_shelf.BACK, ledge_course.BEHIND[-1])
        self.assertGreaterEqual(ledge_shelf.BODY, ledge_walk.BESIDE)
        self.assertGreaterEqual(ledge_walk.STEP, ledge_shelf.LIFT)
        self.assertEqual(way_clear.HEAD_ROOM, ledge_shelf.HEAD_ROOM)
        self.assertGreater(ledge_shelf.HEAD_ROOM, ledge_walk.TALL)


if __name__ == "__main__":
    if sys.argv[1:] == ["write"]:
        with open(FIXTURE, "w", encoding="utf-8") as out:
            out.write(written(made()))
    else:
        unittest.main()
