"""The words of a way the bake cannot place well: a way whose spot lies in a side passage is refused in words that fit how it was placed, and two
ways of one room that stand in each other are told by name.

    python3 -m unittest tests.test_way_told
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws
from bake.ways import land_ways, way_encode, way_refusals, well_ways
from bake.ways import room_slots as rs
from tests import test_ground_ways
from tests.test_ground_ways import CaveCatalogue


def in_the_passage(placed_by):
    end = {"at": [4.2, 4.2], "way": "stairs", "placed_by": placed_by, "in_passage": "2"}
    catalogue = CaveCatalogue({"1": {"down": ["3"]}})
    return way_refusals.refused({"1": {"down": end}}, catalogue.exits_of, catalogue.rooms)


def told(ends):
    lines = []
    ways = type("Ways", (), {})()
    ways.w = type("W", (), {})()
    ways.w.catalogue = CaveCatalogue({"7": {"up": ["2"], "down": ["3"]}})
    ways.frame = lambda rid: rs.UNIT
    land_ways.checked(ways, ends, lines.append)
    return [line for line in lines if "stand in each other" in line]


def ladders():
    pair = {direction: dict(ws.exit_place(direction), way="ladder", placed_by="default", at=[0.0, 4.45], facing=180.0) for direction in ("up", "down")}
    return pair


class InAPassage(unittest.TestCase):
    def test_a_way_set_by_hand_in_a_passage_is_refused_for_where_the_hand_set_it(self):
        ways = test_ground_ways.StairsBesideAPassage().ways()
        ways.w.resolve = lambda rid: {"place": {"exit:down": {"at": [4.2, 4.2], "by_hand": True}}} if rid == "1" else {}
        ends = {"1": {"down": ways.records("1")["down"]}}
        lines = way_refusals.refused(ends, ways.w.catalogue.exits_of, {"1"})
        self.assertEqual(len(lines), 1)
        self.assertRegex(lines[0], "^room 1: its way down was set by hand in the side passage of room 1$")

    def test_a_way_with_one_spot_is_not_said_to_have_no_free_corner(self):
        for placed_by in ("default", "toward", "described", "linked"):
            line = in_the_passage(placed_by)[0]
            self.assertIn("lies in the side passage of room 2", line, placed_by)
            self.assertNotIn("corner", line, placed_by)

    def test_a_way_whose_corners_are_all_taken_keeps_its_words(self):
        self.assertIn("no corner is free of it", in_the_passage("shell")[0])


class StandInEachOther(unittest.TestCase):
    def test_a_pair_no_slot_parts_is_told_by_its_room(self):
        pair = ladders()
        depths = [0.3, 0.3, 0.3, 0.3]
        well_ways.arrange(pair, {"up": depths, "down": depths}, [False] * 4, lambda direction, placed: False)
        ends = {"7": {direction: way_encode.encode(direction, place) for direction, place in pair.items()}}
        self.assertEqual(len(told(ends)), 1)
        self.assertRegex(told(ends)[0], "room 7: its ways up .* and down ")

    def test_ways_apart_and_the_two_of_one_post_are_not_told(self):
        apart = ladders()
        apart["down"]["at"] = rs.place_in_slot("ladder", "down", "sw", [0.3, 0.3, 0.3, 0.3], [False] * 4)["at"]
        self.assertEqual(told({"7": {direction: way_encode.encode(direction, place) for direction, place in apart.items()}}), [])
        post = ladders()
        post["up"]["joined"] = "post"
        self.assertEqual(told({"7": {direction: way_encode.encode(direction, place) for direction, place in post.items()}}), [])


if __name__ == "__main__":
    unittest.main()
