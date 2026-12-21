"""The story keeps the walked steps the first solve kept, exactly, and a hand drop with a room across stays a cliff (FIX.841).

Rules, not map state: story_hold_steps() brings every kept step within its limit together with the full bounds, never moves a held
room, moves a union as one, and lets a full bound win where the two cannot both hold; drops_across() finds the room across a drop's
side and drop_rows() keeps the drop at least a cliff where it stands one.
"""
import unittest

from bake.land import story
from bake.land import area_solve
from bake.shared import story_levels


class KeepSummits(unittest.TestCase):

    def test_restore_against_the_current_highest_shifted_neighbour(self):
        base = {"top": 11.0, "east": 10.0, "west": 9.0}
        moved = {"top": 9.8, "east": 9.0, "west": 9.75}
        shifts = {"top": -0.25, "west": 0.25}
        count = story.keep_summits({"top": (["east", "west"], 11.0)}, base, moved, shifts,
                                   [("top", "east", 2.4)], [], set())
        self.assertEqual(count, 1)
        self.assertGreaterEqual(moved["top"] + shifts["top"], 10.5)
        self.assertLessEqual(moved["top"], base["top"])
        self.assertEqual((moved["east"], moved["west"]), (9.0, 9.75))

    def test_restore_yields_to_walks_upper_bounds_held_rooms_and_solved_height(self):
        for limit, bounds, fixed, ceiling in [
            (2.4, [], set(), 8.0),
            (4.6, [("ridge", "top", 1.0)], set(), 8.0),
            (4.6, [], {"top"}, 8.0),
            (4.6, [], set(), 6.2),
        ]:
            with self.subTest(limit=limit, bounds=bounds, fixed=fixed, ceiling=ceiling):
                moved = {"top": 6.0, "low": 4.0, "high": 6.0, "ridge": 7.25}
                count = story.keep_summits({"top": (["low", "high"], ceiling)}, dict(moved), moved, {},
                                           [("top", "low", limit)], bounds, fixed)
                self.assertEqual(count, 0)
                self.assertEqual(moved["top"], 6.0)


class HoldSteps(unittest.TestCase):

    def test_a_named_ascent_holds_both_ends_of_its_range(self):
        rooms = {i: dict(terrain="FIELD", x=int(i), y=0, z=0, exits=[]) for i in ("1", "2")}
        for start, silent in ((-5.0, {}), (12.0, {}), (12.0, {"1": "HQ.1"}), (12.0, {"2": "HQ.1"})):
            with self.subTest(start=start, silent=silent):
                heights = {"1": start, "2": 0.0}
                tale = dict(land=set(rooms), links=[], needs={}, unions=[], statement_edges=[("1", "2", 1.0, "rise")],
                            statements=[dict(id="rise", kind="above", rooms=["1", "2"], by_at_least=1.0, by_at_most=2.4)])
                story.story_enforce(tale, rooms, heights, {}, {"silent": silent}, {}, set(rooms), set())
                self.assertGreaterEqual(heights["1"] - heights["2"], 1.0)
                self.assertLessEqual(heights["1"] - heights["2"], 2.4 + 1e-9)

    def test_step_over_its_limit_is_brought_within_it(self):
        moved = {"a": 10.0, "b": 5.1}
        report = story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [], {}, [], dict(moved), set())
        self.assertLessEqual(abs(moved["a"] - moved["b"]), 4.6 + story.STEP_HOLD_TOLERANCE)
        self.assertEqual((report["over_before"], report["over_after"]), (1, 0))

    def test_a_held_room_does_not_move(self):
        moved = {"a": 10.0, "b": 5.0}
        story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [], {"a": "water"}, [], dict(moved), set())
        self.assertEqual(moved["a"], 10.0)
        self.assertAlmostEqual(moved["b"], 10.0 - 4.6 + story.floor_quantum(10.0), places=2)     # the whole on the free one

    def test_the_floors_shift_is_what_is_measured(self):
        moved = {"a": 10.0, "b": 6.0}
        story.story_hold_steps(moved, {"b": -1.0}, [("a", "b", 4.6)], [], {"a": "held"}, [], dict(moved), set())
        self.assertAlmostEqual(moved["b"] - 1.0, 10.0 - 4.6 + story.floor_quantum(10.0), places=2)

    def test_a_step_held_is_within_its_limit_as_written(self):
        """heights.json stores a floor as float16 (bake/land/fine_stage.py): near 100 a floor is a multiple of 0.0625, so a step held at its
        limit in floats read over it (the Redhorn road's 15267-15275: held 4.604, written 4.69, redhorn_pass_smoke)."""
        import numpy as np
        for top in (9.93, 52.37, 64.81, 108.31, 140.11):      # (64.81, 108.31, 140.11 read over before)
            moved = {"a": top, "b": top - 4.75}
            story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [], {}, [], dict(moved), set())
            written = float(np.float16(moved["a"])) - float(np.float16(moved["b"]))
            self.assertLessEqual(written, 4.6 + 1e-9, top)

    def test_a_union_moves_as_one(self):
        moved = {"a": 10.0, "b": 5.0, "c": 5.0}
        story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [], {"a": "held"}, [["b", "c"]], dict(moved), set())
        self.assertAlmostEqual(moved["b"], moved["c"], places=6)

    def test_the_full_bounds_hold_with_the_steps(self):
        # a chain: c at least 0.1 over b (a statement), b within a walk of a; nothing short or over at the end
        moved = {"a": 10.0, "b": 5.1, "c": 5.0}
        story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [("c", "b", 0.1)], {"a": "held"}, [], dict(moved), {"b", "c"})
        self.assertLessEqual(moved["a"] - moved["b"], 4.6 + story.STEP_HOLD_TOLERANCE)
        self.assertGreaterEqual(moved["c"] - moved["b"], 0.1 - story_levels.STORY_TOLERANCE)

    def test_a_weighted_bound_is_not_a_full_one(self):
        moved = {"a": 10.0, "b": 0.0}
        story.story_hold_steps(moved, {}, [], [("b", "a", 1.0, 0.3)], {}, [], dict(moved), set())
        self.assertEqual(moved, {"a": 10.0, "b": 0.0})

    def test_a_room_the_hand_names_not_moves_at_most_the_reach(self):
        moved = {"a": 20.0, "b": 5.0}
        story.story_hold_steps(moved, {}, [("a", "b", 4.6)], [], {"a": "held"}, [], dict(moved), set())
        self.assertAlmostEqual(moved["b"], 5.0 + story.STEP_HOLD_REACH, places=6)


class DropsAcross(unittest.TestCase):

    ROOMS = {"1": {"x": 0, "y": 0, "z": 0}, "2": {"x": -1, "y": 0, "z": 0}, "3": {"x": 0, "y": 1, "z": 1}}

    def test_the_room_across_a_drops_side(self):
        areas = [{"settings": {"drops": [{"room": 1, "side": "west"}, {"room": 1, "side": "north"}, {"room": 1, "side": "east"}]}}]
        self.assertEqual(area_solve.drops_across(areas, self.ROOMS, set(self.ROOMS)), [("1", "2")])

    def test_a_standing_drop_is_kept_a_cliff_and_a_short_one_not_pulled(self):
        pairs = [("1", "2")]
        self.assertEqual(area_solve.drop_rows(pairs, {"1": 20.0, "2": 7.0}), [("1", "2", area_solve.DROP_ACROSS_LEAST)])
        self.assertEqual(area_solve.drop_rows(pairs, {"1": 20.0, "2": 17.0}), [])


if __name__ == "__main__":
    unittest.main()
