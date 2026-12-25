"""A way up or down between two rooms of water is a fall of one step (FIX.379: the dam 11251 over 11252 stood at one height, the water's level
holding both floors), on made-up rooms:
  - water_falls.updown_falls(): the upper room the top, the lower the foot, the step the story asks of the way (3.6: a storey less its give,
    for rooms of the open side by side) as the drop; a pair the readings or facts name keeps its own drop, either way round;
  - no fall for a dive (a room UNDERWATER), a marsh, nor a room of land over a room of water;
  - water_falls.bake_water_falls() lists them with the hand's;
  - hand.water_floors() raises no floor: the water stage, run again on the floors it made, finds the same levels (a fall's top is raised once);
    story.story_finish() reads a top at its reach's level (`levels`), so that the top over the foot reads the whole drop (heights.json `falls`
    and `unmet`);
  - water_falls.back_water_up(): the water above a fall's top backs up to the top's level, by touching cells or by a way (exit_feeds()), never
    over the lowest land beside it (`banks`), never to the foot's side, no floor moved (the pool behind the dam stood 3 under the dam);
  - water_bake.room_reaches(): without the fall the two rooms at one floor are one reach (the bug); with it two, the foot's level its drop under
    the top's, and the water downstream let down with it.

    python3 -m unittest tests.test_water_held_updown
"""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.land import hand, story, water_falls  # noqa: E402
from bake.water import water_bake  # noqa: E402


def room(x, y, name, exits=(), terrain="WATER"):
    return {"x": x, "y": y, "z": 0, "name": name, "desc": "", "terrain": terrain, "exits": list(exits)}


def dam(foot_terrain="WATER", foot_name="Below the Dam", top_terrain="SHALLOW"):
    """A river running east: 1 and 2 above the dam, the dam 3 (down to 4), 4 below it, 5 further down; 6, a lone room north of 3."""
    return {"1": room(0, 0, "The River", [("east", ["2"], [])]),
            "2": room(1, 0, "The River", [("west", ["1"], []), ("east", ["3"], [])]),
            "3": room(2, 0, "On Top of a Dam", [("west", ["2"], []), ("down", ["4"], [])], top_terrain),
            "4": room(3, 0, foot_name, [("up", ["3"], []), ("east", ["5"], [])], foot_terrain),
            "5": room(4, 0, "The River", [("west", ["4"], [])])}


def water_rooms(rooms):
    return {i: {"rect": (r["x"], r["y"], 1.0, 1.0), "cx": r["x"] + 0.5, "cy": r["y"] + 0.5, "name": r["name"], "terrain": r["terrain"],
                "exits": r["exits"]} for i, r in rooms.items()}


LINKS = [("1", "2"), ("2", "3"), ("3", "4"), ("4", "5")]
FLOORS = {"1": 1.0, "2": 0.9, "3": 0.8, "4": 0.8, "5": 0.7}      # all within SAME_LEVEL: one reach unless a fall parts them


def tops_and_feet(falls):
    return [(f["top"], f["foot"]) for f in falls]


class Derived(unittest.TestCase):
    def test_a_way_down_between_two_rooms_of_water_is_a_fall_of_a_step(self):
        falls = water_falls.updown_falls(dam(), [])
        self.assertEqual(tops_and_feet(falls), [("3", "4")])
        self.assertAlmostEqual(falls[0]["drop"], 3.6)
        self.assertEqual(falls[0]["side"], "east")

    def test_the_way_up_from_the_foot_names_the_same_fall(self):
        rooms = dam()
        rooms["3"]["exits"] = [("west", ["2"], [])]
        self.assertEqual(tops_and_feet(water_falls.updown_falls(rooms, [])), [("3", "4")])

    def test_a_named_pair_keeps_its_own_drop(self):
        for named in ({"top": "3", "foot": "4", "drop": 8.0}, {"top": "4", "foot": "3", "drop": 8.0}):
            self.assertEqual(water_falls.updown_falls(dam(), [named]), [])

    def test_a_stream_down_a_slope_is_no_fall(self):
        rooms = dam(foot_name="The Naragul")
        rooms["3"]["name"] = "The Naragul"
        rooms["3"]["desc"] = "It begins very slow and narrow and picks up speed southwards."
        self.assertEqual(water_falls.updown_falls(rooms, []), [])
        rooms["4"]["desc"] = "The water drops over a ledge."
        self.assertEqual(tops_and_feet(water_falls.updown_falls(rooms, [])), [("3", "4")])

    def test_a_dive_is_no_fall(self):
        self.assertEqual(water_falls.updown_falls(dam(foot_terrain="UNDERWATER"), []), [])

    def test_a_marsh_is_no_fall(self):
        self.assertEqual(water_falls.updown_falls(dam(foot_name="Midgewater Marshes", foot_terrain="SHALLOW"), []), [])

    def test_land_over_water_is_no_fall(self):
        self.assertEqual(water_falls.updown_falls(dam(top_terrain="HILLS"), []), [])

    def test_the_bake_lists_them_with_the_hands(self):
        self.assertEqual(tops_and_feet(water_falls.bake_water_falls(dam(), {})), [("3", "4")])


