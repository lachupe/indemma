"""The hand's `storey` statements (heights_hand.json, written by the editor's `mstorey N`, FEAT.81) in the bake's story
(bake/story.py story_hand(), story_storeys(), story_begin()): a valid one puts its room on storey N whatever the layers say,
never dropped to the land; storey 0 puts it on the land; a malformed one is listed held false, as before.

    python3 -m unittest tests.test_story_storey
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake import story  # noqa: E402


def room(x, y, z, name="A Field", exits=()):
    return {"x": x, "y": y, "z": z, "name": name, "desc": "", "terrain": "FIELD", "exits": list(exits)}


def statement(i, rooms, storey, **more):
    row = {"id": "HS.%d" % i, "kind": "storey", "rooms": rooms, "storey": storey, "reason": "MMapper's storey is wrong",
           "author": "the user", "made": "2026-10-23"}
    row.update(more)
    return row


class StoreyStatements(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.path = os.path.join(self.dir.name, "heights_hand.json")

    def write(self, rows):
        with open(self.path, "w") as handle:
            json.dump({"statements": rows}, handle)

    def test_valid_and_refused(self):
        rooms = {"1": room(0, 0, 1), "2": room(1, 0, 0)}
        self.write([statement(1, ["1"], 1), statement(2, ["1", "2"], 1), statement(3, ["2"], True), statement(4, ["9"], 1),
                    statement(5, ["2"], 2, reason="")])
        valid, refused = story.story_hand(self.path, rooms)
        self.assertEqual([v["id"] for v in valid], ["HS.1"])
        self.assertEqual({r["id"]: r["why"] for r in refused},
                         {"HS.2": "malformed", "HS.3": "malformed", "HS.4": "no such room", "HS.5": "no reason"})
        self.assertTrue(all(r["held"] is False for r in refused))

    def test_a_room_off_storey_0_with_no_other_reason_is_kept_on_the_stated_storey(self):
        rooms = {"1": room(0, 0, 1), "2": room(5, 0, 1)}
        world = {"1", "2"}
        self.write([statement(1, ["1"], 1)])
        valid, _refused = story.story_hand(self.path, rooms)
        storeys, dropped = story.story_storeys(rooms, world, [], valid)
        self.assertEqual(storeys["1"], {"storey": 1, "reason": "hand:HS.1", "origin": "hand", "was": 1})
        self.assertEqual([d["room"] for d in dropped], ["2"], "a room with no reason still goes to the land")

    def test_the_stated_storey_wins_over_the_layout_and_storey_0_is_the_land(self):
        rooms = {"1": room(0, 0, 0), "2": room(5, 0, 2)}
        self.write([statement(1, ["1"], 2), statement(2, ["2"], 0)])
        valid, _refused = story.story_hand(self.path, rooms)
        storeys, dropped = story.story_storeys(rooms, {"1", "2"}, [], valid)
        self.assertEqual(storeys["1"]["storey"], 2)
        self.assertNotIn("2", storeys)
        self.assertEqual(dropped, [{"room": "2", "was": 2, "name": "A Field"}])

    def test_storey_0_wins_over_the_group(self):
        """FIX.316 BC-1: a room the hand puts on storey 0 stays on the land when a room of its layout group is stacked (the group rule
        ran after the statement and gave it its layout storey back)."""
        rooms = {"1": room(0, 0, 1, exits=[("down", ["3"], []), ("east", ["2"], [])]), "2": room(1, 0, 1, exits=[("west", ["1"], [])]),
                 "3": room(0, 0, 0, exits=[("up", ["1"], [])])}
        world = set(rooms)
        self.write([statement(1, ["2"], 0)])
        valid, _refused = story.story_hand(self.path, rooms)
        storeys, dropped = story.story_storeys(rooms, world, story.story_links(rooms, world), valid)
        self.assertEqual(storeys["1"]["reason"], "stacked:3")
        self.assertNotIn("2", storeys, "the hand's storey 0 wins over group:1")
        self.assertEqual([d["room"] for d in dropped], ["2"])

    def test_the_story_lists_it_held(self):
        rooms = {"1": room(0, 0, 1), "2": room(1, 0, 0), "3": room(2, 0, 0)}
        self.write([statement(1, ["1"], 1)])
        begun = story.story_begin(rooms, set(rooms), set(), hand_path=self.path)
        rows = [r for r in begun["statements"] if r["id"] == "HS.1"]
        self.assertEqual([(r["held"], r["why"]) for r in rows], [(True, "storey")])
        self.assertEqual(rooms["1"]["z"], 1, "the room stands on its storey, off the land")


if __name__ == "__main__":
    unittest.main()
