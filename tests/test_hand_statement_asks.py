"""FIX.798 step 5: a hand height statement carries the whole ask, and the bake meets it or lists it.

A `level` names the room that stays (`anchor`; HS.822: the high bank 11923 came DOWN to meet 11897); an `above` may bound the step from over
(`by_at_most`; HS.771 asked 3 and got 25); a `top` stands its room over every room round it (HS.756 held its number while its neighbour passed
it). Rules on made-up rooms and statements, no map.

    python3 -m unittest tests.test_hand_statement_asks
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.land import story
from bake.land import hand
from bake.inputs import hand_layers  # noqa: E402
from bake.shared import hand_layer_files  # noqa: E402


def said(**fields):
    return dict({"reason": "the user asked", "author": "the user", "made": "2026-12-03"}, **fields)


class Asks(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.dir.name, "heights_hand.json")
        self.rooms = {str(i): {"x": i, "y": 0, "z": 0} for i in range(1, 6)}

    def tearDown(self):
        self.dir.cleanup()
        hand_layers._read_at.cache_clear()

    def write(self, *statements):
        with open(self.path, "w", encoding="utf-8") as handle:
            json.dump({"statements": list(statements)}, handle)
        hand_layers._read_at.cache_clear()

    def test_a_level_without_its_anchor_is_listed_not_met_at_the_middle(self):
        self.write(said(id="HS.1", kind="level", rooms=["1", "2"]), said(id="HS.2", kind="level", rooms=["3", "4"], anchor="3"),
                   said(id="HS.3", kind="level", rooms=["1", "5"], anchor="4"))
        valid, refused = story.story_hand(self.path, self.rooms)
        self.assertEqual([e["id"] for e in valid], ["HS.2"])
        self.assertEqual({r["id"]: r["why"] for r in refused}, {"HS.1": "no anchor", "HS.3": "no anchor"})

    def test_the_keeper_brings_a_level_group_to_its_anchor(self):
        specs = [{"id": "1", "f": 2.25, "rect": [0, 0, 1, 1]}, {"id": "2", "f": 1.05, "rect": [1, 0, 1, 1]}]
        rows = hand.keep_statements(specs, {}, [], [["1", "2"]], anchors={"1"})
        self.assertEqual([s["f"] for s in specs], [2.25, 2.25])     # the low bank came up; the high one stayed
        self.assertTrue(all(r["held"] for r in rows))

    def test_an_above_with_a_bound_from_over_comes_down_to_it(self):
        self.write(said(id="HS.4", kind="above", rooms=["1", "2"], by_at_least=1.0, by_at_most=3.0),
                   said(id="HS.5", kind="above", rooms=["1", "3"], by_at_least=4.0, by_at_most=3.0))
        valid, refused = story.story_hand(self.path, self.rooms)
        self.assertEqual(valid[0]["by_at_most"], 3.0)
        self.assertEqual(refused[0]["why"], "malformed")             # a bound under its least
        specs = [{"id": "1", "f": 25.0, "rect": [0, 0, 1, 1]}, {"id": "2", "f": 0.0, "rect": [1, 0, 1, 1]}]
        hand.keep_statements(specs, {}, [("1", "2", 1.0, "HS.4")], [], caps={"HS.4": 3.0})
        self.assertAlmostEqual(specs[0]["f"] - specs[1]["f"], 3.0, places=2)

    def test_a_top_stands_over_every_room_round_it_and_moves_no_neighbour(self):
        self.write(said(id="HS.6", kind="top", rooms=["1"], by_at_least=0.5))
        tops, refused = hand.read_top_statements(self.path, self.rooms)
        self.assertEqual((len(tops), refused), (1, []))
        specs = [{"id": "1", "f": 11.5, "rect": [0, 0, 1, 1]}, {"id": "2", "f": 12.8, "rect": [0, 1, 1, 1]},
                 {"id": "3", "f": 9.0, "rect": [1, 0, 1, 1]}, {"id": "4", "f": 40.0, "rect": [5, 5, 1, 1]}]
        rows = hand.top_floors(specs, tops)
        self.assertGreaterEqual(specs[0]["f"], 13.3)
        self.assertEqual([s["f"] for s in specs[1:]], [12.8, 9.0, 40.0])
        self.assertEqual((rows[0]["held"], rows[0]["neighbours"]), (True, ["2", "3"]))

    def test_a_top_on_an_at_floor_that_is_short_is_listed(self):
        self.write(said(id="HS.7", kind="top", rooms=["1"], by_at_least=0.5))
        tops, _ = hand.read_top_statements(self.path, self.rooms)
        specs = [{"id": "1", "f": 11.5, "rect": [0, 0, 1, 1]}, {"id": "2", "f": 12.8, "rect": [0, 1, 1, 1]}]
        rows = hand.top_floors(specs, tops, pinned={"1"})
        self.assertEqual((rows[0]["held"], specs[0]["f"]), (False, 11.5))


class ShippedStatements(unittest.TestCase):
    def test_every_shipped_level_names_its_anchor(self):
        with open(hand_layer_files.path_of("heights"), encoding="utf-8") as handle:
            rows = json.load(handle)["statements"]
        self.assertEqual([r["id"] for r in rows if r.get("kind") == "level" and r.get("anchor") not in r.get("rooms", [])], [])


if __name__ == "__main__":
    unittest.main()