class Reaches(unittest.TestCase):
    def reaches(self, falls):
        rooms = dam()
        pairs, drops = water_falls.fall_pairs(falls, rooms)
        return water_bake.room_reaches(water_rooms(rooms), dict(FLOORS), LINKS, set(), pairs, drops=drops)

    def test_without_the_fall_the_water_holds_both_floors(self):
        reaches, reach_of = self.reaches([])
        self.assertEqual(reach_of["3"], reach_of["4"])

    def test_with_it_the_foot_stands_a_step_under_the_top(self):
        reaches, reach_of = self.reaches(water_falls.updown_falls(dam(), []))
        self.assertNotEqual(reach_of["3"], reach_of["4"])
        top, foot = reaches[reach_of["3"]]["level"], reaches[reach_of["4"]]["level"]
        self.assertAlmostEqual(top - foot, 3.6, places=1)
        self.assertLessEqual(reaches[reach_of["5"]]["level"], foot + 1e-6)


POOL = {"1": -2.0, "2": -1.0, "3": 0.8, "4": 0.8, "5": 0.7}


class BackWater(unittest.TestCase):
    """The river above the dam: 1 and 2 stand low (their floors parted from the dam's, so three reaches above the fall), 3 the dam, 4 and 5
    below it."""
    def levels(self, links=LINKS, banks=None, held=None, floors=None):
        rooms = dam()
        falls = water_falls.updown_falls(rooms, [])
        pairs, drops = water_falls.fall_pairs(falls, rooms)
        reaches, reach_of = water_bake.room_reaches(water_rooms(rooms), dict(floors or POOL), links, set(), pairs, banks, drops=drops, held=held)
        return {i: reaches[k]["level"] for i, k in reach_of.items()}

    def test_the_pool_above_the_top_stands_at_its_level(self):
        levels = self.levels()
        self.assertAlmostEqual(levels["2"], levels["3"], places=2)
        self.assertAlmostEqual(levels["1"], levels["3"], places=2)

    def test_the_foot_is_still_a_step_under_the_top(self):
        levels = self.levels()
        self.assertAlmostEqual(levels["3"] - levels["4"], 3.6, places=1)
        self.assertLessEqual(levels["5"], levels["4"] + 1e-6)

    def test_rooms_a_way_apart_are_backed_up_too(self):
        levels = self.levels(links=[("2", "3"), ("3", "4"), ("4", "5")])
        self.assertAlmostEqual(levels["1"], levels["3"], places=2)

    def test_the_water_never_stands_over_the_land_beside_it(self):
        levels = self.levels(banks={"1": -0.3})
        self.assertLessEqual(levels["1"], -0.4 + 1e-6)
        self.assertAlmostEqual(levels["2"], levels["1"], places=2)
        self.assertGreater(levels["2"], POOL["2"] + 0.5)

    def test_a_reach_holding_a_hands_floor_stays(self):
        levels = self.levels(held={"2"})
        self.assertAlmostEqual(levels["2"], POOL["2"], places=2)


