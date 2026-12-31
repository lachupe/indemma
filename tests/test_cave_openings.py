"""The openings declared in a hall's plan (bake/cave_shell/openings.py, FEAT.912): what the guard takes and refuses, the shape that is cut, and the
mesh of a made-up hall with a mouth, a raised opening and a recess open at one end.

    python3 -m unittest tests.test_cave_openings
"""
import os
import sys
import unittest
from dataclasses import replace

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import play_zones, step_folders  # noqa: E402
from bake.cave_shell import isles, mesh, openings  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.inputs import hand_layers, hillside_spec  # noqa: E402
from bake.shared import overlay_defaults  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tests.test_cave_shell import first_hit, heights_over, place, room, segment_hits  # noqa: E402

DARK = 36.0
WIDE = 2 * CELL
INSET = 1.5
BOX = (0.0, 0.0, WIDE, WIDE)
LINE = ((INSET, INSET), (WIDE - INSET, INSET), (WIDE - INSET, WIDE - INSET), (INSET, WIDE - INSET))
MOUTH = {"name": "mouth", "side": "west", "at": CELL, "width": 8, "height": 5, "head": 3, "thickness": 3}
HIGH = {"name": "gallery", "side": "south", "at": CELL, "width": 10, "height": 5, "head": 3, "thickness": 3, "sill": [8, 8]}
BAY = {"name": "stair", "side": "north", "at": CELL, "width": 10, "height": 12, "head": 4, "thickness": 3, "recess": 8,
       "open_above": {"end": "east", "height": 7}}


def told(*rows):
    return openings.of_rows("hall", rows, BOX, LINE, DARK)


class Guard(unittest.TestCase):
    def refused(self, why, *rows):
        with self.assertRaisesRegex(ValueError, "isles hall: the opening " + why):
            told(*rows)

    def test_a_mouth_a_raised_opening_and_a_recess_are_taken(self):
        self.assertEqual([o.name for o in told(MOUTH, HIGH, BAY)], ["mouth", "gallery", "stair"])

    def test_a_row_short_of_a_key_or_with_a_key_of_its_own_is_refused_by_name(self):
        self.refused("mouth wants", {k: v for k, v in MOUTH.items() if k != "head"})
        self.refused("mouth wants", dict(MOUTH, depth=2))

    def test_what_a_row_may_not_say_is_refused(self):
        for why, row in (("mouth is on no side", dict(MOUTH, side="up")),
                         ("mouth has a value", dict(MOUTH, width="wide")),
                         ("mouth is 1.0 wide", dict(MOUTH, width=1, head=0)),
                         ("mouth leaves its side", dict(MOUTH, at=1)),
                         ("mouth has a head", dict(MOUTH, head=4.5)),
                         ("mouth has 20.0 of rock", dict(MOUTH, thickness=20)),
                         ("mouth has a sill", dict(MOUTH, sill=[0, 4])),
                         ("mouth reaches the hall's dark", dict(MOUTH, height=36)),
                         ("gallery has a recess", dict(HIGH, recess=4)),
                         ("mouth has a parapet", dict(MOUTH, parapet=True)),
                         ("mouth is open above", dict(MOUTH, open_above={"end": "north", "height": 3})),
                         ("stair has a value", dict(BAY, open_above={"end": "south", "height": 3}))):
            with self.subTest(why):
                self.refused(why, row)

    def test_a_wall_nearer_or_farther_than_the_rock_told_is_refused(self):
        self.refused("mouth finds the hall's wall", dict(MOUTH, thickness=1))

    def test_two_of_one_name_or_two_across_one_another_are_refused(self):
        self.refused("mouth is named twice", MOUTH, dict(MOUTH, side="east"))
        self.refused("other overlaps the opening mouth", MOUTH, dict(MOUTH, name="other", at=CELL + 4))


