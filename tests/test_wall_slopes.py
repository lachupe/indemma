"""FIX.1632: a dry-stone or ruined wall on a slope or a step steps down it in short pieces, each at its own height, and is never thicket."""
import random
import unittest
from collections import Counter

import numpy as np

from bake.side_pieces import gap_rule, piece_footing, side_rim, side_rise
from bake.side_pieces import side_census as census
from bake.side_pieces import side_frame as sf
from bake.side_pieces import side_pieces as sp
from tests.test_side_pieces import land, side_geo

LENGTH = 16.0
WALL_MESHES = ("field_wall", "field_wall_short")
SLOPES = (0.2, 0.35, 0.5, 0.8)
ENOUGH = {0.2: 0.9, 0.35: 0.9, 0.5: 0.9, 0.8: 0.6}


def ground_of(shape, rise):
    if shape == "step":
        return land(lambda X, Y: 10.0 + rise * (X > LENGTH / 2.0))
    return land(lambda X, Y: 10.0 + rise * X)


def closed_side(kind, shape, rise, seed):
    g, rng, ground = side_geo(LENGTH), random.Random(seed), ground_of(shape, rise)
    ps, _ = sp.stand_across(g, ground, side_rim.grown(sp, g, sp.lay_course(g, rng, kind, 0.0, LENGTH), ground))
    return sp.close_side(g, rng, kind, side_rise.raised(sp, g, ps, ground), ground, [], Counter())


class CutAcross:
    """Land `ground` with a cut across the side between x = `a` and `b`, its corners `low` under and `high` over the land: no wall a player
    cannot step over, but more than a heap laid as wide as it is deep can bridge."""

    def __init__(self, ground, a, b, low, high):
        self.ground, self.a, self.b, self.low, self.high = ground, a, b, low, high

    def __getattr__(self, name):
        return getattr(self.__dict__["ground"], name)

    def cut_span(self, x, y):
        x = np.asarray(x, float)
        on = (x > self.a) & (x < self.b)
        land_there = self.ground.at(np.full(x.shape, 0.5 * (self.a + self.b)), 0.0 * x)
        return np.where(on, land_there - self.low, np.nan), np.where(on, land_there + self.high, np.nan)


