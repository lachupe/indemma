import itertools
import unittest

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
                    self.assertTrue(seen(faces, np.array([side + 0.001, floor + up, -(middle + sign * along)]), np.array([off, -down, -0.8 * sign]), 60.0),
                                    ((x, y), sign * along, up, off, down))
            self.assertGreater(looks, 100)

    def test_the_sill_inside_an_opening_stays_as_it_was(self):
        line = joins.Side((8.0, -8.0, 8.0, 8.0), (-1, 0))
        plain, _tri = joins.sill(line, (5.6, 10.4), lambda x, y: 0.1 * x + 0.05 * y, 0.0)
        longer, _tri = joins.sill(line, (5.6, 10.4), lambda x, y: 0.1 * x + 0.05 * y, 0.0, ends=(4.0, 12.0))
        kept = {tuple(p) for p in np.round(longer, 9)}
        self.assertLessEqual({tuple(p) for p in np.round(plain, 9)}, kept)
        self.assertGreater(len(longer), len(plain))

    def test_the_hollow_stays_closed_and_the_rock_keeps_out_of_the_hall(self):
        for _wet, _floor, f, parts, side, _middle in self.each():
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
            for name in ("walls", "walls_high"):
                v, tri = parts[name][0], parts[name][-1]
                self.assertLessEqual(float(v[np.unique(tri), 0].max()), side + joins.PROUD + 0.1, name)


if __name__ == "__main__":
    unittest.main()
