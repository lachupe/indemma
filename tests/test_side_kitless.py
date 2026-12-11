"""Block B5, one rule at the stage: a frame room's side whose wall letter says "the room's kit" but whose edge carries no kit facts (a den's or perch's
room: a stump, a flet, a hollow trunk) is answered by the land's course, never left to nobody. Rules on made-up rooms, not the map's numbers.

    python3 -m unittest tests.test_side_kitless
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_pieces import side_frames as sf  # noqa: E402

ROW = [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0]


def rooms(letters):
    return {"1": ROW + [letters, "roofed", "INDOORS", "", ""]}


def closed(**extra):
    return dict({"a": "1", "dir_a": "west", "key": "1:west|", "kind": "closed"}, **extra)


class KitLess(unittest.TestCase):
    def test_kit_letter_without_facts_is_a_course(self):
        self.assertTrue(sf.course_edge(closed(), rooms("kkkk"), {"1"}))

    def test_kit_letter_with_facts_stays_the_kits(self):
        self.assertFalse(sf.course_edge(closed(kit_a={"cause": "building"}), rooms("kkkk"), {"1"}))

    def test_course_letter_is_a_course_either_way(self):
        self.assertTrue(sf.course_edge(closed(), rooms("----"), {"1"}))

    def test_other_faces_kit_does_not_count_for_this_face(self):
        e = {"a": "1", "dir_a": "west", "b": "2", "dir_b": "east", "key": "1:west|2:east", "kind": "closed", "kit_b": {"cause": "building"}}
        frame = dict(rooms("kkkk"), **{"2": ROW + ["kkkk", "roofed", "INDOORS", "", ""]})
        self.assertFalse(sf.course_edge(e, frame, {"1", "2"}))      # face b has kit facts: the edge is a kit wall's
        self.assertTrue(sf.kit_less(e, frame, "1", "west"))
        self.assertFalse(sf.kit_less(e, frame, "2", "east"))


if __name__ == "__main__":
    unittest.main()
