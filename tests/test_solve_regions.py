"""bake/solve_regions.py: a window's key moves only with what its window reads; the merge takes each room from its own block's window."""
import unittest

from bake import solve_regions as sr
from bake.landform_field import Land


def room(x, y, terrain="FIELD"):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": []}


class WindowKeys(unittest.TestCase):
    def setUp(self):
        self.rooms = {"1": room(10, 10), "2": room(11, 10), "3": room(600, 10), "4": room(601, 10)}
        self.body = set(self.rooms)
        self.blocks = sr.blocks(self.rooms, self.body)

    def keys(self, rooms):
        return sr.window_keys(self.blocks, rooms, self.body, Land([], {}), {"code": "c"})

    def test_an_edit_moves_only_the_windows_that_hold_the_room(self):
        before = self.keys(self.rooms)
        edited = dict(self.rooms, **{"3": room(600, 10, "MOUNTAINS")})
        after = self.keys(edited)
        moved = {b for b in self.blocks if before[b] != after[b]}
        self.assertEqual(moved, {b for b in self.blocks if sr.in_window(self.rooms["3"], b)})
        self.assertNotIn(sr.block_of(self.rooms["1"]), moved)

    def test_the_same_inputs_give_the_same_keys(self):
        self.assertEqual(self.keys(self.rooms), self.keys({k: dict(v) for k, v in self.rooms.items()}))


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
