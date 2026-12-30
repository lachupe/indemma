"""PERF.79: a bake of unchanged inputs replays what it kept. The states step 5 keeps in the store (the stamp, the solved surface) are read back
by its next run where their inputs, their code and the files they read are the same, and made again where one moved; the reads a kept result is
checked by name a file beside a handed one by the handed name, and leave out the memos' own folders and the import system's listings.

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
from bake.shared import code_ran, data_sums, keyed_table, paths, reads, surface_resume, tile_keep  # noqa: E402
from bake.shared.store import ENV as STORE_ENV, Tx  # noqa: E402


def args(**more):
    values = {"tile_pieces": True}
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

    def test_a_run_with_tile_pieces_keeps_in_the_store_and_another_tier_does_not(self):
        self.assertEqual(tile_keep.resume_of(args()), surface_resume.StoreKeep())
        self.assertIsNone(tile_keep.resume_of(args(tile_pieces=False)))

    def test_the_release_lays_its_land_with_tile_pieces_and_the_baselines_do_not(self):
        self.assertIn("--tile-pieces", recipe.command("release-land", "map", "out", arda="a"))
        for tier in ("baseline-fast", "baseline-full"):
            self.assertNotIn("--tile-pieces", recipe.command(tier, "map", "out", arda="a", workers=1, dump="d"))

    def test_the_next_run_reads_a_kept_state_back_and_a_miss_names_what_moved(self):
        parts = surface_resume.key_parts("fine stamp", {"rooms": {"1": 2.0}})
        key = surface_resume.key_of_parts(parts)
        tile_keep.resume_of(args()).within("stamp").save(key, {"state": 1}, parts, [], code=code_ran.sums([os.path.abspath(__file__)]))
        kept = tile_keep.resume_of(args()).within("stamp")
        said = []
        self.assertEqual(kept.load(key, parts, said.append), {"state": 1})
        self.assertEqual(said, [])
        moved = surface_resume.key_parts("fine stamp", {"rooms": {"1": 3.0}})
        self.assertIsNone(kept.load(surface_resume.key_of_parts(moved), moved, said.append))
        self.assertIn("value rooms", said[0])
        self.assertIsNone(tile_keep.resume_of(args()).load(key, parts))

    def test_a_kept_surface_needs_measured_house_models_before_its_lookup(self):
        from bake.surface import surface_bake, surface_io

        model = "res://assets/house.glb"
        houses = [{"model": model, "rooms": ["1"]}]

        def key(size):
            return surface_resume.key_of_parts(surface_resume.parts_of(inputs(size), "release", None))

        def inputs(size):
            solved = {"mode": "release", "resume": surface_resume.StoreKeep(), "room_cells": []}
            with mock.patch.object(surface_io, "edge_houses", return_value=houses), mock.patch.object(surface_io, "model_size", return_value=size), \
                    mock.patch.object(surface_bake, "build", return_value={}) as build:
                surface_io.surface_stage(solved, {}, [], {}, {}, {}, {}, set(), [[0]], None, {}, 1, None, 1)
                return build.call_args.args[0]

        with self.assertRaisesRegex(ValueError, "house.glb"):
            inputs(None)
        self.assertEqual(key((3.0, 4.0, 5.0)), key((3.0, 4.0, 5.0)))
        self.assertNotEqual(key((3.0, 4.0, 5.0)), key((6.0, 4.0, 5.0)))


class KeyHoldsEveryInput(unittest.TestCase):
    """H1 of the review: a kept state's key holds the C and C++ kernels its code compiles; beside it, the data files the code reads at
    its import or while it runs, in this process or a forked worker (the making's recording, and for the story cache the process's, which
    runs for the whole bake), are checked before a read back."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patch = mock.patch.dict(os.environ, {STORE_ENV: os.path.join(self.tmp.name, "store", "pieces.sqlite"),
                                             "MUME_CACHE": os.path.join(self.tmp.name, "cache"),
                                             "SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.kept = surface_resume.StoreKeep("stamp", os.path.join(self.tmp.name, "keep.sqlite"))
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
        self.kept.save(key, {"state": 1}, parts, [], code=code_ran.sums([module]))
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        with open(module, "w") as handle:
            handle.write("def make():\n    return 22\n")
        self.assertIsNone(self.kept.load(key, parts))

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
        self.kept.save(key, {"state": 1}, parts, reads=reads.data_fingerprint(made), code=record.code())
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        with open(module, "w") as handle:
            handle.write("def make():\n    return 22\n")
        self.assertIsNone(self.kept.load(key, parts))

    def test_a_save_that_dies_leaves_the_state_before_it_whole(self):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        code = code_ran.sums([os.path.abspath(__file__)])
        self.kept.save(key, {"state": 1}, parts, [], code=code)
        with mock.patch.object(Tx, "put_bytes", side_effect=OSError("killed")), self.assertRaises(OSError):
            self.kept.save(key, {"state": 2}, parts, [], code=code)
        self.assertEqual(self.kept.load(key, parts), {"state": 1})

    def test_a_state_without_a_code_set_is_not_read_back(self):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        self.kept.save(key, {"state": 1}, parts, [], None)
        self.assertIsNone(self.kept.load(key, parts))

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
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(self.kept.load(key, parts))

    def keep(self, made=None):
        parts = surface_resume.key_parts("fine stamp", {"a": 1})
        key = surface_resume.key_of_parts(parts)
        self.kept.save(key, {"state": 1}, parts, reads=reads.data_fingerprint(made), code=code_ran.sums([os.path.abspath(__file__)]))
        return key, parts

    def test_a_file_read_while_making_the_state_misses_when_it_changes(self):
        with reads.recording() as made:
            with open(self.data) as handle:
                handle.read()
        key, parts = self.keep(made)
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        said = []
        self.assertIsNone(self.kept.load(key, parts, said.append))
        self.assertIn(self.data, said[0])

    def test_a_table_that_is_not_there_keeps_the_state_until_it_comes(self):
        table = os.path.join(self.tmp.name, "readings_sides.json")
        with surface_resume.making("fine stamp") as (made, _record), self.assertRaises(FileNotFoundError):
            keyed_table.load(table)
        self.assertIn(table, [name.partition("#")[0] for _kind, name, _sum in reads.data_fingerprint(made)])
        key, parts = self.keep(made)
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        with open(table, "w") as handle:
            handle.write('{"rooms": {}}')
        self.assertIsNone(self.kept.load(key, parts))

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
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(self.kept.load(key, parts))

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
        self.assertIsNone(self.kept.load(key, parts))

    def remembered(self):
        @code_ran.memo()
        def table():
            with open(self.data) as handle:
                return json.load(handle)
        return table

    def misses_when_the_table_changes(self, made):
        key, parts = self.keep(made)
        self.assertEqual(self.kept.load(key, parts), {"state": 1})
        self.write('{"fall": 3.0}')
        self.assertIsNone(self.kept.load(key, parts))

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
        self.assertIsNone(self.kept.load(key, parts))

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
            self.assertEqual(self.kept.load(key, parts), {"state": 1})
        self.assertIn(["f", os.path.abspath(self.data), reads.file_sha(self.data)], reads.data_fingerprint(outer))

    def test_a_dead_bakes_half_written_shifts_are_swept(self):
        folder = os.path.join(self.tmp.name, "shifts")
        os.makedirs(folder)
        dead, mine = (os.path.join(folder, "k.pkl.%d.part" % pid) for pid in (2 ** 22 + 7, os.getpid()))
        for path in (dead, mine):
            open(path, "w").close()
        surface_resume.save(folder, "other", {"shifts": {}}, {}, [])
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
        patch = mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.store_path = os.path.join(self.tmp.name, "keep.sqlite")

    def test_a_state_of_the_store_read_back_inside_a_making_hands_its_files_on(self):
        table = os.path.join(self.tmp.name, "words.json")
        with open(table, "w") as handle:
            handle.write("{}")
        keep = surface_resume.StoreKeep(store_path=self.store_path)
        keep.save("k1", {"state": 1}, {}, reads=[["f", table, reads.file_sha(table)]], code=code_ran.sums([os.path.abspath(__file__)]))
        with surface_resume.making("surface state") as (outer, _record):
            self.assertEqual(keep.load("k1"), {"state": 1})
        self.assertIn(["f", table, reads.file_sha(table)], reads.data_fingerprint(outer))

    def test_a_making_that_was_handed_a_folders_listing_is_read_back_until_a_file_joins_it(self):
        folder = os.path.join(self.tmp.name, "rooms")
        os.makedirs(folder)
        open(os.path.join(folder, "000.txt"), "w").close()
        listing = data_sums.list_sha(folder)
        for walked in (False, True):
            with self.subTest(walked=walked):
                with surface_resume.making("surface state", callers=False) as (made, record):
                    code_ran._handed({folder: listing})
                    if walked:
                        os.listdir(folder)
                kept = reads.making_fingerprint(made)
                self.assertEqual(kept, [["l", folder, listing]])
                keep = surface_resume.StoreKeep(store_path=self.store_path)
                keep.save("k1", {"state": 1}, {}, reads=kept, code=record.code())
                with surface_resume.making("surface state") as (outer, again):
                    self.assertEqual(keep.load("k1"), {"state": 1})
                self.assertIn(["l", folder, listing], reads.making_fingerprint(outer))
                self.assertEqual(again.handed_data()[folder], listing)
        open(os.path.join(folder, "001.txt"), "w").close()
        self.assertIsNone(surface_resume.StoreKeep(store_path=self.store_path).load("k1"))

    def test_each_slot_holds_one_state_of_its_own(self):
        code = code_ran.sums([os.path.abspath(__file__)])
        keep = surface_resume.StoreKeep(store_path=self.store_path)
        self.assertIsNone(keep.load("k1"))
        keep.save("k1", {"surface": [1, 2, 3]}, parts={"p": "1"}, reads=[], code=code)
        keep.within("stamp").save("k2", {"stamp": [4, 5]}, parts={"p": "2"}, reads=[], code=code)
        self.assertEqual(keep.load("k1", parts={"p": "1"}), {"surface": [1, 2, 3]})
        self.assertEqual(keep.within("stamp").load("k2", parts={"p": "2"}), {"stamp": [4, 5]})
        self.assertIsNone(keep.load("k2", parts={"p": "2"}))
        keep.save("k3", {"surface": [4]}, parts={"p": "3"}, reads=[], code=code)
        self.assertIsNone(keep.load("k1", parts={"p": "1"}))

    def test_its_writer_is_a_writer_of_the_recipe_and_a_missing_chunk_is_a_miss(self):
        from bake import bake_store_driver
        from bake.shared.store import Store
        self.assertTrue(bake_store_driver.recipe_writer(surface_resume.STORE_BY))
        code = code_ran.sums([os.path.abspath(__file__)])
        keep = surface_resume.StoreKeep(store_path=self.store_path)
        keep.save("k1", {"surface": [1, 2, 3]}, parts={"p": "1"}, reads=[], code=code)
        store = Store(self.store_path)
        try:
            with store.tx() as tx:
                tx.remove(keep.kind(), "pkl:0", surface_resume.STORE_BY)
        finally:
            store.close()
        self.assertIsNone(keep.load("k1", parts={"p": "1"}))


if __name__ == "__main__":
    unittest.main()
