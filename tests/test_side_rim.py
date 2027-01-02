import random
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import gap_rule, side_keys, side_miniature, side_rise
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_rim as rim
from tests.test_side_pieces import land, side_geo

FLOOR = 10.0
HEDGE = "To the north a thick hedge blocks all progress."
CLIFF = "A sheer cliff drops away to the north."
TALL, SHORT = gap_rule.CLOSE_H + 0.2, gap_rule.CLOSE_H - 0.2


def level(X, Y):
    return FLOOR + 0.0 * Y


def drop(X, Y):
    return np.where(Y > 8.0, FLOOR - 5.0, FLOOR)


def slope(X, Y):
    return FLOOR - np.clip((Y - 5.0) * 0.9, 0.0, 5.0)


def dipped(by):
    return lambda X, Y: np.where(Y > 8.5, FLOOR - 7.0, np.where(Y > 4.5, FLOOR - by, FLOOR))


def rise(X, Y):
    return FLOOR + np.clip((Y - 8.0) * 2.0, 0.0, 5.0)


def sunk(X, Y):
    return np.where(Y > 2.0, FLOOR - 7.0, FLOOR)


class Side:
    def __init__(self, text="", hand=None, way=None, beyond="FIELD", vertical=False):
        self.rooms = {"up": {"x": 0, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": FLOOR, "text": text},
                      "low": {"x": 0, "y": 1, "z": 0, "terrain": beyond, "region": "r", "floor": FLOOR - 5.0, "text": ""}}
        self.key = "up:north|low:south"
        self.edges = [{"a": "up", "b": "low", "dir_a": "north", "dir_b": "south", "kind": "closed", "key": self.key, "closure_a": {"kind": "none"},
                       "closure_b": {"kind": "none"}}]
        if vertical:
            self.edges.append({"a": "up", "b": "low", "dir_a": "down", "dir_b": "up", "kind": "vertical", "key": "up:down|low:up", "exit_a": True, "exit_b": True})
        self.world = pw.make_world(self.rooms)
        self.world["plates"] = {}
        if hand:
            self.world["hand_sides"] = {("up", "north"): (hand, "line")}
            self.world["hand_faces"] = {("up", "north"): way} if way else {}
        self.doc = sc.compose(self.world, self.edges)

    def run(self, ground):
        return sp.run(self.world, self.edges, self.doc, land(ground))

    def rims(self, ground):
        return sp.prepare(self.world, self.edges, self.doc, land(ground)).rims


class PaleStreaks(unittest.TestCase):
    def test_streaks_on_the_rock_belong_to_the_side_last_spoken_of(self):
        text = "The view to the west is blocked by a hillside. High up are small cracks, and the rock beneath these is covered in white streaks."
        self.assertEqual(rim.streaked_sides(text), {"west"})
        self.assertEqual(rim.streaked_sides("The cliff to the north is streaked with white. A road leads east."), {"north"})
        self.assertEqual(rim.streaked_sides("A cliff rises to the north. A road leads east. The rock is covered in white streaks."), {"north"})
        self.assertEqual(rim.streaked_sides("The rock walls carry streaks of pale mineral."), set(pw.SIDES))

    def test_no_streaks_where_none_are_named_on_rock(self):
        for text in ("", "A sheer cliff of white rock rises to the west.", "The cliff to the west bears no white streaks.",
                     "The fields are spotted with streaks of white flowers.", "The stone wall to the west is streaked with silver.",
                     "Dark streaks run down the rock to the west.", "In the distance to the west, white streaks run down a cliff."):
            self.assertEqual(rim.streaked_sides(text), set(), text)


class ClosesOverAFloor(unittest.TestCase):
    def rock(self, z, h):
        p = sp.make(side_geo(16.0), random.Random(1), "boulder_field", "core", 8.0, 2.0, 0.0)
        p.z, p.h = z, h
        return p

    def test_with_no_floor_a_piece_is_measured_from_its_own_foot_wherever_it_stands(self):
        for z in (-5.0, 10.0, 14.0):
            self.assertTrue(sp.closes(self.rock(z, TALL)))
            self.assertFalse(sp.closes(self.rock(z, SHORT)))
        self.assertIsNone(side_geo(16.0).floor)

    def test_with_a_floor_its_top_must_stand_eye_height_over_that_floor(self):
        low, high = self.rock(5.0, TALL), self.rock(9.9, TALL)
        self.assertFalse(sp.closes(low, floor=10.0))
        self.assertTrue(sp.closes(high, floor=10.0))
        self.assertEqual(sp.blocking_spans([low, high], floor=10.0), [(high.u - high.ar, high.u + high.ar)])
        self.assertEqual(len(sp.blocking_spans([low, high])), 2)


class Rim(unittest.TestCase):
    def closed(self, side, ground):
        result = side.run(ground)
        spans = sp.blocking_spans(result["pieces"][side.key], floor=FLOOR)
        self.assertLess(gap_rule.widest(gap_rule.gaps(spans, 0.0, 16.0)), gap_rule.GAP_MOST)
        self.assertFalse(result["failures"]["T0"])
        for p in result["pieces"][side.key]:
            self.assertGreaterEqual(p.v, -rim.DEEPEST - 1e-6)
            self.assertGreaterEqual(np.hypot(p.x, p.y) - (p.wr if p.mesh in sp.ROUND_MESHES else 0.0), rim.AREA - 1e-6)
        return result

    def test_a_named_hedge_reads_closed_from_the_room_over_a_drop_and_a_slope(self):
        for ground in (drop, slope):
            self.closed(Side(HEDGE), ground)

    def test_every_kind_the_words_can_name_reaches_eye_height_over_the_floor(self):
        for thing in ("a low stone wall blocks", "a high fence blocks", "fallen trees block", "a rockfall blocks", "large boulders block",
                      "thick thorns block", "a ruined wall blocks"):
            for ground in (drop, slope):
                with self.subTest(thing=thing, ground=ground.__name__):
                    side = Side("To the north %s all progress." % thing)
                    self.assertIn(side.key, side.rims(ground))
                    self.closed(side, ground)

    def test_a_rim_that_lies_in_a_dip_under_the_floor_still_closes_to_eye_height_over_the_floor(self):
        for by in (0.6, 1.0, 1.4):
            for thing in ("a thick hedge blocks", "thick thorns block", "large boulders block", "a low stone wall blocks"):
                with self.subTest(by=by, thing=thing):
                    side = Side("To the north %s all progress." % thing)
                    self.assertIn(side.key, side.rims(dipped(by)))
                    result = self.closed(side, dipped(by))
                    tops = [p.z + p.h - FLOOR for p in result["pieces"][side.key] if sp.closes(p)]
                    self.assertLess(np.median(tops), gap_rule.CLOSE_H + 0.5)

    def test_a_rim_deeper_than_a_course_may_rise_carries_none(self):
        self.assertEqual(Side(HEDGE).rims(dipped(side_rise.FALL + 0.2)), {})

    def test_a_rim_is_no_open_land_and_its_course_is_named(self):
        look = sp.prepare(*(lambda s: (s.world, s.edges, s.doc, land(drop)))(Side(HEDGE))).geos["up:north|low:south"].look
        self.assertFalse(look["open"])
        self.assertEqual(look["named"], ["hedgerow"])

    def test_a_hand_cliff_stands_boulders_on_the_edge_it_falls_from_and_crags_on_one_meant_to_rise(self):
        for way, kind in (("down", "boulder_field"), ("up", "lip_crag")):
            result = self.closed(Side(hand="cliff_face", way=way), drop)
            self.assertEqual({p.kind for p in result["pieces"]["up:north|low:south"] if p.role != "small"}, {kind})

    def standing(self, result, over):
        tall = [p for p in result["pieces"]["up:north|low:south"] if p.z + p.h >= FLOOR + over]
        return tall, gap_rule.widest(gap_rule.gaps(gap_rule.merge([(p.u - p.ar, p.u + p.ar) for p in tall]), 0.0, 16.0))

    def test_a_cliff_meant_to_rise_over_a_drop_is_one_wall_far_over_eye_height(self):
        for ground in (drop, slope):
            with self.subTest(ground=ground.__name__):
                up = self.closed(Side(hand="cliff_face", way="up"), ground)
                self.assertEqual(self.standing(up, 2.0 * gap_rule.CLOSE_H)[1], 0.0)
                down = self.closed(Side(hand="cliff_face", way="down"), ground)
                self.assertGreater(self.standing(down, 2.0 * gap_rule.CLOSE_H)[1], 0.0)

    def test_the_risen_wall_shows_its_face_to_the_room(self):
        result = self.closed(Side(hand="cliff_face", way="up"), drop)
        for p in self.standing(result, 2.0 * gap_rule.CLOSE_H)[0]:
            self.assertLess(np.sin(p.yaw - np.pi / 2.0), -0.9)

    def test_a_step_in_the_ground_below_opens_no_gap_in_the_risen_wall(self):
        for near in (6.0, 3.0):
            with self.subTest(near=near):
                def stepped(X, Y, near=near):
                    return np.where(X > 1.0, np.where(Y > 8.0, FLOOR - 5.0, FLOOR), np.where(near < Y, FLOOR - 7.0, FLOOR))
                result = self.closed(Side(hand="cliff_face", way="up"), stepped)
                self.assertEqual(self.standing(result, 2.0 * gap_rule.CLOSE_H)[1], 0.0)

    def test_every_other_drop_stays_as_it_was(self):
        self.assertEqual(Side(CLIFF).rims(drop), {})
        self.assertEqual(Side().rims(drop), {})
        self.assertEqual(Side(HEDGE, beyond="WATER").rims(drop), {})
        self.assertEqual(Side(HEDGE, vertical=True).rims(drop), {})
        self.assertEqual(Side(HEDGE).rims(sunk), {})
        self.assertEqual(Side(hand="crevice").rims(drop), {})

    def test_level_land_and_a_rise_have_no_rim(self):
        for ground in (level, rise):
            self.assertEqual(Side(HEDGE).rims(ground), {})

    def test_the_lower_rooms_words_put_nothing_on_the_upper_rooms_edge(self):
        side = Side()
        side.rooms["low"]["text"] = "To the south a thick hedge blocks all progress."
        side.doc = sc.compose(side.world, side.edges)
        self.assertEqual(side.rims(drop), {})

    def test_a_new_floor_or_hand_line_asks_for_the_side_again(self):
        base = Side(hand="cliff_face", way="down").rims(drop)
        other = Side(hand="cliff_face", way="up").rims(drop)
        raised = Side(hand="cliff_face", way="down")
        raised.rooms["up"]["floor"] = FLOOR + 0.5
        views = {side_keys.canon(r) for r in (base, other, raised.rims(drop))}
        self.assertEqual(len(views), 3)


class Words(unittest.TestCase):
    def test_the_thing_must_shut_this_side(self):
        for kind, text in (("hedgerow", "Directly to the north, an impenetrable hedge blocks all progress."),
                           ("bramble", "Thick thorn bushes to the north and west prevent passage."),
                           ("fence", "A high fence separates the road from the fields to the north."),
                           ("deadfall", "This lair is surrounded by piles of fallen trees."),
                           ("hedgerow", "A dense encircling hedgerow has been planted around the base of the hill.")):
            self.assertTrue(rim.says(kind, text, "north"), text)

    def test_a_thing_in_the_middle_far_off_or_down_the_drop_does_not(self):
        for kind, text in (("boulder_field", "A strange boulder stands encircled by tall trees."),
                           ("boulder_field", "Large boulders have broken away from the surrounding hills."),
                           ("bramble", "The incline offers a view over the surrounding tangled woods."),
                           ("bramble", "Tangled trees to the north block out all light."),
                           ("bramble", "Each tree is surrounded by a circle of brambles."),
                           ("bramble", "To the north the ground drops sharply into an impenetrable gully of thorny brush."),
                           ("ruined_wall", "To the north a crumbling slope prevents travel."),
                           ("hedgerow", "To the south a hedge blocks the way."),
                           ("hedgerow", "A hedge blocks the view of the distance to the north.")):
            self.assertFalse(rim.says(kind, text, "north"), text)


class OpenSide(unittest.TestCase):
    def side(self, terrain="HILLS", beyond="HILLS", low=FLOOR - 5.0, text="", open_way=False, hand=None, way=None):
        side = Side(text=text, beyond=beyond)
        side.rooms["up"]["terrain"] = terrain
        side.rooms["low"]["floor"] = low
        e = side.edges[0]
        e["stretch"] = [[0.0, 1.0], [0.5, 1.0]]
        if open_way:
            e.update(kind="open", exit_a=True, exit_b=True)
        side.world = pw.make_world(side.rooms)
        side.world["plates"] = {}
        if hand:
            side.world["hand_sides"], side.world["hand_faces"] = {("up", "north"): (hand, "line")}, {("up", "north"): way}
        side.doc = sc.compose(side.world, side.edges)
        return side

    def rests(self, side, ground=drop):
        return rim.open_sides(sp, side.world, side.edges, side.doc, land(ground))

    def north(self, side, ground=drop):
        return [(e, rec) for e, rec in self.rests(side, ground) if e["dir_a"] == "north"]

    def test_the_part_of_a_side_no_edge_covers_is_closed_over_a_lower_room(self):
        side = self.side()
        (e, rec), = self.north(side)
        self.assertEqual((e["key"], e["kind"], e["stretch"]), ("rest:north/up#0", "closed", [[0.5, 1.0], [1.0, 1.0]]))
        self.assertEqual(rec["blocker"], "crag")
        side.edges.append(e)
        side.doc["sides"][e["key"]] = rec
        result = side.run(drop)
        pieces = result["pieces"][e["key"]]
        self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(pieces, floor=FLOOR), 0.0, 8.0)), gap_rule.GAP_MOST)
        self.assertEqual(result["rims"][e["key"]]["kind"], "crag")
        self.assertFalse(result["failures"]["T0"])

    def test_the_rest_of_a_side_meant_to_rise_is_the_same_wall(self):
        for way, risen in (("up", True), ("down", False)):
            side = self.side(hand="cliff_face", way=way)
            (e, rec), = self.north(side)
            side.edges.append(e)
            side.doc["sides"][e["key"]] = rec
            tall = [p for p in side.run(drop)["pieces"][e["key"]] if p.z + p.h >= FLOOR + 2.0 * gap_rule.CLOSE_H]
            gap = gap_rule.widest(gap_rule.gaps(gap_rule.merge([(p.u - p.ar, p.u + p.ar) for p in tall]), 0.0, 8.0))
            self.assertEqual(gap == 0.0, risen)

    def test_it_stands_in_the_rooms_own_material(self):
        self.assertEqual(self.north(self.side(terrain="FIELD"))[0][1]["blocker"], "drystone_wall")
        self.assertEqual(self.north(self.side(text=HEDGE))[0][1]["blocker"], "hedgerow")

    def test_none_on_a_side_with_a_way(self):
        self.assertFalse(self.north(self.side(open_way=True)))

    def test_none_over_water(self):
        self.assertFalse(self.north(self.side(beyond="WATER")))

    def test_none_where_the_room_across_is_not_an_eye_height_lower(self):
        self.assertFalse(self.north(self.side(low=FLOOR - SHORT), dipped(1.0)))

    def laid_beside(self, spans, top=FLOOR + 2.0, v=2.0):
        side = self.side()
        (e, rec), = self.north(side)
        side.edges.append(e)
        side.doc["sides"][e["key"]] = rec
        c = sp.prepare(side.world, side.edges, side.doc, land(drop))
        c.over_ways, c.small_gaps = {"over": {}, "twin": {}}, {}
        g = c.geos[e["key"]]
        stones = []
        for lo, hi in spans:
            p = sp.make(side_geo(8.0), random.Random(1), "boulder_field", "core", 4.0, 2.0, 0.0)
            (p.x, p.y), p.wr, p.z, p.h = (float(t) for t in g.xy((lo + hi) / 2.0, v)), (hi - lo) / 2.0, top - 3.0, 3.0
            stones.append(p)
        c.pieces["standing"] = stones
        rim.lay_open(sp, c, e["key"], sp.candidates(c, e["key"]), rim.Standing(sp.NONBLOCK_ROLES, c.pieces), ())
        return c, e["key"], g

    def test_it_is_laid_only_where_no_other_course_stands_already(self):
        c, key, g = self.laid_beside([(0.0, 4.0)])
        us = [float(g.uv(p.x, p.y)[0]) for p in c.pieces[key] if p.role != "small"]
        self.assertTrue(us)
        self.assertGreaterEqual(min(us), 4.0)
        self.assertNotIn(key, c.held)

    def test_a_stretch_another_course_closes_whole_gets_none(self):
        c, key, _ = self.laid_beside([(0.0, 4.0), (3.5, 8.0)])
        self.assertFalse(c.pieces[key])
        self.assertEqual(c.held[key], "wall")

    def test_a_course_below_the_rim_or_far_from_the_line_is_not_one_that_stands_there(self):
        for top, v in ((FLOOR - 1.0, 2.0), (FLOOR + 2.0, rim.DEEPEST + 1.0)):
            c, key, g = self.laid_beside([(0.0, 8.0)], top, v)
            self.assertLess(min(float(g.uv(p.x, p.y)[0]) for p in c.pieces[key]), 4.0)

    def test_an_edge_of_two_lower_rooms_on_the_same_line_does_not_close_the_upper_one(self):
        side = self.side()
        side.world["rooms"]["a"] = dict(side.world["rooms"]["low"], x=-1, y=1)
        side.edges.append({"a": "a", "b": "low", "dir_a": "north", "dir_b": "south", "kind": "closed", "key": "a:north|low:south",
                           "stretch": [[0.5, 1.0], [1.0, 1.0]]})
        self.assertEqual(len(self.north(side)), 1)

    def test_a_miniature_an_eye_height_below_does_not_hold_the_new_edge(self):
        e = {"a": "up", "rim_only": True}
        for low, over in ((FLOOR - TALL, True), (FLOOR - SHORT, False)):
            world = {"rooms": {"up": {"floor": FLOOR}, "hut": {"floor": low}}, "mini_rooms": {"hut": "s"}}
            self.assertEqual(side_miniature.over_model(world, e, "s"), over)
            self.assertFalse(side_miniature.over_model(world, {"a": "up"}, "s"))


if __name__ == "__main__":
    unittest.main()
