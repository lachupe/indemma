import ast
import inspect
import itertools
import json
import math
import os
import sys
import unittest
from typing import ClassVar
from unittest import mock

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from test_ground_ways import laid_out, ways_of  # noqa: E402

from bake import world_bake  # noqa: E402
from bake.land import aloft_deck, fine_stage, land_lay  # noqa: E402
from bake.land.deck_floor import UNDER_CLEAR  # noqa: E402
from bake.layout_py import ground_choice  # noqa: E402
from bake.planes import planes_faces_stage  # noqa: E402
from bake.planes.planes_context import PlanesContext  # noqa: E402
from bake.shared.common import CLIMB_RISE_LEAST  # noqa: E402
from bake.shared.grid import fine_points  # noqa: E402
from bake.verification.checks import verify_aloft_decks  # noqa: E402
from bake.ways import deck_ends, ground_plan  # noqa: E402

CASES = os.path.join(TESTS, "fixtures", "parity", "aloft_floor.json")

BOX = {"west": 0, "east": 5, "south": 0, "north": 5}

ROOMS = {
    "garden": {"x": 2, "y": 2, "z": 0, "terrain": "FIELD", "name": "Garden", "desc": "", "exits": [("up", ["branch"], [])]},
    "branch": {"x": 2, "y": 3, "z": 0, "terrain": "FOREST", "name": "On a Branch", "desc": "", "exits": [("down", ["garden"], [])]},
}


def cell(x, y):
    return (x - 0.5, y - 0.5, 1.0, 1.0)


def under(grid, rect):
    i0, i1, j0, j1 = fine_points(rect, BOX)
    return np.asarray(grid, np.float32)[j0:j1, i0:i1]


def stamped(aloft, land=0.0, deck=5.0, realised=None, mountain=None):
    side = 12
    height = {"garden": land, "branch": deck}
    laid = {j * side + i: land for j in range(side) for i in range(side)}
    solved = {"hand": False, "floors_only": False, "aloft": aloft}
    with mock.patch("bake.shared.common.log", return_value=None):
        return fine_stage.fine_stamp(ROOMS, height, laid, np.full(side * side, land, np.float32), np.zeros((side, side), np.float32), set(),
                                     realised or {}, BOX, 2, side, side, 0.0, None, None, solved)


class TheLandUnderADeck(unittest.TestCase):
    def test_the_ground_under_the_deck_is_the_land_round_it(self):
        for land in (0.0, 3.0):
            state = stamped(["branch"], land=land, deck=land + 5.0)
            self.assertTrue(np.all(under(state["fine"], cell(2, 3)) == land))
            self.assertTrue(np.all(under(state["fine"], cell(2, 2)) == land))
            self.assertEqual(state["info"]["garden"]["sides"], "FFFF")

    def test_a_room_that_is_not_aloft_raises_its_cell(self):
        state = stamped([])
        self.assertGreater(under(state["fine"], cell(2, 3)).max(), 4.9)
        self.assertEqual(state["extra"]["fixed"], {})
        self.assertIn("branch", state["info"])

    def test_the_deck_is_a_fixed_floor_and_no_row_of_the_land(self):
        state = stamped(["branch"], deck=5.0)
        self.assertEqual(state["extra"]["fixed"], {"branch": {"floor": 5.0, "kind": "aloft", "rect": list(cell(2, 3))}})
        self.assertEqual(sorted(state["info"]), ["garden"])
        self.assertEqual([spec["id"] for spec in state["specs"]], ["garden"])

    def test_a_tree_room_drawn_in_a_space_of_its_own_is_left_to_it(self):
        self.assertNotIn("branch", stamped(["branch"], realised={"branch": (*cell(2, 3), 0)})["extra"]["fixed"])

    def test_the_mountains_field_is_not_given_the_deck(self):
        given = {}

        def build(box, coarse, water, rooms, *_, **named):
            given.update(floors=[floor for _, _, floor in rooms], rivers=named["rivers"])
            raise Seen

        with mock.patch("bake.mountain.field.MountainField.build", build), self.assertRaises(Seen):
            stamped(["branch"])
        self.assertEqual(given, {"floors": [0.0], "rivers": []})


