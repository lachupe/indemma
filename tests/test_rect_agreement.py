"""The land's rects against 3l's (bake/land/settle.py rect_agreement(), Codex review of 2026-12-13): the land stamps the rects
found.json's bake section gives, 3l lays its own; a difference refuses the bake.

    python3 -m unittest tests.test_rect_agreement
"""
# tier: fast
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from bake.land.settle import RectsDisagree, rect_agreement  # noqa: E402
from bake.room_rules.settle_input import layout_rect  # noqa: E402

ROOMS = {"1": {"x": 3, "y": 4, "z": 0, "terrain": "FIELD"},
         "2": {"x": 5, "y": 4, "z": 0, "terrain": "FIELD", "rect": [4.5, 3.5, 2.0, 1.0]},
         "3": {"x": 0, "y": 0, "z": 1, "terrain": "FIELD"}}


def laid(centre, size, frame="", cell=(0, 0, 0)):
    return {"frame": frame, "cell": list(cell), "rect": layout_rect({"centre": centre, "size": size})}


LAYOUT = {"1": laid((3.0, 4.0), (1.0, 1.0), cell=(3, 4, 0)), "2": laid((5.5, 4.0), (2.0, 1.0), cell=(5, 4, 0)),
          "3": laid((0.0, 0.0), (1.0, 1.0), cell=(0, 0, 1))}


class RectAgreement(unittest.TestCase):
    def test_the_same_rects_agree(self):
        self.assertEqual(rect_agreement(ROOMS, set(), {}, LAYOUT), {"compared": 2, "layout_only": 0})

    def test_a_moved_rect_is_refused(self):
        moved = dict(LAYOUT, **{"2": laid((6.5, 4.0), (2.0, 1.0), cell=(6, 4, 0))})
        with self.assertRaises(RectsDisagree):
            rect_agreement(ROOMS, set(), {}, moved)

    def test_a_room_the_land_stamps_and_3l_lays_elsewhere_is_refused(self):
        elsewhere = dict(LAYOUT, **{"1": laid((3.0, 4.0), (1.0, 1.0), frame="space:x", cell=(3, 4, 0))})
        with self.assertRaises(RectsDisagree):
            rect_agreement(ROOMS, set(), {}, elsewhere)

    def test_a_room_the_story_moved_between_storeys_is_left_out(self):
        moved = dict(LAYOUT, **{"2": laid((6.5, 4.0), (2.0, 1.0), cell=(6, 4, 0))})
        self.assertEqual(rect_agreement(ROOMS, set(), {}, moved, {"2"})["compared"], 1)


if __name__ == "__main__":
    unittest.main()
