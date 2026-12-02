# guards: bake/support.py, bake/side_pieces.py
"""Nothing hangs (FIX.792): every side piece of a bake folder stands on the support surface (the drawn land, or a drawn floor inside that floor's
rectangle) or on a piece of its side that does. Read from the files alone, so it holds any bake, the user's install included: a rule, not map
state. On 2026-12-02 (main 272b8c6a9) 57,760 pieces hung on 3,284 sides, 36,184 of them more than 1.5 over their ground."""
import os
import unittest

import numpy as np

from bake import support

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")


class Flat:
    """A made-up land: level `height`."""

    def __init__(self, height):
        self.height = height

    def at(self, X, Y):
        return np.full(np.shape(np.asarray(X, float)), self.height)


class SupportSurface(unittest.TestCase):
    def test_the_land_outside_a_drawn_floor_and_the_floor_inside_it(self):
        plates = support.drawn_plates({"plates": {
            "built": {"f": 7.0, "c": [1.0, 1.0], "part": [16.0, 16.0], "kind": "built"},
            "land": {"f": 30.0, "c": [3.0, 3.0], "part": [16.0, 16.0]},             # a land room's solve plane: its floor number is no ground
        }})
        s = support.Support(Flat(2.0), plates)
        X = np.array([16.0, 16.0 + 7.9, 16.0 + 8.5, 48.0])
        Y = np.array([16.0, 16.0, 16.0, 48.0])
        self.assertEqual(s.at(X, Y).tolist(), [7.0, 7.0, 2.0, 2.0])

    def test_the_highest_of_two_drawn_floors(self):
        plates = support.drawn_plates({"plates": {
            "a": {"f": 4.0, "c": [0.0, 0.0], "part": [16.0, 16.0], "kind": "floor"},
            "b": {"f": 6.0, "c": [0.25, 0.0], "part": [16.0, 16.0], "kind": "deck"},
        }})
        s = support.Support(Flat(0.0), plates)
        self.assertEqual(s.at(np.array([5.0, -7.0]), np.array([0.0, 0.0])).tolist(), [6.0, 4.0])


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "side_pieces.bin")) and os.path.exists(os.path.join(WORLD, "surface.json")),
                     "no bake folder with side_pieces.bin and surface.json")
class NothingHangs(unittest.TestCase):
    def test_every_piece_stands_on_its_support_or_on_a_piece_that_does(self):
        counted, left, c, air = support.hanging(WORLD)
        self.assertGreater(counted, 0)
        worst = left[np.argsort(-air[left])][:12] if len(left) else []
        self.assertEqual(len(left), 0, "%d pieces hang on %d sides, e.g. %s" % (
            len(left), len(set(c["edge"][left].tolist())),
            ", ".join("edge %d at (%.0f, %.0f) %.2f over" % (c["edge"][i], c["x"][i], c["y"][i], air[i]) for i in worst)))


if __name__ == "__main__":
    unittest.main()
