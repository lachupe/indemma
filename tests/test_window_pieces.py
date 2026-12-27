"""bake/land/window_pieces.py and the Regions of bake/land/solve_regions.py: every window prepares, and is solved again only where a value of its problem,
the code that ran inside its solve or a file that solve used moved; what is read back is completed with this bake's map and hands its files and its
code on. The windows here prepare and solve small made-up problems in the bake's own forked workers, on a store of the test's own."""
import dataclasses
import os
import pickle
import shutil
import tempfile
import types
import unittest
from collections import OrderedDict
from unittest import mock

import numpy as np

from bake.land import solve_regions as sr
from bake.land import window_pieces, window_solve
from bake.land.held import Asked, Held
from bake.land.window_pieces import value_bytes
from bake.shared import code_ran, common, native, native_cache, piece_runner, surface_resume
from bake.shared.store import Store

STEP, OTHER_STEP = "solve_regions.land.real", "solve_regions.land.trial-a"


class ValueBytes(unittest.TestCase):
    def test_no_two_values_share_a_form(self):
        values = [None, False, True, 0, 1, -1, 10, 0.0, -0.0, 1.0, float("inf"), "", "1", "i1;", "none", (), [], {}, set(), (1,), [1], {1}, {1: 2},
                  [(1, 2)], [[1], [2]], [[1, 2]], [[1, 2], []], ["ab", "c"], ["a", "bc"], {"a": None}, {"a": 0}, np.float64(1.0), np.float32(1.0), np.int64(1),
                  np.zeros(2), np.zeros((2, 1)), np.zeros(2, np.float32), np.array([0.0, -0.0]), {(1, 2): 3}, {1: {2: 3}}, {frozenset({1})}, {(1,)},
                  Held("rooms", {"1": 2}, {"1"}), Held("rooms", {"1": 2}, {"1", "9"}), Asked("rooms", {"1": 2}, {"1"}), Asked("rooms", {"1": 2}, {"1", "9"})]
        said = {}
        for value in values:
            said.setdefault(value_bytes(value), []).append(value)
        self.assertEqual([same for same in said.values() if len(same) > 1], [])

    def test_an_order_nothing_can_follow_does_not_count(self):
        names = ["%d" % n for n in range(200)]
        self.assertEqual(value_bytes(set(names)), value_bytes(frozenset(reversed(names))))
        forward, back = {name: 1.5 for name in names}, {name: 1.5 for name in reversed(names)}
        self.assertEqual(value_bytes(Asked("prior", forward, set(names))), value_bytes(Asked("prior", back, frozenset(reversed(names)))))

    def test_an_order_a_solve_can_follow_counts(self):
        one, other = {"1": 1, "2": 2}, {"2": 2, "1": 1}
        self.assertNotEqual(value_bytes([1, 2]), value_bytes([2, 1]))
        self.assertNotEqual(value_bytes(one), value_bytes(other))
        self.assertNotEqual(value_bytes(Held("rooms", one, one.keys())), value_bytes(Held("rooms", other, other.keys())))

    def test_equal_values_have_one_form_however_they_are_stored(self):
        grid = np.arange(12.0).reshape(3, 4)
        self.assertEqual(value_bytes(grid[:, ::2]), value_bytes(grid[:, ::2].copy()))
        self.assertEqual(value_bytes(np.asfortranarray(grid)), value_bytes(grid))
        self.assertEqual(value_bytes(OrderedDict(a=1)), value_bytes({"a": 1}))
        shared = ["a"]
        self.assertEqual(value_bytes([shared, shared]), value_bytes([["a"], ["a"]]))
        self.assertEqual(value_bytes(pickle.loads(pickle.dumps([1.5, (2, "x"), {"y"}]))), value_bytes([1.5, (2, "x"), {"y"}]))

    def test_a_value_without_a_form_is_refused(self):
        for value in (object(), lambda: 1, [object()], {"a": type}, np.array([object()], object), b"raw"):
            with self.assertRaises(TypeError):
                value_bytes(value)


@dataclasses.dataclass(frozen=True)
class Small:
    rooms: Held
    shifts: dict | None


def solve(problem):
    return {"names": [room["name"] for room in problem.rooms.values()], "shifts": problem.shifts}


def water():
    return common.WATERY


def completed(solved, beside):
    return dict(solved, beside=beside)


