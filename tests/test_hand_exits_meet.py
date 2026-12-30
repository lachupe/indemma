"""MAPEDIT.1432: a hand placement never separates two rooms whose exit met on the map (tools/hand_exits_meet.py). Made maps hold the
rule; the shipped hand layer stays under tests/hand_exits_meet_ratchet.json (only falls)."""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from tools import hand_exits_meet as meet  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPACE = "space:made"


def room(id, x, y, z=0, **exits):
    return meet.Room(str(id), "mm:%d" % id, x, y, z, tuple((direction, (str(to),)) for direction, to in exits.items()))


def rooms(*made):
    return {each.id: each for each in made}


def line(at, was, size=None, origin="hand", frame=SPACE):
    entry = {"local" if frame else "position": {"at": list(at), "was": list(was), "origin": origin, "evidence": "made"}}
    if frame:
        entry["local"]["space"] = frame
    if size:
        entry["size"] = {"cells": list(size), "origin": origin}
    return entry


def layer(**lines):
    return {"rooms": {"mm:%s" % key[1:]: value for key, value in lines.items()}}


MEMBERS = {"mm:1": {SPACE}, "mm:2": {SPACE}, "mm:3": {SPACE}}
PAIR = rooms(room(1, 10, 10, east=2), room(2, 11, 10, west=1))


class Rule(unittest.TestCase):
    def test_a_room_moved_from_its_neighbour_separates_them(self):
        found = meet.separated(PAIR, layer(r1=line((7, 14, -2), (10, 10, -2))), MEMBERS)
        self.assertEqual(found, [("1", "2", "east")])

    def test_the_neighbour_moved_with_it_keeps_them_together(self):
        moved = layer(r1=line((7, 14, -2), (10, 10, -2)), r2=line((8, 14, -2), (11, 10, -2)))
        self.assertEqual(meet.separated(PAIR, moved, MEMBERS), [])

    def test_a_room_moved_a_storey_from_its_level_neighbour_separates_them(self):
        found = meet.separated(PAIR, layer(r1=line((10, 10, -1), (10, 10, 0))), MEMBERS)
        self.assertEqual(found, [("1", "2", "east")])

    def test_a_squeezed_room_still_against_its_neighbour_meets(self):
        squeezed = layer(r1=line((10.25, 10, 0), (10, 10, 0), size=(0.5, 1)), r2=line((11, 10, 0), (11, 10, 0)))
        self.assertEqual(meet.separated(PAIR, squeezed, MEMBERS), [])
        apart = layer(r1=line((9.75, 10, 0), (10, 10, 0), size=(0.5, 1)), r2=line((11, 10, 0), (11, 10, 0)))
        self.assertEqual(meet.separated(PAIR, apart, MEMBERS), [("1", "2", "east")])

    def test_an_exit_that_did_not_meet_on_the_map_is_not_judged(self):
        far = rooms(room(1, 10, 10, east=2), room(2, 14, 7, west=1))
        self.assertEqual(meet.separated(far, layer(r1=line((3, 3, 0), (10, 10, 0))), MEMBERS), [])

    def test_a_way_up_needs_the_room_over_it(self):
        stair = rooms(room(1, 10, 10, 0, up=2), room(2, 10, 10, 1, down=1))
        self.assertEqual(meet.separated(stair, layer(r2=line((12, 10, 1), (10, 10, 1))), MEMBERS), [("1", "2", "up")])
        both = layer(r1=line((12, 10, 0), (10, 10, 0)), r2=line((12, 10, 1), (10, 10, 1)))
        self.assertEqual(meet.separated(stair, both, MEMBERS), [])

    def test_on_a_hillside_rooms_meet_where_their_floors_do(self):
        hill = {"storey": 0, "area": [9.0, 8.0, 13.0, 16.0], "lines": [{"x": 10.0, "points": [[10.5, 0.0], [13.5, 9.2]]}], "rooms": ["mm:2"],
                "evidence": "made"}
        climb = rooms(room(1, 10, 10, 0, up=2), room(2, 10, 10, 1, down=1))
        foot = layer(r1=line((10, 10, 0), (10, 10, 0)), r2=line((10, 12, 0), (10, 10, 1), size=(1, 3)))
        self.assertEqual(meet.separated(climb, foot, MEMBERS), [("1", "2", "up")])
        foot["spaces"] = {SPACE: {"hillside": hill}}
        self.assertEqual(meet.separated(climb, foot, MEMBERS), [])
        beside_the_top = dict(foot, rooms=layer(r1=line((11, 13, 0), (10, 10, 0)), r2=line((10, 12, 0), (10, 10, 1), size=(1, 3)))["rooms"])
        self.assertEqual(meet.separated(climb, beside_the_top, MEMBERS), [("1", "2", "up")])
        beside_the_foot = dict(foot, rooms=layer(r1=line((11, 11, 0), (10, 10, 0)), r2=line((10, 12, 0), (10, 10, 1), size=(1, 3)))["rooms"])
        self.assertEqual(meet.separated(climb, beside_the_foot, MEMBERS), [])
        falls = rooms(room(1, 10, 10, 0, down=2), room(2, 10, 10, -1, up=1))
        self.assertEqual(meet.separated(falls, beside_the_foot, MEMBERS), [("1", "2", "down")])

    def test_rooms_of_two_frames_are_not_judged(self):
        members = {"mm:1": {SPACE}, "mm:2": {"space:other"}}
        self.assertEqual(meet.separated(PAIR, layer(r1=line((7, 14, 0), (10, 10, 0))), members), [])

    def test_a_line_no_hand_wrote_is_not_a_hand_placement(self):
        self.assertEqual(meet.separated(PAIR, layer(r1=line((7, 14, 0), (10, 10, 0), origin="reading")), MEMBERS), [])

    def test_apply_refuses_only_what_the_spec_newly_separates(self):
        before = layer(r1=line((7, 14, 0), (10, 10, 0)))
        trio = rooms(room(1, 10, 10, east=2), room(2, 11, 10, west=1, east=3), room(3, 12, 10, west=2))
        after = layer(r1=line((7, 14, 0), (10, 10, 0)), r3=line((12, 5, 0), (12, 10, 0)))
        self.assertEqual(meet.newly_separated(before, before, {"1"}, trio, MEMBERS), [])
        self.assertEqual(meet.newly_separated(before, after, {"3"}, trio, MEMBERS), [("2", "3", "east")])