class RocksInADip(unittest.TestCase):
    FLOOR = 10.0
    DIPS = ((2.0, 4.0), (2.0, 6.0), (3.0, 4.0))

    def laid(self, kind, deep, wide, seed, place):
        ground = land(lambda X, Y: self.FLOOR - deep * np.exp(-(((np.asarray(X, float) - 8.0) / wide) ** 2)))
        g, rng = side_geo(LENGTH).seen({"open": False, "shut": True, "named": [kind], "place": place}), random.Random(seed)
        ps, _ = sp.stand_across(g, ground, side_rim.grown(sp, g, sp.lay_course(g, rng, kind, 0.0, LENGTH), ground))
        ps = side_rise.raised(sp, g, ps, ground, self.FLOOR)
        was = {id(p) for p in ps}
        ps, _ = sp.close_side(g, rng, kind, ps, ground, [], Counter(), support=ground, over=self.FLOOR)
        return g, ground, ps, [p for p in ps if id(p) not in was]

    def each(self, kinds, places):
        for kind in kinds:
            for place in places:
                for deep, wide in self.DIPS:
                    for seed in range(6):
                        yield self.laid(kind, deep, wide, seed, place)

    def test_a_side_whose_pieces_sink_under_the_rooms_floor_is_closed_by_what_one_sees(self):
        everywhere = ("wild", "town", "field")
        for kind, places, deepest in (("cliff_face", everywhere, 3.0), ("bramble", ("wild",), 3.0), ("fence", ("wild",), 3.0),
                                      ("bramble", everywhere, sp.SHOW_GROWN - sp.FILL_H), ("fence", everywhere, sp.SHOW_GROWN - sp.FILL_H)):
            for g, ground, ps, _ in self.each((kind,), places):
                if self.FLOOR - float(ground.at(8.0, 0.0)) > deepest:
                    continue
                with self.subTest(kind=kind, places=places):
                    seen = [p for p in ps if p.z + p.h - max(self.FLOOR, float(ground.at(p.x, p.y))) >= 1.2]
                    gaps = census.gaps_of(sp, g, seen, ground, [], (), kind)[0]
                    self.assertLess(max((b - a for a, b in gaps), default=0.0), gap_rule.GAP_MOST)

    def test_rock_and_walls_are_never_closed_by_growth(self):
        for kind in ("cliff_face", "boulder_field", "ruined_wall", "drystone_wall"):
            with self.subTest(kind=kind):
                grown = [p for _, _, ps, _ in self.each((kind,), ("wild", "town", "field")) for p in ps if p.mesh == "thicket"]
                self.assertEqual(len(grown), 0)

    def test_a_settled_sides_fillers_are_stakes_or_fence_never_rock_or_bushes(self):
        meshes = {p.mesh for _, _, _, added in self.each(("fence", "field_fence"), ("town",)) for p in added if p.role == "filler"}
        self.assertTrue(meshes)
        self.assertLessEqual(meshes, {"post", "fence"})

    def filler(self, kind, deep, half):
        ground, g = land(lambda X, Y: self.FLOOR - deep + 0.0 * np.asarray(X, float)), sp.sb.sub(sp, side_geo(LENGTH), -half, half)
        return g, sp.shown_filler(g, random.Random(1), kind, 8.0, 0.0, 1.6, ground, ground, [], [], self.FLOOR, self.FLOOR, (7.0, 9.0))

    def test_what_is_added_to_show_keeps_to_the_sides_band(self):
        for kind, half in (("bramble", 0.05), ("bramble", 0.5), ("cliff_face", 0.05), ("cliff_face", 0.5)):
            for deep in (1.0, 2.0, 2.4, 4.0):
                with self.subTest(kind=kind, half=half, deep=deep):
                    g, p = self.filler(kind, deep, half)
                    self.assertLessEqual(max(p.v + p.wr - g.hi, g.lo - p.v + p.wr) if p else 0.0, 1.02)

    def test_growth_stays_as_tall_as_a_hedge(self):
        self.assertLessEqual(self.filler("forest_edge", 2.0, 2.0)[1].h, 4.5)
        self.assertIsNone(self.filler("forest_edge", 4.0, 2.0)[1])

    def test_moria_gets_nothing_new(self):
        for _, _, _, added in self.each(("cliff_face",), ("moria",)):
            self.assertEqual(added, [])


class PlaceOfASide(unittest.TestCase):
    def test_the_rooms_say_what_blocks_a_way_there(self):
        world = {"rooms": {"1": {"region": "moria"}, "2": {"built": True}, "3": {}}}
        for a, b, terrains, place in (("1", "3", ["CAVERN"], "moria"), ("2", "3", ["HILLS"], "town"), ("3", "3", ["CITY", "FIELD"], "town"),
                                      ("3", "3", ["FIELD", "FOREST"], "field"), ("2", "3", ["TUNNEL"], "wild"), ("3", "3", ["MOUNTAINS"], "wild")):
            with self.subTest(place=place, terrains=terrains):
                self.assertEqual(side_rise.place_of(world, {"a": a, "b": b}, terrains), place)


class RockOnALedge(unittest.TestCase):
    def test_a_rock_that_fails_and_shrinks_does_not_keep_the_height_it_had_grown(self):
        for drop in np.arange(1.0, 6.0, 0.25):
            ground = land(lambda X, Y, d=drop: 10.0 - d * (np.asarray(X, float) > 9.0))
            with self.subTest(drop=drop):
                g = side_geo(LENGTH)
                p = sp.make(g, random.Random(1), "cliff_face", "hero", 8.0, 5.0, 0.0)
                p.h, width = 3.4, p.wr
                ps, _ = sp.stand(ground, [p])
                for rock in ps:
                    self.assertLessEqual(rock.z + rock.h, 10.0 + 3.4)
                    self.assertLessEqual(rock.h, 3.4 * rock.wr / width + drop + 0.3)