class Seen(Exception):
    pass


class WhoStandsInTheRoomStandsOnTheDeck(unittest.TestCase):
    def floors(self, heights):
        from test_layout_ground import room
        from test_layout_land_ground import OnLand
        ground = OnLand()
        ground.setUp()
        self.addCleanup(ground.doCleanups)
        _, layout = ground.laid({"branch": room("branch", 2, 0, "FOREST")}, heights=heights, owned=[(2, 0)])
        return ground_choice.room_floor(layout, "branch"), ground_choice.land_under(layout, "branch"), ground_choice.is_fixed(layout, "branch")

    def test_the_floor_the_land_step_records_is_the_floor_of_the_room(self):
        state = stamped(["branch"], deck=5.0)
        floor, land, fixed = self.floors({"rooms": state["info"], "fixed": state["extra"]["fixed"], "spaces": {}})
        self.assertEqual((floor, land, fixed), (5.0, 3.0, True))

    def test_the_cases_the_game_reads_too(self):
        with open(CASES, encoding="utf-8") as handle:
            cases = json.load(handle)["cases"]
        for case in cases:
            fixed = {"branch": case["fixed"]} if case["fixed"] else {}
            floor, land, _ = self.floors({"rooms": {}, "fixed": fixed, "spaces": {}})
            self.assertEqual(floor, land if case["floor"] is None else case["floor"], case["name"])
            laid = laid_out({"branch": {"cell": (0, 0, 0)}, "garden": {"cell": (0, 0, 0)}})
            laid.land.fixed = fixed
            laid.grounds["branch"]["bf"], laid.grounds["garden"]["bf"] = case["floor"] or 0.0, 0.0
            self.assertEqual(laid.is_aloft("branch"), case["aloft"], case["name"])
            drop = deck_ends.deck_drop(laid, "branch", "garden", "down")
            self.assertEqual(None if math.isnan(drop) else drop, case["deck_drop"], case["name"])
            self.assertEqual(ground_plan.aloft_climb(laid, "branch", "garden", (0.0, floor, 0.0), (0.0, 0.0, 0.0)), case["climb"], case["name"])


class TheWayIntoTheTree(unittest.TestCase):
    def way(self, fixed, hand=""):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 1, 0)}}, held=("2",) if fixed else ("1", "2"), floors={"1": 5.0 if fixed else 0.0})
        laid.land.fixed = fixed
        laid.grounds["1"]["bf"], laid.grounds["2"]["bf"] = 5.0 if fixed else 0.0, 0.0
        return ground_plan.plan(ways_of(laid, {"1": {"down": ["2"]}, "2": {"up": ["1"]}}), "1", "2", hand=hand)

    def test_it_is_a_ladder_from_the_deck_to_the_ground_not_a_slope_of_land(self):
        way = self.way({"1": {"floor": 5.0, "kind": "aloft"}})
        self.assertEqual((way["piece"], way["chosen_by"]), ("ladder", "aloft"))
        self.assertAlmostEqual(abs(way["b"][1] - way["a"][1]), 5.0)

    def test_what_a_hand_says_stands(self):
        self.assertNotEqual(self.way({"1": {"floor": 5.0, "kind": "aloft"}}, hand="steps")["chosen_by"], "aloft")


