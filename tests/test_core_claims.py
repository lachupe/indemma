import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import core_claims as cc  # noqa: E402
from bake.shared.grid import fine_dims, fine_points  # noqa: E402


class Takes(unittest.TestCase):
    def setUp(self):
        self.shape, self.origin = (4, 4), (10, 20)
        self.box = (21, 23, 11, 13)

    def test_a_neighbours_raster_inside_the_core_goes_to_the_core(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (24, 30, 10, 14)])
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertTrue((got == mine).all())

    def test_another_core_over_the_point_keeps_it(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (20, 22, 11, 13)])
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertFalse(got[1:3, 1].any())
        self.assertTrue(got[1:3, 2].all())

    def test_a_deck_keeps_its_points_and_a_rock_disc_yields(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1, 1:3] = 5
        owner[2, 1:3] = 9
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (21, 23, 11, 13)])
        got = cc.takes(mine, mine, owner, 3, counts, keep=[5], give=[9])
        self.assertFalse(got[1, 1:3].any())
        self.assertTrue(got[2, 1:3].all())

    def test_a_built_cover_beyond_the_core_takes_raster_but_not_a_core(self):
        owner = np.full(self.shape, 7, np.int32)
        box = cc.box_mask(self.shape, self.origin, self.box)
        cover = cc.box_mask(self.shape, self.origin, (21, 24, 11, 13))
        counts = cc.claims(self.shape, self.origin, [self.box, (23, 24, 12, 13)])
        got = cc.takes(cover, box, owner, 3, counts)
        self.assertTrue(got[1:3, 1:3].all() and got[1, 3])
        self.assertFalse(got[2, 3])


class OverlappingCores(unittest.TestCase):
    shape, origin = (6, 6), (100, 200)
    field_box, house_box = (200, 206, 100, 106), (201, 205, 102, 105)
    rects = {"field": (10.0, 20.0, 1.0, 1.0), "house": (10.28, 20.25, 0.44, 0.44), "beside": (11.0, 20.0, 1.0, 1.0)}

    def raster(self):
        owner = np.full(self.shape, 1, np.int32)
        owner[2:5, 2:4] = 2
        return owner

    def stand(self, owner, room, k, ks_of):
        box = self.house_box if room == "house" else self.field_box
        mine = cc.box_mask(self.shape, self.origin, box)
        counts = cc.claims(self.shape, self.origin, [self.field_box, self.house_box])
        got = cc.takes(mine, mine, owner, k, counts, give=[ks_of[o] for o in cc.yields_to(room, self.rects)])
        owner[got] = k

    def test_the_relations(self):
        self.assertEqual(cc.yields_to("house", self.rects), ["field"])
        self.assertEqual(cc.yields_to("field", self.rects), [])
        self.assertEqual(cc.yields_to("beside", self.rects), [])

    def test_a_house_inside_a_field_holds_its_whole_core_in_either_order(self):
        ks_of = {"field": 1, "house": 2}
        for order in (("field", "house"), ("house", "field")):
            owner = self.raster()
            for room in order:
                self.stand(owner, room, ks_of[room], ks_of)
            c0, c1, c2, c3 = self.house_box
            j0, i0 = self.origin
            self.assertTrue((owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0] == 2).all(), order)


class StandBlock(unittest.TestCase):
    box = {"west": 0, "east": 3, "south": 0, "north": 3}

    def test_a_narrow_rectangle_is_widened_to_the_least_side(self):
        columns, rows = fine_dims(self.box)
        for n in range(6):
            rect = (1.0 + n / 6.0, 1.0, 1.0 / 6.0, 0.25)
            c0, c1, c2, c3 = cc.stand_block(fine_points(rect, self.box), rect, self.box, columns, rows)
            self.assertEqual((c1 - c0, c3 - c2), (cc.MIN_SIDE, cc.MIN_SIDE), n)


if __name__ == "__main__":
    unittest.main()
