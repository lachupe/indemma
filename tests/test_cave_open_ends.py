import json
import os
import unittest

import numpy as np

from bake.cave_shell import mesh, worked
from bake.cave_shell import rooms as R
from bake.cave_shell.field import StoreyField
from tests.test_cave_shell import place, room

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def hall(side, owner="worked", told=True, long=3.0):
    dx, dy = R.STEP[side]
    own, bridge = room(1, 10, 10, owner=owner), room(2, 10 + dx * (long + 1.0) / 2.0, 10 + dy * (long + 1.0) / 2.0, owner="built")
    wide, deep = (long, 1.0) if dx else (1.0, long)
    own.west, own.south, own.width, own.height = 10 - wide / 2.0, 10 - deep / 2.0, wide, deep
    found = place([own, bridge])
    found.stubs.append(("1", R.STEP[side], "open", "2"))
    if told:
        found.open_ends = frozenset({("1", R.STEP[side])})
    return StoreyField(found, 0)


def open_across(f, side):
    (cx, cy), (hx, hy) = f.place.rooms["1"].centre, f.place.rooms["1"].half
    dx, dy = R.STEP[side]
    along = np.linspace(-1.0, 1.0, 801)
    if dx:
        x, y = np.full(801, cx + dx * (hx - worked.WALL / 2.0)), cy + along * hy
    else:
        x, y = cx + along * hx, np.full(801, cy + dy * (hy - worked.WALL / 2.0))
    return float((f(x, y) < 0.0).mean()) * 2.0 * (hy if dx else hx)


class OpenEnds(unittest.TestCase):
    def test_an_open_end_has_no_wall_across_it_on_any_side(self):
        for side in R.STEP:
            with self.subTest(side=side):
                f = hall(side)
                (_cx, _cy), (hx, hy) = f.place.rooms["1"].centre, f.place.rooms["1"].half
                whole = 2.0 * (min(hx, hy) - worked.WALL)
                self.assertAlmostEqual(open_across(f, side), whole, delta=0.1)

    def test_another_end_is_open_as_wide_as_its_way(self):
        f = hall("east", told=False)
        self.assertLess(open_across(f, "east"), 2.0 * f.place.rooms["1"].way + 0.2)

    def test_a_natural_cave_keeps_its_own_way(self):
        told, plain = hall("east", owner="natural"), hall("east", owner="natural", told=False)
        self.assertEqual(open_across(told, "east"), open_across(plain, "east"))

    def test_the_rock_of_an_open_end_is_closed_and_unfolded(self):
        f = hall("west")
        holes, folds = mesh.loose_edges(f, mesh.build(f))
        self.assertEqual((len(holes), len(folds)), (0, 0))

    def test_an_end_is_told_only_for_a_room_of_worked_stone(self):
        with open(os.path.join(ROOT, "data/cave_shell_pilot.json")) as handle:
            pilot = json.load(handle)
        for key, row in pilot["open_ends"].items():
            with self.subTest(room=key):
                self.assertIn(key, pilot["finish"]["worked"])
                self.assertTrue(row["sides"] and set(row["sides"]) <= set(R.STEP))
                self.assertTrue(row["why"])


if __name__ == "__main__":
    unittest.main()