class TheCoarseLand(unittest.TestCase):
    ROOMS: ClassVar = {
        "1": {"x": 3, "y": 3, "z": 0, "terrain": "FIELD", "name": "Garden", "exits": []},
        "2": {"x": 3, "y": 4, "z": 0, "terrain": "FIELD", "name": "On a Branch", "exits": []},
    }
    HOUSE: ClassVar = {"house": {"footprint": [(3, 5)], "front": "2", "stands_front": True, "ground_room": "", "rooms": set()}}

    def laid(self, aloft, rooms=None, heights=None, spaces=None):
        from tests.test_land_lay import Grid, Small
        rooms = rooms or self.ROOMS
        side, texels = 8, 2
        inputs = land_lay.LandInputs(
            rooms=rooms, body=set(rooms), left_out=set(), spaces=spaces or {}, spaces_source={}, paths=[], shaping={"FIELD", "CITY"},
            box={"west": 0, "east": side - 1, "south": 0, "north": side - 1}, texels=texels, width=side * texels, rows=side * texels,
            prior=[1.0] * (side * side * texels * texels), blend_rooms=4, follow_rooms=1, follow_share=0.97, grid=Grid(), small=Small(),
            sea=16, curve=[[0, 0], [40, 14], [90, 54], [240, 294]], aloft=frozenset(aloft))
        return land_lay.laid(inputs, heights or {"1": 0.0, "2": 5.0}, {})[0]

    def test_a_room_up_a_tree_lays_no_height_on_the_coarse_land(self):
        self.assertEqual(max(self.laid(["2"]).values()), 0.0)
        self.assertEqual(max(self.laid([]).values()), 5.0)

    def test_the_gap_an_exit_crosses_to_a_deck_does_not_climb_to_it(self):
        rooms = {"1": {**self.ROOMS["1"], "exits": [("east", ["2"], [])]}, "2": {**self.ROOMS["2"], "x": 6, "y": 3, "exits": [("west", ["1"], [])]}}
        self.assertEqual(max(self.laid(["2"], rooms).values()), 0.0)
        self.assertGreater(len(self.laid([], rooms)), len(self.laid(["2"], rooms)))

    def test_a_built_place_does_not_level_to_the_deck_over_it(self):
        rooms = {"1": {**self.ROOMS["1"], "terrain": "CITY", "exits": [("up", ["2"], []), ("west", ["3"], [])]}, "2": self.ROOMS["2"],
                 "3": {**self.ROOMS["1"], "x": 2, "exits": []}}
        heights = {"1": 0.0, "2": 5.0, "3": 0.0}
        self.assertEqual(max(self.laid(["2"], rooms, heights).values()), 0.0)
        self.assertGreater(max(value for value in self.laid([], rooms, heights).values() if value < 5.0), 0.0)

    def test_a_house_entered_from_a_deck_stands_on_the_ground_beside_it(self):
        rooms = {**self.ROOMS, "3": {**self.ROOMS["1"], "x": 4, "y": 5}}
        heights = {"1": 0.0, "2": 5.0, "3": 0.5}
        self.assertEqual(max(self.laid(["2"], rooms, heights, self.HOUSE).values()), 0.5)
        self.assertGreater(sum(value == 5.0 for value in self.laid([], rooms, heights, self.HOUSE).values()), 4)


