"""A hall with rooms standing free inside it (bake/cave_shell/isles.py, FEAT.912): what the guard takes and refuses, how high its dark stands, and
what the shell takes of the rooms it stands round.

    python3 -m unittest tests.test_cave_isles
"""
import os
import sys
import unittest
from dataclasses import replace
from types import SimpleNamespace

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import isles, mesh, shell_members, space  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField, over_halls  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.side_pieces import frame_land, hold_proofs, side_frames  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

DARK = 36.0
CELLS = {"1": (0, 0), "2": (1, 0), "3": (0, 1), "4": (1, 1)}
ISLE = "4"
CORNERS = [[0, 0, 4], [2 * CELL, 0, 4], [2 * CELL, 2 * CELL, 4], [0, 2 * CELL, 4]]
ROW = {"hall": {"rooms": ["1", "2", "3"], "isles": [ISLE], "outline": CORNERS}}
LINKS = [("1", "2"), ("1", "3")]


def made():
    rooms = {k: room(int(k), x, y, owner="built" if k == ISLE else "natural", dark=0.0 if k == ISLE else DARK) for k, (x, y) in CELLS.items()}
    names = {ISLE: {"exits": [("west", ["3"], []), ("south", ["2"], [])]}}
    return rooms, names, list(LINKS)


