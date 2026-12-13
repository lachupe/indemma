"""The ledges' courses of the land (bake/ways/ledge_courses.py, release step 6w): every way over the ground drawn as a ledge and every steep
path's climb drawn as one gives its course once per pair, in the rooms' order, with the planner's verdict `whole`; they are put as
ledge_course pieces, which the world bake notches and ships and the verify holds the shipped against.

    python3 -m unittest tests.test_ledge_courses
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import ground_between, ledge_courses, way_pieces  # noqa: E402

WHOLE = [(0.0, 0.0, 0.0), (0.0, 0.2, 0.0), (1.0, 0.8, 0.0), (0.0, 1.4, 0.0), (0.0, 1.6, 0.0)]
STEEP = [(0.0, 0.0, 0.0), (0.0, 0.2, 0.0), (0.5, 3.9, 0.0), (0.0, 4.0, 0.0)]


class Laid:
    def __init__(self, paths=None, drawn=True):
        self.fields = {"paths": paths or {}}
        self.paths_drawn = drawn

    def paths_touching(self, rid):
        return land_layout.LandLayout({}, {}, self.fields, None, {}).paths_touching(rid)

    def edge_point(self, rid, side):
        return (16.0, 2.0, -8.0)

    def rect_of(self, rid):
        return (0.0, 0.0, 1.0, 1.0)

    def land_holds(self, rid):
        return False

    def at(self, x, z):
        return 0.0

    def at_many(self, xs, zs):
        return [0.0 for _ in xs]


class Catalogue:
    def __init__(self, ids):
        self.keys = ids


class World:
    def __init__(self, ids):
        self.catalogue = Catalogue(ids)


class Ways:
    def __init__(self, shown, fars, laid=None):
        self.shown, self.fars, self.laid = shown, fars, laid or Laid()
        self.w = World(list(shown))

    def placed_ways(self, rid, asked=()):
        return self.shown.get(rid, {})

    def far(self, rid, direction):
        return self.fars[(rid, direction)]


def ledge(course, piece="ledge"):
    return {"ground_way": {"piece": piece, "course": list(course)}}


def climb(room, side, rise, steep=True, a="1", b="2"):
    return {"from": a, "to": b, "pivot": "", "steep": steep, "climb": {"room": room, "side": side, "rise": rise}}


class Courses(unittest.TestCase):
    def test_a_ledge_between_two_rooms_is_one_course_found_by_the_first_room(self):
        ways = Ways({"1": {"up": ledge(WHOLE)}, "2": {"down": ledge(WHOLE)}}, {("1", "up"): "2", ("2", "down"): "1"})
        found = ledge_courses.courses(ways, ["2", "1"])
        self.assertEqual(list(found), ["1|2|5"])
        self.assertEqual(found["1|2|5"]["rooms"], ["1", "2"])
        self.assertEqual(found["1|2|5"]["found_in"], ["1", 0])
        self.assertTrue(found["1|2|5"]["whole"])

    def test_a_way_drawn_by_another_piece_or_too_short_gives_no_course(self):
        ways = Ways({"1": {"up": ledge(WHOLE, "ladder")}, "3": {"down": ledge(WHOLE[:3])}}, {("1", "up"): "2", ("3", "down"): "4"})
        self.assertEqual(ledge_courses.courses(ways, ["1", "3"]), {})

    def test_a_stretch_steeper_than_a_lane_is_planned_but_not_kept(self):
        ways = Ways({"1": {"up": ledge(WHOLE)}, "3": {"down": ledge(STEEP)}}, {("1", "up"): "2", ("3", "down"): "4"})
        pieces = ledge_courses.courses(ways, ["1", "3"])
        self.assertEqual([c["rooms"] for c in ledge_courses.planned(pieces)], [["1", "2"], ["3", "4"]])
        self.assertEqual([c["rooms"] for c in ledge_courses.kept(pieces)], [["1", "2"]])
        self.assertFalse(ledge_courses.planned(pieces)[1]["whole"])

    def test_the_courses_go_in_the_rooms_number_order_not_the_keys(self):
        ways = Ways({"10": {"up": ledge(WHOLE)}, "9": {"down": ledge(WHOLE)}}, {("10", "up"): "11", ("9", "down"): "8"})
        pieces = ledge_courses.courses(ways, ["10", "9"])
        self.assertEqual([c["rooms"] for c in ledge_courses.planned(pieces)], [["9", "8"], ["10", "11"]])

    def test_the_points_are_kept_to_a_millimetre(self):
        course = [(0.00049, 0.0, 0.0), (0.1234567, 0.2, 0.0), (1.0, 0.8, 0.00151), (0.0, 1.4, 0.0), (0.0, 1.6, 0.0)]
        ways = Ways({"1": {"up": ledge(course)}}, {("1", "up"): "2"})
        points = ledge_courses.courses(ways, ["1"])["1|2|5"]["course"]
        self.assertAlmostEqual(points[0][0], 0.0)
        self.assertAlmostEqual(points[1][0], 0.123)
        self.assertAlmostEqual(points[2][2], 0.002)


class Climbs(unittest.TestCase):
    def between(self):
        calls = []

        def made(laid, a, b, land, *rest):
            calls.append((a, b, land, rest[-1]))
            return {"piece": "ledge", "course": list(WHOLE)}
        return calls, mock.patch.object(ground_between, "between", made)

    def test_a_steep_climb_out_of_its_room_runs_past_the_side_onto_the_rise(self):
        laid = Laid({"1|east": climb("1", 2, 3.0)})
        calls, patch = self.between()
        with patch:
            found = ledge_courses.climbs(laid, "1")
        self.assertEqual(len(found), 1)
        a, b, land, pair = calls[0]
        self.assertEqual(a, (16.0, 2.0, -8.0))
        self.assertEqual(b, (16.0 + ledge_courses.ACROSS, 5.0, -8.0))
        self.assertFalse(land)
        self.assertEqual(pair, "1|2")

    def test_a_climb_of_another_room_a_gentle_path_or_undrawn_paths_give_none(self):
        calls, patch = self.between()
        with patch:
            for laid in (Laid({"1|east": climb("2", 2, 3.0)}), Laid({"1|east": climb("1", 2, 3.0, steep=False)}),
                         Laid({"1|east": climb("1", 2, 3.0)}, drawn=False)):
                self.assertEqual(ledge_courses.climbs(laid, "1"), [])
        self.assertEqual(calls, [])

    def test_one_climb_a_side(self):
        laid = Laid({"1|east": climb("1", 2, 3.0), "1|up": climb("1", 2, 2.0, a="1", b="5"), "1|north": climb("1", 1, 2.0, a="1", b="6")})
        calls, patch = self.between()
        with patch:
            found = ledge_courses.climbs(laid, "1")
        self.assertEqual([record["climb"]["side"] for record, _way in found], [2, 1])

    def test_a_climb_drawn_as_a_ledge_is_a_course_of_its_paths_rooms(self):
        laid = Laid({"1|east": climb("1", 2, 3.0, a="7", b="1")})
        calls, patch = self.between()
        with patch:
            found = ledge_courses.courses(Ways({"1": {}}, {}, laid), ["1"])
        self.assertEqual(list(found), ["1|7|5"])
        self.assertEqual(found["1|7|5"]["rooms"], ["7", "1"])
        self.assertEqual(found["1|7|5"]["found_in"], ["1", 2])


class Pieces(unittest.TestCase):
    def test_the_courses_are_pieces_and_a_gone_one_is_removed(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        store = Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(store.close)
        ways = Ways({"1": {"up": ledge(WHOLE)}, "3": {"down": ledge(STEEP)}}, {("1", "up"): "2", ("3", "down"): "4"})
        with store.tx() as tx:
            way_pieces.put(tx, {}, {}, ledge_courses.courses(ways, ["1", "3"]))
        self.assertEqual(len(ledge_courses.planned(way_pieces.ledges(store.reader()))), 2)
        with store.tx() as tx:
            way_pieces.put(tx, {}, {}, ledge_courses.courses(Ways({"1": {"up": ledge(WHOLE)}}, {("1", "up"): "2"}), ["1"]))
        self.assertEqual([c["rooms"] for c in ledge_courses.kept(way_pieces.ledges(store.reader()))], [["1", "2"]])
        self.assertEqual(store.reader().keys(way_pieces.LEDGE), ["1|2|5"])


if __name__ == "__main__":
    unittest.main()