SCREENED = {"open": True, "shut": True, "named": ()}


def screened_side(rise, seed):
    g, rng, ground = side_geo(LENGTH).seen(SCREENED), random.Random(seed), ground_of("slope", rise)
    ps = side_rim.grown(sp, g, sp.lay_course(g, rng, "drystone_wall", 0.0, LENGTH), ground)
    ps, _ = sp.stand_across(g, ground, ps, Counter())
    ps = side_rise.raised(sp, g, ps, ground)
    return sp.close_side(g, rng, "drystone_wall", ps, ground, [], Counter())


def share(ps, meshes):
    spans = sorted((p.u - p.ar, p.u + p.ar) for p in ps if p.mesh in meshes)
    total, edge = 0.0, 0.0
    for a, b in spans:
        a, b = max(a, edge, 0.0), min(b, LENGTH)
        if b > a:
            total += b - a
            edge = b
    return total / LENGTH


class DryStoneOnASlope(unittest.TestCase):
    def test_no_stretch_is_walled_twice(self):
        for rise in (0.0, 0.1, 0.2, 0.35):
            for seed in range(20):
                with self.subTest(slope=rise, seed=seed):
                    ps, _ = closed_side("drystone_wall", "slope", rise, seed)
                    laid = sum(2.0 * p.ar for p in ps if p.mesh in WALL_MESHES)
                    self.assertLess(laid, 1.25 * LENGTH)

    def test_it_is_closed_where_a_cut_in_the_slope_carries_no_loose_heap_of_its_width(self):
        for rise, b, low, high in ((0.3, 9.0, 1.0, 0.6), (0.5, 9.0, 0.8, 0.65), (0.5, 10.0, 1.0, 0.6), (0.8, 10.0, 0.8, 0.65)):
            ground = CutAcross(ground_of("slope", rise), 16.0 - b, b, low, high)
            for seed in range(4):
                with self.subTest(slope=rise, cut=low + high, seed=seed):
                    g, rng = side_geo(LENGTH), random.Random(seed)
                    ps, _ = sp.stand_across(g, ground, side_rim.grown(sp, g, sp.lay_course(g, rng, "drystone_wall", 0.0, LENGTH), ground))
                    ps, left = sp.close_side(g, rng, "drystone_wall", side_rise.raised(sp, g, ps, ground), ground, [], Counter())
                    self.assertLess(left, gap_rule.GAP_MOST)
                    self.assertEqual([p.kind for p in ps if p.mesh == "thicket"], [])
                    loose = [p for p in ps if p.mesh in sp.LOOSE_MESHES]
                    x, y, z, r = (np.array([getattr(p, k) for p in loose]) for k in ("x", "y", "z", "wr"))
                    self.assertEqual(list(piece_footing.loose_hanging(ground, x, y, z, r)) if loose else [], [])

    def test_it_is_never_thicket_and_the_side_is_closed(self):
        for rise in SLOPES:
            for seed in range(6):
                with self.subTest(slope=rise, seed=seed):
                    ps, left = closed_side("drystone_wall", "slope", rise, seed)
                    self.assertEqual([p for p in ps if p.kind == "bramble"], [])
                    self.assertLess(left, gap_rule.GAP_MOST)

    def test_most_of_the_line_stays_wall_model_and_less_only_on_the_steepest(self):
        for rise, floor in ENOUGH.items():
            for seed in range(6):
                with self.subTest(slope=rise, seed=seed):
                    ps, _ = closed_side("drystone_wall", "slope", rise, seed)
                    self.assertGreaterEqual(share(ps, WALL_MESHES), floor)

    def test_a_step_is_walled_on_both_sides_of_it(self):
        for rise in (1.5, 3.0):
            for seed in range(6):
                with self.subTest(step=rise, seed=seed):
                    ps, left = closed_side("drystone_wall", "step", rise, seed)
                    self.assertEqual([p for p in ps if p.kind == "bramble"], [])
                    self.assertLess(left, gap_rule.GAP_MOST)
                    self.assertGreaterEqual(share(ps, WALL_MESHES), 0.6)

    def test_where_a_long_module_fails_the_stretch_is_short_pieces_at_their_own_heights(self):
        ps, _ = closed_side("drystone_wall", "slope", 0.5, 3)
        shorts = [p for p in ps if p.mesh == "field_wall_short"]
        self.assertTrue(shorts)
        self.assertGreater(len({round(p.z, 1) for p in shorts}), 1)

    def test_a_long_module_may_not_sink_past_a_third_of_its_height_a_short_one_may_not_past_the_spec(self):
        g = side_geo(LENGTH)
        long_piece = sp.Piece(g, "field_wall", "core", 4.0, 0.0, 3.0, 3.0, 1.95, 0.0, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=3.0)
        short_piece = sp.Piece(g, "field_wall_short", "core", 4.0, 0.0, 1.0, 1.0, 1.95, 0.0, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=1.0)
        cols = sp.columns([long_piece, short_piece])
        self.assertLessEqual(cols["bhi"][0], 0.34)
        self.assertEqual(cols["bhi"][1], 0.6)


