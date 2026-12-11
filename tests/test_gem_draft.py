"""FEAT.348: tools/gem_draft.py drafts a gem row's exit table from a map's rooms (made-up rooms here, no map file).

    python3 -m unittest tests.test_gem_draft
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import gem_draft  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402


def way(direction, to, doorname=None, doorflags=(), flags=("EXIT",)):
    return (direction, [to], flags, doorflags, doorname)


def rooms():
    return {"1": [way("north", "2"), way("west", "3", "gate"), way("up", "4")],
            "2": [way("south", "1")],
            "3": [way("east", "1", "gate")],
            "4": [way("down", "1"), way("east", "5", "portcullis", ("DOOR",))],
            "5": [way("west", "4")],
            "6": [way("east", "7", "oak door")], "7": [way("west", "6", "oak door")]}


class Draft(unittest.TestCase):
    def test_draft_fills_keys_and_sides(self):
        row = gem_draft.draft(rooms(), ["1"])
        self.assertEqual(row["turn"], "auto")
        self.assertEqual(row["rooms"], {"mume:1": "atop"})
        table = {e["key"]: e for e in row["exits"]}
        # one key per crossing way, the outside room's own exit into the gem; the side is the one the way arrives at
        self.assertEqual(sorted(table), ["2 south", "3 east", "4 down"])
        self.assertEqual([table[k]["side"] for k in sorted(table)], ["N", "W", "top"])
        # no door: an opening, or a stair up/down; a gate word: a gate
        self.assertEqual(table["2 south"]["way"], "opening")
        self.assertEqual(table["4 down"]["way"], "stair")
        self.assertEqual((table["3 east"]["way"], table["3 east"]["size"], table["3 east"]["leaf"]), ("gate", "large", "double"))
        # the draft's exit table passes the one rule of both readers
        self.assertEqual(hand_layers.exits_fault(row["exits"]), "")

    def test_a_door_name_or_flag_makes_a_door_and_a_portcullis_its_leaf(self):
        self.assertEqual(gem_draft.guess_way("east", "oak door", (), ("EXIT",)), ("door", "small", "single"))
        self.assertEqual(gem_draft.guess_way("east", None, ("DOOR",), ("EXIT",)), ("door", "small", "single"))
        self.assertEqual(gem_draft.guess_way("east", "portcullis", (), ("EXIT",)), ("gate", "large", "portcullis"))
        self.assertEqual(gem_draft.guess_way("up", None, (), ("EXIT", "CLIMB")), ("climb", "small", "none"))

    def test_the_gem_room_key_is_used_when_the_outside_has_no_way_back(self):
        one_way = rooms()
        one_way["2"] = []
        table = {e["key"]: e for e in gem_draft.draft(one_way, ["1"])["exits"]}
        self.assertEqual(table["1 north"]["side"], "N")

    def test_away_rooms_propose_only_their_doors(self):
        row = gem_draft.draft(rooms(), ["6"], place="away")
        self.assertEqual([e["key"] for e in row["exits"]], ["6 east"])
        self.assertEqual(row["exits"][0]["side"], "W")

    def test_away_rooms_take_the_space_ways_in(self):
        # an away gem's table is the ways into its space, door or not; the row's room keys are the server ids
        row = gem_draft.draft(rooms(), ["2", "3"], place="away", ways_into={"2 south", "3 east"}, server={"2": "902", "3": "903"})
        self.assertEqual(sorted(e["key"] for e in row["exits"]), ["2 south", "3 east"])
        self.assertEqual(row["rooms"], {"mume:902": "away", "mume:903": "away"})


if __name__ == "__main__":
    unittest.main()
