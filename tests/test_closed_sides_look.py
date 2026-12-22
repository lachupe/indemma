import math
import copy
import random
import unittest
from collections import Counter
from unittest import mock

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import course_heights
from bake.side_pieces import gap_rule
from bake.side_pieces import piece_footing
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
        for kind in ("bramble", "boulder_field", "hedgerow", "drystone_wall", "earth_bank"):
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
        for drop in (gap_rule.CLOSE_H + 0.05, 1.9, 3.0):
            with self.subTest(drop=drop):
                ground = self.cut_land(drop)
                g, ps, left = laid("boulder_field", ground)
                us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
                self.assertGreater(gap_rule.widest(gap_rule.land_closed(ground, g.xy, us, vs)), g.L - 0.6)
                self.assertFalse(any(np.isfinite(ground.cut_span(p.x, p.y)[0]) for p in ps))
                self.assertLess(left, gap_rule.GAP_MOST)

    def test_what_a_cut_cannot_carry_it_closes_and_what_it_does_not_close_it_carries(self):
        g = side_geo(16.0)
        us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
        for drop in np.arange(0.3, 3.0, 0.15):
            ground = self.cut_land(float(drop))
            shut = gap_rule.widest(gap_rule.land_closed(ground, g.xy, us, vs)) > 0.0
            piece = sp.make(g, random.Random(1), "bramble", "filler", 8.0, 0.5, 0.0)
            self.assertTrue(np.isfinite(ground.cut_span(piece.x, piece.y)[0]))
            piece.h = sp.FILL_H
            self.assertNotEqual(shut, bool(sp.stand(ground, [piece], steep=True)[0]), drop)


OPEN = {"open": True, "shut": True, "named": []}


def top_over_foot(ground, p):
    return p.z + p.h + p.cap - float(ground.at(p.x, p.y))


def stands(ground, p):
    ring_x = p.x + p.r * piece_footing.RING_X
    ring_y = p.y + p.r * piece_footing.RING_Y
    return p.z <= float(np.min(ground.at(ring_x, ring_y))) + piece_footing.FLOAT + 1e-6


def on_open_land(kind, ground, look, floor=FLOOR, seed=7, length=16.0, ways=()):
    g, rng = side_geo(length).seen(look), random.Random(seed)
    ps = sp.lay_course(g, rng, kind, 0.0, length)
    ps, _ = sp.clear_ways(ps, ways, ground)
    ps, _ = sp.stand_across(g, ground, ps)
    ps = side_rise.raised(sp, g, ps, ground, floor)
    ps, left = sp.close_side(g, rng, kind, ps, ground, list(ways), Counter(), over=floor)
    return g, ps, left


def free_limits():
    return mock.patch.multiple(side_rise, OPEN_MOST=math.inf, UNNAMED_MOST=math.inf, NAMED_MOST=math.inf, DIP_MOST=side_rise.FALL)