class TheDeckStandsClearOverTheLand(unittest.TestCase):
    SIDE = 5

    def land(self, level=0.0, hill=None):
        fine = np.full((self.SIDE * 8, self.SIDE * 8), level, np.float32)
        if hill:
            i0, i1, j0, j1 = fine_points(hill[0], BOX)
            fine[j0:j1, i0:i1] = hill[1]
        return fine

    def rooms(self, **exits):
        return {name: {"exits": [(d, list(t), []) for d, t in rows]} for name, rows in exits.items()}

    def fixed(self, **decks):
        return {name: {"floor": floor, "kind": "aloft", "rect": list(cell(x, y))} for name, (floor, x, y) in decks.items()}

    def test_a_deck_inside_the_hill_rises_to_stand_clear_over_the_highest_land_under_its_rect(self):
        fixed = self.fixed(a=(5.0, 2, 3))
        fine = self.land(2.0, (cell(2, 3), 12.0))
        raised = aloft_deck.raise_decks(fixed, self.rooms(a=[]), {}, fine, BOX)
        self.assertGreaterEqual(raised["a"][1], 12.0 + UNDER_CLEAR - 0.01)
        self.assertEqual(raised["a"][0], 5.0)

    def test_a_deck_clear_over_its_land_stays(self):
        fixed = self.fixed(a=(5.0, 2, 3))
        self.assertEqual(aloft_deck.raise_decks(fixed, self.rooms(a=[]), {}, self.land(2.0), BOX), {})

    def test_the_land_beside_the_rect_does_not_raise_it(self):
        fixed = self.fixed(a=(5.0, 2, 3))
        fine = self.land(0.0, (cell(3, 3), 30.0))
        self.assertEqual(aloft_deck.raise_decks(fixed, self.rooms(a=[]), {}, fine, BOX), {})

    def test_a_deck_stands_a_climb_over_the_room_its_ladder_comes_up_from(self):
        fixed = self.fixed(a=(5.0, 2, 3))
        rooms = self.rooms(a=[("down", ["g"])])
        raised = aloft_deck.raise_decks(fixed, rooms, {"g": 5.0 - CLIMB_RISE_LEAST / 2}, self.land(0.0), BOX)
        self.assertGreaterEqual(raised["a"][1], 5.0 - CLIMB_RISE_LEAST / 2 + CLIMB_RISE_LEAST - 0.01)
        self.assertEqual(aloft_deck.raise_decks(fixed, rooms, {"g": 5.0 - CLIMB_RISE_LEAST}, self.land(0.0), BOX), {})

    def test_decks_joined_by_a_way_rise_together_and_keep_their_steps(self):
        fixed = self.fixed(a=(5.0, 1, 3), b=(6.0, 2, 3), c=(9.0, 4, 3))
        rooms = self.rooms(a=[("east", ["b"])], b=[("west", ["a"])], c=[])
        fine = self.land(0.0, (cell(1, 3), 10.0))
        raised = aloft_deck.raise_decks(fixed, rooms, {}, fine, BOX)
        self.assertEqual(sorted(raised), ["a", "b"])
        self.assertAlmostEqual(raised["b"][1] - raised["a"][1], 1.0, delta=0.02)
        self.assertGreaterEqual(raised["a"][1], 10.0 + UNDER_CLEAR - 0.01)

    def test_the_groups_are_the_decks_joined_by_compass_exits_only(self):
        rooms = self.rooms(a=[("east", ["b"])], b=[], c=[("up", ["a"])])
        self.assertEqual(aloft_deck.groups_of({"a", "b", "c"}, rooms), [["a", "b"], ["c"]])

    def test_a_deck_the_land_does_not_reach_is_never_lowered(self):
        fixed = self.fixed(a=(20.0, 2, 3))
        self.assertEqual(aloft_deck.raise_decks(fixed, self.rooms(a=[]), {}, self.land(0.0), BOX), {})

    def test_the_bake_check_fails_on_a_deck_under_its_ground_clearance(self):
        fine = self.land(2.0, (cell(2, 3), 12.0))
        said = []

        def expect(condition, message, check=None, count=None):
            said.append((condition, check, count))

        verify_aloft_decks({"fixed": self.fixed(a=(5.0, 2, 3))}, {}, fine, {"box": BOX}, expect)
        verify_aloft_decks({"fixed": self.fixed(a=(12.0 + UNDER_CLEAR, 2, 3))}, {}, fine, {"box": BOX}, expect)
        self.assertEqual(said, [(False, "aloft_decks", 1), (True, "aloft_decks", 0)])

    def test_the_bake_check_fails_on_a_deck_under_the_climb_of_its_ladder(self):
        said = []

        def expect(condition, message, check=None, count=None):
            said.append((condition, count))

        rooms = self.rooms(a=[("down", ["g"])], b=[("down", ["a"])])
        for low, high in ((9.0, 20.0), (9.0 + CLIMB_RISE_LEAST, 9.0 + CLIMB_RISE_LEAST), (9.0 + CLIMB_RISE_LEAST, 9.0 + 2 * CLIMB_RISE_LEAST)):
            heights = {"rooms": {"g": {"floor": 9.0}}, "fixed": self.fixed(a=(low, 2, 3), b=(high, 2, 3))}
            verify_aloft_decks(heights, rooms, self.land(0.0), {"box": BOX}, expect)
        self.assertEqual(said, [(False, 1), (False, 1), (True, 0)])

    def test_a_deck_whose_ladder_starts_on_a_raised_deck_rises_over_it(self):
        fine = self.land(0.0, (cell(1, 3), 20.0))
        for low, mid, high in itertools.permutations("abc"):
            fixed = self.fixed(**{low: (5.0, 1, 3), mid: (7.0, 3, 3), high: (9.0, 4, 1)})
            rooms = self.rooms(**{low: [], mid: [("down", [low])], high: [("down", [mid])]})
            raised = aloft_deck.raise_decks(fixed, rooms, {}, fine, BOX)
            floors = [raised[name][1] for name in (low, mid, high)]
            self.assertGreaterEqual(floors[0], 20.0 + UNDER_CLEAR)
            self.assertGreaterEqual(floors[1], floors[0] + CLIMB_RISE_LEAST - 1e-3)
            self.assertGreaterEqual(floors[2], floors[1] + CLIMB_RISE_LEAST - 1e-3)

    def test_the_settled_decks_pass_the_check_at_every_height(self):
        rooms = self.rooms(a=[("down", ["g"])], b=[("down", ["a"])], c=[("east", ["b"])])
        for level in np.linspace(0.3, 200.0, 97):
            fine = self.land(float(np.float16(level)))
            fixed = self.fixed(a=(1.0, 2, 3), b=(1.0, 3, 3), c=(1.5, 2, 1))
            rows = {"g": {"floor": float(np.float16(level + 1.7))}}
            report = aloft_deck.settle(fixed, rooms, rows, fine, BOX)
            self.assertEqual(aloft_deck.faults(fixed, rooms, {"g": rows["g"]["floor"]}, fine, BOX), [])
            self.assertEqual({name: now for name, (_was, now) in report.items()}, {name: round(fixed[name]["floor"], 3) for name in report})

    def test_the_cells_of_a_deck_are_those_its_rect_reaches_into(self):
        fixed = {"whole": {"floor": 5.0, "kind": "aloft", "rect": [1.5, 2.5, 1.0, 1.0]},
                 "half": {"floor": 5.0, "kind": "aloft", "rect": [3.5, 1.0, 1.0, 0.5]},
                 "wide": {"floor": 5.0, "kind": "aloft", "rect": [-0.5, -0.5, 2.0, 1.0]},
                 "bridge": {"floor": 5.0, "kind": "bridge", "rect": [3.5, 3.5, 1.0, 1.0]}}
        self.assertEqual(aloft_deck.deck_cells(fixed), {(2, 3), (4, 1), (0, 0), (1, 0)})

    def test_the_planes_stage_holds_the_decks_cells_and_the_feet_of_their_ladders(self):
        pc = PlanesContext("", "")
        planes_faces_stage.hold_decks(pc, self.fixed(a=(5.0, 2, 3), b=(9.0, 3, 3)), self.rooms(a=[("down", ["g"]), ("east", ["h"])], b=[("down", ["a"])]))
        self.assertEqual(pc.vacated_cells, {(2, 3), (3, 3)})
        self.assertEqual(pc.deck_cells, {(2, 3), (3, 3)})
        self.assertEqual(pc.hold, {"g"})

    def test_the_bake_settles_the_decks_on_the_finished_surface_before_the_story_is_read(self):
        tree = ast.parse(inspect.getsource(world_bake.fine_field_stage))
        line = {ast.unparse(node.func): node.lineno for node in ast.walk(tree) if isinstance(node, ast.Call)}
        self.assertLess(line["surface_stage"], line["aloft_deck.settle"])
        self.assertLess(line["aloft_deck.settle"], line["story_finish"])


if __name__ == "__main__":
    unittest.main()