class Guard(unittest.TestCase):
    def refused(self, why, rooms, names, links, told=None):
        with self.assertRaisesRegex(ValueError, why):
            isles.isles_of(rooms, names, links, told or ROW)

    def test_rooms_and_isles_filling_a_rectangle_are_a_hall(self):
        hall = isles.isles_of(*made(), ROW)[0]
        self.assertEqual((hall.rooms, hall.isles, len(hall.boxes)), (("1", "2", "3"), (ISLE,), 1))
        x0, y0, x1, y1 = hall.boxes[0]
        self.assertEqual((x1 - x0, y1 - y0), (2 * CELL, 2 * CELL))

    def test_a_frame_without_the_hall_has_none(self):
        self.assertEqual(isles.isles_of({"9": room(9, 0, 0)}, {}, [], ROW), [])

    def test_the_upper_rock_drifts_in_and_out_above_the_ways_and_never_below(self):
        upper = {"reach": 3.0, "over": 7.0, "every": 13.0}
        halls = isles.isles_of(*made(), {"hall": dict(ROW["hall"], upper=upper)})
        f = SimpleNamespace(storey=0, place=SimpleNamespace(isles=halls))
        x = np.linspace(4.0, 2 * CELL - 4.0, 200)
        y = np.full(len(x), halls[0].boxes[0][1])
        x, y = x + halls[0].boxes[0][0], y
        np.testing.assert_array_equal(isles.upper(f, x, y, np.full(len(x), upper["over"])), 0.0)
        high = isles.upper(f, x, y, np.linspace(14.0, 80.0, len(x)))
        self.assertLessEqual(float(np.abs(high).max()), upper["reach"])
        self.assertGreater(float(np.ptp(high)), upper["reach"] / 2.0)
        np.testing.assert_array_equal(isles.upper(f, x[:1] - 4.0 + CELL, y[:1] + CELL, np.full(1, 20.0)), 0.0)

    def test_an_upper_that_would_fold_or_come_down_on_the_ways_is_refused(self):
        for upper in ({"reach": 9.0, "over": 7.0, "every": 13.0}, {"reach": 3.0, "over": 2.0, "every": 13.0}, {"reach": 3.0, "over": 7.0}):
            self.refused("isles hall: its upper", *made(), {"hall": dict(ROW["hall"], upper=upper)})

    def test_a_room_missing_or_told_twice_is_refused(self):
        rooms, names, links = made()
        del rooms["2"]
        self.refused("not every room", rooms, names, links)
        self.refused("not every room", *made(), {"hall": dict(ROW["hall"], rooms=["1", "2", "3", ISLE])})

    def test_a_built_room_or_a_cave_isle_is_refused(self):
        rooms, names, links = made()
        rooms["2"].owner = "built"
        self.refused("cave rooms", rooms, names, links)
        rooms, names, links = made()
        rooms[ISLE].owner = "natural"
        self.refused("cave rooms", rooms, names, links)

    def test_two_floors_or_no_rectangle_are_refused(self):
        rooms, names, links = made()
        rooms[ISLE].floor = 2.0
        self.refused("one storey and floor", rooms, names, links)
        rooms, names, links = made()
        rooms[ISLE].west += 1.0
        self.refused("no rectangle", rooms, names, links)

    def test_rooms_side_by_side_without_a_way_are_refused(self):
        rooms, names, _links = made()
        self.refused("no way between", rooms, names, LINKS[:1])

    def test_a_level_way_out_of_the_hall_is_refused(self):
        for direction in isles.LEVEL_WAYS:
            rooms, names, links = made()
            names[ISLE]["exits"] = [(direction, ["99"], [])]
            self.refused("not a room of the hall", rooms, names, links)

    def test_a_way_up_leaves_the_hall_and_a_way_down_is_refused(self):
        rooms, names, links = made()
        names[ISLE]["exits"] = [("up", ["99"], [])]
        self.assertEqual(len(isles.isles_of(rooms, names, links, ROW)), 1)
        rooms["99"] = room(99, 1, 2)
        rooms["99"].storey = 1
        self.assertEqual(len(isles.isles_of(rooms, names, links, ROW)), 1)
        for direction, target, why in (("up", "1", "stays in the hall"), ("down", "99", "has a way down")):
            names[ISLE]["exits"] = [(direction, [target], [])]
            self.refused(why, rooms, names, links)
        names[ISLE]["exits"] = [("up", ["99"], [])]
        rooms["99"] = room(99, 1, 1)
        rooms["99"].storey = 1
        self.refused("ends inside the hall", rooms, names, links)

    def test_a_room_above_below_the_dark_is_refused(self):
        rooms, names, links = made()
        rooms["99"] = room(99, 0, 0)
        rooms["99"].storey = 1
        self.refused("built above", rooms, names, links)
        rooms["99"].storey = 9
        self.assertEqual(len(isles.isles_of(rooms, names, links, ROW)), 1)
        rooms["99"] = room(99, 1, 2)
        rooms["99"].storey = 1
        self.assertEqual(len(isles.isles_of(rooms, names, links, ROW)), 1)
        self.refused("built above", rooms, names, links, {"hall": dict(ROW["hall"], bows=[{"room": ISLE, "side": "north", "out": 6.0, "past": [0.0, 0.0]}])})

    def test_a_bow_stands_past_an_outer_side_into_no_room(self):
        def told(**bow):
            return {"hall": dict(ROW["hall"], bows=[dict({"room": ISLE, "side": "north", "out": 6.0, "past": [2.0, 0.0]}, **bow)])}
        self.assertEqual(len(isles.isles_of(*made(), told())[0].boxes), 2)
        self.refused("outer side", *made(), told(room="2"))
        self.refused("past no room", *made(), told(room="99"))
        rooms, names, links = made()
        rooms["99"] = room(99, 2, 1.25)
        self.refused("runs into a room", rooms, names, links, told(past=[0.0, 4.0]))


class Outline(unittest.TestCase):
    def refused(self, why, corners):
        with self.assertRaisesRegex(ValueError, why):
            isles.isles_of(*made(), {"hall": dict(ROW["hall"], outline=corners)})

    def test_every_corner_is_rounded_and_the_line_stays_in_the_hall(self):
        hall = isles.isles_of(*made(), ROW)[0]
        x0, y0, x1, y1 = hall.boxes[0]
        line = np.array(hall.outline)
        self.assertTrue(((line >= (x0 - 1e-3, y0 - 1e-3)) & (line <= (x1 + 1e-3, y1 + 1e-3))).all())
        self.assertGreater(float(np.hypot(*(line - (x0, y0)).T).min()), 1.0)

    def test_a_line_out_of_the_hall_or_rounded_past_itself_is_refused(self):
        self.refused("leaves its rectangle", [[-4, 0, 0]] + CORNERS[1:])
        self.refused("past each other", [[x, y, 2 * CELL] for x, y, _r in CORNERS])


