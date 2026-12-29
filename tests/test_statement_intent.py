"""FIX.798 step 5's rest: a bridge deck's ends within a walkable step of the rooms they lead to (bake/land/settle.py bank_steps(), one rule for every
bridge), and a hand statement `held` only when every part of it holds (bake/land/story.py statement_held()). Rules on made-up rooms, no map.
(The level's anchor, `above`'s by_at_most and kind `top` themselves: tests/test_hand_statement_asks.py.)

    python3 -m unittest tests.test_statement_intent
"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared.grid import STEP_MAX  # noqa: E402
from bake.land.settle import Settling, bank_steps, deck_banks, settle_surface  # noqa: E402
from bake.land.story import statement_held
from bake.land.hand import hand_floors
from bake.verification.checks import deck_end_faults, deck_side_faults, verify_deck_ends  # noqa: E402
from bake.shared.story_levels import STORY_LEVEL_TOLERANCE  # noqa: E402


def room(x, y, terrain, exits=()):
    return {"name": "r", "terrain": terrain, "x": x, "y": y, "z": 0, "exits": [(d, [t], []) for d, t in exits], "desc": ""}


def settle(rooms, land, facts):
    cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
    st = Settling(rooms, cell, dict(facts, surface_ids=list(rooms)), lambda x, y: land.get((x, y), 0.0))
    return st, settle_surface(st)


def within_a_step(surface, deck, banks):
    return all(abs(surface[b] - surface[deck]) <= STEP_MAX + 1e-6 for b in banks)


class DeckEnds(unittest.TestCase):
    def river(self, bank_terrain="FIELD"):
        # a bridge b over the river r2 (water r1, r3 up and down its course), its banks u (west) and v (east)
        return {"u": room(0, 0, bank_terrain, [("east", "b")]), "b": room(1, 0, "ROAD", [("west", "u"), ("east", "v")]),
                "v": room(2, 0, "FIELD", [("west", "b")]), "r1": room(1, 1, "WATER", [("south", "r2")]),
                "r2": room(1, 0, "WATER", [("north", "r1"), ("south", "r3")]), "r3": room(1, -1, "WATER", [("north", "r2")])}

    def test_a_low_bank_under_a_bridge_rises_to_a_step_under_its_deck(self):
        land = {(0, 0): -3.0, (2, 0): 1.5, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        st, result = settle(self.river(), land, {"under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]})
        surface = result["surface"]
        self.assertTrue(within_a_step(surface, "b", ("u", "v")), surface)
        self.assertAlmostEqual(surface["u"], surface["b"] - STEP_MAX)            # brought to the step, no further
        self.assertIn("u", result["deck_ends"])
        self.assertIn("u", result["touched"])

    def test_a_bank_within_a_step_stays(self):
        land = {(0, 0): 4.0, (2, 0): 4.0, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        _, result = settle(self.river(), land, {"under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]})
        self.assertEqual((result["surface"]["u"], result["surface"]["v"], result["deck_ends"]), (4.0, 4.0, {}))

    def test_a_bridge_between_banks_far_apart_meets_both(self):
        gorge = {"u": room(0, 0, "FIELD", [("east", "g")]), "g": room(1, 0, "ROAD", [("west", "u"), ("east", "v")]),
                 "v": room(2, 0, "FIELD", [("west", "g")])}
        _, result = settle(gorge, {(0, 0): 10.0, (1, 0): 0.0, (2, 0): 20.0}, {"bridges": ["g"]})
        self.assertTrue(within_a_step(result["surface"], "g", ("u", "v")), result["surface"])

    def test_a_deck_in_its_rivers_cell_meets_both_its_banks(self):
        deck = {"u": room(0, 0, "FIELD", [("east", "g")]), "g": room(1, 0, "WATER", [("west", "u"), ("east", "v")]),
                "v": room(2, 0, "FIELD", [("west", "g")])}
        _, result = settle(deck, {(0, 0): 2.0, (1, 0): 0.0, (2, 0): 14.0}, {"decks": {"g": [["u", "v", 1]]}, "bridges": ["g"]})
        self.assertTrue(within_a_step(result["surface"], "g", ("u", "v")), result["surface"])

    def test_a_built_bank_is_listed_not_moved(self):
        land = {(0, 0): -3.0, (2, 0): 1.5, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        rooms = self.river("CITY")
        cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
        st = Settling(rooms, cell, {"surface_ids": list(rooms), "under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]},
                      lambda x, y: land.get((x, y), 0.0))
        surface = {"u": -3.0, "b": 5.0, "v": 4.0, "r1": 2.0, "r2": 0.5, "r3": 2.0}
        moved, unmet = bank_steps(st, surface)
        self.assertEqual((surface["u"], moved), (-3.0, {}))
        self.assertEqual([(r["bank"], r["why"]) for r in unmet], [("u", "built")])

    def test_a_bank_between_two_decks_too_far_apart_is_listed(self):
        rooms = {"a": room(0, 0, "ROAD", [("east", "m")]), "m": room(1, 0, "FIELD", [("west", "a"), ("east", "c")]),
                 "c": room(2, 0, "ROAD", [("west", "m")])}
        cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
        st = Settling(rooms, cell, {"surface_ids": list(rooms), "bridges": ["a", "c"]}, lambda x, y: 0.0)
        surface = {"a": 0.0, "m": 5.0, "c": 10.0}
        moved, unmet = bank_steps(st, surface)
        self.assertEqual((surface["m"], moved), (5.0, {}))
        self.assertEqual({r["why"] for r in unmet}, {"decks apart"})


class DeckEndReadBack(unittest.TestCase):
    def baked(self):
        land = {(0, 0): -3.0, (2, 0): 1.5, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        _, result = settle(DeckEnds().river(), land, {"under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]})
        surface = result["surface"]
        return {"deck_ends": {"pairs": [list(p) for p in result["deck_end_pairs"]], "unmet": result["deck_ends_unmet"]},
                "fixed": {"b": {"floor": surface["b"]}},
                "rooms": {k: {"floor": v} for k, v in surface.items() if k != "b"}}

    def test_the_settled_ends_read_back_held(self):
        heights = self.baked()
        self.assertEqual(sorted(map(tuple, heights["deck_ends"]["pairs"])), [("b", "u"), ("b", "v")])
        self.assertEqual(deck_end_faults(heights), ([], 2, 0))

    def test_a_bank_a_later_pass_moves_off_the_step_is_a_fault(self):
        heights = self.baked()
        heights["rooms"]["u"]["floor"] -= 3.0
        faults, held, _ = deck_end_faults(heights)
        self.assertEqual(([(d, b) for d, b, _ in faults], held), ([("b", "u")], 1))

    def test_a_deck_a_later_pass_raises_off_the_step_is_a_fault_at_both_ends(self):
        heights = self.baked()
        heights["fixed"]["b"]["floor"] += STEP_MAX + 1.0
        self.assertEqual(sorted(b for _, b, _ in deck_end_faults(heights)[0]), ["u", "v"])

    def test_a_listed_built_bank_is_not_counted(self):
        rooms = DeckEnds().river("CITY")
        cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
        st = Settling(rooms, cell, {"surface_ids": list(rooms), "under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]}, lambda x, y: 0.0)
        surface = {"u": -3.0, "b": 5.0, "v": 4.0, "r1": 2.0, "r2": 0.5, "r3": 2.0}
        _, unmet = bank_steps(st, surface)
        heights = {"deck_ends": {"pairs": [list(p) for p in deck_banks(st, surface)], "unmet": unmet}, "fixed": {"b": {"floor": 5.0}},
                   "rooms": {k: {"floor": v} for k, v in surface.items() if k != "b"}}
        self.assertEqual(deck_end_faults(heights), ([], 1, 0))

    def test_a_pair_without_a_written_floor_is_unread(self):
        heights = self.baked()
        del heights["rooms"]["v"]
        self.assertEqual(deck_end_faults(heights), ([], 1, 1))


class DeckBankSides(unittest.TestCase):
    def baked(self):
        rooms = DeckEnds().river()
        rooms["w"] = room(-1, 0, "FIELD", [("east", "u")])
        rooms["u"]["exits"].append(("west", ["w"], []))
        land = {(0, 0): -6.0, (-1, 0): -6.0, (2, 0): 1.5, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        _, result = settle(rooms, land, {"under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]})
        surface = result["surface"]
        heights = {"deck_ends": {"pairs": [list(p) for p in result["deck_end_pairs"]], "unmet": result["deck_ends_unmet"],
                                 "sides": [list(p) for p in result["deck_end_sides"]]},
                   "fixed": {"b": {"floor": surface["b"]}}, "rooms": {k: {"floor": v} for k, v in surface.items() if k != "b"}}
        return result, heights

    def test_a_raised_bank_records_its_level_sides(self):
        result, _ = self.baked()
        self.assertEqual(result["deck_end_sides"], [("u", "w")])

    def test_a_side_the_move_leaves_a_cliff_is_listed_by_the_read_back(self):
        _, heights = self.baked()
        faults, held, _, _ = deck_side_faults(heights)
        self.assertEqual(([(b, o) for b, o, _ in faults], held), ([("u", "w")], 0))

    def test_a_side_a_later_pass_brings_level_holds(self):
        _, heights = self.baked()
        heights["rooms"]["w"]["floor"] = heights["rooms"]["u"]["floor"] - STEP_MAX
        self.assertEqual(deck_side_faults(heights), ([], 1, 0, 0))

    def test_a_statement_of_both_rooms_asks_for_the_cliff(self):
        _, heights = self.baked()
        heights["statements"] = [{"id": "HS.1", "kind": "above", "rooms": ["w", "u"]}]
        self.assertEqual(deck_side_faults(heights), ([], 0, 0, 1))

    def test_a_level_or_share_statement_does_not_excuse_a_cliff(self):
        for kind in ("level", "share"):
            _, heights = self.baked()
            heights["statements"] = [{"id": "HS.1", "kind": kind, "rooms": ["w", "u"]}]
            faults, _, _, excepted = deck_side_faults(heights)
            self.assertEqual(([(b, o) for b, o, _ in faults], excepted), ([("u", "w")], 0), kind)

    def test_a_later_pass_turns_a_held_side_into_a_cliff(self):
        _, heights = self.baked()
        heights["rooms"]["w"]["floor"] = heights["rooms"]["u"]["floor"] - STEP_MAX
        self.assertEqual(deck_side_faults(heights)[:2], ([], 1))
        heights["rooms"]["w"]["floor"] -= 3.0
        self.assertEqual([(b, o) for b, o, _ in deck_side_faults(heights)[0]], [("u", "w")])

    def test_a_side_without_a_written_floor_is_unread(self):
        _, heights = self.baked()
        del heights["rooms"]["w"]
        self.assertEqual(deck_side_faults(heights), ([], 0, 1, 0))

    def notes(self, heights):
        got = []
        expect = lambda ok, line, *rest: None  # noqa: E731
        expect.count = lambda *args: None
        expect.note = lambda check, line, **more: got.append((check, line, more))
        verify_deck_ends(heights, expect)
        return [row for row in got if row[0] == "deck_end_sides"]

    def test_the_verify_says_not_checked_without_the_sides(self):
        _, heights = self.baked()
        del heights["deck_ends"]["sides"]
        (_, line, more), = self.notes(heights)
        self.assertIn("not checked", line)
        self.assertFalse(more["checked"])

    def test_the_verify_prints_every_cliff_unread_and_excepted(self):
        _, heights = self.baked()
        (_, line, more), = self.notes(heights)
        self.assertEqual((more["cliffs"], more["unread"], more["excepted"]), (1, 0, 0))
        self.assertIn("1 cliffs [('u', 'w'", line)
        heights["statements"] = [{"id": "HS.1", "kind": "above", "rooms": ["w", "u"]}]
        self.assertEqual(self.notes(heights)[0][2]["excepted"], 1)

    def test_a_bank_that_stays_records_no_side(self):
        land = {(0, 0): 4.0, (2, 0): 4.0, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
        _, result = settle(DeckEnds().river(), land, {"under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]})
        self.assertEqual(result["deck_end_sides"], [])


class HeldEveryPart(unittest.TestCase):
    def test_an_above_holds_only_within_both_bounds(self):
        row = {"kind": "above", "rooms": ["1", "2"], "by_at_least": 1.0, "by_at_most": 3.0}
        self.assertTrue(statement_held(row, [2.5, 0.0])["held"])
        short, over = statement_held(row, [0.5, 0.0]), statement_held(row, [25.0, 0.0])
        self.assertEqual((short["held"], short["parts"]), (False, ["by_at_least"]))
        self.assertEqual((over["held"], over["parts"]), (False, ["by_at_most"]))     # HS.771: asked 3, got 25

    def test_an_above_without_an_upper_bound_has_none(self):
        self.assertTrue(statement_held({"kind": "above", "rooms": ["1", "2"], "by_at_least": 1.0}, [25.0, 0.0])["held"])

    def test_a_level_holds_across_all_its_rooms(self):
        row = {"kind": "level", "rooms": ["1", "2", "3"], "anchor": "1"}
        self.assertTrue(statement_held(row, [2.0, 2.0, 2.0])["held"])
        one_off = statement_held(row, [2.0, 2.0, 2.0 + STORY_LEVEL_TOLERANCE + 1.0])
        self.assertEqual((one_off["held"], one_off["parts"]), (False, ["level"]))

    def test_a_level_without_its_anchor_does_not_hold(self):
        self.assertFalse(statement_held({"kind": "level", "rooms": ["1", "2"]}, [2.0, 2.0])["held"])

    def test_a_room_without_a_floor_does_not_hold(self):
        self.assertFalse(statement_held({"kind": "level", "rooms": ["1", "2"], "anchor": "1"}, [2.0, None])["held"])


class StatedDecks(unittest.TestCase):
    def causeway(self, stated):
        rooms = {"u": room(0, 0, "ROAD", [("east", "b")]), "b": room(1, 0, "ROAD", [("west", "u"), ("east", "v")]),
                 "v": room(2, 0, "ROAD", [("west", "b")])}
        cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
        st = Settling(rooms, cell, {"surface_ids": list(rooms), "bridges": ["b"]}, lambda x, y: 2.0)
        return settle_surface(st, None, stated)

    def test_a_stated_deck_stands_there_and_its_ends_follow(self):
        result = self.causeway({"b": 5.0})
        surface = result["surface"]
        self.assertEqual(surface["b"], 5.0)
        self.assertEqual(result["stated"], {"b": (2.0, 5.0)})
        self.assertTrue(within_a_step(surface, "b", ("u", "v")), surface)
        self.assertAlmostEqual(surface["u"], 5.0 - STEP_MAX)

    def test_a_statement_on_a_room_that_is_no_deck_is_left_to_the_specs(self):
        result = self.causeway({"u": 9.0})
        self.assertEqual((result["stated"], result["surface"]["u"]), ({}, 2.0))

    def test_the_deck_s_statement_reads_back_as_held(self):
        rooms = {"1": room(1, 0, "ROAD")}
        row = {"id": "T.1", "kind": "at", "rooms": ["1"], "height": 5.0, "reason": "made up", "author": "test", "made": "2000-01-01"}
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w") as out:
                json.dump({"schema": 1, "statements": [row]}, out)
            rows = hand_floors([], rooms, path, {"lakes": []}, {"1": (2.0, 5.0)})
        held = [r for r in rows if r.get("id") == "T.1"]
        self.assertEqual([(r["held"], r["was"], r["now"]) for r in held], [(True, 2.0, 5.0)])


if __name__ == "__main__":
    unittest.main()
