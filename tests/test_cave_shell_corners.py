import itertools
import unittest
import unittest.mock

import numpy as np

from bake.cave_shell import field as fields
from bake.cave_shell import joins, mesh
from bake.cave_shell import rooms as R
from bake.cave_shell.field import StoreyField
from tests.test_cave_shell import place, room, water_room
from tests.test_cave_shell_overhead import built, facing, seen, way

PLACES = ((10, 10), (23, -7), (41, 18))
C = fields.CELL


def beside_a_hall(x, y, wet, floor):
    cave = (water_room if wet else room)(1, x, y)
    cave.owner = "rough"
    hall = room(2, x + 1, y, owner="built")
    hall.floor = floor
    p = place([cave, hall])
    p.stubs.append(("1", R.STEP["east"], "open", "2"))
    f = StoreyField(p, 0)
    return f, mesh.build(f), (x + 0.5) * C, y * C


def in_hollow(f, side, middle, off, along):
    return f(np.array([side - off]), np.array([middle + along]))[0] < 0.0


class Corners(unittest.TestCase):
    def each(self):
        for wet in (True, False):
            for floor in (0.0, 0.6):
                for x, y in PLACES:
                    yield wet, floor, *beside_a_hall(x, y, wet, floor)

    def test_the_floor_reaches_the_jamb_at_both_ends_of_an_opening_into_a_built_room(self):
        for wet, _floor, f, parts, side, middle in self.each():
            faces, looks, bed = {n: facing(p) for n, p in parts.items()}, 0, -mesh.WATER_DEPTH if wet else 0.0
            for along in np.concatenate([np.arange(-3.0, -1.4, 0.1), np.arange(1.5, 3.1, 0.1)]):
                for off in np.arange(0.35, 1.0, 0.1):
                    if in_hollow(f, side, middle, off, along):
                        looks += 1
                        self.assertTrue(seen(faces, np.array([side - off, bed + 1.0, -(middle + along)]), np.array([0.0, -1.0, 0.0]), 2.0),
                                        (round(float(off), 2), round(float(along), 2)))
            self.assertGreater(looks, 40)

    def test_no_look_from_a_bank_along_its_side_goes_between_the_jamb_and_the_cut_end_of_the_wall(self):
        for x, y in PLACES:
            wet = [water_room(k, x, y + k - 2) for k in (1, 2, 3)]
            for r in wet:
                r.floor = 4.0
            bank = built(8, x - 1, y)
            p = place([*wet, bank], [("1", "2"), ("2", "3")])
            way(p, 2, "west", 8)
            f = StoreyField(p, 0)
            faces, looks = {n: facing(part) for n, part in mesh.build(f).items()}, 0
            side, middle, floor = (x - 0.5) * C, y * C, R.over_base(bank, 0)
            for along, up, off, down in itertools.product((1.5, 1.7, 1.9, 2.1), (0.9, 1.2, 1.5), (0.2, 0.25, 0.3), (0.45, 0.55)):
                for sign in (-1.0, 1.0):
                    if f(np.array([side + 0.02]), np.array([middle + sign * along]))[0] >= 0.0:
                        continue
                    looks += 1
                    look = np.array([off, -down, -0.8 * sign])
                    eye = np.array([side, floor + up, -(middle + sign * along)]) - look * (0.3 / off)
                    self.assertTrue(seen(faces, eye, look, 60.0),
                                    ((x, y), sign * along, up, off, down))
            self.assertGreater(looks, 100)

    def ends(self, f, side, middle):
        ends, real = [], mesh.turned_to_jamb

        def kept(*a):
            ends.append((a[1], real(*a)))
            return ends[-1][1]

        with unittest.mock.patch.object(mesh, "turned_to_jamb", side_effect=kept):
            mesh.build(f)
        return [(cut, got) for cut, got in ends if abs(side - cut.points[0, 0]) < mesh.OPEN_NEAR and abs(-cut.points[0, 2] - middle) < C / 2]

    def carried(self, f, side, middle):
        return [got[0] for _cut, got in self.ends(f, side, middle) if got is not None]

    def test_every_cut_end_of_the_wall_beside_a_way_is_carried_to_the_jamb(self):
        for _wet, _floor, f, _parts, side, middle in self.each():
            beside = self.ends(f, side, middle)
            self.assertGreaterEqual(len(beside), 2)
            for cut, got in beside:
                self.assertIsNotNone(got)
                strip = np.concatenate([part[0] for part in got])
                self.assertLess(np.abs(cut.points[:, None] - strip[None]).sum(axis=2).min(axis=1).max(), 1e-6)

    def test_the_foot_of_the_wall_carried_to_the_jamb_stands_under_the_floor_drawn_beside_it(self):
        looks = 0
        for _wet, _floor, f, parts, side, middle in self.each():
            faces = {n: facing(p) for n, p in parts.items() if n in ("floor", "bed")}
            for sign in (-1.0, 1.0):
                cut = [got for got in self.carried(f, side, middle) if (got[0][:, 2].mean() < -middle) == (sign > 0.0)]
                for low, _tri in cut:
                    foot = low[low[:, 1] < low[:2, 1].max() + 1e-9]
                    for share in (0.1, 0.5, 0.9):
                        x, h, z = foot[0] + (foot[1] - foot[0]) * share
                        if x > side:
                            continue
                        looks += 1
                        self.assertTrue(seen(faces, np.array([x, h + 3.0, z + 0.01 * sign]), np.array([0.0, -1.0, 0.0]), 3.0),
                                        (round(float(side - x), 2), round(float(-z - middle), 2)))
        self.assertGreater(looks, 30)

    def test_the_rock_stands_on_a_built_rooms_side_at_its_floor_and_steps_back_above_it(self):
        looks, back = 0, 0
        for _wet, floor, f, parts, side, middle in self.each():
            faces = {n: facing(p) for n, p in parts.items() if n in ("walls", "walls_high")}
            for along in np.concatenate([np.arange(-6.8, -3.5, 0.2), np.arange(3.5, 6.9, 0.2)]):
                if in_hollow(f, side, middle, mesh.OPEN_NEAR, along):
                    continue
                looks += 1
                eye = np.array([side + 1.0, floor + 0.02, -(middle + along)])
                self.assertTrue(seen(faces, eye, np.array([-1.0, 0.0, 0.0]), 1.12), (floor, round(float(along), 2)))
                back += not seen(faces, eye + [0.0, 1.5, 0.0], np.array([-1.0, 0.0, 0.0]), 1.12)
        self.assertGreater(looks, 100)
        self.assertGreater(back, 0)

    def test_the_rock_beside_a_bank_never_stands_proud_of_its_side(self):
        line = joins.Side((8.0, -8.0, 8.0, 8.0), (-1, 0))
        along = np.linspace(0.0, 16.0, 161)
        for height in np.arange(0.0, 4.0, 0.25):
            deep = [joins.relief(line, along, np.full(161, height), 3.0, np.full(161, 1.0), proud) for proud in (joins.PROUD, 0.0)]
            self.assertGreaterEqual(float(deep[1].min()), 0.0)
            self.assertTrue((deep[1] >= deep[0]).all())

    def test_a_shaft_by_a_corner_shortens_that_corners_floor_alone(self):
        line, gap = joins.Side((8.0, -8.0, 8.0, 8.0), (-1, 0)), (5.6, 10.4)

        def open_hollow(x, y):
            return np.abs(y) - 5.0

        plain = joins.corners(open_hollow, line, gap, [])
        self.assertEqual([reach for _span, reach in plain], [joins.SILL_IN] * 2)
        self.assertEqual([span for span, _reach in plain], [tuple(np.clip(span, 0.0, line.length)) for span, _reach in plain])
        x, y = line.at(12.0, 0.9)
        held = joins.corners(open_hollow, line, gap, [(x - 0.4, y - 0.4, x, y + 0.4)])
        self.assertEqual([span for span, _reach in held], [span for span, _reach in plain])
        self.assertEqual(held[0][1], joins.SILL_IN)
        self.assertLess(held[1][1], 0.9)

    def test_the_hollow_stays_closed_and_the_rock_keeps_out_of_the_hall(self):
        for _wet, _floor, f, parts, side, _middle in self.each():
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
            for name in ("walls", "walls_high"):
                v, tri = parts[name][0], parts[name][-1]
                self.assertLessEqual(float(v[np.unique(tri), 0].max()), side + joins.PROUD + 0.1, name)


if __name__ == "__main__":
    unittest.main()