class Shape(unittest.TestCase):
    def test_the_cut_is_never_narrower_or_lower_than_told_and_only_a_little_wider(self):
        o = told(MOUTH)[0]
        side, rise = np.meshgrid(np.linspace(-6.0, 6.0, 97), np.linspace(0.0, 8.0, 65))
        got = openings.within(o, o.at + side, rise)
        head_x, head_y = np.maximum(np.abs(side) - (4 - 3), 0.0), np.maximum(rise - (5 - 3), 0.0)
        inside = (np.abs(side) <= 4) & (rise <= 5) & (np.hypot(head_x, head_y) <= 3)
        self.assertTrue((got[inside] >= 0.0).all())
        self.assertTrue((got[(np.abs(side) > 4 + openings.ROUGH) | (rise > 5 + openings.ROUGH)] < 0.0).all())

    def test_nothing_is_cut_under_a_sill(self):
        o = told(HIGH)[0]
        s = np.linspace(o.at - 5.0, o.at + 5.0, 41)
        self.assertTrue((openings.within(o, s, np.full(len(s), 7.9)) < 0.0).all())

    def test_the_wall_by_an_opening_keeps_no_drift_and_far_from_it_all(self):
        halls = [type("H", (), {"openings": told(MOUTH)})]
        np.testing.assert_array_equal(openings.calm(halls, np.array([INSET, WIDE]), np.array([float(CELL), float(CELL)])), [0.0, 1.0])


    def test_a_reveals_foot_line_does_not_double_back_where_the_cut_turns(self):
        out = np.array((-1.0, 0.0, 0.0))
        along = (89.0, 88.897, 88.756, 88.863)
        points = np.array([(-102.0 + k, 0.0, z) for k, z in enumerate(along)])
        made = openings.feet(points, range(len(points)), out, -points[:, 0] - 104.0, 0.0)
        self.assertEqual(made[2][2], made[3][2])
        got = [made[i][2] for i in np.argsort(along)]
        self.assertEqual(got, sorted(got))


class Hall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rooms = [room(i + 1, x, y, dark=DARK) for i, (x, y) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))]
        street = [replace(room(i + 5, i, -1, owner="built"), storey=1, floor=HIGH["sill"][0]) for i in range(2)]
        p = place(rooms + street, [("1", "2"), ("1", "3"), ("2", "4"), ("3", "4")])
        for r in rooms:
            r.unseen = True
        row = {"rooms": ["1", "2", "3", "4"], "isles": [], "openings": [MOUTH, HIGH, BAY],
               "outline": [[x, y, 4] for x, y in LINE]}
        p.isles = isles.isles_of(p.rooms, {}, p.links, {"hall": row})
        cls.f = StoreyField(p, 0)
        cls.parts = mesh.build(cls.f)
        cls.x0, cls.y0 = p.isles[0].boxes[0][:2]

    def at(self, east, height, north):
        return (self.x0 + east, height, -(self.y0 + north))

    def test_the_hollow_stays_closed_but_for_what_the_openings_declare(self):
        holes, folds = mesh.loose_edges(self.f, self.parts)
        self.assertEqual((len(holes), len(folds)), (0, 0))

    def test_a_mouth_is_open_to_its_side_and_the_rock_stands_over_it(self):
        self.assertIsNone(first_hit(self.parts, self.at(8.0, 2.0, CELL), self.at(0.0, 2.0, CELL)))
        self.assertIsNotNone(first_hit(self.parts, self.at(8.0, 7.0, CELL), self.at(0.0, 7.0, CELL)))

    def test_nothing_of_the_wall_hangs_inside_a_mouth_over_its_floor(self):
        for east in np.arange(0.2, INSET + 2.0, 0.2):
            for north in np.arange(CELL - 2.5, CELL + 2.6, 0.5):
                with self.subTest(east=east, north=north):
                    self.assertIsNone(first_hit(self.parts, self.at(east, 4.5, north), self.at(east, 1.0, north)))

    def test_a_raised_opening_is_open_over_its_sill_and_whole_under_it(self):
        self.assertIsNone(first_hit(self.parts, self.at(CELL, 10.0, 8.0), self.at(CELL, 10.0, 0.0)))
        self.assertIsNotNone(first_hit(self.parts, self.at(CELL, 6.0, 8.0), self.at(CELL, 6.0, 0.0)))
        sill = heights_over(self.parts["floor"], self.x0 + CELL, self.y0 + INSET / 2.0)
        self.assertTrue(any(abs(h - 8.0) < 0.01 for h in sill), sill)

    def facing(self, east, height):
        start = np.array(self.at(east, height, -6.0))
        d = np.subtract(self.at(east, height, 8.0), start)
        hits = []
        for v, _n, tri in self.parts.values():
            for p, q, r in v[tri[segment_hits(start, start + d, v, tri)]]:
                normal = np.cross(q - p, r - p)
                hits.append((float(np.dot(p - start, normal) / np.dot(d, normal)), bool(np.dot(d, normal) > 0.0)))
        return min(hits, default=(None, None))[1]

    def test_the_rock_round_a_raised_opening_faces_what_looks_at_it(self):
        for east, height in ((CELL - 7.0, 6.0), (CELL - 7.0, 10.0), (CELL + 7.0, 10.0), (CELL, 20.0), (CELL, 30.0), (CELL, 3.0)):
            with self.subTest(east=east, height=height):
                self.assertIs(self.facing(east, height), True)
        self.assertIsNone(first_hit(self.parts, self.at(CELL, 10.0, -6.0), self.at(CELL, 10.0, 8.0)))

    def test_the_back_of_a_recess_is_a_rough_grid_with_no_long_slivers(self):
        v, tri = self.parts["walls"][0], self.parts["walls"][-1]
        every = np.concatenate([part[0][part[-1]] for part in (self.parts[n] for n in ("walls", "walls_low", "walls_high") if n in self.parts)])
        end = self.y0 + WIDE + BAY["recess"]
        across = (every[:, :, 0] > self.x0 + CELL - 7) & (every[:, :, 0] < self.x0 + CELL + 7)
        back = every[((-every[:, :, 2] > end - 1e-3) & across).all(axis=1)]
        self.assertTrue(len(v) and len(tri) and len(back))
        edges = np.stack([np.linalg.norm(back[:, (i + 1) % 3] - back[:, i], axis=1) for i in range(3)], axis=1)
        area = np.linalg.norm(np.cross(back[:, 1] - back[:, 0], back[:, 2] - back[:, 0]), axis=1) / 2.0
        self.assertLess(edges.max(), 2.5)
        self.assertEqual(int(((edges.max(axis=1) > 0.5) & (2.0 * area / np.maximum(edges.max(axis=1), 1e-9) < 0.02)).sum()), 0)
        deep = -back[:, :, 2] - end
        self.assertGreater(float(deep.max()), 0.1)
        self.assertLess(float(deep.max()), openings.ROUGH + 1e-3)
        self.assertGreater(float(area.sum()), 0.8 * BAY["width"] * BAY["height"])

    def test_a_parapets_line_runs_on_the_sill_just_inside_its_lip_over_the_hall(self):
        self.assertEqual(openings.lips(self.f.place.isles, 0.0, self.parts["floor"]), [])
        asked = [hall._replace(openings=tuple(o._replace(parapet=True) for o in hall.openings if o.name == "gallery")) for hall in self.f.place.isles]
        (line,) = openings.lips(asked, 0.0, self.parts["floor"])
        east = [x - self.x0 for x, _h, _z in line]
        self.assertAlmostEqual(min(east), CELL - 5.0 + openings.LIP_BACK, delta=0.1)
        self.assertAlmostEqual(max(east), CELL + 5.0 - openings.LIP_BACK, delta=0.1)
        for x, h, z in line:
            self.assertAlmostEqual(h, 8.0, delta=0.01)
            north = -z - self.y0
            self.assertTrue(heights_over(self.parts["floor"], x, self.y0 + north), (x, north))
            self.assertFalse([h for h in heights_over(self.parts["floor"], x, self.y0 + north + 2.0 * openings.LIP_BACK) if abs(h - 8.0) < 0.1])

    def test_a_sills_faces_turn_up_out_of_the_rock(self):
        v, _n, tri = self.parts["floor"]
        a, b, c = (v[tri[:, k]] for k in range(3))
        out, mid = -np.cross(b - a, c - a), (a + b + c) / 3.0
        sill = (np.abs(mid[:, 1] - 8.0) < 0.01) & (-mid[:, 2] < self.y0 + INSET) & (np.abs(mid[:, 0] - self.x0 - CELL) < 4.0)
        self.assertTrue(sill.any())
        self.assertTrue((out[sill, 1] > 0.0).all())


