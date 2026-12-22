import random
import unittest
from collections import Counter

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import gap_rule
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_rise
from bake.side_pieces import side_sparse
from tests.test_side_pieces import border, closed, flat_ground, land, opening, pieces_of, room, side_geo

FLOOR = 10.0
COURSES = [k for k in sp.SPEC if k not in ("canopy", "lone_tree")]
GROWTH_WORDS = "To the east there is a dense thicket of stems and thorns, which makes travel impossible."


def laid(kind, ground, floor=FLOOR, length=16.0, seed=7):
    g, rng = side_geo(length), random.Random(seed)
    ps, _ = sp.stand(ground, sp.lay_course(g, rng, kind, 0.0, length))
    ps = side_rise.raised(sp, g, ps, ground, floor)
    ps, left = sp.close_side(g, rng, kind, ps, ground, [], Counter(), over=floor)
    return g, ps, left


def widest_over(g, ps, floor=None):
    return gap_rule.widest(gap_rule.gaps(sp.blocking_spans(ps, floor=floor), 0.0, g.L))


class EveryCourse(unittest.TestCase):
    def test_it_tops_out_at_eye_height_with_no_gap(self):
        for kind in COURSES:
            for seed in range(4):
                with self.subTest(kind=kind, seed=seed):
                    g, ps, _ = laid(kind, flat_ground(FLOOR), seed=seed)
                    self.assertLess(widest_over(g, ps, FLOOR), gap_rule.GAP_MOST)

    def test_in_a_dip_it_tops_out_over_the_rooms_floor(self):
        for kind in ("bramble", "boulder_field", "hedgerow", "drystone_wall", "field_fence", "earth_bank"):
            with self.subTest(kind=kind):
                g, ps, _ = laid(kind, flat_ground(FLOOR - 1.0))
                self.assertLess(widest_over(g, ps, FLOOR), gap_rule.GAP_MOST)

    def test_over_a_drop_it_is_measured_from_its_own_foot(self):
        g, ps, _ = laid("bramble", flat_ground(FLOOR - 6.0))
        self.assertLess(widest_over(g, ps), gap_rule.GAP_MOST)
        self.assertLess(max(p.z + p.h for p in ps), FLOOR - 6.0 + gap_rule.CLOSE_H + side_rise.FALL)

    def test_a_low_kind_lies_at_the_foot_of_its_closer(self):
        for kind in side_sparse.LOW:
            with self.subTest(kind=kind):
                _, ps, _ = laid(kind, flat_ground(FLOOR))
                self.assertFalse([p for p in ps if p.kind == kind and sp.closes(p)])
                self.assertTrue([p for p in ps if p.kind == side_sparse.closer_of(kind) and sp.closes(p)])


class Raised(unittest.TestCase):
    def rock(self, g, h, r=1.2, role="core", z=FLOOR):
        p = sp.Piece(g, "rock", role, 8.0, g.centre(8.0), r * 0.5, r, h, 0.0, 0x8c8679, 0.2, 0.5, "boulder_field", wr=r)
        p.z = z
        return p

    def test_a_low_piece_rises_and_a_tall_one_keeps_its_height(self):
        g = side_geo(16.0)
        low, tall = self.rock(g, 1.0), self.rock(g, 3.0)
        side_rise.raised(sp, g, [low, tall], flat_ground(FLOOR), FLOOR)
        self.assertGreaterEqual(low.h, gap_rule.CLOSE_H)
        self.assertEqual(tall.h, 3.0)

    def test_it_neither_moves_nor_widens_a_piece_nor_lifts_its_foot(self):
        g = side_geo(16.0)
        for role in ("core", "hero"):
            p = self.rock(g, 1.0, role=role)
            before = (p.x, p.y, p.r, p.wr, p.ar)
            side_rise.raised(sp, g, [p], flat_ground(FLOOR), FLOOR)
            self.assertEqual((p.x, p.y, p.r, p.wr, p.ar), before)
            self.assertLessEqual(p.z, FLOOR)

    def test_a_pebble_is_not_stretched_to_a_post(self):
        g = side_geo(16.0)
        p = self.rock(g, 0.8, r=0.2)
        side_rise.raised(sp, g, [p], flat_ground(FLOOR), FLOOR)
        self.assertEqual(p.h, 0.8)

    def test_a_course_on_a_rim_is_left_to_its_own_floor(self):
        g = side_geo(16.0)
        g.floor = FLOOR
        p = self.rock(g, 1.0)
        side_rise.raised(sp, g, [p], flat_ground(FLOOR), FLOOR)
        self.assertEqual(p.h, 1.0)


