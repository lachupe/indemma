import random
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import gap_rule, side_keys
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_rim as rim
from tests.test_side_pieces import land, side_geo

FLOOR = 10.0
HEDGE = "To the north a thick hedge blocks all progress."
CLIFF = "A sheer cliff drops away to the north."


def level(X, Y):
    return FLOOR + 0.0 * Y


def drop(X, Y):
    return np.where(Y > 8.0, FLOOR - 5.0, FLOOR)


def slope(X, Y):
    return FLOOR - np.clip((Y - 5.0) * 0.9, 0.0, 5.0)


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

    def over_floor(self, result, height=1.0):
        us = np.arange(0.25, 16.0, 0.5)
        shut = np.zeros(len(us), bool)
        for p in result["pieces"][self.key]:
            if p.mesh not in sp.sparse.MESHES and p.z + p.h - FLOOR >= height:
                shut |= np.abs(us - p.u) <= p.ar
        return shut


class ClosesOverAFloor(unittest.TestCase):
    def rock(self, z, h):
        p = sp.make(side_geo(16.0), random.Random(1), "boulder_field", "core", 8.0, 2.0, 0.0)
        p.z, p.h = z, h
        return p

    def test_with_no_floor_a_piece_is_measured_from_its_own_foot_wherever_it_stands(self):
        for z in (-5.0, 10.0, 14.0):
            self.assertTrue(sp.closes(self.rock(z, 1.2)))
            self.assertFalse(sp.closes(self.rock(z, 0.8)))
        self.assertIsNone(side_geo(16.0).floor)

    def test_with_a_floor_its_top_must_stand_eye_height_over_that_floor(self):
        low, high = self.rock(5.0, 1.2), self.rock(9.9, 1.2)
        self.assertFalse(sp.closes(low, floor=10.0))
        self.assertTrue(sp.closes(high, floor=10.0))
        self.assertEqual(sp.blocking_spans([low, high], floor=10.0), [(high.u - high.ar, high.u + high.ar)])
        self.assertEqual(len(sp.blocking_spans([low, high])), 2)


class Rim(unittest.TestCase):
    def closed(self, side, ground):
        result = side.run(ground)
        shut = side.over_floor(result)
        self.assertGreaterEqual(shut.mean(), 0.9)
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

    def test_a_hand_cliff_stands_boulders_on_the_edge_it_falls_from_and_crags_on_one_meant_to_rise(self):
        for way, kind in (("down", "boulder_field"), ("up", "crag")):
            result = self.closed(Side(hand="cliff_face", way=way), drop)
            self.assertEqual({p.kind for p in result["pieces"]["up:north|low:south"]}, {kind})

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

    def test_a_ridges_scree_on_a_drop_stands_at_the_rooms_rim(self):
        side = Side()
        g = side_geo(16.0)
        ground = land(lambda X, Y: FLOOR - 2.0 * np.clip(Y - 0.5, 0.0, None))
        ps = [sp.make(g, random.Random(1), "scree", "core", u, 0.9, v) for u, v in ((3.0, g.hi), (8.0, g.lo), (12.0, 0.0))]
        for p in rim.to_rim(side.world, side.edges[0], g, ps, ground):
            self.assertGreaterEqual(float(ground.at(np.array([p.x]), np.array([p.y]))[0]), FLOOR - rim.RIM - 1e-6)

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


if __name__ == "__main__":
    unittest.main()
