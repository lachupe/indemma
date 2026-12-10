"""FIX.716 (b): a way up or down with an end off storey 0 climbs its step in its sense (bake/land/story.py story_storey_ways()). Those ways are in
no solve, and a room off storey 0 stands on the ground at its rect plus its storey, which may be under the plate of the room its way leads
from (22735 In a Tree under 8425 Small Forest). The end off storey 0 moves, away from the land: a room over it rises, one under it sinks; a
room of storey 0 never moves; no room moves more than STORY_CAP.

    python3 -m unittest tests.test_story_storey_ways
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.land import story  # noqa: E402
from bake.shared import story_levels

STEP = story_levels.STORY_STEP_DEFAULT


def rooms_of(*ids):
    return {i: {"name": "A Field", "desc": ""} for i in ids}


def link(upper, lower):
    return {"upper": upper, "lower": lower, "exit": "down", "from": upper, "to": lower}


class StoreyWays(unittest.TestCase):
    def test_a_platform_under_its_foot_rises_over_it(self):
        floors = {"foot": 19.18, "tree": 18.2}
        moved, short = story.story_storey_ways({"storeys": {"tree": {"storey": 1}}, "links": [link("tree", "foot")]}, rooms_of("foot", "tree"), floors)
        self.assertAlmostEqual(floors["tree"], 19.18 + STEP)
        self.assertEqual(floors["foot"], 19.18)          # the land's room stays
        self.assertEqual((list(moved), short), (["tree"], []))

    def test_a_room_under_the_land_sinks_under_its_way_up(self):
        floors = {"stairs": 1.9, "quay": 3.5, "trail": 6.3}
        s = {"storeys": {"stairs": {"storey": -1}, "quay": {"storey": -1}}, "links": [link("trail", "stairs"), link("stairs", "quay")]}
        story.story_storey_ways(s, rooms_of("stairs", "quay", "trail"), floors)
        self.assertAlmostEqual(floors["quay"], 1.9 - STEP)
        self.assertEqual((floors["stairs"], floors["trail"]), (1.9, 6.3))

    def test_a_chain_of_platforms_climbs_link_by_link(self):
        floors = {"foot": 10.0, "low": 10.5, "high": 10.0}
        s = {"storeys": {"low": {"storey": 1}, "high": {"storey": 1}}, "links": [link("high", "low"), link("low", "foot")]}
        _moved, short = story.story_storey_ways(s, rooms_of("foot", "low", "high"), floors)
        self.assertGreaterEqual(floors["low"] - floors["foot"], STEP - story_levels.STORY_TOLERANCE)
        self.assertGreaterEqual(floors["high"] - floors["low"], STEP - story_levels.STORY_TOLERANCE)
        self.assertEqual(short, [])

    def test_no_room_moves_past_the_cap_and_the_rest_is_short(self):
        floors = {"foot": 30.0, "tree": 10.0}
        moved, short = story.story_storey_ways({"storeys": {"tree": {"storey": 1}}, "links": [link("tree", "foot")]}, rooms_of("foot", "tree"), floors)
        self.assertAlmostEqual(moved["tree"], story.STORY_CAP)
        self.assertEqual([row[:2] for row in short], [("tree", "foot")])

    def test_ways_between_rooms_of_storey_0_are_not_its(self):
        floors = {"a": 1.0, "b": 5.0}
        moved, short = story.story_storey_ways({"storeys": {}, "links": [link("a", "b")]}, rooms_of("a", "b"), floors)
        self.assertEqual((moved, short, floors), ({}, [], {"a": 1.0, "b": 5.0}))


if __name__ == "__main__":
    unittest.main()
