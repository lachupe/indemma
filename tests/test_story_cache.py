"""The story cache (bake/story_cache.py, BAKE.10 step 3): the story passes' shifts kept by the inputs they read, the arguments and
knobs, and the code they really run. A key that misses a true input hands back stale shifts, so: an edit of a recorded code file or of an
input tagged read..fine_field misses; an edit of code the passes do not run (the surface's, the planes'), of a later stage's input, of a
docstring, or of where the output goes keeps the key; a value a recorded module reads from another module brings that module in. Code
a pass's result comes from without starting in the bake's process is in the key too: what a forked worker of the bake's pool ran, and
what made a height window that is read back; a fork that hands no code back keeps nothing."""
# reads: world
# guards: tools/world_bake.py
import argparse
import glob
import importlib
import json
import os
import pickle
import sys
import tempfile
import textwrap
import unittest
import types
import unittest.mock
import uuid

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake import piece_runner, solve_regions, story_cache  # noqa: E402
from bake.store import Store  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(textwrap.dedent(text))


class Fixture(unittest.TestCase):
    """A small package under a temporary root: `story` (run by the pass) calls `steps` and reads TABLE of `tables`; `surface` (imported
    by `story`, never run) and `planes` (not imported) are code the pass does not run."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.realpath(self.tmp.name)
        self.pkg = "scfix_" + uuid.uuid4().hex[:8]
        base = os.path.join(self.root, self.pkg)
        write(os.path.join(base, "__init__.py"), "")
        write(os.path.join(base, "tables.py"), "TABLE = {'up': 2.0}\n\ndef unused():\n    return 1\n")
        write(os.path.join(base, "steps.py"), "def step(x):\n    return x + 1\n")
        write(os.path.join(base, "surface.py"), "def solve(x):\n    return x * 2\n")
        write(os.path.join(base, "planes.py"), "def planes(x):\n    return x * 3\n")
        write(os.path.join(base, "story.py"), """\
            from . import surface
            from .steps import step
            from .tables import TABLE, unused


            def run(x):
                \"\"\"The pass.\"\"\"
                if x < 0:
                    return surface.solve(x) + unused()
                return step(x) * TABLE['up']
            """)
        sys.path.insert(0, self.root)
        self.story = importlib.import_module(self.pkg + ".story")
        self.args = argparse.Namespace(story_passes=3, out="/a", map=None, story_shifts=None, surface="release", areas=None)
        self.project = os.path.join(self.root, "project")
        os.makedirs(self.project)

    def tearDown(self):
        sys.path.remove(self.root)
        for name in [n for n in sys.modules if n.startswith(self.pkg)]:
            del sys.modules[name]
        self.tmp.cleanup()

    def path(self, name):
        return os.path.join(self.root, self.pkg, name + ".py")

    def record(self):
        with story_cache.Recorder(self.root) as record:
            self.assertEqual(self.story.run(1), 4.0)
        return record

    def base(self, args=None, arguments=None):
        return story_cache.base_parts(args or self.args, arguments or {}, environ={}, project=self.project)

    def fill(self, folder):
        record = self.record()
        key, count = story_cache.store(folder, self.base(), record.files, b'{"shifts":{}}', self.root)
        return key

    def run_with(self, folder, check=False, shifts=b'{"shifts":{"1":0.5}}', in_pass=lambda: None, root=story_cache.ROOTS, **arguments):
        import shutil
        calls = []

        def main(argv):
            calls.append(argv)
            self.story.run(1)
            in_pass()
            with open(argv[argv.index("--story-shifts-out") + 1], "wb") as handle:
                handle.write(shifts)
            return 0

        args = argparse.Namespace(**dict(vars(self.args), story_cache=folder, story_check=check, **arguments))
        made, said = [], []
        try:
            with unittest.mock.patch.object(story_cache, "base_parts", lambda a, arguments, real=story_cache.base_parts: real(a, arguments, environ={}, project=self.project)):
                path, code = story_cache.run_passes(args, ["--map", "m"], made, main, {}, said.append, root)
            with open(path, "rb") as handle:
                return handle.read(), code, len(calls), said
        finally:
            for made_folder in made:
                shutil.rmtree(made_folder, ignore_errors=True)


class Record(Fixture):
    def test_the_files_run_and_the_values_read(self):
        record = self.record()
        self.assertEqual(record.unseen, [])
        self.assertEqual(sorted(os.path.basename(p) for p in record.files), ["steps.py", "story.py"])
        code = [os.path.relpath(p, self.root) for p in story_cache.code_of(record.files, self.root)]
        mine = sorted(os.path.basename(p) for p in code if p.startswith(self.pkg))
        self.assertEqual(mine, ["steps.py", "story.py", "tables.py"])   # TABLE is a value: its module counts; surface's code never ran

    def test_a_second_record_in_the_process_sees_the_files_again(self):
        self.record()
        self.assertEqual(len(self.record().files), 2)

    def test_the_key_machinery_is_not_code(self):
        files = story_cache.code_of([os.path.join(ROOT, "bake", "manifest.py"), os.path.join(ROOT, "bake", "needs.py")])
        names = {story_cache._rel(p) for p in files}
        self.assertFalse(names & set(story_cache.KEY_MACHINERY))
        self.assertIn("bake/story_cache.py", names)
        self.assertIn("bake/arda_cache.py", names)
        self.assertFalse({"surface_bake.py", "planes_faces_stage.py", "bake/surface_bake.py", "bake/water_bake.py", "bake/planes_faces.py"} & names)


class Key(Fixture):
    def test_a_hit_hands_the_bytes_back(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root), (key, b'{"shifts":{}}'))

    def test_an_edit_of_a_recorded_file_misses(self):
        for name in ("steps", "story", "tables"):
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                self.fill(folder)
                with open(self.path(name), "a") as handle:
                    handle.write("\nEXTRA = 1\n")
                self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])
                with open(self.path(name)) as handle:
                    text = handle.read()
                with open(self.path(name), "w") as handle:
                    handle.write(text.replace("\nEXTRA = 1\n", ""))

    def test_the_kernels_native_py_compiles_are_code(self):
        """A C++ kernel counts like the C one: the passes' mountain field runs mountain_kernels.cpp."""
        files = {os.path.basename(f) for f in story_cache.code_of([os.path.join(story_cache.PROJECT, "bake", "native.py")])}
        self.assertTrue({"story_sweeps.c", "mountain_kernels.cpp"} <= files, files)

    def test_code_the_pass_does_not_run_and_docstrings_keep_the_key(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            for name in ("surface", "planes"):
                with open(self.path(name), "a") as handle:
                    handle.write("\ndef more():\n    return 5\n")
            with open(self.path("story")) as handle:
                text = handle.read()
            with open(self.path("story"), "w") as handle:
                handle.write(text.replace("The pass.", "The pass, said otherwise.") + "\n# a comment\n")
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)

    def test_a_read_stage_input_misses_and_a_planes_input_does_not(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            write(os.path.join(self.project, "data", "overlays", "massifs.json"), "{}")        # planes
            write(os.path.join(self.project, "data", "world", "features.json.gz"), "x")        # planes
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)
            write(os.path.join(self.project, "data", "world", "bake.json"), "{}")              # read
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

    def test_an_argument_input_by_its_bytes_and_the_output_folder_not_at_all(self):
        settle = os.path.join(self.project, "settle.json")
        write(settle, "{}")
        with tempfile.TemporaryDirectory() as folder:
            record = self.record()
            key, _ = story_cache.store(folder, self.base(arguments={"settle": settle}), record.files, b"{}", self.root)
            moved = os.path.join(self.project, "elsewhere", "settle.json")
            write(moved, "{}")
            other = argparse.Namespace(**dict(vars(self.args), out="/b", surface_workers=4))
            self.assertEqual(story_cache.lookup(folder, self.base(other, {"settle": moved}), self.root)[0], key)
            write(moved, '{"a": 1}')
            self.assertIsNone(story_cache.lookup(folder, self.base(other, {"settle": moved}), self.root)[0])
            areas = argparse.Namespace(**dict(vars(self.args), areas="none"))
            self.assertIsNone(story_cache.lookup(folder, self.base(areas, {"settle": settle}), self.root)[0])

    def test_a_knob_misses(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            knobbed = story_cache.base_parts(self.args, {}, environ={"PYTHONHASHSEED": "1"}, project=self.project)
            self.assertIsNone(story_cache.lookup(folder, knobbed, self.root)[0])


class Passes(Fixture):
    """run_passes(): a miss runs the passes and keeps the last shifts; a hit runs none and hands the same bytes back; --story-check
    runs them and fails when the bytes differ."""

    def test_a_miss_fills_a_hit_skips_and_the_check_compares(self):
        with tempfile.TemporaryDirectory() as folder:
            shifts, code, calls, said = self.run_with(folder)
            self.assertEqual((code, calls), (0, 2))
            self.assertTrue(any("the shifts kept" in m for m in said))
            again, code, calls, said = self.run_with(folder)
            self.assertEqual((again, code, calls), (shifts, 0, 0))
            self.assertTrue(any("read back from the story cache" in m for m in said))
            self.assertEqual(self.run_with(folder, check=True)[1:3], (0, 2))
            self.assertEqual(self.run_with(folder, check=True, shifts=b"{}")[1], 1)

    def test_a_pass_whose_code_the_record_did_not_see_keeps_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            for _ in range(2):
                self.assertEqual(self.run_with(folder, in_pass=lambda: story_cache.unseen("read a kept result back"))[1:3], (0, 2))
            self.assertEqual(self.run_with(folder)[1:3], (0, 2))
            self.assertEqual(self.run_with(folder)[1:3], (0, 0))


def in_the_worker(package):
    def solve(key):
        return importlib.import_module(package + ".worker").solve(key)
    return solve


class Workers(Fixture):
    """A pass whose result comes from code that never starts in the bake's process: `worker` (it reads DEPTH of `depths`) is loaded
    and run only in a forked worker, or made a height window that a later run reads back."""

    def setUp(self):
        super().setUp()
        base = os.path.join(self.root, self.pkg)
        write(os.path.join(base, "depths.py"), "DEPTH = 3\n")
        write(os.path.join(base, "worker.py"), "from .depths import DEPTH\n\n\ndef solve(key):\n    return key * DEPTH\n")
        self.rooms = {"1": {"x": 10, "y": 10, "z": 0, "terrain": "FIELD", "exits": []}, "2": {"x": 600, "y": 10, "z": 0, "terrain": "FIELD", "exits": []}}

    def pooled(self):
        self.assertEqual(piece_runner.compute("made_up", [1, 2], in_the_worker(self.pkg), workers=2, isolate=True), {1: 3, 2: 6})
        self.assertNotIn(self.pkg + ".worker", sys.modules)

    def kept_code(self, folder):
        names = set()
        for path in glob.glob(os.path.join(folder, "*.parts.json")):
            with open(path) as handle:
                names |= {os.path.basename(name) for name in json.load(handle) if name.startswith("code ")}
        return names

    def edit(self, name):
        with open(self.path(name), "a") as handle:
            handle.write("\nEXTRA = 1\n")

    def test_a_worker_that_hands_its_code_back_leaves_the_record_seen(self):
        with tempfile.TemporaryDirectory() as folder:
            shifts, code, calls, said = self.run_with(folder, in_pass=self.pooled, root=self.root)
            self.assertEqual((code, calls), (0, 2))
            self.assertTrue(any("the shifts kept" in m for m in said), said)
            self.assertTrue({"worker.py", "depths.py", "story.py", "steps.py", "tables.py"} <= self.kept_code(folder))
            again, code, calls, said = self.run_with(folder, in_pass=self.pooled, root=self.root)
            self.assertEqual((again, code, calls), (shifts, 0, 0))
            self.assertTrue(any("read back from the story cache" in m for m in said), said)

    def test_an_edit_of_code_only_the_worker_ran_misses(self):
        for name in ("worker", "depths"):
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                self.assertEqual(self.run_with(folder, in_pass=self.pooled, root=self.root)[1:3], (0, 2))
                self.assertEqual(self.run_with(folder, in_pass=self.pooled, root=self.root)[1:3], (0, 0))
                self.edit(name)
                self.assertEqual(self.run_with(folder, in_pass=self.pooled, root=self.root)[1:3], (0, 2))

    def test_a_fork_that_hands_nothing_back_keeps_nothing(self):
        def bare():
            child = os.fork()
            if child == 0:
                os._exit(0)
            os.waitpid(child, 0)

        def untaken():
            pending = piece_runner.start("made_up", [1, 2], in_the_worker(self.pkg), workers=2, isolate=True)
            self.addCleanup(pending.pool.shutdown)

        def half_taken():
            values = piece_runner.imap(in_the_worker(self.pkg), [1, 2], 2, chunk=1, isolate=True)
            self.assertEqual(next(values), 3)
            values.close()

        for in_pass in (bare, untaken, half_taken):
            with self.subTest(in_pass.__name__), tempfile.TemporaryDirectory() as folder:
                for _ in range(2):
                    code, calls, said = self.run_with(folder, in_pass=in_pass, root=self.root)[1:]
                    self.assertEqual((code, calls), (0, 2))
                    self.assertTrue(any("nothing kept" in m for m in said), said)
                self.assertEqual(self.kept_code(folder), set())

    def windows(self, store, seen):
        def in_pass():
            ctx = types.SimpleNamespace(rooms=self.rooms, spaces={}, spaces_source={}, recipe={})
            blocks = solve_regions.blocks(self.rooms, set(self.rooms))
            regions = solve_regions.Regions(lambda mine, block: in_the_worker(self.pkg)(block[0] + 1), ctx, self.rooms, set(self.rooms),
                                            step="made_up.%d" % (len(seen) % 2), keys={block: "k" for block in blocks}, store=store, code_root=self.root)
            regions.take()
            seen.append(list(regions.solving))
            self.assertNotIn(self.pkg + ".worker", sys.modules)
        return in_pass

    def test_a_window_read_back_brings_the_code_that_made_it(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as kept:
            store, seen = Store(os.path.join(kept, "store.sqlite")), []
            self.addCleanup(store.close)
            in_pass = self.windows(store, seen)
            self.assertEqual(self.run_with(folder, in_pass=in_pass, root=self.root)[1:3], (0, 2))
            self.assertTrue(all(len(solving) == 2 for solving in seen), seen)
            for entry in glob.glob(os.path.join(folder, "*")):
                os.remove(entry)
            del seen[:]
            code, calls, said = self.run_with(folder, in_pass=in_pass, root=self.root)[1:]
            self.assertEqual((code, calls, seen), (0, 2, [[], []]))
            self.assertTrue(any("the shifts kept" in m for m in said), said)
            self.assertTrue({"worker.py", "depths.py"} <= self.kept_code(folder))
            self.assertEqual(self.run_with(folder, in_pass=in_pass, root=self.root)[1:3], (0, 0))
            self.edit("depths")
            self.assertEqual(self.run_with(folder, in_pass=in_pass, root=self.root)[1:3], (0, 2))

    def test_a_window_kept_without_its_code_keeps_nothing(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as kept:
            store, seen = Store(os.path.join(kept, "store.sqlite")), []
            self.addCleanup(store.close)
            in_pass = self.windows(store, seen)
            self.run_with(None, in_pass=in_pass, root=self.root)
            with store.tx() as tx:
                for step in ("made_up.0", "made_up.1"):
                    kind = solve_regions.kind_of(step)
                    for name in tx.keys(kind):
                        piece = pickle.loads(tx.get_bytes(kind, name))
                        self.assertIn(self.pkg + "/worker.py", piece.pop("code"))
                        tx.put_bytes(kind, name, pickle.dumps(piece, protocol=5), step)
            del seen[:]
            code, calls, said = self.run_with(folder, in_pass=in_pass, root=self.root)[1:]
            self.assertEqual((code, calls, seen), (0, 2, [[], []]))
            self.assertTrue(any("nothing kept" in m for m in said), said)


if __name__ == "__main__":
    unittest.main()