class AScreenedWallOnASlope(unittest.TestCase):
    def test_a_module_the_footing_drops_is_laid_again_in_short_pieces_where_a_bramble_row_closes_the_side(self):
        for rise in (0.2, 0.35, 0.5):
            for seed in range(12):
                with self.subTest(slope=rise, seed=seed):
                    ps, left = screened_side(rise, seed)
                    self.assertLess(left, gap_rule.GAP_MOST)
                    self.assertGreaterEqual(share(ps, WALL_MESHES), 0.9)
                    over = [p.z + p.h - (10.0 + rise * p.x) for p in ps if p.mesh in WALL_MESHES]
                    self.assertLessEqual(max(over), side_rise.UNNAMED_MOST + 0.03)

    def test_no_wall_is_laid_over_a_stretch_of_fence_or_cliff(self):
        for kind in ("field_fence", "cliff_face"):
            for rise in (0.0, 0.35):
                for seed in range(6):
                    with self.subTest(kind=kind, slope=rise, seed=seed):
                        g, rng, ground = side_geo(LENGTH).seen(SCREENED), random.Random(seed), ground_of("slope", rise)
                        rec = {"blocker": "drystone_wall", "secondary": [{"kind": kind, "from": 6.0, "to": 12.0}]}
                        ps, _ = sp.stand_across(g, ground, side_rim.grown(sp, g, sp.lay_side(g, rng, rec), ground), Counter())
                        ps, _ = sp.close_side(g, rng, "drystone_wall", side_rise.raised(sp, g, ps, ground), ground, [], Counter())
                        self.assertEqual([p for p in ps if p.mesh in WALL_MESHES and 7.0 < p.u < 11.0], [])

    def test_the_rule_is_the_footings_not_the_fillers(self):
        g, ground = side_geo(LENGTH), ground_of("slope", 0.5)
        long_piece = sp.Piece(g, "field_wall", "core", 8.0, 0.0, 3.0, 3.0, 1.5, 0.0, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=3.0)
        alone, _ = sp.stand(ground, [long_piece])
        self.assertEqual(alone, [])
        again, _ = sp.stand(ground, [long_piece], side=g)
        self.assertTrue(again)
        self.assertEqual({p.mesh for p in again}, {"field_wall_short"})
        self.assertGreater(len({round(p.z, 1) for p in again}), 1)


