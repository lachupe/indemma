"""The story cache (bake/shared/story_cache.py, BAKE.10 step 3): the story passes' shifts kept by the inputs they read, the
knobs, and the code they really run. A key that misses a true input hands back stale shifts, so: an edit of a recorded code file or of an
input they read misses; an edit of a module the passes do not name (the planes'; a module a run function names counts as a file, ADR 0355), of a later stage's input, of a
docstring, or of where the output goes keeps the key; a value a recorded module reads from another module brings that module in."""
# reads: world
# guards: bake/land/heights_step.py
import importlib
import os
import pickle
import sys
import tempfile
import textwrap
import unittest
import unittest.mock
import uuid
from functools import partial
from pathlib import Path

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.shared import code_ran, reads, story_cache  # noqa: E402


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
        scratch = unittest.mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.root, "scratch")})
        scratch.start()
        self.addCleanup(scratch.stop)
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
        with code_ran.step("story", self.root) as record:
            self.assertEqual(self.story.run(1), 4.0)
        return record

    def base(self, passes=2, arguments=None):
        return story_cache.base_parts(passes, arguments or {}, {}, {}, environ={}, project=self.project)

    def fill(self, folder):
        record = self.record()
        key, count = story_cache.store(folder, self.base(), record.hand_up(), b'{"2":0.1}', [], self.root)
        return key


