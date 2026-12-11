"""bake/land/hand.py hold_summits(): the plates are final (water track 4b): no point in `keep` is raised, the summit's top still stands at its
height on free land (what a summit's `height` means)."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.land import hand  # noqa: E402

BOX = {"west": 0, "east": 9, "south": -9, "north": 0}
SUMMIT = [{"id": "LH.t", "at": (4.0, -4.0), "height": 12.0, "radius": 1.0, "steep": None}]


class Keep(unittest.TestCase):
    def grid(self):
        return np.full((80, 80), 9.0, np.float32)

    def test_the_top_is_held_on_free_land(self):
        fine = self.grid()
        hand.hold_summits(fine, BOX, SUMMIT, 8)
        self.assertAlmostEqual(float(fine.max()), 12.0, places=1)

    def test_a_kept_point_is_not_raised_and_the_top_stays(self):
        fine = self.grid()
        keep = np.zeros(fine.shape, bool)
        keep[36:42, 28:36] = True
        hand.hold_summits(fine, BOX, SUMMIT, 8, keep=keep)
        self.assertTrue((fine[keep] == 9.0).all())
        self.assertAlmostEqual(float(fine.max()), 12.0, places=1)


class OnARoom(unittest.TestCase):
    """A summit whose point lies on a room (LH.18 on the Crown of Weathertop): the plate keeps the land, so the summit's top is the room's
    floor: summit_floors() raises the room to it, never lowers one standing higher, and leaves the rooms off the point alone."""

    def specs(self):
        return [{"id": "top", "rect": (3.5, -4.5, 1.0, 1.0), "f": 11.25}, {"id": "near", "rect": (4.5, -4.5, 1.0, 1.0), "f": 8.0}]

    def test_the_room_under_the_point_stands_at_the_top(self):
        specs = self.specs()
        rows = hand.summit_floors(specs, SUMMIT)
        self.assertEqual([s["f"] for s in specs], [12.0, 8.0])
        self.assertEqual([(r["id"], r["rooms"], r["held"]) for r in rows], [("LH.t", ["top"], True)])

    def test_never_lowered(self):
        specs = self.specs()
        specs[0]["f"] = 13.0
        self.assertEqual(hand.summit_floors(specs, SUMMIT), [])
        self.assertEqual(specs[0]["f"], 13.0)


if __name__ == "__main__":
    unittest.main()
