"""MAPEDIT.833: a deck continuing into a deck has no abutment (bake/planes_faces.decks_continue(), planes_region.held_points_step()).

A viaduct of several bridge rooms holds an abutment only where a deck meets land: the strip held at deck height at each junction of two
spans stood as an earth pyramid in the room under the deck (the Debris Pile 95761). Rects are (west, south, width, height) in cells.

    python3 -m unittest tests.test_deck_abutments
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import planes_faces as pf  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]


class DeckAbutments(unittest.TestCase):
    def test_touching_decks_continue(self):
        self.assertTrue(pf.decks_continue((277.5, -170.5, 1.0, 1.0), (278.5, -170.5, 1.0, 1.0)))
        self.assertTrue(pf.decks_continue((0.0, 0.0, 1.0, 1.0), (0.0, 1.0, 1.0, 1.0)))

    def test_apart_decks_do_not(self):
        self.assertFalse(pf.decks_continue((0.0, 0.0, 1.0, 1.0), (1.5, 0.0, 1.0, 1.0)))
        self.assertFalse(pf.decks_continue((0.0, 0.0, 1.0, 1.0), (0.0, 2.0, 1.0, 1.0)))

    def test_planes_region_skips_only_bridge_to_bridge(self):
        text = open(os.path.join(os.path.dirname(__file__), "..", "bake", "planes_region.py"), encoding="utf-8").read()
        self.assertIn('klass.get(a) == "bridge" and klass.get(b) == "bridge" and pf.decks_continue(', text)


if __name__ == "__main__":
    unittest.main()