class RuinOnASlope(unittest.TestCase):
    def test_it_is_not_thicket_up_to_a_slope_of_one_half(self):
        for rise in SLOPES[:3]:
            for seed in range(6):
                with self.subTest(slope=rise, seed=seed):
                    ps, _ = closed_side("ruined_wall", "slope", rise, seed)
                    self.assertEqual([p for p in ps if p.kind == "bramble"], [])


def enclosure(kind, at, width):
    g = side_geo(LENGTH)
    rec = {"enclosure": {"family": "wall", "kind": kind, "run": {"left": 8.0, "right": 8.0, "to_corner": True}},
           "entrance": {"at": [g.xy(at, 0.0)[0] + sp.PLAN_SHIFT, g.xy(at, 0.0)[1] + sp.PLAN_SHIFT], "width": width, "type": "gap", "state": "closed"}, "frame": "plate"}
    return g, rec


class TheOpeningsStayWhereTheyWere(unittest.TestCase):
    def test_no_wall_stone_stands_in_an_entrances_gap_and_the_gap_is_no_narrower(self):
        for kind in ("drystone_wall", "ruined_wall"):
            for rise in (0.0, 0.35, 0.8):
                for at, width in ((5.0, 1.6), (8.0, 2.4), (11.0, 3.0)):
                    for seed in range(4):
                        with self.subTest(kind=kind, slope=rise, at=at, width=width, seed=seed):
                            g, rec = enclosure(kind, at, width)
                            uc, w = sp.entrance_gap(g, rec)
                            ground = land(lambda X, Y, rise=rise: 10.0 + rise * X)
                            rng = random.Random(seed)
                            ps, _ = sp.stand_across(g, ground, sf.lay_enclosure(sp, g, rng, rec))
                            ps, _ = sp.close_side(g, rng, kind, ps, ground, [sp.corridor_of(g, rec)], Counter())
                            inside = [p for p in ps if p.mesh in WALL_MESHES + ("rubble",) and min(p.u + p.ar, uc + w / 2.0) - max(p.u - p.ar, uc - w / 2.0) > 0.3]
                            self.assertEqual(inside, [])


class ASliverBesideWall(unittest.TestCase):
    def laid(self, beside, kind="drystone_wall"):
        return sp.lay_stone_wall(side_geo(LENGTH), random.Random(1), kind, 8.0, 8.5, "filler", beside=beside)

    def test_it_reaches_into_the_wall_on_the_side_that_has_one_and_never_the_other_way(self):
        right = self.laid((False, True))
        self.assertEqual([p.mesh for p in right], ["field_wall_short"])
        self.assertAlmostEqual(right[0].u - right[0].ar, 8.0, delta=0.01)
        self.assertGreaterEqual(right[0].u + right[0].ar, 8.5)
        left = self.laid((True, False))
        self.assertAlmostEqual(left[0].u + left[0].ar, 8.5, delta=0.01)
        self.assertLessEqual(left[0].u - left[0].ar, 8.0)

    def test_it_is_rubble_only_where_neither_neighbour_is_wall(self):
        self.assertEqual({p.mesh for p in self.laid((False, False))}, {"rubble"})

    def test_a_gap_between_two_standing_modules_is_closed_by_a_short_piece(self):
        g, rng, ground = side_geo(LENGTH), random.Random(2), land(lambda X, Y: 10.0 + 0 * X)
        ps = [sp.make(g, rng, "drystone_wall", "core", 3.0, 6.0, 0.0), sp.make(g, rng, "drystone_wall", "core", 3.0 + 3.0 + 0.92 + 3.0, 6.0, 0.0)]
        ps, _ = sp.stand(ground, ps)
        for p in ps:
            p.mesh = "field_wall"
        out, left = sp.close_side(g, rng, "drystone_wall", ps, ground, [], Counter())
        self.assertEqual([p for p in out if p.mesh == "rubble"], [])
        self.assertLess(left, gap_rule.GAP_MOST)


if __name__ == "__main__":
    unittest.main()