STREET_NAMES = {"10": {"server": "10"}, "11": {"server": "11"}}


class SillOnAStreet(unittest.TestCase):
    """A gallery over two street rooms a storey up whose hillside floor is level under the one and falls under the other."""
    FLOOR = ((-0.25, 3.6), (0.5, 3.6), (1.25, 3.2))

    def made(self, *streets):
        rooms = [room(i + 1, x, y, dark=DARK) for i, (x, y) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))]
        p = place(rooms, [("1", "2"), ("1", "3"), ("2", "4"), ("3", "4")])
        for r in p.rooms.values():
            r.unseen = True
        for key, x in streets:
            p.rooms[key] = replace(room(int(key), x, -1, owner="built"), storey=1)
        ramp = [{"x": x, "points": [[-2.0, h], [0.0, h]]} for x, h in self.FLOOR]
        hill = hillside_spec.Hillside({"storey": 1, "area": [-1.0, -2.0, 2.0, 0.0], "lines": ramp, "rooms": ["mume:10"], "ramps": {"mume:11": ramp}})
        row = {"rooms": ["1", "2", "3", "4"], "isles": [], "openings": [dict(HIGH, sill="street")], "outline": [[x, y, 4] for x, y in LINE]}
        p.isles = isles.isles_of(p.rooms, STREET_NAMES, p.links, {"hall": row}, hill)
        return p

    def test_the_sill_follows_the_streets_floor_all_across(self):
        p = self.made(("10", 0), ("11", 1))
        floor = mesh.build(StoreyField(p, 0))["floor"]
        x0, y0 = p.isles[0].boxes[0][:2]
        cells, heights = zip(*self.FLOOR, strict=True)
        for east in np.arange(CELL - 4.6, CELL + 4.7, 0.4):
            with self.subTest(east=east):
                street = LEVEL_HEIGHT + float(np.interp((x0 + east) / CELL, cells, heights))
                got = [h for h in heights_over(floor, x0 + east, y0 + INSET / 2.0) if h > 5.0]
                self.assertTrue(got and abs(max(got) - street) < 0.02, (got, street))

    def test_a_sill_on_a_street_no_room_stands_on_is_refused(self):
        with self.assertRaisesRegex(ValueError, "the opening gallery has a sill on the street where no room stands"):
            self.made()

    def test_the_shells_step_wakes_on_the_hand_that_states_the_hillside(self):
        self.assertTrue(step_folders.watches("7k", overlay_defaults.HAND))


