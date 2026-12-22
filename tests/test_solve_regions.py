"""bake/land/solve_regions.py: a window's key moves only with what its window reads; the merge takes each room from its own block's window;
each pass of a bake keeps its windows as its own pieces, read back by the same pass of the next bake."""
import argparse
import os
import pickle
import tempfile
import types
import unittest
from unittest import mock

from bake.land import settle_rows, solve_regions as sr
from bake.land.window_shared import Withheld
from bake.land import land_pieces
from bake.shared import code_ran, reads, surface_resume
from bake.shared.store import Store
from bake.land.landform_field import Land


def room(x, y, terrain="FIELD"):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": []}


def pass_args(only=False, shifts=None, kept=True):
    return argparse.Namespace(tile_pieces=kept, story_shifts_only=only, story_shifts=shifts)


STEP = sr.step_of(pass_args())
PASSES = {"first trial": (pass_args(only=True), None), "second trial": (pass_args(only=True, shifts="a.json"), {"1": 1.0, "3": 2.0}),
          "real": (pass_args(shifts="b.json"), {"1": 1.5, "3": 2.0})}


class ReadsKeepTheWindows(unittest.TestCase):
    """A stored window is reused only while every file its solve read, in the worker or in the parent before the fork, is unchanged."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patch = mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.rooms = {"1": room(10, 10), "2": room(600, 10)}
        self.body = set(self.rooms)
        self.keys = sr.window_keys(sr.blocks(self.rooms, self.body), self.rooms, self.body, Land([], {}), {"code": "c"})
        self.store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(self.store.close)
        self.worker_file, self.parent_file, self.left, self.table_file = (
            os.path.join(self.tmp.name, n) for n in ("hand.json", "cached.json", "map.txt", "table.json"))
        for path in (self.worker_file, self.parent_file, self.left, self.table_file):
            self.write(path, "1")
        self.cache = {}
        self.table = code_ran.memo()(self.read_table)
        self.table()

    def read_table(self):
        with open(self.table_file) as handle:
            return handle.read()

    def write(self, path, text):
        with open(path, "w") as handle:
            handle.write(text)
        os.utime(path, ns=(os.stat(path).st_atime_ns, os.stat(path).st_mtime_ns + 1_000_000_000))

    def solve(self, ctx, block):
        with open(self.worker_file) as a, open(self.left) as b:
            return [block, a.read(), b.read(), self.cache["parent"], self.table()]

    def run_once(self):
        ctx = types.SimpleNamespace(rooms=self.rooms, spaces={}, spaces_source={}, recipe={})
        before = reads.start()
        with open(self.parent_file) as handle:
            self.cache["parent"] = handle.read()
        regions = sr.Regions(self.solve, ctx, self.rooms, self.body, step=STEP, keys=self.keys, store=self.store, before=before, leave=[self.left])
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

    def test_a_table_the_solve_takes_from_memory_wakes_the_window(self):
        self.run_once()
        self.write(self.table_file, "2")
        self.table.cache_clear()
        self.table()
        regions, results = self.run_once()
        self.assertEqual(sorted(regions.solving), sorted(regions.blocks))
        self.assertTrue(all(r[4] == "2" for r in results.values()))

    def test_a_window_read_back_hands_its_files_on(self):
        self.run_once()
        with surface_resume.making("story shifts") as (made, _record):
            regions, _ = self.run_once()
        self.assertEqual(regions.solving, [])
        named = {name for kind, name, _ in reads.data_fingerprint(made) if kind == "f"}
        self.assertLessEqual({self.worker_file, self.table_file}, named)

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
            self.assertEqual(sorted(tx.keys(sr.kind_of(STEP))), [sr._name(b) for b in sr.blocks(self.rooms, self.body)])

    def test_another_library_is_another_key_for_every_window(self):
        blocks = sr.blocks(self.rooms, self.body)
        running = land_pieces.libraries()
        for name, value in running.items():
            with mock.patch.object(land_pieces, "libraries", lambda: dict(running, **{name: value + "1"})):
                other = sr.window_keys(blocks, self.rooms, self.body, Land([], {}), {"code": "c"})
            self.assertEqual(set(other), set(self.keys))
            self.assertFalse([block for block in blocks if other[block] == self.keys[block]], name)

    def test_an_unknown_value_cannot_be_keyed(self):
        with self.assertRaises(TypeError):
            sr.window_keys(sr.blocks(self.rooms, self.body), self.rooms, self.body, Land([], {}), {"code": object()})


class PassesKeepTheirOwnWindows(unittest.TestCase):
    """A bake solves the windows once a pass, each pass on its own values: every pass reads back its own windows of the bake before."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.rooms = {"1": room(10, 10), "2": room(11, 10), "3": room(600, 10), "4": room(601, 600)}
        self.body = set(self.rooms)
        self.blocks = sr.blocks(self.rooms, self.body)
        self.store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(self.store.close)
        self.hand = os.path.join(self.tmp.name, "hand.json")
        with open(self.hand, "w") as handle:
            handle.write("1")

    def solve_as(self, name):
        def solve(mine, block):
            with open(self.hand) as handle:
                return [name, block, handle.read(), sorted((i, r["terrain"]) for i, r in mine.rooms.items() if sr.in_window(r, block))]
        return solve

    def keys(self, name):
        args, shifts = PASSES[name]
        shared = {"args": dict(sorted(vars(args).items()), story_shifts=None), "story_shifts": shifts}
        return sr.window_keys(self.blocks, self.rooms, self.body, Land([], {}), shared)

    def run_pass(self, name, keys=None):
        ctx = types.SimpleNamespace(rooms=self.rooms, spaces={}, spaces_source={}, recipe={})
        regions = sr.Regions(self.solve_as(name), ctx, self.rooms, self.body, step=sr.step_of(PASSES[name][0]), keys=keys or self.keys(name), store=self.store)
        return regions, regions.take()

    def bake(self):
        return {name: self.run_pass(name) for name in PASSES}

    def test_every_pass_has_a_step_of_its_own(self):
        steps = [sr.step_of(args) for args, _ in PASSES.values()]
        self.assertEqual(len(set(steps)), len(PASSES))
        self.assertEqual(len({sr.kind_of(step) for step in steps}), len(PASSES))
        self.assertIsNone(sr.step_of(pass_args(kept=False)))

    def test_a_second_bake_of_the_same_inputs_solves_no_window(self):
        first = self.bake()
        second = self.bake()
        for name in PASSES:
            self.assertEqual(sorted(first[name][0].solving), self.blocks, name)
            self.assertEqual(second[name][0].solving, [], name)
            self.assertEqual(second[name][1], first[name][1], name)
            self.assertTrue(all(result[0] == name for result in second[name][1].values()), name)

    def test_the_passes_do_not_overwrite_each_other(self):
        self.bake()
        with self.store.tx() as tx:
            for name, (args, _) in PASSES.items():
                kind, keys = sr.kind_of(sr.step_of(args)), self.keys(name)
                self.assertEqual(sorted(tx.keys(kind)), sorted(sr._name(b) for b in self.blocks), name)
                for block in self.blocks:
                    self.assertEqual(pickle.loads(tx.get_bytes(kind, sr._name(block)))["inputs"], keys[block], name)

    def test_no_pass_reads_another_passes_piece(self):
        same = self.keys("real")
        self.run_pass("real", same)
        regions, results = self.run_pass("second trial", same)
        self.assertEqual(sorted(regions.solving), self.blocks)
        self.assertTrue(all(result[0] == "second trial" for result in results.values()))

    def test_an_edit_in_one_block_solves_that_blocks_windows_again_and_no_other(self):
        self.bake()
        self.rooms["4"] = room(601, 600, "MOUNTAINS")
        holding = sorted(b for b in self.blocks if sr.in_window(self.rooms["4"], b))
        self.assertTrue(0 < len(holding) < len(self.blocks))
        for name, (regions, results) in self.bake().items():
            self.assertEqual(sorted(regions.solving), holding, name)
            self.assertIn(("4", "MOUNTAINS"), results[sr.block_of(self.rooms["4"])][3], name)

    def test_a_pass_that_reads_a_window_back_holds_the_code_its_making_ran(self):
        self.bake()
        for name in PASSES:
            with code_ran.step("story") as record:
                regions, _ = self.run_pass(name)
            self.assertEqual(regions.solving, [], name)
            self.assertTrue([f for f in record.files if f.endswith("test_solve_regions.py")], name)

    def test_a_window_whose_code_set_changed_is_solved_again(self):
        self.bake()
        with mock.patch.object(code_ran, "unchanged", return_value=False):
            regions, _ = self.run_pass("real")
        self.assertEqual(sorted(regions.solving), self.blocks)

    def test_a_window_without_a_code_set_is_solved_again(self):
        self.bake()
        step = sr.step_of(PASSES["real"][0])
        with self.store.tx() as tx:
            for block in self.blocks:
                piece = pickle.loads(tx.get_bytes(sr.kind_of(step), sr._name(block)))
                piece.pop("code_set")
                tx.put_bytes(sr.kind_of(step), sr._name(block), pickle.dumps(piece, protocol=5), step)
        regions, _ = self.run_pass("real")
        self.assertEqual(sorted(regions.solving), self.blocks)

    def test_a_pass_without_a_step_keeps_nothing(self):
        ctx = types.SimpleNamespace(rooms=self.rooms, spaces={}, spaces_source={}, recipe={})
        for _ in range(2):
            regions = sr.Regions(self.solve_as("real"), ctx, self.rooms, self.body)
            regions.take()
            self.assertEqual(sorted(regions.solving), self.blocks)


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

    def shifted(self, shifts):
        return sr.window_keys(self.blocks, self.rooms, self.body, Land([], {}), {"code": "c", "story_shifts": shifts})

    def test_a_rooms_floor_shift_moves_only_the_windows_that_hold_it(self):
        before, after = self.shifted({"1": 1.0}), self.shifted({"1": 1.0, "3": 2.0})
        self.assertEqual({b for b in self.blocks if before[b] != after[b]}, {b for b in self.blocks if sr.in_window(self.rooms["3"], b)})

    def test_a_pass_handed_no_shifts_is_not_a_pass_handed_none_that_move(self):
        none, empty = self.shifted(None), self.shifted({})
        self.assertTrue(all(none[b] != empty[b] for b in self.blocks))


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




