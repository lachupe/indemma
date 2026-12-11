"""B7 step 3 (bake/inputs/core_claims.py): a point of a room's core box is that room's against a neighbour's rastered plate; another room's
core box, a bridge's deck keep theirs; a word-rock's disc always yields."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import core_claims as cc  # noqa: E402


class Takes(unittest.TestCase):
    def setUp(self):
        self.shape, self.origin = (4, 4), (10, 20)          # rows from 10, columns from 20
        self.box = (21, 23, 11, 13)                         # columns 21-22, rows 11-12

    def test_a_neighbours_raster_inside_the_core_goes_to_the_core(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7                                   # plate 7's rim over the core's west column
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (24, 30, 10, 14)])   # 7's own core lies off the window
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertTrue((got == mine).all())

    def test_another_core_over_the_point_keeps_it(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1:3, 1] = 7
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (20, 22, 11, 13)])   # 7's core overlaps the west column
        got = cc.takes(mine, mine, owner, 3, counts)
        self.assertFalse(got[1:3, 1].any())
        self.assertTrue(got[1:3, 2].all())

    def test_a_deck_keeps_its_points_and_a_rock_disc_yields(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[1, 1:3] = 5                                   # a bridge's deck
        owner[2, 1:3] = 9                                   # a word-rock's disc
        mine = cc.box_mask(self.shape, self.origin, self.box)
        counts = cc.claims(self.shape, self.origin, [self.box, (21, 23, 11, 13)])    # the rock's top core over the same box
        got = cc.takes(mine, mine, owner, 3, counts, keep=[5], give=[9])
        self.assertFalse(got[1, 1:3].any())
        self.assertTrue(got[2, 1:3].all())

    def test_a_built_cover_beyond_the_core_takes_raster_but_not_a_core(self):
        owner = np.full(self.shape, 7, np.int32)            # every point rastered to plate 7
        box = cc.box_mask(self.shape, self.origin, self.box)
        cover = cc.box_mask(self.shape, self.origin, (21, 24, 11, 13))   # the rect's land one column east of the core
        counts = cc.claims(self.shape, self.origin, [self.box, (23, 24, 12, 13)])   # another core at the cover's SE point
        got = cc.takes(cover, box, owner, 3, counts)
        self.assertTrue(got[1:3, 1:3].all() and got[1, 3])
        self.assertFalse(got[2, 3])


class OverlappingCores(unittest.TestCase):
    """FIX.878: two rooms whose core boxes cover the same points. A room drawn inside another's rectangle (a house in its front room's
    cell) takes them all, and its plate (planes_faces round 4b: kept_box() over own_points()) keeps its whole core; rooms on one
    rectangle (a building's storeys) stand on one land and never peel each other's plate."""
    shape, origin = (6, 6), (100, 200)
    field_box, house_box = (200, 206, 100, 106), (201, 205, 102, 105)      # the field's 6 x 6 core, the house's 4 x 3 inside it
    rects = {"field": (10.0, 20.0, 1.0, 1.0), "house": (10.28, 20.25, 0.44, 0.44), "beside": (11.0, 20.0, 1.0, 1.0)}

    def raster(self):
        # the nearest middle: the field (plate 1) holds the house's west and east columns, the house (plate 2) the middle two
        owner = np.full(self.shape, 1, np.int32)
        owner[2:5, 2:4] = 2
        return owner

    def stand(self, owner, room, k, ks_of):
        box = self.house_box if room == "house" else self.field_box
        mine = cc.box_mask(self.shape, self.origin, box)
        counts = cc.claims(self.shape, self.origin, [self.field_box, self.house_box])
        got = cc.takes(mine, mine, owner, k, counts, give=[ks_of[o] for o in cc.yields_to(room, self.rects)])
        owner[got] = k

    def plate(self, owner, box, room, k_of, rects=None, boxes=None):
        c0, c1, c2, c3 = box
        j0, i0 = self.origin
        boxes = boxes or {room: box}
        sub = cc.Mates(k_of, rects or self.rects, boxes).own_points(owner[c2 - j0:c3 - j0, c0 - i0:c1 - i0], room)
        a0, a1, b0, b1 = cc.kept_box(sub)
        return (b1 - b0, a1 - a0)

    def test_the_relations(self):
        self.assertEqual(cc.yields_to("house", self.rects), ["field"])
        self.assertEqual(cc.yields_to("field", self.rects), [])
        self.assertEqual(cc.yields_to("beside", self.rects), [])
        self.assertEqual(cc.same_land("house", dict(self.rects, upstairs=self.rects["house"])), ["upstairs"])

    def test_a_house_inside_a_field_keeps_its_whole_core_in_either_order(self):
        ks_of = {"field": 1, "house": 2}
        for order in (("field", "house"), ("house", "field")):
            owner = self.raster()
            for room in order:
                self.stand(owner, room, ks_of[room], ks_of)
            self.assertEqual(self.plate(owner, self.house_box, "house", ks_of), (4, 3), order)
            # the field gives the house's points up: its plate stands beside the house, never in it
            w, h = self.plate(owner, self.field_box, "field", ks_of)
            self.assertLessEqual(w * h, 6 * 6 - 4 * 3, order)

    def test_storeys_on_one_rectangle_keep_one_plate_box(self):
        owner = np.full(self.shape, -1, np.int32)
        owner[:, :3], owner[:, 3:] = 3, 4                  # the raster split one plot between its two storeys
        plot = (10.0, 20.0, 1.0, 1.0)
        rects, k_of = {"ground": plot, "loft": plot, "field": (9.0, 20.0, 1.0, 1.0)}, {"ground": 3, "loft": 4, "field": 1}
        self.assertEqual(self.plate(owner, self.field_box, "ground", k_of, rects), (6, 6))
        self.assertEqual(self.plate(owner, self.field_box, "loft", k_of, rects), (6, 6))
        owner[0, :] = 1                                     # a neighbour's points still peel them
        self.assertEqual(self.plate(owner, self.field_box, "ground", k_of, rects), (6, 5))


class WidenedNeighbours(unittest.TestCase):
    """FIX.890: rooms a sixth of a cell wide (Hobbiton's holes) are widened to MIN_SIDE points round their centres (stand_block()), so
    side by side their 2 x 2 blocks share a column. The raster gives the column's land to one; neither's plate is peeled by it."""
    box = {"west": 0, "east": 3, "south": 0, "north": 3}

    def blocks(self, rects):
        from bake.shared.grid import fine_dims, fine_points
        columns, rows = fine_dims(self.box)
        return {o: cc.stand_block(fine_points(r, self.box), r, self.box, columns, rows) for o, r in rects.items()}

    def test_two_sixths_of_a_cell_side_by_side_keep_whole_plates(self):
        sixth = 0.16666667163372                                             # the layout's float32 sixth: neighbours overlap by 1e-5
        rects = {"pets": (1.0, 1.0, sixth, 0.25), "hole": (1.1666565, 1.0, sixth, 0.25), "smial": (1.3333282, 1.0, sixth, 0.25)}
        boxes = self.blocks(rects)
        for o, (c0, c1, c2, c3) in boxes.items():
            self.assertEqual((c1 - c0, c3 - c2), (cc.MIN_SIDE, cc.MIN_SIDE), o)
        self.assertTrue(cc.boxes_overlap(boxes["pets"], boxes["hole"]))       # the widening shares a column: the cause
        self.assertEqual(cc.widened_mates("hole", rects, boxes), ["pets", "smial"])
        k_of = {"pets": 1, "hole": 2, "smial": 3}
        i_lo = min(b[0] for b in boxes.values())
        j_lo = min(b[2] for b in boxes.values())
        width = max(b[1] for b in boxes.values()) - i_lo
        for winner in ("east", "west"):
            # the raster's partition: each shared column to one of the two (either way round)
            owner = np.full((cc.MIN_SIDE, width), -1, np.int32)
            for o in (("pets", "hole", "smial") if winner == "east" else ("smial", "hole", "pets")):
                c0, c1, _, _ = boxes[o]
                owner[:, c0 - i_lo:c1 - i_lo] = k_of[o]
            for o, (c0, c1, c2, c3) in boxes.items():
                sub = cc.Mates(k_of, rects, boxes).own_points(owner[c2 - j_lo:c3 - j_lo, c0 - i_lo:c1 - i_lo], o)
                a0, a1, b0, b1 = cc.kept_box(sub)
                self.assertEqual((b1 - b0, a1 - a0), (cc.MIN_SIDE, cc.MIN_SIDE), (o, winner))

    def test_overlapping_rects_and_wide_neighbours_are_no_mates(self):
        rects = {"field": (1.0, 1.0, 1.0, 1.0), "house": (1.25, 1.25, 0.5, 0.5), "beside": (2.0, 1.0, 1.0, 1.0)}
        boxes = self.blocks(rects)
        self.assertEqual(cc.widened_mates("house", rects, boxes), [])        # drawn inside: yields_to()'s case, not this one
        self.assertEqual(cc.widened_mates("field", rects, boxes), [])        # whole cells side by side never share a point
        owner = np.full((8, 8), 1, np.int32)
        owner[0, :] = 3                                                       # a neighbour's raster still peels a plate
        sub = cc.Mates({"field": 1, "beside": 3}, rects, boxes).own_points(owner, "field")
        self.assertEqual(cc.kept_box(sub), (1, 8, 0, 8))


class IndexedMates(unittest.TestCase):
    """Mates finds a room's mates by lookups: the same points as the scan over every room (rooms on one rectangle to EPS, a rectangle's
    west edge on a bucket's border, widened cores sharing points)."""

    def scan(self, owner, i, k_of, rects, boxes):
        present = set(np.unique(owner).tolist())
        near = {o: b for o, b in boxes.items() if o == i or k_of.get(o) in present}
        same = [o for o, r in rects.items() if o != i and cc.same_rect(rects.get(i), r)]
        mates = [i] + same + cc.widened_mates(i, rects, near)
        return np.isin(owner, [k_of[o] for o in mates if o in k_of])

    def test_lookups_equal_the_scan(self):
        rng = np.random.default_rng(5)
        rects, boxes, k_of = {}, {}, {}
        for n in range(240):
            room = "r%d" % n
            west = round(float(rng.integers(0, 12)) + float(rng.choice([0.0, 0.001, 0.1667, 0.5])), 6)
            if n % 7 == 0 and n:
                west = rects["r%d" % (n - 1)][0] + float(rng.choice([0.0, 5e-7, -5e-7]))
            south = rects["r%d" % (n - 1)][1] if n % 7 == 0 and n else float(rng.integers(0, 12))
            rects[room] = (west, south, 0.17 if n % 5 == 0 else 1.0, 0.17 if n % 5 == 0 else 1.0)
            c0, c1 = int(west * 8), int(west * 8) + int(rng.integers(2, 9))
            c2, c3 = int(south * 8), int(south * 8) + int(rng.integers(2, 9))
            boxes[room] = (c0, c1, c2, c3)
            k_of[room] = n % 97
        owner = rng.integers(-1, 97, (104, 104)).astype(np.int32)
        mates = cc.Mates(k_of, rects, boxes)
        for room, (c0, c1, c2, c3) in boxes.items():
            sub = owner[c2:c3, c0:c1]
            self.assertTrue(np.array_equal(mates.own_points(sub, room), self.scan(sub, room, k_of, rects, boxes)), room)
            self.assertEqual(mates.same_land(room), [o for o, r in rects.items() if o != room and cc.same_rect(rects[room], r)], room)


if __name__ == "__main__":
    unittest.main()
