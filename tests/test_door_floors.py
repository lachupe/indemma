"""A door's floor is the floor the game stands its room at (bake/edges/door_sites.py game_floors(), GroundHeight.baked_floor()): a dock's or a pier's
deck where water.json `decks` gives one, else heights.json's. The doors' hold (tools/planes_join.py) and the release's check (bake/tools/verify.py)
both read it: 8557 E's hut was laid at its deck (47.91, building_fronts.deck_plate()) and read 1.07 under heights.json's 48.97. Rules over
synthetic records.

    python3 -m unittest tests.test_door_floors
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.edges import door_sites  # noqa: E402


class GameFloors(unittest.TestCase):

    def test_a_dock_stands_at_its_deck_any_other_room_at_its_floor(self):
        rooms = {"1": {"floor": 48.97, "core": [0, 1, 0, 1]}, "2": {"floor": 5.0}, "3": {"storey": 1}}
        got = door_sites.game_floors(rooms, {"1": 47.9, "9": 3.0, "3": 2.0})
        self.assertEqual((got["1"]["floor"], got["1"]["core"], got["2"]["floor"]), (47.9, [0, 1, 0, 1], 5.0))
        self.assertNotIn("9", got)
        self.assertNotIn("floor", got["3"])                  # no floor to stand at: left as it is
        self.assertEqual(rooms["1"]["floor"], 48.97)         # pure
        self.assertIs(door_sites.game_floors(rooms, None), rooms)


if __name__ == "__main__":
    unittest.main()