class Record(Fixture):
    def test_the_files_run_and_the_values_read(self):
        record = self.record()
        self.assertEqual(sorted(os.path.basename(p) for p in record.files), ["steps.py", "story.py"])
        code = [os.path.relpath(p, self.root) for p in story_cache.code_of(record.hand_up(), self.root)]
        mine = sorted(os.path.basename(p) for p in code if p.startswith(self.pkg))
        self.assertEqual(mine, ["steps.py", "story.py", "surface.py", "tables.py"])

    def test_a_second_record_in_the_process_sees_the_files_again(self):
        self.record()
        self.assertEqual(len(self.record().files), 2)

    def test_a_forked_workers_code_is_recorded(self):
        surface = importlib.import_module(self.pkg + ".surface")
        with code_ran.step("story", self.root) as record:
            self.story.run(1)
            child = os.fork()
            if child == 0:
                try:
                    surface.solve(1)
                finally:
                    os._exit(0)
            os.waitpid(child, 0)
        self.assertEqual(sorted(os.path.basename(p) for p in record.files), ["steps.py", "story.py", "surface.py"])

    def test_code_a_read_back_result_ran_joins_the_record(self):
        with code_ran.step("story", self.root) as record:
            self.story.run(1)
            code_ran.saw([self.path("planes")])
        self.assertEqual(sorted(os.path.basename(p) for p in record.files), ["planes.py", "steps.py", "story.py"])
        self.assertIsNone(code_ran.files_now())

    def test_the_runner_is_not_code(self):
        files = story_cache.code_of([os.path.join(ROOT, "bake", "shared", "manifest.py"), os.path.join(ROOT, "bake", "shared", "store.py")])
        names = {code_ran.name_of(p) for p in files}
        self.assertFalse(names & {"bake/shared/manifest.py", "bake/shared/store.py"})
        self.assertIn("bake/shared/story_cache.py", names)
    def test_a_hit_hands_the_bytes_back(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root), (key, b'{"2":0.1}'))

    def test_an_entry_without_the_files_of_its_making_is_not_read_back(self):
        with tempfile.TemporaryDirectory() as folder:
            os.remove(os.path.join(folder, self.fill(folder) + ".reads.json"))
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

    def test_a_dead_bakes_entry_has_no_state_before_it_is_whole(self):
        from bake.shared import surface_resume
        with tempfile.TemporaryDirectory() as folder:
            written, write_file = [], surface_resume._write
            with unittest.mock.patch.object(surface_resume, "_write", side_effect=lambda path, data: (written.append(path), write_file(path, data))):
                key = self.fill(folder)
            self.assertEqual(written[-1], os.path.join(folder, key + ".pkl"))

    def test_a_hit_hands_the_passes_code_to_the_records_running(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            with code_ran.span("release step", self.root) as running:
                self.assertIsNotNone(story_cache.lookup(folder, self.base(), self.root)[0])
            self.assertLessEqual({"steps.py", "story.py"}, {os.path.basename(p) for p in running.files})

    def test_a_hit_hands_the_files_the_passes_read_to_the_makings_running(self):
        from bake.shared import surface_resume
        data = os.path.join(self.root, "words.json")
        write(data, "{}")
        with tempfile.TemporaryDirectory() as folder:
            record = self.record()
            story_cache.store(folder, self.base(), record.files, b"{}", [["f", data, reads.file_sha(data)]], self.root)
            with surface_resume.making("outer") as (made, _record):
                self.assertIsNotNone(story_cache.lookup(folder, self.base(), self.root)[0])
            self.assertIn(["f", data, reads.file_sha(data)], reads.data_fingerprint(made))

    def test_a_data_file_the_passes_read_misses_when_it_changes(self):
        from bake.shared import reads
        data = os.path.join(self.root, "words.json")
        write(data, "{}")
        with tempfile.TemporaryDirectory() as folder:
            with reads.recording() as made:
                record = self.record()
                with open(data) as handle:
                    handle.read()
            key, _ = story_cache.store(folder, self.base(), record.files, b"{}", reads.data_fingerprint(made), self.root)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)
            write(data, '{"a": 1}')
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

    def test_a_data_file_only_a_forked_worker_read_misses_when_it_changes(self):
        from bake.shared import reads
        data = os.path.join(self.root, "worker_words.json")
        write(data, "{}")
        with tempfile.TemporaryDirectory() as folder:
            with reads.recording() as made:
                record = self.record()
                child = os.fork()
                if child == 0:
                    try:
                        with open(data) as handle:
                            handle.read()
                    finally:
                        os._exit(0)
                os.waitpid(child, 0)
            key, _ = story_cache.store(folder, self.base(), record.files, b"{}", reads.data_fingerprint(made), self.root)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)
            write(data, '{"a": 1}')
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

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

    def test_the_kernels_a_pass_loads_are_code(self):
        from bake.shared import native
        with code_ran.step("story") as record:
            native.library("story_sweeps")
            native.library("mountain_kernels", "c++")
        files = {os.path.basename(f) for f in story_cache.code_of(record.hand_up())}
        self.assertTrue({"story_sweeps.c", "mountain_kernels.cpp"} <= files, files)
        self.assertNotIn("surface_kernels.cpp", files)

    def test_code_the_pass_does_not_run_and_docstrings_keep_the_key(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            with open(self.path("planes"), "a") as handle:
                handle.write("\ndef more():\n    return 5\n")
            with open(self.path("story")) as handle:
                text = handle.read()
            with open(self.path("story"), "w") as handle:
                handle.write(text.replace("The pass.", "The pass, said otherwise.") + "\n# a comment\n")
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)

    def test_a_checkout_file_the_passes_never_read_keeps_the_key(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            write(os.path.join(self.project, "data", "overlays", "massifs.json"), "{}")
            write(os.path.join(self.project, "data", "world", "bake.json"), "{}")
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)

    def test_the_key_opens_only_the_files_the_bake_was_handed(self):
        people = os.path.join(self.project, "people.json")
        write(people, "{}")
        write(os.path.join(self.project, "data", "world", "bake.json"), "{}")
        write(os.path.join(self.project, "data", "world", "readings", "places", "a-room.json"), "{}")
        with reads.recording() as recorded:
            self.base(arguments={"people": people})
        self.assertEqual({path for _kind, path in recorded.reads if path.startswith(self.project + os.sep)}, {people})

    def test_an_argument_input_by_its_bytes_and_the_number_of_passes(self):
        people = os.path.join(self.project, "people.json")
        write(people, "{}")
        with tempfile.TemporaryDirectory() as folder:
            record = self.record()
            key, _ = story_cache.store(folder, self.base(arguments={"people": people}), record.files, b"{}", [], self.root)
            moved = os.path.join(self.project, "elsewhere", "people.json")
            write(moved, "{}")
            self.assertEqual(story_cache.lookup(folder, self.base(arguments={"people": moved}), self.root)[0], key)
            write(moved, '{"a": 1}')
            self.assertIsNone(story_cache.lookup(folder, self.base(arguments={"people": moved}), self.root)[0])
            self.assertIsNone(story_cache.lookup(folder, self.base(3, {"people": people}), self.root)[0])

    def test_another_settle_input_misses(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            other = story_cache.base_parts(2, {}, {"bridges": ["1"]}, {}, environ={}, project=self.project)
            self.assertIsNone(story_cache.lookup(folder, other, self.root)[0])

    def test_a_knob_misses(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            knobbed = story_cache.base_parts(2, {}, {}, {}, environ={"PYTHONHASHSEED": "1"}, project=self.project)
            self.assertIsNone(story_cache.lookup(folder, knobbed, self.root)[0])


class Passes(Fixture):
    """kept_shifts(): a miss runs the passes, each handed the shifts of the one before, and keeps the last shifts; a hit runs none and hands the same
    back; MUME_BAKE_CALL_CACHE=off keeps nothing and reads nothing back."""

    def run_with(self, folder, in_pass=lambda: None, environ=None, objects=None):
        calls, said = [], []

        def run(name, before):
            calls.append((name, before))
            self.story.run(1)
            in_pass()
            return {"2": 0.1 * len(calls), "1": 0.5}

        with unittest.mock.patch.dict(os.environ, {"MUME_CACHE": folder, **(environ or {})}), \
                unittest.mock.patch.object(story_cache, "base_parts", partial(story_cache.base_parts, environ={}, project=self.project)):
            return story_cache.kept_shifts({}, {}, objects or {}, ("a", "b"), run, said.append), calls, said

    def test_a_miss_fills_and_a_hit_skips(self):
        with tempfile.TemporaryDirectory() as folder:
            shifts, calls, said = self.run_with(folder)
            self.assertEqual(calls, [("a", None), ("b", {"2": 0.1, "1": 0.5})])
            self.assertTrue(any("the shifts kept" in m for m in said))
            again, calls, said = self.run_with(folder)
            self.assertEqual((again, list(again), calls), (shifts, list(shifts), []))
            self.assertTrue(any("read back from the story cache" in m for m in said))

    def test_damaged_shifts_or_metadata_run_the_passes_and_repair_the_hit(self):
        for suffix, bad in ((".pkl", b"\x80"), (".pkl", pickle.dumps({})), (".pkl", pickle.dumps({"shifts": b"{"})),
                            (".pkl", pickle.dumps({"shifts": b'{"1":[]}'})), (".parts.json", b"["), (".parts.json", b"[1]"),
                            (".reads.json", b"{"), (".reads.json", b"[null]")):
            with self.subTest(suffix=suffix, bad=bad), tempfile.TemporaryDirectory() as folder:
                shifts, calls, _ = self.run_with(folder)
                next((Path(folder) / "bake-story").glob("*" + suffix)).write_bytes(bad)
                self.assertEqual(self.run_with(folder)[:2], (shifts, calls))
                self.assertEqual(self.run_with(folder)[:2], (shifts, []))

    def test_a_real_pass_error_still_escapes(self):
        with tempfile.TemporaryDirectory() as folder:
            self.run_with(folder)
            next((Path(folder) / "bake-story").glob("*.pkl")).write_bytes(b"")
            with self.assertRaisesRegex(ValueError, "bad floor"):
                self.run_with(folder, unittest.mock.Mock(side_effect=ValueError("bad floor")))

    def test_other_landform_objects_run_the_passes_again(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(len(self.run_with(folder, objects={"landform_groups.json": "1"})[1]), 2)
            self.assertEqual(self.run_with(folder, objects={"landform_groups.json": "1"})[1], [])
            self.assertEqual(len(self.run_with(folder, objects={"landform_groups.json": "2"})[1]), 2)

    def test_the_call_cache_switched_off_keeps_and_reads_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            self.run_with(folder)
            kept = os.path.join(folder, "bake-story")
            before = sorted(os.listdir(kept))
            self.assertEqual(len(self.run_with(folder, environ={"MUME_BAKE_CALL_CACHE": "off"})[1]), 2)
            self.assertEqual(sorted(os.listdir(kept)), before)

    def test_a_pass_that_forks_a_worker_is_kept_and_its_replay_runs_no_pass(self):
        surface = importlib.import_module(self.pkg + ".surface")

        def fork():
            child = os.fork()
            if child == 0:
                try:
                    surface.solve(1)
                finally:
                    os._exit(0)
            os.waitpid(child, 0)

        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(len(self.run_with(folder, in_pass=fork)[1]), 2)
            self.assertEqual(self.run_with(folder, in_pass=fork)[1], [])


if __name__ == "__main__":
    unittest.main()