class WayThroughAnOpening(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rooms = [room(i + 1, x, y, dark=DARK) for i, (x, y) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))]
        p = place(rooms, [("1", "2"), ("1", "3"), ("2", "4"), ("3", "4")])
        for r in p.rooms.values():
            r.unseen = True
        p.rooms["5"] = room(5, 0, 2, owner="built")
        p.stubs.append(("3", R.STEP["north"], "open", "5"))
        near = WIDE - 0.55
        line = [LINE[0], LINE[1], LINE[2], (12, LINE[2][1]), (12, near), (4, near), (4, LINE[3][1]), LINE[3]]
        row = {"rooms": ["1", "2", "3", "4"], "isles": [], "openings": [dict(BAY, at=CELL / 2)], "outline": [[x, y, 0] for x, y in line]}
        p.isles = isles.isles_of(p.rooms, {}, p.links, {"hall": row})
        cls.parts = mesh.build(StoreyField(p, 0))
        cls.x0, cls.y0 = p.isles[0].boxes[0][:2]

    def test_the_recess_behind_a_way_has_its_floor_and_back_all_across(self):
        for east in np.arange(4.3, 12.0, 0.35):
            with self.subTest(east=east):
                start = (self.x0 + east, 2.0, -(self.y0 + WIDE - 4.0))
                self.assertIsNotNone(first_hit(self.parts, start, (start[0], 2.0, -(self.y0 + WIDE + 12.0))))
                self.assertTrue(heights_over(self.parts["floor"], self.x0 + east, self.y0 + WIDE + 4.0))


class MouthOnAWay(unittest.TestCase):
    OFF = 2.5

    @classmethod
    def setUpClass(cls):
        rooms = [room(i + 1, x, y, dark=DARK) for i, (x, y) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))]
        p = place(rooms, [("1", "2"), ("1", "3"), ("2", "4"), ("3", "4")])
        for r in p.rooms.values():
            r.unseen = True
        p.rooms["5"] = room(5, 0, 2, owner="built")
        p.stubs.append(("3", R.STEP["north"], "open", "5"))
        near = WIDE - cls.OFF
        line = [LINE[0], LINE[1], (LINE[2][0], near), (LINE[3][0], near)]
        row = {"rooms": ["1", "2", "3", "4"], "isles": [], "openings": [dict(MOUTH, side="north", at=CELL / 2)],
               "outline": [[x, y, 0] for x, y in line]}
        p.isles = isles.isles_of(p.rooms, {}, p.links, {"hall": row})
        cls.parts = mesh.build(StoreyField(p, 0))
        cls.x0, cls.y0 = p.isles[0].boxes[0][:2]

    def north(self, height, to):
        x = self.x0 + CELL / 2
        return first_hit(self.parts, (x, height, -(self.y0 + WIDE - 12.0)), (x, height, -(self.y0 + to)))

    def test_the_way_goes_through_to_the_side_on_a_floor(self):
        self.assertIsNone(self.north(2.0, WIDE))
        self.assertTrue(heights_over(self.parts["floor"], self.x0 + CELL / 2, self.y0 + WIDE - 1.0))

    def test_over_the_mouth_the_wall_stands_as_the_outline_has_it_with_no_slot_to_the_side(self):
        for height in (8.0, 16.0, 30.0):
            with self.subTest(height=height):
                self.assertIsNotNone(self.north(height, WIDE - 1.0))


class FigureOverTheCavern(unittest.TestCase):
    def test_the_figure_of_an_open_street_room_stands_against_its_open_side(self):
        rows = [row for row in hand_layers.read("play_zones")["play_zones"] if row["id"] == "PZ.gabil-felak-gallery"]
        records = play_zones.hand_records(rows)
        self.assertEqual(len(records), 2)
        for key, record in records.items():
            with self.subTest(room=key):
                self.assertLessEqual(record["stand"][1] + play_zones.HALF, 2.0 * play_zones.FIGURE_ROOM * record["scale"])


if __name__ == "__main__":
    unittest.main()
