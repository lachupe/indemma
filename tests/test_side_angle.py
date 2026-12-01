"""The face angle of an unwalked side (bake/side_angle.py) and the hill face's rule (bake/abrupt_face.py angle()) (FEAT.226, the user's rule 1, 2026-11-12):

  - a hill face (a closed side between a hill and different land) is at least the hill's earth cliff (letter C), whatever gentler angle
    a word, a side fact or soft land gives, and whichever room stands higher;
  - a sheer word's angle (84) stays;
  - a side that is no hill face keeps the angle its words give.

    python3 -m unittest tests.test_side_angle
"""
import os
import sys
import unittest
from types import SimpleNamespace

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import planes_faces as pf  # noqa: E402
from bake import side_angle  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]
else:
    os.environ["PYTHONHASHSEED"] = _seed

PLAIN = {"stony": False, "ledge": None, "path_up": False}


def region(hi_cls="hills", lo_cls="field", hi_words=None, facts=None):
    """Two rooms: "1" (the higher) north of "2"."""
    return SimpleNamespace(
        words={"1": (hi_words or {}, [], None, [], PLAIN), "2": ({}, [], None, [], PLAIN)},
        rooms={"1": {"cls": hi_cls}, "2": {"cls": lo_cls}}, klass={"1": "natural", "2": "natural"}, prim_rooms={},
        pc=SimpleNamespace(side_facts=facts or {}, rock_edges={}))


LETTERS = {"1": "s", "2": "n"}
PAIR = {"climb": False}


class HillFaceAngle(unittest.TestCase):
    def test_a_gentler_word_on_a_hill_face_is_raised_to_the_earth_cliff(self):
        ang, why = side_angle.choose(region(hi_words={"s": 60.0}), "1", "2", LETTERS, PAIR, False, owner="hill")
        self.assertGreaterEqual(ang, pf.ANGLE_EARTH)
        self.assertEqual(side_angle.letter({"kind": "face", "angle": ang, "drop": 5.0}), "C")

    def test_a_gentler_side_fact_on_a_hill_face_is_raised_too(self):
        ang, _ = side_angle.choose(region(facts={"2": {"n": {"angle": 45.0}}}), "1", "2", LETTERS, PAIR, False, owner="hill")
        self.assertGreaterEqual(ang, pf.ANGLE_EARTH)

    def test_a_hill_face_whose_plain_stands_higher_is_still_a_cliff(self):
        ang, _ = side_angle.choose(region(hi_cls="field", lo_cls="hills"), "1", "2", LETTERS, PAIR, False, owner="hill")
        self.assertGreaterEqual(ang, pf.ANGLE_EARTH)

    def test_a_sheer_word_stays_sheer(self):
        ang, _ = side_angle.choose(region(hi_words={"s": 84.0}), "1", "2", LETTERS, PAIR, False, owner="hill")
        self.assertEqual(ang, 84.0)

    def test_a_side_that_is_no_hill_face_keeps_its_words(self):
        ang, _ = side_angle.choose(region(hi_words={"s": 60.0}), "1", "2", LETTERS, PAIR, False, owner=None)
        self.assertEqual(ang, 60.0)
        ang, _ = side_angle.choose(region(hi_cls="field"), "1", "2", LETTERS, PAIR, False, owner=None)
        self.assertLess(ang, pf.ANGLE_EARTH)


if __name__ == "__main__":
    unittest.main()