class Dark(unittest.TestCase):
    def test_a_told_room_stands_its_own_dark_and_every_other_the_usual_one(self):
        rooms, _names, _links = made()
        self.assertEqual(space.dark_over(rooms["1"]), DARK)
        self.assertEqual(space.dark_over(rooms[ISLE]), space.UNSEEN_HEIGHT)
        self.assertEqual(space.UNSEEN_HEIGHT, 18.0)


class Above(unittest.TestCase):
    def test_a_hall_keeps_out_from_under_a_built_room_above_that_stands_beside_it(self):
        def at(x, y, storey):
            return SimpleNamespace(centre=(x, y), half=(8.0, 8.0), storey=storey, shell=False)
        beside, over_way, way = at(0.0, -16.0, -1), at(32.0, -16.0, -1), at(32.0, -16.0, -2)
        hall = SimpleNamespace(storey=-2, boxes=[(-8.0, -8.0, 40.0, 24.0)])
        f = SimpleNamespace(storey=-2, built=[way], place=SimpleNamespace(rooms={"1": beside, "2": over_way, "3": way}, voids=[], isles=[hall]))
        self.assertEqual([row[:2] for row in over_halls(f)], [beside.centre])
        f.place.isles = []
        self.assertEqual(over_halls(f), [])


class Shell(unittest.TestCase):
    def test_only_the_named_cave_rooms_of_a_frame_are_drawn(self):
        def cave():
            return {k: room(int(k), x, 0) for k, x in (("1", 0), ("2", 1))}
        pilot = {"only": {"space:a": ["1"]}}
        self.assertEqual({k: r.shell for k, r in isles.withheld("space:a", cave(), pilot).items()}, {"1": True, "2": False})
        self.assertEqual({k: r.shell for k, r in isles.withheld("space:b", cave(), pilot).items()}, {"1": True, "2": True})

    def test_the_record_names_the_isles_apart_and_the_land_counts_them(self):
        pilot = {"isles": ROW}
        stood = isles.stood({"1": {"frame": "space:a"}}, pilot)
        self.assertEqual(stood, {"space:a": [ISLE]})
        self.assertEqual(isles.stood({"9": {"frame": "space:a"}}, pilot), {})
        record = shell_members.record({"1": {}}, ["space:a"], stood)
        self.assertEqual((record["rooms"], record["isles"]), (["1"], [ISLE]))
        self.assertNotIn("isles", shell_members.record({"1": {}}, ["space:a"], {}))
        self.assertEqual(frame_land.shell_of_record(record)["rooms"], {"1", ISLE})

    def test_a_side_a_storey_up_beside_an_opening_over_the_floor_is_one_the_shell_stands_open_into(self):
        hole = {"side": "south", "width": 6.0, "height": 5.0, "head": 3.0, "thickness": 5.0}

        def up(k, x, y, storey=1):
            return replace(room(k, x, y, owner="built"), storey=storey)
        rooms = made()[0] | {"10": up(10, 0, -1), "11": up(11, 1, -1), "12": up(12, -1, -1), "13": up(13, 0, -1, 2), "14": up(14, 0, 2)}

        def faces(*openings):
            return isles.opened(rooms, {"isles": {"hall": ROW["hall"] | {"openings": [dict(hole, name=str(i), **o) for i, o in enumerate(openings)]}}})
        self.assertEqual(faces({"at": CELL / 2.0, "sill": [4.6, 4.5]}), ["10:north"])
        self.assertEqual(faces({"at": CELL, "sill": [4.6, 4.5]}), ["10:north", "11:north"])
        self.assertEqual(faces({"at": 1.5 * CELL, "recess": 4.0, "open_above": {"end": "east", "height": 4.6}}), ["11:north"])
        self.assertEqual(faces({"at": CELL / 2.0}), [])
        self.assertEqual(faces({"at": CELL / 2.0, "side": "north", "sill": [4.6, 4.6]}), ["14:south"])

    def test_a_room_in_a_recess_open_above_has_no_ceiling_of_its_own(self):
        hole = {"side": "south", "width": 6.0, "height": 5.0, "head": 3.0, "thickness": 5.0, "at": CELL / 2.0}
        above = {"recess": 4.0, "open_above": {"end": "east", "height": 4.6}}
        rooms = made()[0] | {str(k): replace(room(k, x, y, owner="built"), storey=storey) for k, x, y, storey in (
            (10, 0, -1, 0), (11, 1, -1, 0), (12, 0, -2, 0), (13, 0, -1, 1), (14, 0, 2, 0))}

        def under(**opening):
            return isles.under_open(rooms, {"isles": {"hall": ROW["hall"] | {"openings": [dict(hole, name="0", **opening)]}}})
        self.assertEqual(under(**above), ["10"])
        self.assertEqual(under(**dict(above, recess=CELL + 4.0)), ["10", "12"])
        self.assertEqual(under(recess=4.0), [])
        self.assertEqual(under(sill=[4.6, 4.5]), [])

    def test_the_kits_pieces_leave_a_side_the_shell_stands_open_into_and_it_stays_closed(self):
        land = {"pieces": {"10:north|": ["wall", "post"], "10:west|12:east": ["wall"]}}
        framed = [{"result": {"pieces": {"2:south|11:north": ["wall"], "110:north|": ["wall"]}, "held": {}}}]
        side_frames.stood_open(land, framed, ["10:north", "11:north"])
        self.assertEqual(sorted(land["pieces"]), ["10:west|12:east"])
        self.assertEqual(sorted(framed[0]["result"]["pieces"]), ["110:north|"])
        self.assertEqual((land["held"], framed[0]["result"]["held"]), ({"10:north|": "shell_open"}, {"2:south|11:north": "shell_open"}))
        self.assertEqual(side_frames.unproven_holds(land, framed, []), {})
        self.assertNotIn("shell_open", hold_proofs.ROOM_DRAWN)

    def test_rock_stands_over_a_way_out_of_a_hall(self):
        built = R.Room("2", "Cave", "CAVERN", -0.5, 0.5, 1.0, 1.0, 0, 0.0, "", "built", True)
        p = place([room(1, 0, 0, dark=DARK)], [])
        p.rooms["2"] = built
        p.stubs.append(("1", R.STEP["north"], "open", "2"))

        def lowest_top():
            v = np.concatenate([part[0] for part in mesh.jambs(StoreyField(p, 0))[:2]])
            return min(float(v[np.abs(v[:, 0] - x) < 1.0, 1].max()) for x in np.arange(-CELL / 2 + 1.0, CELL / 2, 2.0))

        def over_the_way():
            v, tri = mesh.jambs(StoreyField(p, 0))[1]
            mid = v[tri].mean(axis=1) if len(tri) else np.zeros((0, 3))
            return int(((np.abs(mid[:, 0]) < 1.0) & (mid[:, 1] > mesh.BUILT_CEILING + 1.0)).sum())
        p.rooms["1"].unseen = True
        self.assertEqual(over_the_way(), 0)
        self.assertLess(lowest_top(), DARK)
        p.isles = [isles.Isles("hall", 0, ((-CELL / 2, -CELL / 2, CELL / 2, CELL / 2),), (), ("1",), ((-CELL / 2, -CELL / 2), (CELL / 2, -CELL / 2), (CELL / 2, CELL / 2), (-CELL / 2, CELL / 2)), (0.0, isles.OVER_LEAST, isles.EVERY_LEAST))]
        self.assertGreater(over_the_way(), 0)
        self.assertGreater(lowest_top(), DARK)


if __name__ == "__main__":
    unittest.main()
