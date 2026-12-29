import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.room_rules.room_facts import sky  # noqa: E402

TOP = "You stand on top of the tower. A low parapet runs about you and the wind is strong."
ROOFED_BY_HAND = {"sky": "roofed", "environment": "outdoor"}


class Catalogue:
    def __init__(self, description, above=(), name="The Tower"):
        here = {"name": name, "terrain": "INDOORS", "description": description, "contents": "", "sundeath": "NO_SUNDEATH",
                "exits": {"up": list(above)} if above else {}}
        self.rooms = {"1": here, "2": {"name": "Above", "terrain": "INDOORS", "description": "", "contents": "", "exits": {}}}

    def field(self, rid, name, default=""):
        return self.rooms[rid].get(name, default)

    def name(self, rid):
        return self.rooms[rid]["name"]

    def targets(self, rid, direction):
        return self.rooms[rid]["exits"].get(direction, [])

    def deathtrap(self, _rid):
        return False


class Overlay:
    def __init__(self, patch):
        self.data = {"rooms": {"1": patch}, "regions": {}, "areas": {}, "terrain": {}}

    def rooms(self):
        return self.data["rooms"]


class Layout:
    def beside_stamp(self):
        return ()

    def beside(self, _rid, _side):
        return []


def read(description, patch=None, **room):
    rule = sky.Sky(Catalogue(description, **room), Overlay(patch or {}), Layout())
    return rule.sky("1"), rule.look_sky("1"), rule.indoor("1")


OPEN = ("open", "open", False)
ROOFED = ("roofed", "roofed", True)


class OpenTowerTops(unittest.TestCase):
    def test_words_of_a_tower_top_open_the_sky(self):
        for said in (TOP,
                     "Atop the old watch tower you can see for many miles.",
                     "The top of this tower appears to have fallen away.",
                     "This is the highest accessible point in the tower.",
                     "You are on the roof of the keep.",
                     "A wall with embrasures circles this place.",
                     "You are protected by low, broken battlements.",
                     "This platform is not enclosed, and lies under the open sky."):
            self.assertEqual(read(said), OPEN, said)

    def test_a_tower_that_is_only_spoken_of_stays_roofed(self):
        for said in ("A stair winds up towards the top of the tower.",
                     "From here the guards once reached the battlements.",
                     "A tall tower of grey stone."):
            self.assertEqual(read(said), ROOFED, said)

    def test_a_word_of_something_overhead_keeps_the_roof(self):
        for more in ("The ceiling is low.", "This chamber is bare.", "A narrow window looks out.", "The room is dim.",
                     "The roof above has held.", "Parts of the roof have fallen in.", "It is covered by a slate roof.",
                     "It has a vaulted roof.", "The space is enclosed."):
            self.assertEqual(read(TOP + " " + more), ROOFED, more)

    def test_a_top_that_is_dark_even_by_day_keeps_the_roof(self):
        for more in ("A force cloaks it in darkness, even in the full light of day.", "It lies dark even at noon."):
            self.assertEqual(read(TOP + " " + more), ROOFED, more)

    def test_a_tower_room_with_a_room_above_stays_roofed(self):
        self.assertEqual(read(TOP, above=["2"]), ROOFED)

    def test_a_roofed_chamber_in_a_tower_stays_roofed(self):
        self.assertEqual(read("A round chamber just below the top of the tower.", name="Tower Chamber"), ROOFED)

    def test_a_statement_of_roofed_and_outdoor_yields_to_an_open_top(self):
        self.assertEqual(read(TOP, ROOFED_BY_HAND), ("open", "open", False))

    def test_a_statement_of_roofed_alone_stands(self):
        self.assertEqual(read(TOP, {"sky": "roofed"})[:2], ("roofed", "roofed"))
        self.assertEqual(read("A bare floor.", ROOFED_BY_HAND)[:2], ("roofed", "roofed"))


if __name__ == "__main__":
    unittest.main()
