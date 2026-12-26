# tier: fast
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
from bake.land import water_rules  # noqa: E402
from bake.planes import room_planes  # noqa: E402
from bake.surface import surface_bake, surface_io  # noqa: E402

BOX = {"west": 0, "east": 12, "south": 0, "north": 12}


def room(i, x, y, f, terrain="FIELD", exits=()):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "name": "Room " + i, "exits": list(exits)}


def solve(rooms, levels, hold=()):
    inputs = surface_bake.synthetic(BOX, rooms, land=30.0)
    inputs["banks"] = water_rules.bank_rooms([r["id"] for r in rooms], inputs["map"])
    planes = room_planes.solve(inputs, {}, set(hold), {}, say=lambda m: None, water_levels=levels)
    return {i: plane[0] for i, plane in planes.items()}


class BankKept(unittest.TestCase):
    def test_a_walk_to_lower_ground_does_not_take_a_room_under_the_water_diagonal_to_it(self):
        floor = solve([room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), room("3", 4, 5, 29.0)],
                      {"1": 36.0}, hold={"3"})
        self.assertGreaterEqual(floor["2"], 36.0, floor)

    def test_two_waters_no_floor_satisfies_leave_the_room_where_it_came_in_and_no_water_moves(self):
        floor = solve([room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), room("3", 4, 5, 26.0, "SHALLOW")],
                      {"1": 36.0, "3": 26.0})
        self.assertGreaterEqual(floor["2"], 37.0 - 0.05, floor)
        self.assertAlmostEqual(floor["1"], 36.0, places=3)
        self.assertAlmostEqual(floor["3"], 26.0, places=3)

    def test_a_room_that_came_in_under_the_water_is_not_lifted(self):
        floor = solve([room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 33.0)], {"1": 36.0})
        self.assertLess(floor["2"], 33.5, floor)

    def test_the_bake_hands_the_banks_to_the_surface_inputs(self):
        with mock.patch.object(surface_bake, "build", return_value={}) as build:
            surface_io.surface_stage({"mode": "release", "room_cells": [], "banks": {"1": ["2"]}}, {}, [], {}, {}, {}, {}, set(), [[0]], None, {}, 1, None, 1)
        self.assertEqual(build.call_args.args[0]["banks"], {"1": ["2"]})


if __name__ == "__main__":
    unittest.main()
