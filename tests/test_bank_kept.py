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


def solve(rooms, levels, hold=(), banked=True, report=None, **kw):
    inputs = surface_bake.synthetic(BOX, rooms, land=30.0)
    if banked:
        inputs["banks"] = water_rules.bank_rooms([r["id"] for r in rooms], inputs["map"])
    got = {}
    planes = room_planes.solve(inputs, {}, set(hold), {}, say=lambda m: None, water_levels=levels, result=got, **kw)
    if report is not None:
        report.update(got["report"])
    return {i: plane[0] for i, plane in planes.items()}


class BankKept(unittest.TestCase):
    def test_a_walk_to_lower_ground_does_not_take_a_room_under_the_water_diagonal_to_it(self):
        floor = solve([room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), room("3", 4, 5, 29.0)],
                      {"1": 36.0}, hold={"3"})
        self.assertGreaterEqual(floor["2"], 35.9, floor)

    def test_a_walked_exit_is_not_made_steep_the_bank_yields_and_the_room_is_listed(self):
        rooms = [room("1", 6, 6, 38.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), room("3", 4, 5, 34.2)]
        plain = solve(rooms, {"1": 38.0}, hold={"3"}, banked=False)
        report = {}
        floor = solve(rooms, {"1": 38.0}, hold={"3"}, report=report)
        self.assertLessEqual(plain["2"] - plain["3"], 2.4, plain)
        self.assertLessEqual(floor["2"] - floor["3"], 2.45, floor)
        self.assertEqual([y[0] for y in report["bank_yields"]], ["2"], report)

    def pulled(self):
        return [room("1", 6, 6, 38.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), room("3", 4, 5, 31.0)]

    def test_an_order_that_holds_is_not_broken_for_a_bank_and_the_room_is_listed(self):
        rooms = self.pulled() + [room("4", 9, 9, 36.5)]
        for told in ({"orders": [("2", "4", 0.5)]}, {"bounds": [["clue", "4", "2", 0.5]]}):
            report = {}
            floor = solve(rooms, {"1": 38.0}, hold={"3", "4"}, report=report, **told)
            self.assertGreaterEqual(floor["4"] - floor["2"], 0.45, floor)
            self.assertEqual([y[0] for y in report["bank_yields"]], ["2"], report)

    def test_a_step_kept_within_its_limit_stays_within_it(self):
        rooms = self.pulled() + [room("4", 9, 9, 32.0)]
        report = {}
        floor = solve(rooms, {"1": 38.0}, hold={"3", "4"}, report=report, bounds=[["kept_step", "4", "2", 4.6]])
        self.assertLessEqual(floor["2"] - floor["4"], 4.65, floor)
        self.assertEqual([y[0] for y in report["bank_yields"]], ["2"], report)

    def test_an_order_with_a_river_is_judged_on_the_water_as_decided(self):
        rooms = self.pulled() + [room("4", 7, 6, 35.0)]
        floor = solve(rooms, {"1": 38.0}, hold={"3", "4"}, bounds=[["kept_step", "1", "2", 1.0]])
        self.assertAlmostEqual(floor["1"], 38.0, msg=str(floor))
        self.assertLessEqual(floor["1"] - floor["2"], 1.05, floor)

    def over_a_low_spot(self, flags=()):
        rooms = self.pulled()
        rooms[0]["exits"] = [("north", ["5"], list(flags))]
        return rooms + [room("5", 9, 9, 30.0, "WATER", exits=[("north", ["6"], [])]), room("6", 9, 10, 40.0, "WATER")]

    def test_a_bank_does_not_rise_to_water_that_stands_over_a_low_spot(self):
        levels, report = {"1": 38.0, "5": 30.0, "6": 40.0}, {}
        floor = solve(self.over_a_low_spot(), levels, hold={"3"}, report=report)
        self.assertAlmostEqual(floor["2"], solve(self.over_a_low_spot(), levels, hold={"3"}, banked=False)["2"], delta=0.05)
        self.assertEqual(report["banks_uphill"], [("2", "1")])

    def test_a_bank_of_the_water_a_flow_exit_leads_down_from_is_kept(self):
        floor = solve(self.over_a_low_spot(["FLOW"]), {"1": 38.0, "5": 30.0, "6": 40.0}, hold={"3"})
        self.assertGreaterEqual(floor["2"], 36.9, floor)

    def test_the_neighbour_a_room_walks_to_comes_up_with_the_kept_room(self):
        rooms = [room("1", 6, 6, 38.0, "WATER"), room("2", 5, 5, 37.0, exits=[("west", ["3"], []), ("south", ["4"], [])]),
                 room("3", 4, 5, 33.0), room("4", 5, 4, 31.0)]
        plain = solve(rooms, {"1": 38.0}, hold={"4"}, banked=False)
        floor = solve(rooms, {"1": 38.0}, hold={"4"})
        self.assertGreaterEqual(floor["2"], 36.9, floor)
        self.assertGreater(floor["3"], plain["3"] + 1.0, (plain, floor))
        self.assertLessEqual(floor["2"] - floor["3"], 2.45, floor)

    def test_a_room_that_came_in_under_the_water_is_neither_lifted_nor_lowered_for_it(self):
        rooms = [room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 33.0)]
        self.assertAlmostEqual(solve(rooms, {"1": 36.0})["2"], solve(rooms, {"1": 36.0}, banked=False)["2"], delta=0.05)

    def test_no_margin_is_held_over_the_water(self):
        floor = solve([room("1", 6, 6, 36.0, "WATER"), room("2", 5, 5, 36.0)], {"1": 36.0})
        self.assertLess(floor["2"], 36.1, floor)

    def test_the_bake_hands_the_banks_to_the_surface_inputs(self):
        with mock.patch.object(surface_bake, "build", return_value={}) as build:
            surface_io.surface_stage({"mode": "release", "room_cells": [], "banks": {"1": ["2"]}}, {}, [], {}, {}, {}, {}, set(), [[0]], None, {}, 1, None, 1)
        self.assertEqual(build.call_args.args[0]["banks"], {"1": ["2"]})


if __name__ == "__main__":
    unittest.main()
