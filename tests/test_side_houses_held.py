"""A hand line's `held_by` "house" (FIX.1632; bake/side_plan/side_hand.py held_sides(), check_housed_rooms(), check_housed_ways()): a house of the room fills the side, so the side
stage lays no piece of its own on it, yet the side stays closed as the line's kind, held for a reason the checks name. Rules over made-up rooms.

    python3 -m unittest tests.test_side_houses_held
"""
import json
import os
import tempfile
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import hold_proofs
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_plan import side_hand as sh
from bake.verification import checks
from tests.test_side_kits import closed, ground_of

ROOMS = {r: {"x": i, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0, "text": ""} for i, r in enumerate(("a", "b", "c"))}


def overlay(lines):
    folder = tempfile.mkdtemp()
    with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
        json.dump({"lines": lines}, handle)
    return folder


def line(sides, **more):
    return dict({"kind": "wall", "sides": sides, "origin": "hand", "evidence": "test"}, **more)


def laid(housed, edges=None, rooms=None):
    edges = edges or [closed(r, "north") for r in ROOMS]
    world = pw.make_world(rooms or ROOMS)
    world["plates"] = {}
    world["hand_sides"] = {(r, "north"): ("drystone_wall", "w") for r in ROOMS}
    world["places"] = {"desolation": {}, "people": {}, "hand": {}, "housed": {(r, "north"): "h" for r in housed}}
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    flat = ground_of(lambda X, Y: np.full(X.shape, 10.0))
    return sp.verify(sp.run(world, edges, doc, flat), world, edges, doc, flat)


class Read(unittest.TestCase):
    def test_the_sides_a_line_holds_are_read(self):
        folder = overlay({"x": line(["5 north", "6 west"], held_by="house"), "y": line(["7 east"])})
        self.assertEqual(sh.held_sides(folder), {("5", "north"): "x", ("6", "west"): "x"})
        self.assertEqual(sh.hand_sides(folder)[("5", "north")], ("drystone_wall", "x"))

    def test_a_held_by_or_a_side_it_does_not_know_stops_the_bake(self):
        with self.assertRaises(sh.HandLineError):
            sh.held_sides(overlay({"x": line(["5 north"], held_by="castle")}))
        with self.assertRaises(sh.HandLineError):
            sh.held_sides(overlay({"x": line(["5 up"], held_by="house")}))

    def test_an_unknown_room_or_a_way_stops_the_bake(self):
        with self.assertRaises(sh.HandLineError):
            sh.check_housed_rooms({("zz", "north"): "x"}, ROOMS)
        way = {"key": "a:east|b:west", "kind": "opening", "exit_a": True, "exit_b": True}
        with self.assertRaises(sh.HandLineError):
            sh.check_housed_ways({("a", "east"): "x"}, {way["key"]: way}, {("a", "east"): way["key"]})
        sh.check_housed_rooms({("a", "north"): "x"}, ROOMS)

    def test_a_side_of_another_pass_stops_no_pass(self):
        sh.check_housed_ways({("in_a_frame", "north"): "x"}, {}, {})
        laid(["in_a_frame"])

    def test_the_shipped_lines_read_and_name_rooms_the_map_has(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        held = sh.held_sides(os.path.join(root, "data", "overlays"))
        self.assertTrue(held)
        self.assertLessEqual(set(held), set(sh.hand_sides(os.path.join(root, "data", "overlays"))))

    def test_block_e_holds_the_sides_its_house_fills_and_keeps_its_other_walls(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        held = sh.held_sides(os.path.join(root, "data", "overlays"))
        waiting = [("11511", "east"), ("11518", "east"), ("11512", "west")]
        self.assertFalse([side for side in waiting if side in held])
        self.assertLessEqual({("11507", "north"), ("11517", "west"), ("11520", "south")}, set(held))


class Lay(unittest.TestCase):
    def test_a_housed_side_gets_no_piece_and_stays_held(self):
        result = laid({"a", "c"})
        for room in ("a", "c"):
            key = "%s:north|" % room
            self.assertFalse(result["pieces"].get(key), room)
            self.assertEqual(result["held"][key], sp.HOUSE_HELD)

    def test_a_side_not_housed_still_gets_its_wall(self):
        result = laid({"a", "c"})
        key = "b:north|"
        self.assertTrue(result["pieces"][key])
        self.assertNotIn(key, result["held"])

    def test_with_no_house_every_side_gets_its_wall(self):
        result = laid(set())
        self.assertTrue(all(result["pieces"]["%s:north|" % r] for r in ROOMS))
        self.assertNotIn(sp.HOUSE_HELD, result["held"].values())


class Proof(unittest.TestCase):
    def test_the_reason_is_proven_by_the_line_and_counted_by_the_checks(self):
        self.assertIn(sp.HOUSE_HELD, hold_proofs.HOLD_PROOFS)
        self.assertIsNone(hold_proofs.header_proof(sp.HOUSE_HELD, {}))
        self.assertIn(sp.HOUSE_HELD, checks.SIDE_HOLDERS)


if __name__ == "__main__":
    unittest.main()
