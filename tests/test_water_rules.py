"""BAKE.11: the water's rules shared by the first solve and an area's solve (bake/land/water_rules.py), on made-up rooms."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.land import water_rules  # noqa: E402
COMPASS_STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
from bake.land.knowledge import LAYER_DEFAULTS  # noqa: E402
from bake.land.room_heights import room_heights  # noqa: E402

SIZE = 8
SETTINGS = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
            "water_below": 0.6, "water_drop": 8.0}


def at(x, y):
    return str(100 + y * SIZE + x)


def river_map(spring_high=True):
    """8 by 8 rooms of field on a slope, a river along row 2 flowing east, the river's bed higher than its banks in the heightmap."""
    rooms = {}
    for y in range(SIZE):
        for x in range(SIZE):
            exits = []
            for direction, (dx, dy) in COMPASS_STEP.items():
                if 0 <= x + dx < SIZE and 0 <= y + dy < SIZE:
                    exits.append((direction, [at(x + dx, y + dy)], ["FLOW"] if y == 2 and direction == "east" else []))
            rooms[at(x, y)] = {"name": "River" if y == 2 else "Field", "server": "", "terrain": "WATER" if y == 2 else "FIELD",
                               "x": x, "y": y, "z": 0, "area": "", "exits": exits, "desc": ""}
    # a ridge across the river: its prior rises downstream, which the river must not
    prior_of = lambda x, y: 10.0 - 0.3 * x + 0.2 * y + (3.0 if y == 2 and 3 <= x <= 4 else 0.0)
    return rooms, prior_of


class OneRiver(unittest.TestCase):
    def test_the_global_and_the_area_solve_end_at_the_same_river(self):
        rooms, prior_of = river_map()
        body = set(rooms)
        mask = {at(x, y) for x in range(1, 7) for y in range(1, 7)}
        area = {"name": "made-up", "kind": "surface", "draft": False, "title": "", "mask": mask, "border": set(), "facts": [],
                "pins": {}, "veto": set(), "settings": dict(LAYER_DEFAULTS)}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        plain = room_heights(rooms, SETTINGS, prior_of, body)[0]
        solved = room_heights(rooms, SETTINGS, prior_of, body, frozenset(), layer)[0]
        for x in range(SIZE):
            # never over a bank, never rising downstream, in either solve
            for height in (plain, solved):
                banks = [height[at(x + dx, y)] for dx in (-1, 0, 1) for y in (1, 3) if 0 <= x + dx < SIZE]
                self.assertLessEqual(height[at(x, 2)], min(banks) - SETTINGS["water_below"] + 1e-6 + SETTINGS["water_drop"])
                if x:
                    self.assertLessEqual(height[at(x, 2)], height[at(x - 1, 2)] + 1e-9)
        for x in range(1, 7):
            self.assertAlmostEqual(plain[at(x, 2)], solved[at(x, 2)], delta=0.5, msg="river room %d" % x)


class Pieces(unittest.TestCase):
    def test_a_step_limit_by_terrain_and_flags(self):
        rooms = {"a": {"terrain": "HILLS"}, "b": {"terrain": "MOUNTAINS"}, "c": {"terrain": "FIELD"}}
        plain = {"climb": False}
        self.assertEqual(water_rules.step_limit("a", "b", plain, rooms, SETTINGS), SETTINGS["rough_step_max"])
        self.assertEqual(water_rules.step_limit("a", "c", plain, rooms, SETTINGS), SETTINGS["step_max"])
        self.assertEqual(water_rules.step_limit("a", "c", {"climb": True}, rooms, SETTINGS), SETTINGS["climb_max"])
        self.assertEqual(water_rules.step_limit("a", "c", {"climb": False, "consumed": True}, rooms, SETTINGS), SETTINGS["climb_max"])
        self.assertEqual(water_rules.step_limit("a", "c", plain, rooms, SETTINGS, {("a", "c"): 1.25}), 1.25)

    def test_water_goes_under_its_lowest_bank_by_at_most_the_drop(self):
        height = {"w": 10.0, "d": 4.0, "e": 9.0}
        banks = {"w": [("room", "d"), ("room", "e")]}
        lowered, over = water_rules.let_down_water(height, banks, 0.6, 8.0)
        self.assertAlmostEqual(height["w"], 3.4)
        self.assertEqual(over, [])
        self.assertEqual(len(lowered), 1)
        height = {"w": 30.0, "d": 4.0}
        _, over = water_rules.let_down_water(height, {"w": [("room", "d")]}, 0.6, 8.0, channel={"w"})
        self.assertEqual((height["w"], over), (30.0, ["w"]))   # a channel room that the drop would not bring under its bank stays
        _, over = water_rules.let_down_water(height, {"w": [("room", "d")]}, 0.6, 8.0)
        self.assertEqual(height["w"], 22.0)

    def test_the_channel_is_cut_down_where_it_rises(self):
        height = {"1": 5.0, "2": 7.0, "3": 6.0}
        ring = water_rules.cut_channel([("1", "2"), ("2", "3")], height)
        self.assertEqual((height, ring), ({"1": 5.0, "2": 5.0, "3": 5.0}, []))
        height = {"1": 5.0, "2": 7.0}
        water_rules.cut_channel([("1", "2")], height, movable={"1"})
        self.assertEqual(height["2"], 7.0)


class BankRooms(unittest.TestCase):
    def test_the_dry_rooms_of_the_eight_cells_without_the_channel_and_the_silent(self):
        def room(x, y, terrain="FIELD"):
            return {"x": x, "y": y, "z": 0, "terrain": terrain, "rect": (x - 0.5, y - 0.5, 1.0, 1.0)}
        rooms = {"1": room(5, 5, "WATER"), "2": room(6, 6), "3": room(4, 5), "4": room(5, 6), "5": room(7, 5), "6": room(6, 5, "SHALLOW")}
        self.assertEqual(sorted(water_rules.bank_rooms(rooms, rooms)["1"]), ["2", "3", "4"])
        self.assertEqual(water_rules.bank_rooms(rooms, rooms, channel={"4"}, silent={"3"})["1"], ["2"])


if __name__ == "__main__":
    unittest.main()
