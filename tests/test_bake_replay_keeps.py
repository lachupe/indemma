"""PERF.79: a bake of unchanged inputs replays what it kept. The release's kept states (the stamp, the surface before the notch) are
stage 1's own (its out/, --keep) and stage 2 reads them from its in/ (--kept) or fails; the reads a kept result is checked by name a file
beside a handed one by the handed name, and leave out the memos' own folders and the import system's listings.

    python3 -m unittest tests.test_bake_replay_keeps
"""
import argparse
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)
from bake import recipe
from tests import scratch_tree  # noqa: E402
from bake.shared import code_ran, paths, reads, surface_resume, tile_keep  # noqa: E402
from bake.shared.store import ENV as STORE_ENV  # noqa: E402


def args(**more):
    values = {"tile_pieces": "land", "story_shifts_only": False}
    values.update(more)
    return argparse.Namespace(**values)


class Keeps(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        store = os.path.join(self.tmp.name, "store", "pieces.sqlite")
        patch = mock.patch.dict(os.environ, {STORE_ENV: store, "MUME_CACHE": os.path.join(self.tmp.name, "cache"),
                                             "SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.store = store

    def test_stage_one_keeps_in_its_folder_and_stage_two_only_reads(self):
        self.assertEqual(tile_keep.resume_of(args(keep="5/out/keep")), surface_resume.Keep("5/out/keep"))
        self.assertEqual(tile_keep.resume_of(args(tile_pieces="world", kept="7/in/keep")), surface_resume.Keep("7/in/keep", fixed=True))
        self.assertIsNone(tile_keep.resume_of(args(keep="k", story_shifts_only=True)))
        self.assertIsNone(tile_keep.resume_of(args(keep="k", tile_pieces=None)))
        self.assertIsNone(tile_keep.resume_of(args()))

    def test_the_release_recipe_keeps_in_stage_ones_folder_and_reads_in_stage_twos(self):
        common = dict(arda="a")
        land = recipe.command("release-land", "map", "out", **common)
        world = recipe.command("release-world", "map", "out", **common)
        self.assertIn("--keep-store", land)
        self.assertNotIn("--kept-store", land)
        self.assertNotIn("--keep", land)
        self.assertIn("--kept-store", world)
        self.assertNotIn("--keep-store", world)
        self.assertNotIn("--kept", world)

    def test_a_state_kept_by_stage_one_is_read_by_stage_two_and_a_miss_fails_it(self):
        keep = os.path.join(self.tmp.name, "5", "out", "keep")
        parts = surface_resume.key_parts("fine stamp", {"rooms": {"1": 2.0}})
        key = surface_resume.key_of_parts(parts)
        tile_keep.resume_of(args(keep=keep)).within("stamp").save(key, {"state": 1}, parts, code=code_ran.sums([os.path.abspath(__file__)]))
        kept = tile_keep.resume_of(args(tile_pieces="world", kept=keep)).within("stamp")
        said = []
        self.assertEqual(kept.load(key, parts, said.append), {"state": 1})
        self.assertEqual(said, [])
        other = surface_resume.key_of_parts(surface_resume.key_parts("fine stamp", {"rooms": {"1": 3.0}}))
        with self.assertRaises(surface_resume.NotKept):
            kept.load(other)
        with self.assertRaises(surface_resume.NotKept):
            kept.save(other, {"state": 2})

    def test_kept_stages_require_measured_house_models_before_surface_lookup(self):
        from bake.surface import surface_bake, surface_io

        model = "res://assets/house.glb"
        houses = [{"model": model, "rooms": ["1"]}]
        keep = surface_resume.Keep(self.tmp.name)
        kept = keep._replace(fixed=True)

        def inputs(resume, size):
            solved = {"mode": "release", "resume": resume, "room_cells": [], "ledges": [1] if resume.fixed else []}
            with mock.patch.object(surface_io, "edge_houses", return_value=houses), mock.patch.object(surface_io, "model_size", return_value=size), \
                    mock.patch.object(surface_bake, "build", return_value={}) as build:
                surface_io.surface_stage(solved, {}, [], {}, {}, {}, {}, set(), [[0]], None, {}, 1, None, 1)
                return build.call_args.args[0]

        for stage in (keep, kept):
            with self.assertRaisesRegex(ValueError, "house.glb"):
                inputs(stage, None)
        size = (3.0, 4.0, 5.0)
        first = surface_resume.key_of(inputs(keep, size), "release", None)
        self.assertEqual(first, surface_resume.key_of(inputs(kept, size), "release", None))
        self.assertNotEqual(first, surface_resume.key_of(inputs(kept, (6.0, 4.0, 5.0)), "release", None))


class KeyHoldsEveryInput(unittest.TestCase):
    """H1 of the review: a kept state's key holds the C and C++ kernels its code compiles; beside it, the data files the code reads at
    its import or while it runs, in this process or a forked worker (the process's recording, which runs for the whole bake, and the
    making's), are checked before a read back."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patch = mock.patch.dict(os.environ, {STORE_ENV: os.path.join(self.tmp.name, "store", "pieces.sqlite"),
                                             "MUME_CACHE": os.path.join(self.tmp.name, "cache"),
                                             "SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.folder = os.path.join(self.tmp.name, "keep", "stamp")
        self.data = os.path.join(self.tmp.name, "data", "words.json")
        os.makedirs(os.path.dirname(self.data))
        self.write('{"fall": 2.0}')

    def write(self, text):
        with open(self.data, "w") as handle:
            handle.write(text)

    def test_a_state_is_read_back_only_while_the_code_of_its_making_has_its_sums(self):
        folder = scratch_tree.folder("made_by_")
        self.addCleanup(shutil.rmtree, folder)
        module = os.path.join(folder, "made_by.py")
        with open(module, "w") as handle:
            handle.write("def make():\n    return 1\n")
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        surface_resume.save(self.folder, key, {"state": 1}, parts, code=code_ran.sums([module]))
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        with open(module, "w") as handle:
            handle.write("def make():\n    return 22\n")
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_state_whose_inner_steps_file_is_edited_is_made_again(self):
        folder = scratch_tree.folder("made_by_")
        self.addCleanup(shutil.rmtree, folder)
        module = os.path.join(folder, "inner_made_%d.py" % os.getpid())
        with open(module, "w") as handle:
            handle.write("def make():\n    return 1\n")
        sys.path.insert(0, folder)
        self.addCleanup(sys.path.remove, folder)
        inner = __import__(os.path.basename(module)[:-3])
        self.addCleanup(sys.modules.pop, inner.__name__, None)
        parts = surface_resume.key_parts("surface state", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        with surface_resume.making("surface state") as (made, record):
            with code_ran.step("inner"):
                inner.make()
        surface_resume.save(self.folder, key, {"state": 1}, parts, reads=reads.data_fingerprint(made), code=record.code())
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        with open(module, "w") as handle:
            handle.write("def make():\n    return 22\n")
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_save_that_dies_before_its_state_is_written_leaves_nothing_to_read_back(self):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        code = code_ran.sums([os.path.abspath(__file__)])
        surface_resume.save(self.folder, key, {"state": 1}, parts, code=code)
        with mock.patch.object(surface_resume.pickle, "dumps", side_effect=OSError("killed")):
            with self.assertRaises(OSError):
                surface_resume.save(self.folder, key, {"state": 2}, parts, code=code)
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_state_without_a_code_set_is_not_read_back(self):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        surface_resume.save(self.folder, key, {"state": 1}, parts)
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_module_imported_lazily_after_the_windows_counts_its_data_file(self):
        import importlib
        package = os.path.join(self.tmp.name, "lazy")
        os.makedirs(package)
        with open(os.path.join(package, "lazy_words_%d.py" % os.getpid()), "w") as handle:
            handle.write("import json\nwith open(%r) as handle:\n    WORDS = json.load(handle)\n" % self.data)
        process = reads.start()
        self.addCleanup(reads.stop, process)
        sys.path.insert(0, package)
        self.addCleanup(sys.path.remove, package)
        with mock.patch.object(reads, "_PROCESS", [process]):
            importlib.import_module("lazy_words_%d" % os.getpid())
            key, parts = self.keep()
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def keep(self, made=None):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        surface_resume.save(self.folder, key, {"state": 1}, parts, reads=reads.data_fingerprint(made), code=code_ran.sums([os.path.abspath(__file__)]))
        return key, parts

    def test_a_file_read_while_making_the_state_misses_when_it_changes(self):
        with reads.recording() as made:
            with open(self.data) as handle:
                handle.read()
        key, parts = self.keep(made)
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        said = []
        self.assertIsNone(surface_resume.load(self.folder, key, parts, said.append))
        self.assertIn(self.data, said[0])

    def test_a_file_only_a_forked_worker_read_misses_when_it_changes(self):
        with reads.recording() as made:
            child = os.fork()
            if child == 0:
                try:
                    with open(self.data) as handle:
                        handle.read()
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
        self.assertIn(("f", os.path.abspath(self.data)), made.reads)
        key, parts = self.keep(made)
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_forked_worker_spools_no_scratch_code_or_memo_read(self):
        scratch = os.path.join(paths.scratch(), "release-bake.A", "x.json")
        os.makedirs(os.path.dirname(scratch))
        entry = os.path.join(paths.cache(), "bake-story", "k.pkl")
        os.makedirs(os.path.dirname(entry))
        for path in (scratch, entry):
            open(path, "w").close()
        with reads.recording() as made:
            child = os.fork()
            if child == 0:
                try:
                    for path in (scratch, entry, reads.__file__):
                        open(path).close()
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
        with open(made.spool) as handle:
            self.assertEqual(handle.read(), "")

    def test_a_file_read_at_import_misses_when_it_changes(self):
        at_import = reads.Recording()
        at_import.add("f", self.data)
        with mock.patch.object(reads, "_PROCESS", [at_import]):
            key, parts = self.keep()
        self.write('{"fall": 3.0}')
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def remembered(self):
        @code_ran.memo()
        def table():
            with open(self.data) as handle:
                return json.load(handle)
        return table

    def misses_when_the_table_changes(self, made):
        key, parts = self.keep(made)
        self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_table_a_memo_hands_over_misses_when_it_changes(self):
        table = self.remembered()
        table()
        with surface_resume.making("fine stamp") as (made, _record):
            table()
        self.misses_when_the_table_changes(made)

    def test_a_table_a_module_read_at_its_import_misses_when_it_changes(self):
        folder, name = scratch_tree.folder("made_by_"), "import_table_%d" % os.getpid()
        self.addCleanup(shutil.rmtree, folder)
        with open(os.path.join(folder, name + ".py"), "w") as handle:
            handle.write("import json\nwith open(%r) as handle:\n    WORDS = json.load(handle)\n\n\ndef fall():\n    return WORDS['fall']\n" % self.data)
        sys.path.insert(0, folder)
        self.addCleanup(sys.path.remove, folder)
        module = __import__(name)
        self.addCleanup(sys.modules.pop, name, None)
        with surface_resume.making("fine stamp") as (made, _record):
            module.fall()
        self.misses_when_the_table_changes(made)

    def test_a_table_that_moved_between_its_reading_and_the_keeping_is_never_read_back(self):
        table = self.remembered()
        table()
        self.write('{"fall": 3.0}')
        with surface_resume.making("fine stamp") as (made, _record):
            table()
        key, parts = self.keep(made)
        self.assertIsNone(surface_resume.load(self.folder, key, parts))

    def test_a_file_the_making_wrote_first_is_no_read(self):
        table = self.remembered()
        with surface_resume.making("fine stamp") as (made, record):
            self.write('{"fall": 3.0}')
            table()
        self.assertIn(os.path.abspath(self.data), record.handed_data())
        self.assertNotIn(os.path.abspath(self.data), [name for _, name, _ in reads.data_fingerprint(made)])

    def test_a_state_read_back_inside_a_making_hands_its_files_on(self):
        with surface_resume.making("fine stamp") as (made, _record), open(self.data) as handle:
            handle.read()
        key, parts = self.keep(made)
        with surface_resume.making("surface state") as (outer, _record):
            self.assertEqual(surface_resume.load(self.folder, key, parts), {"state": 1})
        self.assertIn(["f", os.path.abspath(self.data), reads.file_sha(self.data)], reads.data_fingerprint(outer))

    def test_a_dead_bakes_half_written_state_is_swept(self):
        os.makedirs(self.folder, exist_ok=True)
        dead, mine = (os.path.join(self.folder, "k.pkl.%d.part" % pid) for pid in (2 ** 22 + 7, os.getpid()))
        for path in (dead, mine):
            open(path, "w").close()
        self.keep()
        self.assertEqual((os.path.exists(dead), os.path.exists(mine)), (False, True))


class Reads(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = os.path.realpath(self.tmp.name)
        patch = mock.patch.dict(os.environ, {STORE_ENV: os.path.join(self.home, "store", "pieces.sqlite"),
                                             "MUME_CACHE": os.path.join(self.home, "cache"), "SCRATCH": os.path.join(self.home, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)

    def run_folder(self, name):
        work = os.path.join(self.home, "scratch", name, "inputs")
        os.makedirs(work)
        for file, data in (("rooms.json.gz", "rooms"), ("rooms.var", "twin")):
            with open(os.path.join(work, file), "w") as handle:
                handle.write(data)
        return os.path.join(work, "rooms.json.gz"), os.path.join(work, "rooms.var")

    def test_a_twin_beside_a_handed_file_is_named_by_it_and_holds_in_the_next_run(self):
        handed, twin = self.run_folder("release-bake.A")
        with reads.recording() as rec:
            with open(twin) as handle:
                handle.read()
        printed = rec.fingerprint({handed: "arg:rooms"})
        self.assertEqual([name for _, name, _ in printed], ["arg:rooms/../rooms.var"])
        again, _ = self.run_folder("release-bake.B")
        self.assertTrue(reads.unchanged(printed, {"arg:rooms": again}))

    def test_the_memos_and_the_store_are_no_reads(self):
        entry = os.path.join(paths.cache(), "bake-story", "k.parts.json")
        os.makedirs(os.path.dirname(entry))
        with open(entry, "w") as handle:
            handle.write("{}")
        with reads.recording() as rec:
            os.listdir(os.path.dirname(entry))
            with open(entry) as handle:
                handle.read()
        self.assertEqual(rec.fingerprint(), [])

    def test_a_run_s_own_snapshot_folder_is_no_read(self):
        runs = os.path.join(self.home, "scratch", "release-bake.A", "runs")
        os.makedirs(runs)
        with mock.patch.dict(os.environ, {paths.RUNS_ENV: runs}):
            with reads.recording() as rec:
                run = os.path.join(paths.bake_runs(), "20261210-132043-release-land")
                os.makedirs(run)
                os.stat(run)
                os.listdir(runs)
            self.assertEqual(rec.fingerprint(), [])

    def test_an_import_folders_listing_is_no_read(self):
        package = os.path.join(self.home, "pkg")
        os.makedirs(package)
        open(os.path.join(package, "__init__.py"), "w").close()
        data = os.path.join(self.home, "data")
        os.makedirs(data)
        with reads.recording() as rec:
            os.listdir(package)
            os.listdir(data)
        self.assertEqual([name for _, name, _ in rec.fingerprint()], [data])


class StoreKeepTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store_path = os.path.join(self.tmp.name, "keep.sqlite")

    def test_a_state_of_the_store_read_back_inside_a_making_hands_its_files_on(self):
        table = os.path.join(self.tmp.name, "words.json")
        with open(table, "w") as handle:
            handle.write("{}")
        keep = surface_resume.StoreKeep(store_path=self.store_path)
        keep.save("k1", {"state": 1}, reads=[["f", table, reads.file_sha(table)]], code=code_ran.sums([os.path.abspath(__file__)]))
        with surface_resume.making("surface state") as (outer, _record):
            self.assertEqual(keep.load("k1"), {"state": 1})
        self.assertIn(["f", table, reads.file_sha(table)], reads.data_fingerprint(outer))

    def test_store_keep_round_trip_within_and_fixed_guards(self):
        code = code_ran.sums([os.path.abspath(__file__)])
        writer = surface_resume.StoreKeep(fixed=False, store_path=self.store_path)
        reader = surface_resume.StoreKeep(fixed=True, store_path=self.store_path)
        self.assertIsNone(writer.load("k1"))
        with self.assertRaises(surface_resume.NotKept):
            reader.load("k1")
        with self.assertRaises(surface_resume.NotKept):
            reader.save("k1", {"a": 1}, code=code)
        writer.save("k1", {"surface": [1, 2, 3]}, parts={"p": "1"}, code=code)
        writer.within("stamp").save("k2", {"stamp": [4, 5]}, parts={"p": "2"}, code=code)
        self.assertEqual(reader.load("k1", parts={"p": "1"}), {"surface": [1, 2, 3]})
        self.assertEqual(reader.within("stamp").load("k2", parts={"p": "2"}), {"stamp": [4, 5]})
        with self.assertRaises(surface_resume.NotKept):
            reader.load("wrong-key", parts={"p": "9"})

    def test_store_keep_writer_is_accepted_and_refuses_missing_chunk(self):
        from bake import bake_store_driver
        from bake.shared.store import Store
        self.assertTrue(bake_store_driver.recipe_writer(surface_resume.STORE_BY))
        code = code_ran.sums([os.path.abspath(__file__)])
        writer = surface_resume.StoreKeep(fixed=False, store_path=self.store_path)
        reader = surface_resume.StoreKeep(fixed=True, store_path=self.store_path)
        writer.save("k1", {"surface": [1, 2, 3]}, parts={"p": "1"}, code=code)
        store = Store(self.store_path)
        try:
            with store.tx() as tx:
                tx.remove(writer.kind(), "pkl:0", surface_resume.STORE_BY)
        finally:
            store.close()
        self.assertIsNone(writer.load("k1", parts={"p": "1"}))
        with self.assertRaises(surface_resume.NotKept):
            reader.load("k1", parts={"p": "1"})


if __name__ == "__main__":
    unittest.main()
