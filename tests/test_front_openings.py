"""A building's front stands on a pad at its way's floor (bake/planes/planes_faces.py opening_sides(), door_openings()): the coordinator and Blue
Mountains, 2026-12-03, "a side that carries a way, including a way into a front, is walkable ground at the way's floor for a pad's depth past
the line, never a face" (7816 E's hut stood in a hill face, 5284 N's tower over a 6-unit drop). Rules over synthetic records: which ways get
an opening, and the pad's size and height.

    python3 -m unittest tests.test_front_openings
"""
import os
import sys
import types
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.planes import building_fronts as bf  # noqa: E402
from bake.planes import front_rules
from bake.planes import planes_faces as pf  # noqa: E402

FLOOR = 10.0


def entrance(display, icon, room="1", side="east"):
    return {"space": "space:x", "room": room, "side": side, "display": display, "icon": icon, "main": True, "cells": []}


def context(entrances, gem_sides=()):
    return types.SimpleNamespace(entrances=entrances, portal_sides={}, gem_sides=set(gem_sides))


def opening(C, land, decked=()):
    """door_openings() over a window of cells 8..14 (8 points a cell) round room 1, the cell x 10..11, y 10..11."""
    xs = np.arange(8.0, 14.0, 1.0 / 8)
    ex_c, ny_c = np.meshgrid(xs, xs)
    rooms = {"1": {"id": "1", "cx": 10.5, "cy": 10.5, "w": 16.0, "h": 16.0}}
    return pf.door_openings(C, rooms, {"1": (FLOOR, 0.0, 0.0)}, None, {"1"}, ex_c, ny_c, np.full(ex_c.shape, -1), np.full(ex_c.shape, land),
                            decked), ex_c, ny_c


class Sides(unittest.TestCase):

    def test_every_building_front_and_a_portals_door_gets_an_opening(self):
        es = [entrance("legendhome", "hut", "1"), entrance("legendhome", "tower", "2"), entrance("portal", "house", "3"),
              entrance("portal", "cave", "4"), entrance("legendhome", "waymark", "5"), entrance("portal", "waymark", "6"),
              entrance("miniature", "house", "7"), entrance("plain", "", "8")]
        self.assertEqual(sorted(r for r, _ in pf.opening_sides(context(es))), ["1", "2", "3", "4"])

    def test_a_gems_way_in_is_no_fronts(self):
        self.assertEqual(pf.opening_sides(context([entrance("legendhome", "hut")], gem_sides=[("1", "e")])), {})


class Pad(unittest.TestCase):

    def test_a_fronts_pad_holds_its_floor_over_rising_land_and_falling(self):
        for land in (FLOOR + 12.0, FLOOR - 6.0):
            (w, t, recs), ex_c, ny_c = opening(context([entrance("legendhome", "hut")]), land)
            width, depth = front_rules.SIZES["hut"]
            # past the east line (x 11) by the model's depth, and along it by half its width: held whole, at the floor
            at = (np.abs(ex_c - (11.0 + depth / 16.0)) < 1e-9) & (np.abs(ny_c - (10.5 + (width / 2.0) / 16.0)) < 1.0 / 16)
            self.assertTrue(at.any())
            self.assertTrue(np.all(w[at] == 1.0), land)
            self.assertTrue(np.allclose(t[at], FLOOR + 0.05), land)
            self.assertEqual(recs[0]["front"], "hut")

    def test_a_front_off_a_deck_is_the_seats_own(self):
        """A bridge's, a dock's or a pier's front (`decked`) gets no pad: building_fronts seats it by its own deck rules (118836 E's house off its
        bridge stood under the land a pad raised before it)."""
        (w, _, recs), _, _ = opening(context([entrance("portal", "house")]), FLOOR - 6.0, decked={"1"})
        self.assertFalse(np.any(w > 0))
        self.assertEqual(recs, [])

    def test_a_cave_keeps_its_mouth_not_a_pad(self):
        (w, _, _), ex_c, ny_c = opening(context([entrance("portal", "cave")]), FLOOR + 12.0)
        self.assertFalse(np.any(w[ex_c >= 11.0 + (front_rules.SIZES["hut"][1] + bf.BACK_PAD) / 16.0] > 0))


if __name__ == "__main__":
    unittest.main()
