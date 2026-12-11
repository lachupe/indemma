"""FEAT.137 P1: the landmark verdicts, as rules on made-up grids and documents (no shipped world is read).

    python3 -m unittest tests.test_landmarks
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from bake.tools import landmarks as LM  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402

BOX = {"west": 0, "east": 19, "south": -19, "north": 0}


def grid(bumps=(), size=20):
    """A flat grid at 1.0 over BOX with cones (east, north, height, radius in cells) added."""
    n = size * FINE
    jj, ii = np.mgrid[0:n, 0:n]
    east = (ii + 0.5) / FINE - 0.5 + BOX["west"]
    north = BOX["north"] + 0.5 - (jj + 0.5) / FINE
    fine = np.ones((n, n), np.float32)
    for x, y, h, r in bumps:
        fine += np.maximum(0.0, h * (1 - np.hypot(east - x, north - y) / r)).astype(np.float32)
    return fine


class Summit(unittest.TestCase):
    def test_cone_at_the_anchor_is_present(self):
        self.assertEqual(LM.summit_verdict(grid([(10, -10, 8, 5)]), BOX, (10, -10), 5, 4.0)["verdict"], "present")

    def test_cone_three_cells_off_is_wrong_place(self):
        self.assertEqual(LM.summit_verdict(grid([(13, -10, 8, 3)]), BOX, (10, -10), 5, 4.0)["verdict"], "wrong place")

    def test_a_small_bump_is_flat(self):
        self.assertEqual(LM.summit_verdict(grid([(10, -10, 0.5, 4)]), BOX, (10, -10), 5, 4.0)["verdict"], "flat")

    def test_a_low_hill_is_too_small(self):
        self.assertEqual(LM.summit_verdict(grid([(10, -10, 6, 7)]), BOX, (10, -10), 5, 9.0)["verdict"], "too small")


class Floors(unittest.TestCase):
    def test_above_short_by_a_fifth(self):
        self.assertEqual(LM.floors_verdict("above", {"1": 3.8, "2": 0.0}, ["1", "2"], 4.0)["verdict"], "too small")
        self.assertEqual(LM.floors_verdict("above", {"1": 4.0, "2": 0.0}, ["1", "2"], 4.0)["verdict"], "present")

    def test_level(self):
        self.assertEqual(LM.floors_verdict("level", {"1": 1.0, "2": 1.2}, ["1", "2"])["verdict"], "present")
        self.assertEqual(LM.floors_verdict("level", {"1": 1.0, "2": 2.2}, ["1", "2"])["verdict"], "too small")

    def test_a_room_with_no_floor_is_unmeasured(self):
        self.assertEqual(LM.floors_verdict("above", {"1": 3.8}, ["1", "2"], 4.0)["verdict"], "unmeasured")


class Fall(unittest.TestCase):
    def doc(self, steps, same=False):
        return {"rooms": {"10": 1, "11": 1 if same else 2}, "steps": steps}

    def test_one_reach_is_missing(self):
        self.assertEqual(LM.fall_verdict(self.doc([], same=True), "10", "11", 1.5)["verdict"], "missing")

    def test_two_reaches_and_no_step_is_missing(self):
        self.assertEqual(LM.fall_verdict(self.doc([]), "10", "11", 1.5)["verdict"], "missing")

    def test_short_unnamed_step_is_too_small(self):
        self.assertEqual(LM.fall_verdict(self.doc([{"upper": 1, "lower": 2, "drop": 0.8}]), "10", "11", 1.5)["verdict"], "too small")

    def test_named_step_of_the_drop_is_present(self):
        step = {"upper": 1, "lower": 2, "drop": 1.6, "named": True}
        self.assertEqual(LM.fall_verdict(self.doc([step]), "10", "11", 1.5)["verdict"], "present")

    def test_a_step_that_is_no_curtain_is_too_small(self):
        step = {"upper": 1, "lower": 2, "drop": 2.0, "named": False, "across": True}
        self.assertEqual(LM.fall_verdict(self.doc([step]), "10", "11", 1.5)["verdict"], "too small")

    def test_a_room_with_no_water_is_unmeasured(self):
        self.assertEqual(LM.fall_verdict(self.doc([]), "10", "99", 1.5)["verdict"], "unmeasured")


class Deck(unittest.TestCase):
    def check(self, deck, clear, wet=True):
        labels = np.zeros((20 * FINE, 20 * FINE), np.uint16)
        if wet:
            labels[:, :] = 3
        return LM.deck_verdict({"5": {"floor": deck}}, {"5": {"c": [10.0, -10.0]}}, labels, {3: 1.0}, BOX, "5", clear)["verdict"]

    def test_deck(self):
        self.assertEqual(self.check(1.4, 1.5), "too small")
        self.assertEqual(self.check(2.6, 1.5), "present")
        self.assertEqual(self.check(2.6, 1.5, wet=False), "missing")

    def test_a_room_without_a_deck_is_unmeasured(self):
        labels = np.zeros((8, 8), np.uint16)
        self.assertEqual(LM.deck_verdict({}, {}, labels, {}, BOX, "5", 1.5)["verdict"], "unmeasured")


class Uses(unittest.TestCase):
    def test_uses(self):
        held, bad = ["HS.1 a over b by 5.0, wants 4.0"], ["HS.2 level within 1.00"]
        self.assertEqual(LM.uses_verdict("HS.1", held, bad)["verdict"], "present")
        self.assertEqual(LM.uses_verdict("HS.2", held, bad)["verdict"], "too small")
        self.assertEqual(LM.uses_verdict("HS.3", held, bad)["verdict"], "missing")
        self.assertEqual(LM.uses_verdict("HS.10", ["HS.100 x"], [])["verdict"], "missing")


class Verdicts(unittest.TestCase):
    def facts(self, *verdicts):
        return [{"kind": "x", "verdict": v} for v in verdicts]

    def test_worst_of_order(self):
        order = ["missing", "wrong place", "too small", "flat", "unmeasured", "present"]
        for n, worst in enumerate(order):
            self.assertEqual(LM.landmark_verdict(self.facts("present", "n/a", *order[n:])), worst)
        self.assertEqual(LM.landmark_verdict(self.facts("n/a")), "n/a")

    def row(self, status, *verdicts):
        return {"id": "LM.a", "status": status, "facts": self.facts(*verdicts)}

    def test_strictness(self):
        self.assertEqual(LM.faults([self.row("accepted", "unmeasured")]), (["LM.a"], []))
        self.assertEqual(LM.faults([self.row("draft", "unmeasured")]), ([], []))
        self.assertEqual(LM.faults([self.row("draft", "flat", "present")]), ([], ["LM.a"]))
        self.assertEqual(LM.faults([self.row("accepted", "present", "n/a")]), ([], []))
        self.assertEqual(LM.faults([self.row("accepted", "too small")]), (["LM.a"], []))

    def test_anchor(self):
        plates = {"7": {"c": [3.0, -4.0]}}
        self.assertEqual(LM.anchor_point({"room": "7"}, plates), (3.0, -4.0))
        self.assertEqual(LM.anchor_point({"cell": [1, 2]}, plates), (1.0, 2.0))
        self.assertIsNone(LM.anchor_point({"room": "8"}, plates))


if __name__ == "__main__":
    unittest.main()
