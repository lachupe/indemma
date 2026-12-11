"""The two rules that keep a room's number from the room graph off land solved apart from it, and the check that keeps the class
from coming back (FIX.266, FIX.267; MAPEDIT.91 8343 Animal Pen, MAPEDIT.92 7658 A Washed-out Trail), on made-up rooms:

  - natural_places(): the client's table (PlaceFloor, through bake/steps/bake_facts.gd `natural`), no copy of the rule in the bake
    (BAKE.5; the rule's own checks are tests/place_floor_smoke.gd);
  - water_bodies() and real_fall(): a step between two reaches of water no exit joins is a fall, one down a river's course is not;
  - held_over_drops: a floor plate a cell's width over the land beside it fails, a room of water ramped under its level by another
    body's water fails, the same water parted by a real fall passes.

    python3 -m unittest tests.test_held_over_drops
"""
import json
import os
import re
import sys
import tempfile
import unittest
import zlib

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "bake"))
from bake import held_over_drops as hod  # noqa: E402
from bake.land.fine import attach_natural, natural_places  # noqa: E402
from bake.surface.surface_io import water_bodies  # noqa: E402


def room(name, terrain, exits, sky=None):
    r = {"name": name, "terrain": terrain, "exits": exits, "x": 0, "y": 0, "z": 0}
    if sky:
        r["sky"] = sky
    return r


class NaturalPlaces(unittest.TestCase):
    def test_the_bake_reads_the_clients_table(self):
        rooms = {"1": room("Animal Pen", "INDOORS", []), "2": room("Hills", "HILLS", []), "7658": room("A Washed-out Trail", "SHALLOW", [])}
        with tempfile.TemporaryDirectory() as folder:
            settle = os.path.join(folder, "settle_input.json")
            with open(settle, "w") as handle:
                json.dump({"natural": {"1": "HILLS", "7658": "FIELD", "999": "FIELD"}}, handle)
            self.assertEqual(attach_natural(rooms, settle), 2, "a room the map lacks is left")
        self.assertEqual(natural_places(rooms), {"1": "HILLS", "7658": "FIELD"})
        self.assertEqual(attach_natural({}, None), 0)

    def test_no_copy_of_the_rule(self):
        text = open(os.path.join(ROOT, "bake", "land", "fine.py")).read()
        self.assertIsNone(re.search(r"PLACE_BUILT|PLACE_RAISED|SKY_LAYERS|WATER_BELOW|def way_over_water|def stated_skies", text))


class Falls(unittest.TestCase):
    def test_a_room_of_water_no_exit_joins_is_its_own_body(self):
        rooms = {"7657": room("Trail", "FIELD", [("west", ["7658"], [])]),
                 "7658": room("A Washed-out Trail", "SHALLOW", [("east", ["7657"], [])]),
                 "7713": room("River", "WATER", [("north", ["7715"], [])]),
                 "7715": room("River", "WATER", [("north", ["7716"], [])]),
                 "7716": room("River", "RAPIDS", [])}
        bodies = water_bodies(rooms, {})
        self.assertEqual(bodies["7658"], "7658")
        self.assertEqual({bodies[i] for i in ("7713", "7715", "7716")}, {"7713"})
        from bake.water import water_bake
        recs = {i: {"name": r["name"], "water_body": bodies.get(i)} for i, r in rooms.items()}
        self.assertTrue(water_bake.real_fall(["7658"], ["7713"], recs))
        self.assertFalse(water_bake.real_fall(["7716"], ["7715"], recs))
        recs["7716"]["name"] = "Waterfall"
        self.assertTrue(water_bake.real_fall(["7716"], ["7715"], recs))
        self.assertTrue(water_bake.real_fall(["7715"], ["7713"], recs, {frozenset(("7715", "7713"))}))
        self.assertFalse(water_bake.real_fall([], ["7713"], recs))       # a hand course's reach: no rooms, no body


