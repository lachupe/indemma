# guards: bake/room_rules/room_facts/floor.py
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.room_rules.room_facts.floor import Floors  # noqa: E402


class Catalogue:
    def __init__(self, rooms):
        self.rooms = rooms

    def field(self, rid, key, default=""):
        return self.rooms[rid]["fields"].get(key, default)

    def deathtrap(self, rid):
        return False


class Overlay:
    def __init__(self, entries):
        self.entries = entries

    def rooms(self):
        return self.entries


class Layout:
    WORLD = "world"

    def space_of(self, rid):
        return "space:cave"

    def family_of(self, space):
        return "cave"

    def space_rooms(self, space):
        return ["1", "2"]


def room(name, terrain, exits):
    return {"name": name, "fields": {"terrain": terrain, "description": "", "sundeath": ""},
            "exits": {side: {"outgoing": [to]} for side, to in exits.items()}}


def rooms():
    return {"1": room("By the Dark Altar", "INDOORS", {"south": "2"}), "2": room("Dark Hallway", "INDOORS", {"north": "1"})}


class LaidFloors(unittest.TestCase):
    def test_the_guess_without_a_look_is_the_land(self):
        floors = Floors(Catalogue(rooms()), Overlay({}), Layout())
        self.assertTrue(floors.natural_terrain("1"))

    def test_a_named_floor_look_is_a_laid_floor(self):
        overlay = Overlay({"1": {"materials": {"floor_look": "temple"}}, "2": {"materials": {"roof": "stone"}}})
        floors = Floors(Catalogue(rooms()), overlay, Layout())
        for rid, entry in overlay.rooms().items():
            if entry["materials"].get("floor_look"):
                self.assertEqual(floors.natural_terrain(rid), "")
                self.assertEqual(floors.terrain_of(rid), "INDOORS")
        self.assertTrue(floors.natural_terrain("2"))


if __name__ == "__main__":
    unittest.main()