class BackWaterGate(unittest.TestCase):
    def raised(self, level):
        reaches = [{"level": 1.0, "rooms": ["1"]}, {"level": level, "rooms": ["2"]}, {"level": -9.0, "rooms": ["3"]}]
        nbrs = {0: {1, 2}, 1: {0}, 2: {0}}
        water_falls.back_water_up(0, 2, nbrs, reaches, set(), 1.0, {})
        return reaches[1]["level"], reaches[2]["level"]

    def test_water_within_the_same_level_of_the_top_stays(self):
        self.assertEqual(self.raised(1.0 - water_falls.SAME_LEVEL + 0.05)[0], 1.0 - water_falls.SAME_LEVEL + 0.05)

    def test_water_lower_than_that_is_raised(self):
        self.assertEqual(self.raised(1.0 - water_falls.SAME_LEVEL - 0.05)[0], 1.0)

    def test_the_foots_reach_is_never_raised(self):
        self.assertEqual(self.raised(0.0)[1], -9.0)


class Tail(unittest.TestCase):
    """A river's last room stands over the water before it (11275 under the Greyflood's rapids): beyond a let-down reach it is let down too, the
    river never rises there; a higher room with water of its own beyond it (a tributary) stays."""

    def levels(self, branch):
        rooms = dam()
        rooms["6"] = room(4, 1, "The River's End", [("south", ["5"], [])])
        floors = dict(FLOORS, **{"6": 1.5})
        links = LINKS + [("5", "6")]
        if branch:
            rooms["7"] = room(4, 2, "A Higher Brook", [("south", ["6"], [])])
            floors["7"] = 3.0
            links = links + [("6", "7")]
        falls = water_falls.updown_falls(rooms, [])
        pairs, drops = water_falls.fall_pairs(falls, rooms)
        reaches, reach_of = water_bake.room_reaches(water_rooms(rooms), floors, links, set(), pairs, drops=drops)
        return {i: reaches[k]["level"] for i, k in reach_of.items()}

    def test_the_end_of_the_river_is_let_down(self):
        levels = self.levels(False)
        self.assertLessEqual(levels["6"], levels["4"] + 1e-6)

    def test_a_higher_reach_with_water_beyond_it_stays(self):
        levels = self.levels(True)
        self.assertGreater(levels["6"], levels["4"] + 1.0)


class ReadBack(unittest.TestCase):
    def passes(self):
        rooms = dam()
        specs = [{"id": i, "rect": (r["x"], r["y"], 1.0, 1.0), "f": FLOORS[i]} for i, r in rooms.items()]
        falls = water_falls.updown_falls(rooms, [])
        levels = {}
        hand.water_floors(specs, rooms, {}, {}, set(), {}, falls, reach_levels=levels)
        floors = {spec["id"]: spec["f"] for spec in specs}
        pairs, drops = water_falls.fall_pairs(falls, rooms)
        again, reach_of = water_bake.room_reaches(water_rooms(rooms), floors, LINKS, set(), pairs, drops=drops)
        return levels, floors, {i: again[k]["level"] for i, k in reach_of.items()}

    def test_the_water_stage_finds_the_same_levels_on_the_floors_it_made(self):
        levels, floors, again = self.passes()
        for i, level in levels.items():
            self.assertAlmostEqual(again[i], level, places=2)

    def test_no_floor_of_water_is_raised(self):
        levels, floors, again = self.passes()
        for i, floor in floors.items():
            self.assertLessEqual(floor, FLOORS[i] + 1e-6)

    def test_the_story_reads_the_top_at_its_reach_level(self):
        rooms = dam()
        falls = water_falls.updown_falls(rooms, [])
        levels, floors, _ = self.passes()
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w") as handle:
                json.dump({"statements": []}, handle)
            tale = story.story_begin(rooms, set(rooms), set(), hand_path=path, decided={"storeys": {}}, water_falls=[(f["top"], f["foot"], f["drop"], f["basis"]) for f in falls])
            fine_rooms = {i: {"floor": f} for i, f in floors.items()}
            done = story.story_finish(tale, rooms, np.zeros((4, 4), np.float32), fine_rooms, {"west": 0, "north": 4, "east": 4, "south": 0}, None, levels)
        self.assertAlmostEqual(done["floors"]["3"], levels["3"], places=2)
        row = next(r for r in story.story_fall_rows(tale["water_falls"], done["floors"]) if r["top"] == "3")
        self.assertAlmostEqual(row["got"], levels["3"] - floors["4"], places=2)
        self.assertGreaterEqual(row["got"], 3.6 - 0.05)


if __name__ == "__main__":
    unittest.main()
