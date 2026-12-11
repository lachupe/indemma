"""A hand statement naming a river under a deck is held, not refused (MAPEDIT.1312: HS.771/772 named Mountain River 8552 under A Creaking
Bridge 8537 and were refused as "not on the land of the world frame", so the water fell east from 8553 into 8552 against the user's chain).
Rules on made-up rooms, no map: story_begin() hands such a statement to the keeper (bake/land/hand.py keep_statements()), which holds it after the
settle; a statement naming any other room off the land stays refused, and verify names every refused statement.

    python3 -m unittest tests.test_river_under_statements
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.land import story  # noqa: E402
from bake.land.hand import keep_statements  # noqa: E402
from bake.tools.verify import refused_statements  # noqa: E402


def room(x, y, z, name, terrain, exits=()):
    return {"x": x, "y": y, "z": z, "name": name, "desc": "", "terrain": terrain, "exits": list(exits)}


def statement(sid, upper, lower, by):
    return {"id": sid, "kind": "above", "rooms": [upper, lower], "by_at_least": by, "reason": "the river falls west",
            "author": "the user", "made": "2026-11-28"}


class RiverUnderADeck(unittest.TestCase):
    """8552's shape: the river in its bridge's cell, a storey under it, the next river rooms west on the land."""

    def rooms(self):
        return {
            "8536": room(0, -1, 0, "Pebbled Path", "MOUNTAINS", [("north", ["8537"], [])]),
            "8537": room(0, 0, 0, "A Creaking Bridge", "MOUNTAINS", [("south", ["8536"], []), ("down", ["8552"], [])]),
            "8552": room(0, 0, -1, "Mountain River", "WATER", [("up", ["8537"], []), ("west", ["8553"], [])]),
            "8553": room(-1, 0, 0, "Mountain Stream", "WATER", [("east", ["8552"], []), ("west", ["8554"], [])]),
            "8554": room(-2, 0, 0, "Mountain Stream", "WATER", [("east", ["8553"], [])]),
            "8600": room(5, 5, -1, "A Cellar", "INDOORS", [("up", ["8601"], [])]),
            "8601": room(5, 5, 0, "A Yard", "FIELD", [("down", ["8600"], [])]),
        }

    def begin(self, rows, under=("8552",)):
        rooms = self.rooms()
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w") as handle:
                json.dump({"statements": rows}, handle)
            return story.story_begin(rooms, set(rooms), set(), hand_path=path, under_rivers=set(under))

    def test_the_chain_is_held_and_the_water_falls_west(self):
        rows = [statement("HS.771", "8537", "8552", 3.0), statement("HS.772", "8552", "8553", 0.5), statement("HS.773", "8553", "8554", 0.5)]
        begun = self.begin(rows)
        verdict = {row["id"]: (row["held"], row["why"]) for row in begun["statements"]}
        self.assertNotIn("8552", begun["land"], "the river under the deck stands off the land")
        self.assertEqual(verdict["HS.771"], (True, story.RIVER_UNDER_KEPT))
        self.assertEqual(verdict["HS.772"], (True, story.RIVER_UNDER_KEPT))
        self.assertEqual({e[3] for e in begun["statement_edges"]}, {"HS.771", "HS.772", "HS.773"}, "all three go to the keeper")
        # The settle stands the river RIVER_DIP under its ends' water (8552 under 8553: the trial's 46.625 under 48.875); the keeper holds the chain.
        specs = [{"id": "8552", "f": 46.625}, {"id": "8553", "f": 48.875}, {"id": "8554", "f": 48.375}]
        keep_statements(specs, {"8537": {"floor": 76.25}}, begun["statement_edges"], begun["unions"])
        f = {spec["id"]: spec["f"] for spec in specs}
        self.assertGreaterEqual(f["8552"] - f["8553"], 0.5 - 1e-3, "the water falls west from the river under the deck")
        self.assertGreaterEqual(f["8553"] - f["8554"], 0.5 - 1e-3)
        self.assertGreaterEqual(76.25 - f["8552"], 3.0, "the deck stays over the water")

    def test_another_room_off_the_land_stays_refused(self):
        begun = self.begin([statement("HS.9", "8601", "8600", 1.0)])
        row = begun["statements"][0]
        self.assertEqual((row["held"], row["why"]), (False, "not on the land of the world frame"))
        self.assertEqual(begun["statement_edges"], [])

    def test_verify_names_every_refused_statement(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "heights.json"), "w") as handle:
                json.dump({"statements": [{"id": "HS.9", "kind": "above", "rooms": ["8601", "8600"], "held": False,
                                           "why": "not on the land of the world frame"},
                                          {"id": "HS.772", "kind": "above", "rooms": ["8552", "8553"], "held": True, "why": story.RIVER_UNDER_KEPT}]},
                          handle)
            lines = refused_statements(folder)
        self.assertEqual(lines, ["refused: HS.9 above 8601,8600: not on the land of the world frame"])


if __name__ == "__main__":
    unittest.main()