class Fixture(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.rooms = {name: {"name": name, "x": x, "y": 10, "z": 0} for name, x in (("1", 10), ("2", 11), ("3", 600), ("4", 1200))}
        self.beside, self.shifts, self.solve, self.prepared_from = "map one", None, solve, None
        self.store = Store(os.path.join(self.folder, "store.sqlite"))
        self.addCleanup(self.store.close)

    def file(self, name, text="1"):
        path = os.path.join(self.folder, name)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
        return path

    def prepare(self, ctx, block):
        if self.prepared_from:
            with open(self.prepared_from, encoding="utf-8") as handle:
                handle.read()
        inside = {i for i, room in ctx.rooms.items() if sr.in_window(room, block)}
        return Small(Held("rooms", ctx.rooms, inside), self.shifts), self.beside

    def run_pass(self, step=STEP):
        with mock.patch.object(window_solve, "solve", self.solve):
            regions = sr.Regions(self.prepare, completed, types.SimpleNamespace(rooms=self.rooms, initials=None), self.rooms, set(self.rooms), step=step,
                                 store=self.store if step else None)
            return regions, regions.take()

    def piece(self, block, step=STEP):
        return self.store.reader().get_bytes(sr.kind_of(step), sr._name(block))

    def rows(self):
        return self.store.db.execute("SELECT kind, key, hash, seq FROM piece ORDER BY kind, key").fetchall()

    def assert_solved_all(self, regions, why):
        self.assertEqual((regions.solving, regions.reused), (regions.blocks, []))
        self.assertEqual(set(regions.why.values()), {why})


class KeptWindows(Fixture):
    def test_the_same_problem_is_read_back_and_moves_no_piece(self):
        first, solved = self.run_pass()
        rows = self.rows()
        self.assert_solved_all(first, "nothing kept")
        again, held = self.run_pass()
        self.assertEqual((again.solving, again.reused, again.why), ([], again.blocks, {}))
        self.assertEqual(held, solved)
        self.assertEqual(self.rows(), rows)

    def test_what_is_read_back_is_completed_with_the_map_of_this_bake(self):
        self.run_pass()
        self.beside = "map two"
        regions, results = self.run_pass()
        self.assertEqual(regions.solving, [])
        self.assertEqual({payload["beside"] for payload in results.values()}, {"map two"})

    def test_a_moved_value_solves_the_windows_that_hold_it_and_names_the_field(self):
        self.run_pass()
        self.rooms["3"]["name"] = "moved"
        regions, results = self.run_pass()
        block = sr.block_of(self.rooms["3"])
        self.assertEqual(regions.solving, [b for b in regions.blocks if sr.in_window(self.rooms["3"], b)])
        self.assertLess(len(regions.solving), len(regions.blocks))
        self.assertEqual((set(regions.why.values()), results[block]["names"]), ({"rooms"}, ["moved"]))

    def test_a_pass_handed_no_shifts_is_not_one_handed_none_that_move(self):
        self.run_pass()
        self.shifts = {}
        self.assert_solved_all(self.run_pass()[0], "shifts")

    def test_each_pass_reads_back_its_own_windows(self):
        self.run_pass(OTHER_STEP)
        self.shifts = {"1": 1.0}
        self.assert_solved_all(self.run_pass()[0], "nothing kept")
        self.assertEqual(self.run_pass()[0].solving, [])
        self.shifts = None
        self.assertEqual(self.run_pass(OTHER_STEP)[0].solving, [])

    def test_a_complete_window_skips_even_the_initial_lookup(self):
        regions, solved = self.run_pass()
        block = regions.blocks[0]
        was = window_pieces.kept(self.piece(block), lambda name: code_ran.load(self.store.reader(), STEP, name))
        ctx = types.SimpleNamespace(rooms=self.rooms)
        hit = window_pieces.window(self.prepare, completed, ctx, block, was, initial=object(), capture=True)
        self.assertEqual(hit.payload, solved[block])
        self.assertEqual((hit.piece, hit.initial, hit.initial_reused), (None, None, False))

    def test_a_pass_without_a_step_solves_all_and_keeps_nothing(self):
        for _ in range(2):
            regions, results = self.run_pass(None)
            self.assert_solved_all(regions, "nothing kept")
            self.assertEqual(sorted(results), regions.blocks)
        self.assertEqual(self.rows(), [])

    def test_windows_come_and_go(self):
        self.run_pass()
        gone = self.rooms.pop("3")
        self.assertEqual(self.run_pass()[0].solving, [])
        self.assertIsNone(self.piece(sr.block_of(gone)))
        self.rooms = {"3": gone, **self.rooms}
        regions, _ = self.run_pass()
        self.assertEqual(regions.why, {sr.block_of(gone): "nothing kept"})

    def test_a_piece_of_another_shape_is_solved_again_and_replaced(self):
        regions, _ = self.run_pass()
        block, other = regions.blocks[:2]
        name = pickle.loads(self.piece(block))["code_set"]
        with self.store.tx() as tx:
            tx.put_bytes(sr.kind_of(STEP), sr._name(block), pickle.dumps({"inputs": "key", "reads": [], "result": {}, "code_set": name}), STEP)
            tx.put_bytes(sr.kind_of(STEP), sr._name(other), pickle.dumps({k: v for k, v in pickle.loads(self.piece(other)).items() if k != "reads"}), STEP)
        self.assertEqual(self.run_pass()[0].why, {block: "nothing kept", other: "nothing kept"})
        self.assertEqual(self.run_pass()[0].solving, [])

    def test_a_pass_that_breaks_leaves_the_kept_windows_as_they_were(self):
        self.run_pass()
        rows, block = self.rows(), sr.block_of(self.rooms["3"])
        self.rooms["1"]["name"] = self.rooms["3"]["name"] = "moved"

        def breaks(problem):
            if "3" in set(problem.rooms):
                raise ValueError("broken")
            return solve(problem)
        self.solve = breaks
        outer = code_ran.current()
        with self.assertRaises(ValueError):
            self.run_pass()
        self.assertIs(code_ran.current(), outer)
        self.assertEqual(self.rows(), rows)
        self.solve = solve
        self.assertIn(block, self.run_pass()[0].solving)

    def test_other_versions_or_switches_solve_every_window(self):
        self.run_pass()
        with mock.patch.object(code_ran, "interpreter", return_value="another python"):
            self.assert_solved_all(self.run_pass()[0], "python and numpy")
        self.run_pass()
        with mock.patch.dict(os.environ, {"PYTHONHASHSEED": "7"}):
            self.assert_solved_all(self.run_pass()[0], "switches")
        self.run_pass()
        with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
            self.assert_solved_all(self.run_pass()[0], "kernel")


class FilesAndCode(Fixture):
    """What a solve uses beside its problem names itself: a file it opens, one another call read before it in the same process, a kernel, its code."""

    def scratch_apart(self):
        scratch = os.path.join(self.folder, "scratch")
        os.mkdir(scratch)
        patch = mock.patch.dict(os.environ, {"SCRATCH": scratch})
        patch.start()
        self.addCleanup(patch.stop)

    def opening(self, path):
        def solve_from_a_file(problem):
            with open(path, encoding="utf-8") as handle:
                return dict(solve(problem), read=handle.read())
        return solve_from_a_file

    def named(self, block):
        return {row[1] for row in pickle.loads(self.piece(block))["reads"]}

    def test_a_file_the_solve_opens_is_named_and_wakes_the_window(self):
        self.scratch_apart()
        path = self.file("hand.json")
        self.solve = self.opening(path)
        regions, _ = self.run_pass()
        self.assertTrue(all(path in self.named(block) for block in regions.blocks))
        self.assertEqual(self.run_pass()[0].solving, [])
        self.file("hand.json", "22")
        regions, results = self.run_pass()
        self.assert_solved_all(regions, "file " + path)
        self.assertEqual({payload["read"] for payload in results.values()}, {"22"})

    def test_a_table_that_was_in_memory_before_the_windows_is_named_and_wakes_them(self):
        self.scratch_apart()
        path = self.file("table.json")

        @code_ran.memo()
        def table():
            with open(path, encoding="utf-8") as handle:
                return handle.read()
        table()
        self.solve = lambda problem: dict(solve(problem), read=table())
        regions, _ = self.run_pass()
        self.assertTrue(all(path in self.named(block) for block in regions.blocks))
        self.file("table.json", "22")
        table.cache_clear()
        table()
        regions, results = self.run_pass()
        self.assert_solved_all(regions, "file " + path)
        self.assertEqual({payload["read"] for payload in results.values()}, {"22"})

    def test_a_file_a_module_read_at_its_import_wakes_the_windows(self):
        self.solve = lambda problem: dict(solve(problem), wet=[terrain for terrain in ("FIELD", "WATER") if terrain in water()])
        regions, _ = self.run_pass()
        word_list = "checkout/data/vocab/terrain_kinds.json"
        named = self.named(regions.blocks[0])
        self.assertIn(word_list, named)
        other = os.path.join(self.folder, "checkout")
        for name in named:
            path = os.path.join(other, os.path.relpath(name, "checkout"))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            shutil.copy(os.path.join(common.PROJECT, os.path.relpath(name, "checkout")), path)
        with mock.patch.dict(window_pieces.PATHS, {"checkout": other}):
            self.assertEqual(self.run_pass()[0].solving, [])
            with open(os.path.join(other, os.path.relpath(word_list, "checkout")), "a", encoding="utf-8") as handle:
                handle.write(" ")
            self.assert_solved_all(self.run_pass()[0], "file " + word_list)

    @unittest.skipUnless(native_cache.compiler_for("c"), "no C compiler")
    def test_another_compiler_solves_every_window(self):
        with mock.patch.dict(os.environ, {"MUME_CACHE": os.path.join(self.folder, "cache")}), mock.patch.dict(native._LOADED, clear=True):
            self.run_pass()
            self.assertEqual(self.run_pass()[0].solving, [])
            with mock.patch.object(native_cache, "compiler_version", return_value="another compiler"):
                self.assert_solved_all(self.run_pass()[0], "kernel")

    @unittest.skipUnless(native_cache.compiler_for("c"), "no C compiler")
    def test_the_kernel_that_counts_is_the_one_that_runs(self):
        with mock.patch.dict(os.environ, {"MUME_CACHE": os.path.join(self.folder, "cache")}), mock.patch.dict(native._LOADED, clear=True):
            with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
                loop = window_pieces.kernel_running()
            built = window_pieces.kernel_running()
            with mock.patch.object(native_cache, "compiler_version", return_value="another compiler"):
                self.assertEqual(window_pieces.kernel_running(), built)
            with mock.patch.dict(native._LOADED, {"story_sweeps": None}):
                failed = window_pieces.kernel_running()
        self.assertEqual((loop["kernel"], loop["library"], failed["kernel"], failed["library"]), ("python", None, "python", None))
        self.assertEqual((built["kernel"], built["library"].startswith("story_sweeps-")), ("c", True))

    def test_initial_heights_hand_on_reads_and_reject_stale_files_or_code(self):
        self.scratch_apart()
        path = self.file("rise")
        problem = self.prepare(types.SimpleNamespace(rooms=self.rooms), (0, 0))[0]
        sums = window_pieces.window_sums(problem)

        def initial(_problem):
            with open(path, encoding="utf-8") as handle:
                return handle.read()

        def adjust(problem, first):
            return dict(solve(problem), height=first)

        with mock.patch.object(window_solve, "initial", initial), mock.patch.object(window_solve, "solve", adjust):
            captured = window_pieces.recorded_solve(problem, sums, capture=True)
            saved = captured.initial
            self.assertIn(path, {row[1] for row in saved.files})
            with surface_resume.making("story", callers=False) as (made, record):
                reused = window_pieces.recorded_solve(problem, sums, initial=saved)
                code = record.code()
            self.assertTrue(reused.initial_reused)
            self.assertEqual(reused[:3], captured[:3])
            self.assertIn(path, {row[1] for row in made.fingerprint()})
            self.assertLessEqual(saved.code.keys(), code.keys())
            for stale in (saved._replace(code=dict.fromkeys(saved.code, "changed")), saved._replace(files=None)):
                rebuilt = window_pieces.recorded_solve(problem, sums, initial=stale, capture=True)
                self.assertEqual(rebuilt, captured)
            self.file("rise", "22")
            rebuilt = window_pieces.recorded_solve(problem, sums, initial=saved, capture=True)
            self.assertFalse(rebuilt.initial_reused)
            self.assertNotEqual(rebuilt.initial.files, saved.files)
            self.assertEqual(pickle.loads(rebuilt.result)["height"], "22")

    def test_code_changed_during_the_first_solve_stays_changed_in_the_completed_window(self):
        problem = self.prepare(types.SimpleNamespace(rooms=self.rooms), (0, 0))[0]
        sums = window_pieces.window_sums(problem)
        name = "bake/land/room_heights.py"
        with mock.patch.object(window_solve, "initial", return_value={}), mock.patch.object(window_solve, "solve", return_value={}), \
                mock.patch.object(code_ran.Run, "code", side_effect=[{name: code_ran.CHANGED}, {name: "new"}]):
            solved = window_pieces.recorded_solve(problem, sums, capture=True)
        self.assertEqual(solved.code[name], code_ran.CHANGED)

    def test_a_file_only_the_preparing_opens_wakes_nothing(self):
        self.prepared_from = self.file("map.txt")
        regions, _ = self.run_pass()
        self.assertFalse(any(self.prepared_from in self.named(block) for block in regions.blocks))
        self.file("map.txt", "22")
        self.assertEqual(self.run_pass()[0].solving, [])

    def test_the_windows_of_one_worker_name_what_windows_of_their_own_worker_name(self):
        path = self.file("hand.json")
        self.solve = self.opening(path)
        held = []
        for workers in (1, 2, 4):
            with mock.patch.object(piece_runner, "workers_for", mock.Mock(return_value=workers)):
                regions, _ = self.run_pass()
            held.append([self.piece(block) for block in regions.blocks])
            with self.store.tx() as tx:
                for block in regions.blocks:
                    tx.remove(sr.kind_of(STEP), sr._name(block), STEP)
        self.assertEqual(held[0], held[1])
        self.assertEqual(held[0], held[2])

    def test_the_code_is_what_ran_inside_the_solve(self):
        def with_the_kernel(problem):
            native.story_sweeps()
            return solve(problem)
        self.solve = with_the_kernel
        regions, _ = self.run_pass()
        tx = self.store.reader()
        for block in regions.blocks:
            code = code_ran.load(tx, STEP, pickle.loads(self.piece(block))["code_set"])
            self.assertIn("tests/test_window_pieces.py", code)
            self.assertIn("bake/shared/native.py", code)
            self.assertIn("bake/shared/native_cache.py", code)
            self.assertEqual("bake/shared/story_sweeps.c" in code, native.library("story_sweeps") is not None)
            self.assertTrue({"bake/land/solve_regions.py", "bake/land/window_pieces.py"}.isdisjoint(code))

    def test_other_code_solves_the_windows_that_ran_it(self):
        self.run_pass()
        with mock.patch.object(code_ran, "changed_files", lambda recorded, *a, **k: [name for name in recorded if name == "tests/test_window_pieces.py"]):
            self.assert_solved_all(self.run_pass()[0], "code tests/test_window_pieces.py")

    def test_a_code_set_no_window_names_leaves_the_store(self):
        self.run_pass()
        self.solve = lambda problem: dict(solve(problem), block=sr.block_of({"x": 1, "y": 1}))
        self.rooms = {i: dict(room, name=room["name"] + "!") for i, room in self.rooms.items()}
        regions, _ = self.run_pass()
        named = {pickle.loads(self.piece(block))["code_set"] for block in regions.blocks}
        self.assertEqual(set(self.store.reader().keys(code_ran.kind_of(STEP))), named)

    def test_a_window_read_back_hands_its_files_and_its_code_on(self):
        path = self.file("hand.json")
        self.solve = self.opening(path)
        self.run_pass()
        with surface_resume.making("story", callers=False) as (made, record):
            regions, _ = self.run_pass()
            code = record.code()
        self.assertEqual(regions.solving, [])
        self.assertIn(path, {row[1] for row in made.fingerprint()})
        for block in regions.blocks:
            held = code_ran.load(self.store.reader(), STEP, pickle.loads(self.piece(block))["code_set"])
            self.assertLessEqual(held.keys(), code.keys())

    def test_a_solve_that_asks_the_store_stops(self):
        def asks(problem):
            store = Store(self.store.path, create=False)
            try:
                store.reader().get("relief", "one")
            finally:
                store.close()
            return solve(problem)
        self.solve = asks
        with self.assertRaisesRegex(RuntimeError, "relief"):
            self.run_pass()


if __name__ == "__main__":
    unittest.main()