class Members(unittest.TestCase):
    def test_a_room_the_hand_adds_to_a_space_leaves_the_larger_one(self):
        spaces = {"space:farm": {"rooms": ["mm:1", "mm:2", "mm:3"]}, "space:barn": {"rooms": ["mm:4"], "add": ["mm:2"]}}
        members = meet.members_of(spaces)
        self.assertEqual(members, {"mm:1": {"space:farm"}, "mm:2": {"space:barn"}, "mm:3": {"space:farm"}, "mm:4": {"space:barn"}})
        moved = layer(r1=line((7, 14, 0), (10, 10, 0), frame="space:farm"))
        self.assertEqual(meet.separated(PAIR, moved, members), [])

    def test_a_room_the_hand_removes_from_a_space_is_not_its_room(self):
        self.assertEqual(meet.members_of({SPACE: {"rooms": ["mm:1", "mm:2"], "remove": ["mm:2"]}}), {"mm:1": {SPACE}})

    def test_the_smallest_space_that_claims_a_room_holds_it(self):
        spaces = {"space:a-town": {"rooms": ["mm:1", "mm:2", "mm:3"]}, "space:house": {"rooms": ["mm:1", "mm:2"]}}
        self.assertEqual(meet.members_of(spaces), {"mm:1": {"space:house"}, "mm:2": {"space:house"}, "mm:3": {"space:a-town"}})

    def test_a_group_holds_no_room(self):
        self.assertEqual(meet.members_of({SPACE: {"rooms": ["mm:1"], "display": "group"}}), {})


class Seeded(unittest.TestCase):
    def newly(self, seed, after):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "seed.json")
            with open(path, "w") as handle:
                json.dump(dict(seed, schema=4), handle)
            with mock.patch.object(meet, "SEED", path):
                return meet.newly_separated(layer(), after, {"1"}, PAIR, MEMBERS)

    def test_a_hand_room_apart_from_a_seeded_neighbour_is_reported(self):
        hand = layer(r1=line((10, 10, 0), (10, 10, 0)))
        far = layer(r2=line((13, 10, 0), (13, 10, 0), origin="pandora"))
        self.assertEqual(self.newly(far, hand), [("1", "2", "east")])
        near = layer(r2=line((11, 10, 0), (11, 10, 0), origin="pandora"))
        self.assertEqual(self.newly(near, hand), [])

    def test_a_seed_line_in_a_space_the_hand_rejected_is_dead(self):
        seed = layer(r2=line((13, 10, 0), (13, 10, 0), origin="pandora"))
        hand = dict(layer(r1=line((20, 10, 0), (10, 10, 0), frame=""), r2=line((25, 10, 0), (11, 10, 0), frame="")),
                    spaces={SPACE: {"state": "rejected"}})
        self.assertEqual(self.newly(seed, hand), [("1", "2", "east")])


class Shipped(unittest.TestCase):
    def test_the_hand_layer_separates_no_more_pairs_than_its_ceiling(self):
        with open(os.path.join(ROOT, "tests", "hand_exits_meet_ratchet.json")) as handle:
            ceiling = json.load(handle)["separated"]
        found = meet.shipped()
        self.assertLessEqual(len(found), ceiling, "the hand layer separates rooms whose exit met on the map (move the neighbour "
                             "with them; the ceiling rises only by the user's word):\n  %s" % "\n  ".join(" ".join(item) for item in found))


if __name__ == "__main__":
    unittest.main()
