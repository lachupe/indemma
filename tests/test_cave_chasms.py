import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import chasms, mesh, rooms, space, step, zones  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_pits import bed_over_the_floor, holes_under_the_rock, lowest_open_edge  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

DEPTH = 14.0
TOLD = [{"sides": {"1": ["north"], "2": ["north"]}, "wide": 2, "depth": DEPTH}]
WAYS = [("1", "2"), ("2", "3"), ("3", "4")]


def beside(told=TOLD, more=(), ways=WAYS):
    p = place([room(1, 10, 10), room(2, 11, 10), room(3, 12, 10), room(4, 13, 10), *more], ways)
    p.pits = chasms.chasms_of(p.rooms, rooms.lines_by_room(p), told)
    return p


def ground(f, x, y):
    return mesh.floor_field(f, x, y, f(x, y), mesh.SEED)


class Chasms(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.place = beside()
        cls.field, cls.chasm = StoreyField(cls.place, 0), cls.place.pits[0]
        cls.parts = step.storey_parts(cls.field, cls.place, 0)
        cls.lip = cls.place.rooms["1"].centre[1] + cls.place.rooms["1"].half[1]

    def test_the_floor_falls_away_at_the_rooms_edge(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 3.0, self.place.rooms["2"].centre[0] + 3.0, 60)
        for y in (self.lip - 0.05, self.lip - 1.0):
            self.assertTrue((self.field(x, np.full(60, y)) < 0.0).all())
            self.assertGreater(float(ground(self.field, x, np.full(60, y)).min()), -0.4)
        deep = ground(self.field, x, np.full(60, self.lip + 8.0))
        self.assertLess(float(np.abs(deep + DEPTH).max()), self.chasm.rough)

    def test_nobody_stands_at_the_lip(self):
        r = self.place.rooms["1"]
        rows, stand = zones.floor_mask(self.field, r)
        north = [r.centre[1] + r.half[1] - j - 0.5 for j, row in enumerate(rows) if "1" in row]
        self.assertLessEqual(max(north), self.lip - zones.CLEAR)
        self.assertLessEqual(r.centre[1] - stand[1], self.lip - zones.CLEAR)

    def test_the_lip_is_broken(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 3.0, self.place.rooms["2"].centre[0] + 3.0, 60)
        self.assertGreater(float(np.ptp(ground(self.field, x, np.full(60, self.lip + 1.5)))), DEPTH * 0.1)

    def test_its_rock_walls_drop_sheer_with_no_ledge(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 4.0, self.place.rooms["2"].centre[0] + 4.0, 60)
        for off in (0.5, 1.5):
            self.assertLess(float(ground(self.field, x, np.full(60, self.lip + 32.0 - off)).max()), -1.0)

    def test_no_hump_hides_the_drop(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 6.0, self.place.rooms["2"].centre[0] + 6.0, 60)
        self.assertLess(float(ground(self.field, x, np.full(60, self.lip)).max()), 0.05)

    def test_the_walk_keeps_its_ground(self):
        before = StoreyField(beside([]), 0)
        for line in self.field.lines:
            x, y = np.linspace(line[0], line[2], 40), np.linspace(line[1], line[3], 40)
            self.assertGreater(float(self.chasm.off(x, y).min()), space.WALK_CLEAR)
            np.testing.assert_allclose(ground(self.field, x, y), ground(before, x, y), atol=0.1)

    def test_the_rock_stays_whole_and_the_bed_is_black(self):
        self.assertEqual([len(edges) for edges in mesh.loose_edges(self.field, self.parts)], [0, 0])
        deepest = {name: float(v[np.unique(tri)][:, 1].min()) for name, (v, _n, tri) in self.parts.items() if len(tri)}
        self.assertLess(deepest["dark"], self.chasm.rough - DEPTH)
        v, _n, tri = self.parts["floor"]
        self.assertGreater(float(v[tri][:, :, 1].max(axis=1).min()), self.chasm.rough - DEPTH - 0.01)
        self.assertEqual(bed_over_the_floor(self.parts), [])

    def test_the_rock_cut_away_beside_a_chasm_shows_its_bed_and_never_a_hole(self):
        self.assertEqual(holes_under_the_rock(self.field, self.parts), [])
        self.assertGreater(lowest_open_edge(self.parts["bed"]), -DEPTH / 2.0)

    def test_a_room_away_from_it_is_drawn_as_it_was(self):
        far = self.place.rooms["4"].centre
        x, y = np.meshgrid(np.arange(far[0], far[0] + 9.0, 0.5), np.arange(far[1] - 9.0, far[1] + 9.0, 0.5))
        before = StoreyField(beside([]), 0)
        np.testing.assert_array_equal(self.field(x, y), before(x, y))
        np.testing.assert_array_equal(ground(self.field, x, y), ground(before, x, y))

    def test_a_chasm_that_breaks_a_room_or_a_way_is_refused(self):
        for changed in ({"wide": 0}, {"depth": 0.0}, {"depth": 40.0}, {"sides": {"1": ["north"], "77": ["north"]}},
                        {"sides": {"1": ["east"]}}):
            self.assertRaises(ValueError, beside, [{**TOLD[0], **changed}])
        self.assertRaises(ValueError, beside, TOLD, [room(5, 10, 11)])
        self.assertRaises(ValueError, beside, TOLD, [room(5, 9, 11)], [*WAYS, ("5", "1")])
        self.assertEqual(beside([{**TOLD[0], "sides": {"77": ["north"]}}]).pits, [])


if __name__ == "__main__":
    unittest.main()