class OpenLand(unittest.TestCase):
    SLOPE = staticmethod(lambda: land(lambda X, Y: FLOOR + 0.55 * Y, per=8))

    def test_no_piece_tops_out_over_the_cap_but_trees_the_forests_edge_and_rock_faces(self):
        tall = 0
        for kind in [k for k in COURSES if k not in side_rise.FREE_KINDS]:
            for seed in range(3):
                with self.subTest(kind=kind, seed=seed):
                    ground = self.SLOPE()
                    _, ps, _ = on_open_land(kind, ground, OPEN, seed=seed)
                    for p in ps:
                        if p.mesh != "tree" and p.lift <= 0:
                            self.assertLessEqual(top_over_foot(ground, p), side_rise.OPEN_MOST + 0.02, p.mesh)
                    with free_limits():
                        _, ps, _ = on_open_land(kind, ground, OPEN, seed=seed)
                    tall += any(top_over_foot(ground, p) > side_rise.OPEN_MOST + 0.02 for p in ps if p.mesh != "tree")
        self.assertGreater(tall, 0)

    def test_a_free_kind_keeps_its_height(self):
        for kind in side_rise.FREE_KINDS:
            self.assertEqual(side_rise.most_of(side_geo(16.0).seen(OPEN), kind, "rock", "core"), math.inf)
        self.assertEqual(side_rise.most_of(side_geo(16.0), "bramble", "thicket", "core"), math.inf)

    def test_an_unnamed_wall_stays_low_and_growth_behind_it_closes_the_side(self):
        for kind in side_rise.LOW_WALLS:
            for ground in (flat_ground(FLOOR), land(lambda X, Y: FLOOR + 0.3 * Y)):
                with self.subTest(kind=kind):
                    g, ps, _ = on_open_land(kind, ground, OPEN)
                    ps = sp.stack_walls(g, ps)
                    wall = [p for p in ps if p.kind == kind and p.mesh == "block"]
                    screen = [p for p in ps if p.kind == side_rise.SCREEN and sp.closes(p)]
                    self.assertTrue(wall and screen)
                    self.assertLessEqual(max(top_over_foot(ground, p) for p in wall), side_rise.UNNAMED_MOST + 0.03)
                    self.assertLess(widest_over(g, ps), gap_rule.GAP_MOST)
                    self.assertLess(widest_over(g, screen), gap_rule.GAP_MOST)
                    self.assertTrue(all(stands(ground, p) for p in screen))
                    sides = {np.sign(p.v) for p in screen}
                    self.assertEqual(len(sides), 1)

    def test_an_unnamed_field_fence_stands_at_the_files_height_and_an_unnamed_drystone_wall_at_its_limit_or_lower(self):
        fence = course_heights.height_of("fence")
        grounds = (flat_ground(FLOOR), flat_ground(FLOOR - 1.0), land(lambda X, Y: FLOOR + 0.3 * Y), land(lambda X, Y: FLOOR + 0.3 * X))
        for ground in grounds:
            for look in (OPEN, dict(OPEN, shut=False), dict(OPEN, named=["field_fence"]), None):
                with self.subTest(look=look):
                    _, ps, left = on_open_land("field_fence", ground, look)
                    panels = [p for p in ps if p.mesh == "fence"]
                    self.assertTrue(panels)
                    for p in panels:
                        self.assertAlmostEqual(top_over_foot(ground, p), fence, delta=0.02)
                    self.assertFalse([p for p in ps if p.kind == side_rise.SCREEN])
                    self.assertLess(left, gap_rule.GAP_MOST)
            for p in on_open_land("drystone_wall", ground, OPEN)[1]:
                if p.mesh == "block":
                    self.assertLessEqual(top_over_foot(ground, p), 1.5 + 0.02)

    def test_a_fence_stands_at_the_files_height_wherever_it_is_stood(self):
        ground, g = land(lambda X, Y: FLOOR + 0.3 * Y), side_geo(16.0)
        for kind in side_rise.FENCES:
            for role in ("core", "enclosure", "filler", "join"):
                ps, _ = sp.stand(ground, sp.lay_course(g, random.Random(5), kind, 0.0, g.L, role))
                for p in ps:
                    if p.mesh == "fence":
                        self.assertAlmostEqual(top_over_foot(ground, p), course_heights.height_of("fence"), delta=0.02)

    def test_a_named_wall_rises_to_close_the_side_alone(self):
        for kind in side_rise.LOW_WALLS:
            with self.subTest(kind=kind):
                ground = flat_ground(FLOOR)
                g, ps, _ = on_open_land(kind, ground, dict(OPEN, named=[kind]))
                wall = sp.stack_walls(g, ps)
                self.assertFalse([p for p in ps if p.kind == side_rise.SCREEN])
                self.assertLess(widest_over(g, ps), gap_rule.GAP_MOST)
                self.assertLessEqual(max(top_over_foot(ground, p) for p in wall), side_rise.NAMED_MOST + 0.03)

    def test_a_wall_beside_an_exit_gets_no_growth_behind_it(self):
        for kind in side_rise.LOW_WALLS:
            _, ps, _ = on_open_land(kind, flat_ground(FLOOR), dict(OPEN, shut=False))
            self.assertFalse([p for p in ps if p.kind == side_rise.SCREEN], kind)
            self.assertLessEqual(max(top_over_foot(flat_ground(FLOOR), p) for p in ps), side_rise.NAMED_MOST + 0.03, kind)

    def test_a_deep_foot_is_raised_by_the_dips_limit_only(self):
        g = side_geo(16.0).seen(OPEN)
        for dip in (0.5, 1.2):
            foot, base = side_rise.bases(g, [Raised.rock(self, g, 1.0)], flat_ground(FLOOR - dip), FLOOR)
            self.assertAlmostEqual(float((base - foot)[0]), min(dip, side_rise.DIP_MOST), 5)

    def test_with_the_limits_off_open_land_is_laid_as_any_other(self):
        for kind in ("bramble", "drystone_wall", "field_fence", "boulder_field", "earth_bank"):
            for ground in (flat_ground(FLOOR - 1.0), self.SLOPE()):
                with free_limits(), self.subTest(kind=kind):
                    row = [[(p.kind, p.mesh, p.x, p.y, p.z, p.h, p.cap, p.r) for p in on_open_land(kind, ground, look)[1]] for look in (OPEN, None)]
                    self.assertEqual(row[0], row[1])

    def test_growth_behind_a_wall_keeps_off_a_way_that_reaches_the_side(self):
        g = side_geo(16.0)
        for along in (True, False):
            x, y = g.xy(8.0, 2.4 if along else 0.0)
            way = {"key": "n:east|", "cx": x, "cy": y, "ax": g.dx if along else g.nx, "ay": g.dy if along else g.ny, "hw": 0.8, "hl": 4.0, "h": 0.4}
            for kind in side_rise.LOW_WALLS:
                _, ps, left = on_open_land(kind, flat_ground(FLOOR), OPEN, ways=[way])
                self.assertEqual(reaching(way, ps), [], (kind, along))
                self.assertLess(left, gap_rule.GAP_MOST)

    def test_what_a_side_is_read_as(self):
        rooms = {"a": room(0, 0, "FIELD"), "b": room(1, 0, "HILLS"), "c": room(0, 1, "ROAD")}
        world = pw.make_world(rooms)
        g = side_geo(16.0)

        def look(e, rec, terrains, floor=FLOOR):
            return side_rise.look_of(world, e, rec, g, flat_ground(floor), terrains)
        wall = {"blocker": "drystone_wall", "by": "continued"}
        self.assertEqual(look(closed("a", "north", "c", "south"), wall, ["FIELD", "ROAD"]), OPEN)
        self.assertFalse(look(closed("a", "east", "b", "west"), wall, ["FIELD", "HILLS"])["open"])
        self.assertFalse(look(closed("a", "north", "c", "south"), wall, ["FIELD", "ROAD"], FLOOR - 4.0)["open"])
        for by in side_rise.NAMED_BY:
            self.assertEqual(look(closed("a", "north", "c", "south"), dict(wall, by=by), ["FIELD", "ROAD"])["named"], ["drystone_wall"])
        self.assertFalse(look(opening("a", "north", "c", "south"), {"enclosure": wall, "entrance": {}}, ["FIELD", "ROAD"])["shut"])


