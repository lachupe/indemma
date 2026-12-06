"""bake/solve_regions.py: a window's key moves only with what its window reads; the merge takes each room from its own block's window."""
import os
import tempfile
import types
import unittest

from bake import reads, solve_regions as sr
from bake.store import Store
from bake.landform_field import Land


def room(x, y, terrain="FIELD"):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": []}


class ReadsKeepTheWindows(unittest.TestCase):
    """A stored window is reused only while every file its solve read, in the worker or in the parent before the fork, is unchanged."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.rooms = {"1": room(10, 10), "2": room(600, 10)}
        self.body = set(self.rooms)
        self.keys = sr.window_keys(sr.blocks(self.rooms, self.body), self.rooms, self.body, Land([], {}), {"code": "c"})
        self.store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(self.store.close)
        self.worker_file, self.parent_file, self.left = (os.path.join(self.tmp.name, n) for n in ("hand.json", "cached.json", "map.txt"))
        for path in (self.worker_file, self.parent_file, self.left):
            self.write(path, "1")
        self.cache = {}

    def write(self, path, text):
        with open(path, "w") as handle:
            handle.write(text)
        os.utime(path, ns=(os.stat(path).st_atime_ns, os.stat(path).st_mtime_ns + 1_000_000_000))

    def solve(self, ctx, block):
        with open(self.worker_file) as a, open(self.left) as b:
            return [block, a.read(), b.read(), self.cache["parent"]]

    def run_once(self):
        ctx = types.SimpleNamespace(rooms=self.rooms, spaces={}, spaces_source={}, recipe={})
        before = reads.start()
        with open(self.parent_file) as handle:
            self.cache["parent"] = handle.read()
        regions = sr.Regions(self.solve, ctx, self.rooms, self.body, keys=self.keys, store=self.store, before=before, leave=[self.left])
        reads.stop(before)
        return regions, regions.take()

    def test_reused_while_nothing_read_changed(self):
        self.run_once()
        regions, _ = self.run_once()
        self.assertEqual(regions.solving, [])

    def test_a_file_the_worker_read_wakes_the_window(self):
        self.run_once()
        self.write(self.worker_file, "2")
        regions, results = self.run_once()
        self.assertEqual(sorted(regions.solving), sorted(regions.blocks))
        self.assertTrue(all(r[1] == "2" for r in results.values()))

    def test_a_file_the_parent_read_before_the_fork_wakes_the_window(self):
        self.run_once()
        self.write(self.parent_file, "2")
        regions, _ = self.run_once()
        self.assertEqual(sorted(regions.solving), sorted(regions.blocks))

    def test_a_left_file_is_keyed_by_value_only(self):
        self.run_once()
        self.write(self.left, "2")
        regions, _ = self.run_once()
        self.assertEqual(regions.solving, [])

    def test_a_gone_blocks_window_leaves_the_store(self):
        self.run_once()
        del self.rooms["2"]
        self.body = set(self.rooms)
        self.keys = sr.window_keys(sr.blocks(self.rooms, self.body), self.rooms, self.body, Land([], {}), {"code": "c"})
        self.run_once()
        with self.store.tx() as tx:
            self.assertEqual(sorted(tx.keys(sr.KIND)), [sr._name(b) for b in sr.blocks(self.rooms, self.body)])

    def test_an_unknown_value_cannot_be_keyed(self):
        with self.assertRaises(TypeError):
            sr.window_keys(sr.blocks(self.rooms, self.body), self.rooms, self.body, Land([], {}), {"code": object()})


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