class LandCloses(unittest.TestCase):
    US, VS = np.arange(0.25, 10.0, 0.5), np.arange(-1.5, 1.51, 0.5)

    def closed_by(self, height, run=0.25):
        ground = land(lambda X, Y: np.clip(Y / run, 0.0, 1.0) * height, per=64, wide=3, deep=3, west=-1, north=1)
        return gap_rule.widest(gap_rule.land_closed(ground, lambda U, V: (U, V), self.US, self.VS))

    def test_a_kerb_does_not_close_a_side_and_a_face_does_up_or_down(self):
        self.assertEqual(self.closed_by(0.8), 0.0)
        self.assertEqual(self.closed_by(-0.8), 0.0)
        self.assertGreater(self.closed_by(3.0), 9.0)
        self.assertGreater(self.closed_by(-3.0), 9.0)

    def test_a_steep_face_over_several_steps_counts_as_one(self):
        self.assertGreater(self.closed_by(2.6, run=1.5), 9.0)


class Cuts(unittest.TestCase):
    def cut_land(self, drop):
        ground = land(lambda X, Y: np.where(Y > 0.0, FLOOR, FLOOR - drop))
        step = np.abs(np.diff(ground.fine, axis=0)) > 0
        ground.cuts = np.zeros(ground.fine.shape, np.uint8)
        ground.cuts[:-1][step] = 2
        return ground

    def test_a_low_cut_carries_the_course_that_closes_it(self):
        for drop in (0.3, 0.8, 1.3):
            for kind in ("bramble", "boulder_field", "hedgerow"):
                with self.subTest(drop=drop, kind=kind):
                    ground = self.cut_land(drop)
                    g, ps, _ = laid(kind, ground)
                    self.assertLess(widest_over(g, ps, FLOOR), gap_rule.GAP_MOST)
                    on = [(p, float(ground.cut_span(p.x, p.y)[0])) for p in ps if np.isfinite(ground.cut_span(p.x, p.y)[0])]
                    self.assertTrue(on)
                    for p, low in on:
                        self.assertLessEqual(p.z, low + 0.05)

    def test_a_tall_cut_closes_by_itself_and_carries_nothing(self):
        ground = self.cut_land(3.0)
        g, ps, _ = laid("boulder_field", ground)
        us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
        self.assertGreater(gap_rule.widest(gap_rule.land_closed(ground, g.xy, us, vs)), g.L - 0.6)
        self.assertFalse(any(np.isfinite(ground.cut_span(p.x, p.y)[0]) for p in ps))


class WholeSides(unittest.TestCase):
    def test_open_land_without_an_exit_is_closed_at_eye_height(self):
        for terrain in ("FIELD", "HILLS", "BRUSH", "FOREST"):
            rooms, edges = border(terrain, "", 4)
            _, _, result = pieces_of(rooms, edges, flat_ground(FLOOR))
            for key, g in result["geos"].items():
                with self.subTest(terrain=terrain, key=key):
                    self.assertLess(widest_over(g, result["pieces"][key], FLOOR), gap_rule.GAP_MOST)

    def test_an_exit_keeps_its_way_and_the_side_is_closed_beside_it(self):
        for way in ("gap", "gate", "door"):
            with self.subTest(way=way):
                rooms = {"a": room(0, 0, "FIELD", "A thick hedge."), "b": room(1, 0, "FIELD", "A thick hedge.")}
                edges = [opening("a", "east", "b", "west", way), closed("a", "north"), closed("a", "south")]
                _, _, result = pieces_of(rooms, edges, flat_ground(FLOOR))
                for rule in ("T0", "T3", "T7", "T8"):
                    self.assertEqual(result["failures"][rule], [], rule)
                self.assertIn("a:east|b:west", result["ways"])


class WordsOnALandBody(unittest.TestCase):
    def fine(self, text, body):
        rooms = {"a": room(0, 0, "HILLS", text), "b": room(1, 0, "HILLS", "")}
        e = closed("a", "east", "b", "west")
        e["coarse"] = body
        world = pw.make_world(rooms)
        world["plates"] = {}
        return sc.compose(world, [e])["sides"][e["key"]]["fine"]

    def test_a_thicket_the_sides_words_name_stands_on_it(self):
        for body in ("ridge:x", "escarpment:z"):
            self.assertEqual(self.fine(GROWTH_WORDS, body), "bramble", body)

    def test_without_such_words_it_has_rocks_at_its_foot(self):
        for body in sc.LAND_BODIES:
            self.assertIn(self.fine("Bare hills.", body + ":x"), sc.FOOT_KINDS[body])


if __name__ == "__main__":
    unittest.main()
