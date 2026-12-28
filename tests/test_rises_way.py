# tier: fast
"""Which way a rise of a reading goes (FIX.2150, bake/side_plan/side_facts.py): a side fact made from a `rises` row, on its own
side or on the whole room's sides, takes the sides reading's sense for that side where it has one, and the row's grade where it
has none. Rules over made rooms.

    python3 -m unittest tests.test_rises_way
"""
import gzip
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import pandora_survey, reading_store, room_reading  # noqa: E402
from bake.shared import keys as room_keys  # noqa: E402
from bake.side_plan import side_facts as sf  # noqa: E402

WALL = "The big wall of carved stones to the north lowers slowly."
AROUND = "The sides of the rock are sheer."


def ways(desc, rises, sides=(), field="way"):
    rooms = {1: {"name": "River", "desc": desc, "terrain": "FIELD", "exs": {}, "xf": {}}}
    readings = {1: {"rises": rises}}
    with tempfile.TemporaryDirectory() as folder:
        statements = os.path.join(folder, "heights_hand.json")
        os.makedirs(os.path.join(folder, "readings", "sides"))
        rows = [{"side": side, "kind": "cliff", "sense": sense, "where": "here"} for side, sense in sides]
        with gzip.open(os.path.join(folder, "readings", "sides", "made.jsonl.gz"), "wt") as handle:
            handle.write(json.dumps({"key": "mume:1", "text_hash": "now", "sides": rows}) + "\n")
        with open(statements, "w") as handle:
            json.dump({"statements": []}, handle)
        with mock.patch.object(pandora_survey, "load_mmapper", return_value=rooms), \
                mock.patch.object(room_keys, "overlay_keys", return_value={1: "mume:1"}), \
                mock.patch.object(reading_store, "load_readings", return_value=readings), \
                mock.patch.object(room_reading, "load", return_value=rooms), \
                mock.patch.object(room_reading, "text_hash", return_value="now"):
            facts, _ = sf.facts_for_map("map", os.path.join(folder, "readings"), os.path.join(folder, "none.json"), statements)
    return {letter: fact[field] for letter, fact in facts.get("1", {}).items()}


class RisesWay(unittest.TestCase):
    def test_the_sides_reading_decides_over_a_rises_grade(self):
        row = [["north", "++", "stated", "wall of carved stones"]]
        self.assertEqual(ways(WALL, row, [("north", "down")]), {"n": "down"})
        self.assertEqual(ways(WALL, row), {"n": "up"})

    def test_a_turned_side_does_not_give_the_grade_as_its_reason(self):
        row = [["north", "++", "stated", "wall of carved stones"]]
        self.assertNotIn("++", ways(WALL, row, [("north", "down")], "height_why")["n"])
        self.assertIn("++", ways(WALL, row, field="height_why")["n"])

    def test_the_sides_reading_decides_each_of_the_whole_rooms_sides(self):
        row = [["up", "++", "stated", "sides of the rock are sheer"]]
        self.assertEqual(ways(AROUND, row, [("east", "down")]), {"n": "up", "e": "down", "s": "up", "w": "up"})


if __name__ == "__main__":
    unittest.main()