class Check(unittest.TestCase):
    def test_a_floor_plate_on_a_column_fails(self):
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        fine = np.zeros((32, 32), np.float16)
        plates = {"1": {"kind": "floor", "f": 18.0, "c": [1.5, 1.5], "part": [16.0, 16.0]},
                  "2": {"kind": "floor", "f": 6.0, "c": [1.5, 1.5], "part": [16.0, 16.0]},
                  "3": {"kind": "blob", "f": 30.0, "c": [1.5, 1.5]}}
        rows = hod.plates_over_drops(fine, box, plates)
        self.assertEqual([r["room"] for r in rows], ["1", "2"])
        self.assertEqual([r["room"] for r in rows if r["deepest"] >= hod.PLATE_FAIL], ["1"])

    def test_a_cave_floor_in_a_mountains_face_is_listed_not_failed(self):
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        fine = np.zeros((32, 32), np.float16)
        plates = {"1": {"kind": "floor", "f": 20.0, "c": [1.5, 1.5], "part": [16.0, 16.0], "class": "rock"},
                  "2": {"kind": "floor", "f": 20.0, "c": [1.5, 1.5], "part": [16.0, 16.0], "class": "city"}}
        rows = hod.plates_over_drops(fine, box, plates)
        self.assertEqual(sorted(r["room"] for r in rows), ["1", "2"])
        self.assertEqual([r["room"] for r in hod.failing_plates(rows)], ["2"])

    def world(self, folder, named, bodies):
        """A strip of 24 water points: the river (reach 2, level 2) west, a room of water (reach 1, level 10, room 1) east, one step."""
        box = {"west": 0, "east": 2, "south": 0, "north": 0}
        runs = np.array([[4, 0, 12, 2], [4, 12, 12, 1]], "<i4")
        open(os.path.join(folder, "water.bin"), "wb").write(zlib.compress(runs.tobytes()))
        doc = {"reaches": [{"id": 1, "level": 10.0, "rooms": ["1"]}, {"id": 2, "level": 2.0, "rooms": ["2"]}],
               # not named: along the channel (`across` false), so that it ramps (a step across its way 3 or more high is a fall named or
               # not: WaterSheet.FALL_CURTAIN, MAPEDIT.108)
               "steps": [{"upper": 1, "lower": 2, "drop": 8.0, "named": named, "across": named}], "rooms": {"1": 1, "2": 2}}
        if bodies:
            doc["bodies"] = bodies
        json.dump(doc, open(os.path.join(folder, "water.json"), "w"))
        # room 1's middle at fine point (15, 4): 3 points east of the step
        plates = {"1": {"f": 10.0, "water": 10.0, "c": [(15 + 0.5) / 8 - 0.5, 0.5 - (4 + 0.5) / 8]},
                  "2": {"f": 2.0, "water": 2.0, "c": [(4 + 0.5) / 8 - 0.5, 0.5 - (4 + 0.5) / 8]}}
        json.dump({"box": box}, open(os.path.join(folder, "world.json"), "w"))
        json.dump({"plates": plates}, open(os.path.join(folder, "surface.json"), "w"))
        return box, plates

    def test_a_room_ramped_into_another_bodys_water_fails(self):
        with tempfile.TemporaryDirectory() as folder:
            box, plates = self.world(folder, False, {"1": "1", "2": "2"})
            rows = hod.waters_under_their_level(folder, box, plates)
            self.assertEqual([r["room"] for r in rows], ["1"])
            self.assertTrue(rows[0]["other_body"] and rows[0]["under"] >= hod.SHEET_FAIL, rows)
            box, plates = self.world(folder, False, {"1": "2", "2": "2"})        # one river's flume: a rapid, listed only
            rows = hod.waters_under_their_level(folder, box, plates)
            self.assertFalse(rows[0]["other_body"])
            box, plates = self.world(folder, True, {"1": "1", "2": "2"})         # the step a fall (FIX.267): the room at its level
            self.assertEqual(hod.waters_under_their_level(folder, box, plates), [])


if __name__ == "__main__":
    unittest.main()