class SettleAndSpacesBeyondTheWindow(unittest.TestCase):
    """What a window's key takes from beyond its rooms: the settle row of a room a hand statement ties to one of its rooms, a chasm naming
    one of its rooms, a space a gem links to a space it holds; and a field it withholds stops the solve that uses it."""

    def setUp(self):
        self.rooms = {"1": room(10, 10), "2": room(600, 10), "3": room(11, 10)}
        self.rooms["3"]["exits"] = [("east", ["4"], [])]
        self.rooms["4"] = dict(room(12, 10), name="A field", exits=[])
        for r in self.rooms.values():
            r.setdefault("name", "A field")
        self.body = set(self.rooms)
        self.blocks = sr.blocks(self.rooms, self.body)
        self.near, self.far = (sr.block_of(self.rooms[i]) for i in ("1", "2"))

    def keys(self, settle=None, spaces=None, statements=(), linked=()):
        return sr.window_keys(self.blocks, self.rooms, self.body, Land([], {}), {"code": "c"}, part=settle_rows.solve_part(settle),
                              spaces=spaces, statements=statements, linked=linked)

    def moved(self, before, after):
        return sorted(b for b in self.blocks if before[b] != after[b])

    def test_a_statement_ties_a_far_rooms_settle_row_to_the_window(self):
        tie = [{"rooms": ["1", "2"]}]
        self.assertEqual(self.moved(self.keys({"under": []}, statements=tie), self.keys({"under": [["2", "x", "y", "z"]]}, statements=tie)),
                         sorted({self.near, self.far}))
        self.assertEqual(self.moved(self.keys({"under": []}), self.keys({"under": [["2", "x", "y", "z"]]})), [self.far])

    def test_a_chasm_beyond_the_window_moves_the_window_holding_a_room_it_names(self):
        self.rooms["4"].update(x=700)
        self.blocks = sr.blocks(self.rooms, self.body)
        self.assertIn(self.near, self.moved(self.keys({"fall_cells": []}), self.keys({"fall_cells": ["4"]})))

    def test_a_space_a_gem_links_to_a_space_of_the_window_is_the_windows(self):
        spaces = {"space:near": {"rooms": {"1"}, "front": "1"}, "space:far": {"rooms": {"2"}, "front": "2"}}
        linked = [["space:far", "space:near"]]
        without = {k: v for k, v in spaces.items() if k != "space:far"}
        self.assertIn(self.near, self.moved(self.keys(spaces=spaces, linked=linked), self.keys(spaces=without, linked=linked)))
        self.assertNotIn(self.near, self.moved(self.keys(spaces=spaces), self.keys(spaces=without)))

    def test_a_withheld_field_stops_the_solve_that_uses_it(self):
        held = Withheld("paths")
        for use in (bool, len, list, lambda v: v or {}, lambda v: v.get("x"), lambda v: "x" in v, lambda v: v == {}):
            with self.assertRaises(RuntimeError):
                use(held)


if __name__ == "__main__":
    unittest.main()
