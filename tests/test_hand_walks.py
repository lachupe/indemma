"""The hand's walks (data/overlays/land_hand.json `walks`, MAPEDIT.1303; the user, 2026-11-29: "change the slope of the exit going down to the
lower room. Make it softer"): one reader (bake/inputs/hand_readers.py read_land_extras(), walk_grades()) for the surface's corridor and the side land's band.
Rules on made-up plates and profiles, no map:

  - a row needs two rooms, a grade over 0 and at most 1, and its provenance; walk_grades() keys it by the pair, either order;
  - the corridor of a pair with a hand grade is no steeper than that grade and longer than the same pair's corridor at its class grade;
  - a climbed pair keeps its climb;
  - the side land lays a hand walk's profile at its grade, where the walk rule alone would leave it as it is.

    python3 -m unittest tests.test_hand_walks
"""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import side_land  # noqa: E402
from bake.inputs import hand_readers  # noqa: E402
from bake.shared.grid import UNIT  # noqa: E402
from bake.sockets.socket_fit import GRADE_TOL  # noqa: E402
from bake.shared.surface_recipe import NEED_PAD  # noqa: E402
from bake.surface import surface_bake, surface_io  # noqa: E402
from bake.surface.surface_corridors import apply_walks, corridor  # noqa: E402

PROVENANCE = {"reason": "softer", "author": "the user", "made": "2026-11-29"}


def plate(x, f):
    """A floor plate 6 units square at x units east, floor f, of the mountains."""
    return {"kind": "floor", "w": 6.0, "h": 6.0, "ci": x / UNIT, "cj": 0.0, "cls": "mountains", "f": f, "tilt": [0.0, 0.0]}


class Reader(unittest.TestCase):
    def read(self, walks):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "land_hand.json")
            with open(path, "w") as handle:
                json.dump({"walks": walks}, handle)
            return hand_readers.read_land_extras(path)["walks"]

    def test_a_row_needs_rooms_grade_and_provenance(self):
        rows = self.read([dict(PROVENANCE, id="LW.1", rooms=["8536", 8543], grade=0.4),
                          dict(PROVENANCE, id="LW.2", rooms=["1"], grade=0.4),
                          dict(PROVENANCE, id="LW.3", rooms=["1", "2"], grade=0.0),
                          dict(PROVENANCE, id="LW.4", rooms=["1", "2"], grade=1.5),
                          {"id": "LW.5", "rooms": ["1", "2"], "grade": 0.5}])
        self.assertEqual([r["id"] for r in rows], ["LW.1"])
        self.assertEqual(hand_readers.walk_grades(rows), {frozenset({"8536", "8543"}): 0.4})


class SurfaceInputs(unittest.TestCase):
    """What the hand's walks are to the surface and the planes tiles: a pair of rooms and a grade."""

    def handed(self, rows):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "land_hand.json")
            with open(path, "w") as handle:
                json.dump({"walks": [dict(PROVENANCE, **row) for row in rows]}, handle)
            extras = hand_readers.read_land_extras(path)
        solved = {"mode": "release", "room_cells": [], "land_extras": extras}
        with mock.patch.object(surface_io, "edge_houses", return_value=[]), mock.patch.object(surface_bake, "build", return_value={}) as build:
            surface_io.surface_stage(solved, {}, [], {}, {}, {}, {}, set(), [[0]], None, {}, 1, None, 1)
        return build.call_args.args[0]["walks"]

    def test_two_texts_of_one_meaning_are_one_value(self):
        plain = self.handed([{"id": "W.1", "rooms": ["9", "10"], "grade": 0.4}, {"id": "W.2", "rooms": ["1", "2"], "grade": 0.5}])
        self.assertEqual(plain, [{"rooms": ["1", "2"], "grade": 0.5}, {"rooms": ["9", "10"], "grade": 0.4}])
        self.assertEqual(self.handed([{"id": "W.7", "rooms": [2, 1], "grade": 0.5, "reason": "softer"}, {"id": "W.2", "rooms": ["10", "9"], "grade": 0.40},
                                      {"id": "W.3", "rooms": ["9", "10"], "grade": 0.8, "made": "2026-12-29"}]), plain)
        self.assertNotEqual(self.handed([{"id": "W.2", "rooms": ["1", "2"], "grade": 0.5}]), plain)
        self.assertEqual(self.handed([]), [])


class Corridor(unittest.TestCase):
    PLATES = {"1": plate(0.0, 10.0), "2": plate(16.0, 14.6)}

    def lay(self, grades, climb=False):
        pairs = {("1", "2"): {"climb": climb, "flow": None, "kind": "walk"}}
        apply_walks(pairs, grades)
        return corridor(("1", "2"), pairs[("1", "2")], self.PLATES, None)

    def test_a_hand_walk_is_softer_and_longer(self):
        plain = self.lay({})
        soft = self.lay({frozenset({"1", "2"}): 0.4})
        self.assertEqual(soft["hand_grade"], 0.4)
        self.assertNotIn("hand_grade", plain)
        self.assertGreater(soft["run"], plain["run"], "the soft walk bends longer than the class's")
        self.assertLessEqual(soft["d"] / soft["run"], 0.4 + 1e-6, "and is no steeper than its grade")
        self.assertLessEqual(NEED_PAD * soft["d"] / soft["run"], 0.4 + GRADE_TOL, "with the corridor's own margin (socket_fit.GRADE_TOL)")

    def test_a_climb_keeps_its_climb(self):
        rec = self.lay({frozenset({"1", "2"}): 0.4}, climb=True)
        self.assertNotIn("hand_grade", rec)


class SideLand(unittest.TestCase):
    def test_the_band_is_laid_at_the_hand_grade(self):
        rise = np.linspace(0.0, 4.6, len(side_land.ts(side_land.HALF_LEN)))       # 4.6 over 8 units: within the walk rule
        way = {"grade": 0.4}
        self.assertFalse(side_land.steep(rise), "the walk rule alone leaves it")
        limit, lay_at = side_land.way_limits(way)
        self.assertTrue(side_land.steep(rise, limit), "a hand walk at 0.4 takes it")
        self.assertAlmostEqual(lay_at, 0.4 * side_land.STEP)
        long = np.linspace(0.0, 4.6, len(side_land.ts(side_land.LONG_LEN)))
        laid = side_land.graded(long, lay_at)
        self.assertIsNotNone(laid, "at LONG_LEN the drop fits the grade")
        self.assertLessEqual(np.abs(np.diff(laid)).max(), lay_at + 1e-9)
        self.assertEqual(side_land.way_limits({}), (side_land.WALK, side_land.GRADE), "any other way keeps the walk rule")


if __name__ == "__main__":
    unittest.main()
