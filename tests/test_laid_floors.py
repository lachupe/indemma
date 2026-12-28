# guards: bake/room_rules/room_facts/floor.py
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.room_rules.room_facts.floor import Floors  # noqa: E402


class Catalogue:
    def __init__(self, rooms):
        self.rooms = rooms

    def field(self, rid, key, default=""):
        return self.rooms[rid]["fields"].get(key, default)

    def deathtrap(self, rid):
        return False

    def undrawn(self, rid):
        return False


class Overlay:
    def __init__(self, entries):
        self.entries = entries

    def rooms(self):
        return self.entries


class Layout:
    WORLD = "world"

    def __init__(self, spaces):
        self.spaces = {"space:%d" % k: spec for k, spec in enumerate(spaces)}

    def space_of(self, rid):
        for space, spec in self.spaces.items():
            if rid in spec["rooms"]:
                return space
        return self.WORLD

    def family_of(self, space):
        return self.spaces[space]["family"]

    def space_rooms(self, space):
        return self.spaces[space]["rooms"]


def room(spec):
    return {"name": spec["name"], "fields": {"terrain": spec["terrain"], "description": "", "sundeath": ""},
            "exits": {side: {"outgoing": [to]} for side, to in spec["exits"].items()}}


FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "laid_floors.json")


class LaidFloors(unittest.TestCase):
    def test_the_fixture_cases(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            cases = json.load(handle)["cases"]
        for case in cases:
            rooms = {spec["id"]: room(spec) for spec in case["rooms"]}
            floors = Floors(Catalogue(rooms), Overlay(case["overlay"]), Layout(case["spaces"]))
            for rid, expect in case["expect"].items():
                natural = floors.natural_terrain(rid)
                label = "%s: room %s" % (case["name"], rid)
                if expect["natural"] == "*":
                    self.assertTrue(natural, label)
                else:
                    self.assertEqual(natural, expect["natural"], label)
                if "terrain" in expect:
                    self.assertEqual(floors.terrain_of(rid), expect["terrain"], label)


class CityInAWood(unittest.TestCase):
    def floors(self, woods, name="By the Fountain"):
        rows = [("1", "CITY", name), ("2", "CITY", "The Green"), ("3", "CITY", "The Green")] + [(str(10 + i), "FOREST", "Trees") for i in range(woods)]
        rooms = {rid: room({"name": name, "terrain": terrain, "exits": {}}) for rid, terrain, name in rows}
        return Floors(Catalogue(rooms), Overlay({}), Layout([{"family": "town", "rooms": list(rooms)}]))

    def test_its_rooms_on_the_ground_are_lawn(self):
        floors = self.floors(4)
        self.assertEqual((floors.terrain_of("1"), floors.water_terrain("1"), floors.natural_terrain("1")), ("FIELD", "FIELD", "FIELD"))

    def test_a_town_with_a_few_trees_keeps_its_streets(self):
        floors = self.floors(3)
        self.assertEqual((floors.terrain_of("1"), floors.water_terrain("1"), floors.natural_terrain("1")), ("CITY", "CITY", ""))

    def test_its_gate_bridge_and_platforms_stay_built_and_its_wall_is_turf(self):
        for name in ("The Gates", "A Graceful Bridge", "On a High Platform"):
            self.assertEqual(self.floors(4, name).terrain_of("1"), "CITY", name)
        self.assertEqual(self.floors(4, "Wall above the Gates").terrain_of("1"), "FIELD")


if __name__ == "__main__":
    unittest.main()
