"""bake/planes_faces.py rock_edge_shape() and load_rock_edges(): the hand's edges of a word-rock (data/overlays/land_hand.json
`rock_edges`; the user, 2026-10-25, at 101929 Top of a Huge Boulder: "make the southers edge steeper and the norther one more
approachable"). Toward `sheer` the flank falls nearer and as a face, toward `gentle` it reaches further out as a slope; a side named
neither is the rock as it was; a statement without its reason, author and date is left out.

    python3 -m unittest tests.test_rock_edges
"""
import json
import math
import os
import sys
import tempfile
import unittest

import numpy as np

os.environ.setdefault("PYTHONHASHSEED", "0")          # planes_faces asserts the bake's pin; nothing here hashes
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake import planes_faces as pf  # noqa: E402


def dome(theta, spec, top=10.0, base=0.0, steps=200):
    """The word-rock's profile toward `theta` (planes_region's dome without its crags): heights from the middle outward, and the radii."""
    share, power = pf.rock_edge_shape(np.array([theta]), spec)
    R = float(pf.rock_radius(np.array([theta]))[0] * share[0])
    rr = np.linspace(0.0, R * 1.2, steps)
    q = np.clip((rr - pf.ROCK_SHOULDER) / max(R - pf.ROCK_SHOULDER, 1e-6), 0.0, 1.0)
    return rr, top - (top - base) * q ** power[0], R


class RockEdges(unittest.TestCase):
    SPEC = {"sheer": "south", "gentle": "north"}

    def test_south_sheer_north_gentle(self):
        rs, hs, Rs = dome(math.radians(270), self.SPEC)
        rn, hn, Rn = dome(math.radians(90), self.SPEC)
        self.assertLess(Rs, Rn)                                       # the south foot nearer, the north one further out
        steep_s = np.max(np.abs(np.diff(hs) / np.diff(rs)))
        steep_n = np.max(np.abs(np.diff(hn) / np.diff(rn)))
        self.assertGreater(steep_s, 2.0 * steep_n)                    # the south a face, the north a slope
        self.assertLess(steep_n, 1.2)                                 # about 50 degrees at most: one can climb it

    def test_unnamed_sides_unchanged(self):
        for theta in (0.0, math.radians(180)):
            share, power = pf.rock_edge_shape(np.array([theta]), self.SPEC)
            self.assertAlmostEqual(float(share[0]), pf.ROCK_EDGE_PLAIN[0], places=6)
            self.assertAlmostEqual(float(power[0]), pf.ROCK_EDGE_PLAIN[1], places=6)
        share, power = pf.rock_edge_shape(np.array([1.0]), None)
        self.assertEqual((float(share[0]), float(power[0])), pf.ROCK_EDGE_PLAIN)

    def test_statements_need_their_reason(self):
        rows = [{"room": "1", "sheer": "south", "reason": "words", "author": "the user", "made": "2026-10-25"},
                {"room": "2", "sheer": "north"}]
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
            json.dump({"rock_edges": rows}, fh)
        try:
            self.assertEqual(sorted(pf.load_rock_edges(fh.name)), ["1"])
        finally:
            os.unlink(fh.name)
        shipped = pf.load_rock_edges(os.path.join(os.path.dirname(__file__), "..", "data", "overlays", "land_hand.json"))
        self.assertEqual(shipped.get("101929"), {"sheer": "south", "gentle": "north"})


if __name__ == "__main__":
    unittest.main()