def reaching(way, ps):
    out = []
    for p in ps:
        dx, dy = p.x - way["cx"], p.y - way["cy"]
        along, across = dx * way["ax"] + dy * way["ay"], -dx * way["ay"] + dy * way["ax"]
        if abs(along) < way["hl"] + p.wr and abs(across) < way["hw"] + p.wr - 1e-5 and p.h > way["h"] and p.lift <= 0:
            out.append(p)
    return out


class Doorways(unittest.TestCase):
    def test_no_course_takes_from_a_doorways_width(self):
        for kind in ("cliff_face", "hedgerow", "drystone_wall", "forest_edge", "scree", "fence", "bramble"):
            for text in ("", "A thick hedge."):
                rooms = {"a": room(0, 0, "FIELD", text), "b": room(1, 0, "FIELD", text)}
                edges = [opening("a", "east", "b", "west"), closed("a", "north"), closed("a", "south"), closed("b", "north"), closed("b", "south")]
                with mock.patch.dict(sc.TERRAIN_KINDS, {"FIELD": {kind: 4.0}}), self.subTest(kind=kind, text=text):
                    _, _, result = pieces_of(rooms, edges, land(lambda X, Y: FLOOR + 0.1 * X))
                    way = result["ways"]["a:east|b:west"]
                    laid = [p for ps in result["pieces"].values() for p in ps if p.role not in sp.NONBLOCK_ROLES + ("frame", "lintel")]
                    self.assertEqual(reaching(way, laid), [])
                    self.assertEqual(result["failures"]["T8"], [])

    def test_a_piece_made_taller_is_cleared_from_a_way_it_was_low_enough_for(self):
        rooms = {"a": room(0, 0, "FIELD", "A thick hedge."), "b": room(1, 0, "FIELD", "A thick hedge.")}
        edges = [opening("a", "east", "b", "west"), closed("a", "north"), closed("a", "south"), closed("b", "north"), closed("b", "south")]
        real, moved = sp.rise.raised, []

        def into_the_way(P, g, ps, *rest):
            ps = real(P, g, ps, *rest)
            if g.key == "a:east|b:west" and ps:
                p = copy.copy(ps[0])
                p.u, p.v = g.L / 2.0, g.centre(g.L / 2.0)
                p.x, p.y = g.xy(p.u, p.v)
                moved.append(p)
                return ps + [p]
            return ps

        with mock.patch.object(sp.rise, "raised", into_the_way):
            _, _, result = pieces_of(rooms, edges, flat_ground(FLOOR))
        self.assertTrue(moved)
        laid = [p for ps in result["pieces"].values() for p in ps if p.role not in sp.NONBLOCK_ROLES + ("frame", "lintel")]
        self.assertEqual(reaching(result["ways"]["a:east|b:west"], laid), [])

    def test_a_filler_keeps_out_of_a_neighbours_way_its_course_does_not_clear(self):
        g = side_geo(16.0)
        x, y = g.xy(8.0, 2.0)
        way = {"key": "n:east|", "cx": x, "cy": y, "ax": g.dx, "ay": g.dy, "hw": 1.6, "hl": 12.0, "h": 0.4}
        ground = flat_ground(FLOOR)
        ps, left = sp.close_side(g, random.Random(3), "ridge", [], ground, [], Counter(), over=FLOOR, beside=[way])
        self.assertEqual(reaching(way, ps), [])
        self.assertLess(left, gap_rule.GAP_MOST)

    def test_a_side_a_way_runs_along_is_closed_in_the_strip_beside_it(self):
        g = side_geo(8.0)
        g.lo, g.hi = -1.83, 1.83
        x, y = g.xy(8.0, 0.0)
        way = {"key": "n:west|", "cx": x, "cy": y, "ax": g.dx, "ay": g.dy, "hw": 1.3, "hl": 4.0, "h": 0.0}
        ground = flat_ground(FLOOR)
        for seed in range(6):
            with self.subTest(seed=seed):
                ps, left = sp.close_side(g, random.Random(seed), "drystone_wall", [], ground, [way], Counter(), over=FLOOR)
                self.assertEqual(reaching(way, ps), [])
                self.assertLess(left, gap_rule.GAP_MOST)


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
