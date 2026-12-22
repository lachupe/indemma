"""bake/land/solve_regions.py: a room belongs to one block and is drawn in the windows round it; the merge takes each room from its own block's
window; each pass of a bake names a step of its own for its windows (tests/test_window_pieces.py: what is kept and read back)."""
import argparse
import unittest

from bake.land import solve_regions as sr


def room(x, y, terrain="FIELD"):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": []}


class Passes(unittest.TestCase):
    def test_every_pass_has_a_step_of_its_own(self):
        def step(only, shifts, kept=True):
            return sr.step_of(argparse.Namespace(tile_pieces=kept, story_shifts_only=only, story_shifts=shifts))
        steps = [step(True, None), step(True, "a.json"), step(False, "b.json")]
        self.assertEqual(len({sr.kind_of(name) for name in steps}), 3)
        self.assertIsNone(step(False, None, kept=False))


class Blocks(unittest.TestCase):
    def test_a_room_is_drawn_in_its_own_blocks_window(self):
        rooms = {"1": room(10, 10), "2": room(-1, 200), "3": room(600, 10)}
        for i, one in rooms.items():
            self.assertTrue(sr.in_window(one, sr.block_of(one)), i)
            self.assertIn(i, sr.window_body(rooms, set(rooms), sr.block_of(one)))
        self.assertEqual(sr.blocks(rooms, {"1", "3", "gone"}), sorted({sr.block_of(rooms["1"]), sr.block_of(rooms["3"])}))


class Merge(unittest.TestCase):
    def test_each_room_comes_from_its_own_blocks_window(self):
        rooms = {"1": room(10, 10), "3": room(600, 10)}
        a, b = sr.block_of(rooms["1"]), sr.block_of(rooms["3"])
        results = {a: {"height": {"1": 1.0, "3": 9.0}}, b: {"height": {"1": 9.0, "3": 3.0}}}
        self.assertEqual(sr._per_room(results, "height", sr._owner(rooms, results)), {"1": 1.0, "3": 3.0})

    def test_rows_follow_the_whole_maps_order(self):
        rows = [("2", "3", 1.0), ("1", "2", 1.0)]
        self.assertEqual(sr.in_order(rows, {("1", "2"): 0, ("2", "3"): 1}), [("1", "2", 1.0), ("2", "3", 1.0)])
        self.assertEqual(list(sr.in_key_order({"b": 1, "a": 2}, ["a", "b"])), ["a", "b"])


if __name__ == "__main__":
    unittest.main()
