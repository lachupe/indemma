"""The story cache (bake/shared/story_cache.py, BAKE.10 step 3): the story passes' shifts kept by the inputs they read, the arguments and
knobs, and the code they really run. A key that misses a true input hands back stale shifts, so: an edit of a recorded code file or of an
input tagged read..fine_field misses; an edit of code the passes do not run (the surface's, the planes'), of a later stage's input, of a
docstring, or of where the output goes keeps the key; a value a recorded module reads from another module brings that module in."""
# reads: world
# guards: tools/world_bake.py
import argparse
import functools
import importlib
import json
import os
import pickle
import subprocess
import sys
import tempfile
import textwrap
import traceback
import unittest
import unittest.mock
import uuid

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.land import landform_field
from bake.shared import code_ran, piece_runner, solve_runtime, story_cache, worker_report  # noqa: E402

_RUN_CHUNK = piece_runner._run_chunk


def without_receipt(index):
    values, memory, _ = _RUN_CHUNK(index)
    return values, memory


def wrong_receipt(index):
    values, memory, (token, _, sources, inputs) = _RUN_CHUNK(index)
    return values, memory, (token, index + 1, sources, inputs)

class ShiftFromFile:
    def __init__(self, path):
        self.path = path

    def __reduce__(self):
        with open(self.path) as handle:
            return int, (handle.read(),)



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
        self.args = argparse.Namespace(story_passes=3, out="a", map=None, story_shifts=None, surface="release", areas=None)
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

    def base(self, args=None, arguments=None):
        return story_cache.base_parts(args or self.args, arguments or {}, environ={}, project=self.project, landforms=landform_field.Land([], {}))

    def fill(self, folder):
        record = self.record()
        key, count = story_cache.store(folder, self.base(), record.code(), b'{"shifts":{}}', made_reads=[])
        return key


class Record(Fixture):
    def test_the_files_run_and_the_values_read(self):
        record = self.record()
        self.assertEqual(sorted(os.path.basename(p) for p in record.files), ["steps.py", "story.py"])
        code = list(record.code())
        mine = sorted(os.path.basename(p) for p in code if p.startswith(self.pkg))
        self.assertEqual(mine, ["steps.py", "story.py", "tables.py"])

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

class Key(Fixture):
    def test_a_hit_hands_the_bytes_back(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root), (key, b'{"shifts":{}}'))

    def test_an_entry_requires_its_fingerprint_even_when_empty(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            path = os.path.join(folder, key + story_cache.ENTRY_SUFFIX)
            with open(path, "rb") as handle:
                parts, fingerprint, shifts = pickle.load(handle)
            self.assertEqual(fingerprint, [])
            with open(path, "wb") as handle:
                pickle.dump((parts, None, shifts), handle)
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

    def test_partial_publication_keeps_the_previous_entry_whole(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            with unittest.mock.patch.object(story_cache.os, "replace", side_effect=OSError("interrupted")):
                with self.assertRaises(OSError):
                    story_cache.store(folder, self.base(), self.record().code(), b"changed", made_reads=[])
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root), (key, b'{"shifts":{}}'))

    def test_a_hit_hands_the_passes_code_to_the_records_running(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            with code_ran.span("release step", self.root) as running:
                self.assertIsNotNone(story_cache.lookup(folder, self.base(), self.root)[0])
            self.assertLessEqual({"steps.py", "story.py"}, {os.path.basename(p) for p in running.files})

    def test_a_data_file_the_passes_read_misses_when_it_changes(self):
        from bake.shared import reads
        data = os.path.join(self.root, "words.json")
        write(data, "{}")
        with tempfile.TemporaryDirectory() as folder:
            with reads.recording() as made:
                record = self.record()
                with open(data) as handle:
                    handle.read()
            key, _ = story_cache.store(folder, self.base(), record.code(), b"{}", made_reads=reads.data_fingerprint(made))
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
            key, _ = story_cache.store(folder, self.base(), record.code(), b"{}", made_reads=reads.data_fingerprint(made))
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
        files = {os.path.basename(f) for f in record.code()}
        self.assertTrue({"story_sweeps.c", "mountain_kernels.cpp"} <= files, files)
        self.assertNotIn("surface_kernels.cpp", files)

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

    def test_a_checkout_file_the_passes_never_read_keeps_the_key(self):
        with tempfile.TemporaryDirectory() as folder:
            key = self.fill(folder)
            write(os.path.join(self.project, "data", "overlays", "massifs.json"), "{}")
            write(os.path.join(self.project, "data", "world", "bake.json"), "{}")
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)

    def test_an_argument_input_by_its_bytes_and_the_output_folder_not_at_all(self):
        settle = os.path.join(self.project, "settle.json")
        write(settle, "{}")
        with tempfile.TemporaryDirectory() as folder:
            record = self.record()
            key, _ = story_cache.store(folder, self.base(arguments={"settle": settle}), record.code(), b"{}", made_reads=[])
            moved = os.path.join(self.project, "elsewhere", "settle.json")
            write(moved, "{}")
            other = argparse.Namespace(**dict(vars(self.args), out="b", surface_workers=4))
            self.assertEqual(story_cache.lookup(folder, self.base(other, {"settle": moved}), self.root)[0], key)
            write(moved, '{"a": 1}')
            self.assertIsNone(story_cache.lookup(folder, self.base(other, {"settle": moved}), self.root)[0])
            areas = argparse.Namespace(**dict(vars(self.args), areas="none"))
            self.assertIsNone(story_cache.lookup(folder, self.base(areas, {"settle": settle}), self.root)[0])

    def test_a_knob_misses(self):
        with tempfile.TemporaryDirectory() as folder:
            self.fill(folder)
            knobbed = story_cache.base_parts(self.args, {}, environ={"PYTHONHASHSEED": "1"}, project=self.project,
                                           landforms=landform_field.Land([], {}))
            self.assertIsNone(story_cache.lookup(folder, knobbed, self.root)[0])


class Passes(Fixture):
    """run_passes(): a miss runs the passes and keeps the last shifts; a hit runs none and hands the same bytes back; --story-check
    runs them and fails when the bytes differ."""

    def fork_and_wait(self, work):
        child = os.fork()
        if child == 0:
            try:
                work()
            except BaseException:
                traceback.print_exc()
                os._exit(1)
            os._exit(0)
        _, status = os.waitpid(child, 0)
        self.assertEqual(os.waitstatus_to_exitcode(status), 0)

    def run_with(self, folder, check=False, shifts=b'{"shifts":{"1":0.5}}', in_pass=lambda: None, landforms=None, passes=3):
        import shutil
        calls = []
        land = landforms if landforms is not None else landform_field.Land([], {})

        def main(argv, *, landforms):
            self.assertIs(landforms, land)
            calls.append(argv)
            self.story.run(1)
            in_pass()
            with open(argv[argv.index("--story-shifts-out") + 1], "wb") as handle:
                handle.write(shifts)
            return 0

        args = argparse.Namespace(**dict(vars(self.args), story_cache=folder, story_check=check, story_passes=passes))
        made, said = [], []
        try:
            with unittest.mock.patch.object(story_cache, "base_parts", functools.partial(story_cache.base_parts, environ={}, project=self.project)):
                path, code = story_cache.run_passes(args, ["--map", "m"], made, main, {}, said.append, landforms=land, root=(ROOT, self.root))
            with open(path, "rb") as handle:
                return handle.read(), code, len(calls), said
        finally:
            for made_folder in made:
                shutil.rmtree(made_folder, ignore_errors=True)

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

    def test_generated_landforms_are_keyed_by_the_values_the_workers_receive(self):
        scratch = os.path.join(self.root, "scratch", "release-step")
        groups = os.path.join(scratch, landform_field.GROUPS)
        with tempfile.TemporaryDirectory() as folder:
            write(groups, json.dumps({"trench": [{"members": [1]}], "generated_at": 1}))
            land = landform_field.load(scratch)
            self.assertEqual(self.run_with(folder, landforms=land)[2], 2)
            write(groups, json.dumps({"trench": [{"members": ["1"]}], "generated_at": 2}))
            self.assertEqual(self.run_with(folder, landforms=landform_field.load(scratch))[2], 0)
            write(groups, json.dumps({"trench": [{"members": [2]}], "generated_at": 3}))
            self.assertEqual(self.run_with(folder, landforms=landform_field.load(scratch))[2], 2)

    def test_a_pass_that_forks_a_worker_is_kept_and_its_replay_runs_no_pass(self):
        write(self.path("window"), "def solve(x):\n    return x * 2\n")

        def solve(x):
            return importlib.import_module(self.pkg + ".window").solve(x)

        def work():
            self.assertEqual(list(piece_runner.imap(solve, [1], workers=1, isolate=True)), [2])

        with (tempfile.TemporaryDirectory() as folder,
              unittest.mock.patch.dict(os.environ, {"MUME_STORAGE": "", "MUME_BAKE_RUNS": ""})):
            shifts, code, calls, said = self.run_with(folder, in_pass=work)
            self.assertEqual((code, calls), (0, 2))
            self.assertTrue(any("the shifts kept" in m for m in said), said)
            self.assertEqual(self.run_with(folder, in_pass=work)[:3], (shifts, 0, 0))
            with open(self.path("window"), "a") as handle:
                handle.write("\nRATE = 3\n")
            self.assertEqual(self.run_with(folder, in_pass=work)[1:3], (0, 2))

    def test_a_pass_that_launches_an_unrecorded_executable_cannot_publish(self):
        def python_child():
            subprocess.run([sys.executable, "-c", "pass"], check=True)

        def shell_child():
            self.assertEqual(os.system(":"), 0)

        for work, event in ((python_child, "subprocess.Popen"), (shell_child, "os.system")):
            with self.subTest(event=event), tempfile.TemporaryDirectory() as folder:
                _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
                self.assertEqual((code, calls), (0, 1))
                self.assertTrue(any(event in line for line in said), said)
                self.assertEqual(os.listdir(folder), [])

    def test_a_pass_can_keep_shifts_from_a_prepared_native_kernel(self):
        from bake.shared import native, solver
        from bake.shared.native_cache import compiler_for

        if compiler_for() is None:
            self.skipTest("no C compiler")

        def replay():
            with (tempfile.TemporaryDirectory() as folder,
                  unittest.mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "on", "MUME_CACHE": os.path.join(self.root, "cache")})):
                native.prepare_land()

                def solve(room):
                    values = {room: 0.0}
                    kernel = solver.SweepsKernel.make(values, values, {room: 1.0}, {room: 1.0}, values,
                                                      {room: 2.0}, (), {}, {}, 0.0, {})
                    self.assertIsNotNone(kernel)
                    self.assertEqual(kernel.run([room], 1.0, 0.1, 1), 1)
                    return values[room]

                def work():
                    self.assertEqual(piece_runner.compute("window", ["room"], solve, workers=1, isolate=True), {"room": 1.0})

                shifts, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
                self.assertEqual((code, calls), (0, 1))
                self.assertTrue(any("the shifts kept" in line for line in said), said)
                self.assertEqual(self.run_with(folder, in_pass=work, passes=2)[:3], (shifts, 0, 0))

        self.fork_and_wait(replay)

    def test_worker_code_edited_after_it_returns_cannot_publish_the_old_result(self):
        write(self.path("window"), "def shift():\n    return 3\n")

        def solve(_):
            return importlib.import_module(self.pkg + ".window").shift()

        def work():
            got = piece_runner.compute("window", [1], solve, workers=1, isolate=True)
            self.assertEqual(got, {1: 3})
            stamp = os.stat(self.path("window"))
            write(self.path("window"), "def shift():\n    return 4\n")
            os.utime(self.path("window"), ns=(stamp.st_atime_ns, stamp.st_mtime_ns))

        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(self.run_with(folder, in_pass=work, passes=2)[1:3], (0, 1))
            self.assertEqual(os.listdir(folder), [])
            self.assertEqual(self.run_with(folder, passes=2)[1:3], (0, 1))

    def test_missing_or_mismatched_future_receipts_make_the_pass_unseen(self):
        def work():
            self.assertEqual(piece_runner.compute("window", [1], int, workers=1, isolate=True), {1: 1})

        for worker in (without_receipt, wrong_receipt):
            with (self.subTest(worker=worker.__name__), tempfile.TemporaryDirectory() as folder,
                  unittest.mock.patch.object(piece_runner, "_run_chunk", worker)):
                _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
                self.assertEqual((code, calls), (0, 1))
                self.assertTrue(any("incomplete worker report" in line for line in said), said)
                self.assertEqual(os.listdir(folder), [])

    def test_short_code_or_reads_frame_makes_the_pass_unseen(self):
        datum = os.path.join(self.root, "worker.json")
        write(datum, "{}")
        original = worker_report.os.write
        parent = os.getpid()

        def solve(_):
            with open(datum) as handle:
                return json.load(handle)

        def work():
            self.assertEqual(piece_runner.compute("window", [1], solve, workers=1, isolate=True), {1: {}})

        for sample in (b'["source",', b'worker.json"'):
            def short(fd, data):
                if os.getpid() != parent and sample in data:
                    return original(fd, data[:-1])
                return original(fd, data)

            with (self.subTest(sample=sample), tempfile.TemporaryDirectory() as folder,
                  unittest.mock.patch.object(worker_report.os, "write", short)):
                _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
                self.assertEqual((code, calls), (0, 1))
                self.assertTrue(any("incomplete worker report" in line for line in said), said)
                self.assertEqual(os.listdir(folder), [])

    def test_data_read_during_result_serialization_needs_a_complete_report(self):
        path = os.path.join(self.root, "serialized-shift.json")
        write(path, "3")
        original = worker_report.os.write

        def dropped(fd, data):
            if b"serialized-shift.json" in data:
                return 0
            return original(fd, data)

        def work():
            got = piece_runner.compute("window", [path], ShiftFromFile, workers=1, isolate=True)
            self.assertEqual(got, {path: 3})

        with (tempfile.TemporaryDirectory() as folder,
              unittest.mock.patch.object(worker_report.os, "write", dropped)):
            _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
            self.assertEqual((code, calls), (0, 1))
            self.assertTrue(any("incomplete worker report" in line for line in said), said)
            self.assertEqual(os.listdir(folder), [])

    def test_an_unmanaged_child_can_return_a_value_but_cannot_publish(self):
        def work():
            reader, writer = os.pipe()
            try:
                self.fork_and_wait(lambda: os.write(writer, b"3"))
                self.assertEqual(os.read(reader, 1), b"3")
            finally:
                os.close(reader)
                os.close(writer)

        with tempfile.TemporaryDirectory() as folder:
            _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
            self.assertEqual((code, calls), (0, 1))
            self.assertTrue(any("unmanaged fork" in line for line in said), said)
            self.assertEqual(os.listdir(folder), [])

    def test_a_worker_read_of_undeclared_scratch_data_is_checked(self):
        datum = os.path.join(self.root, "scratch", "calibration.so")
        write(datum, "3")

        def solve(_):
            with open(datum) as handle:
                return json.load(handle)

        def work():
            piece_runner.compute("window", [1], solve, workers=1, isolate=True)

        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(self.run_with(folder, in_pass=work, passes=2)[2], 1)
            self.assertEqual(self.run_with(folder, in_pass=work, passes=2)[2], 0)
            write(datum, "40")
            self.assertEqual(self.run_with(folder, in_pass=work, passes=2)[2], 1)

    def test_a_same_version_build_change_misses_the_story_key(self):
        package = os.path.join(self.root, "installed-pillow")
        file = os.path.join(package, "_imaging.so")
        write(file, "first binary")

        with (tempfile.TemporaryDirectory() as folder,
              unittest.mock.patch.object(solve_runtime.PIL, "__file__", os.path.join(package, "__init__.py"))):
            key = self.fill(folder)
            self.assertEqual(story_cache.lookup(folder, self.base(), self.root)[0], key)
            write(file, "other binary")
            self.assertIsNone(story_cache.lookup(folder, self.base(), self.root)[0])

    def test_an_inherited_foreign_extension_call_is_unseen(self):
        import math
        with tempfile.TemporaryDirectory() as outside, tempfile.TemporaryDirectory() as folder:
            foreign = os.path.join(outside, self.pkg + ".so")
            write(foreign, "foreign binary")
            self.addCleanup(setattr, math, "__file__", math.__file__)
            math.__file__ = foreign
            def work():
                self.assertEqual(piece_runner.compute("window", [9], math.sqrt, workers=1, isolate=True), {9: 3})

            _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
            self.assertEqual((code, calls), (0, 1))
            self.assertTrue(any(self.pkg + ".so" in line for line in said), said)
            self.assertEqual(os.listdir(folder), [])

    def test_a_native_kernel_with_an_unresolved_build_is_unseen(self):
        from bake.shared import native

        def work():
            with unittest.mock.patch.dict(native._LOADED, {"story_sweeps": object()}):
                self.assertIsNotNone(native.library("story_sweeps"))

        with (tempfile.TemporaryDirectory() as folder,
              unittest.mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "on"})):
            _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
            self.assertEqual((code, calls), (0, 1))
            self.assertTrue(any("native kernel story_sweeps" in line for line in said), said)
            self.assertEqual(os.listdir(folder), [])

    def test_a_lazy_import_of_an_inherited_external_value_is_unseen(self):
        with tempfile.TemporaryDirectory() as outside, tempfile.TemporaryDirectory() as folder:
            module = self.pkg + "_policy"
            write(os.path.join(outside, module + ".py"), "SHIFT = 3\n")
            write(self.path("window"), f"def solve(_):\n    from {module} import SHIFT\n    return SHIFT\n")
            window = importlib.import_module(self.pkg + ".window")
            with unittest.mock.patch.object(sys, "path", [outside, *sys.path]):
                policy = importlib.import_module(module)
            try:
                for shift in (3, 40):
                    policy.SHIFT = shift

                    def work():
                        self.assertEqual(piece_runner.compute("window", [1], window.solve, workers=1, isolate=True), {1: shift})

                    _, code, calls, said = self.run_with(folder, in_pass=work, passes=2)
                    self.assertEqual((code, calls), (0, 1))
                    self.assertTrue(any(module + ".py" in line for line in said), said)
                    self.assertEqual(os.listdir(folder), [])
            finally:
                sys.modules.pop(module, None)

    def test_a_pass_whose_worker_imports_unrecordable_code_is_never_kept(self):
        with tempfile.TemporaryDirectory() as outside, tempfile.TemporaryDirectory() as folder:
            module = self.pkg + "_external"
            write(os.path.join(outside, module + ".py"), "SHIFT = 3\n")

            def work():
                with code_ran.step("window", (ROOT, self.root)) as window:
                    self.fork_and_wait(lambda: importlib.import_module(module))
                self.assertFalse(window.code())

            with unittest.mock.patch.object(sys, "path", [outside, *sys.path]):
                for _ in range(2):
                    _, code, calls, said = self.run_with(folder, in_pass=work)
                    self.assertEqual((code, calls), (0, 2))
                    self.assertTrue(any(module in m and "nothing kept" in m for m in said), said)
                    self.assertFalse(os.listdir(folder))

    def test_a_worker_records_external_code_that_already_ran_in_the_parent(self):
        with tempfile.TemporaryDirectory() as outside, tempfile.TemporaryDirectory() as folder:
            name = self.pkg + "_inherited"
            write(os.path.join(outside, name + ".py"), "def shift():\n    return 3\n")
            with unittest.mock.patch.object(sys, "path", [outside, *sys.path]):
                module = importlib.import_module(name)

            def work():
                module.shift()
                self.fork_and_wait(module.shift)

            _, code, calls, said = self.run_with(folder, in_pass=work)
            self.assertEqual((code, calls), (0, 2))
            self.assertTrue(any(name in m and "nothing kept" in m for m in said), said)
            self.assertFalse(os.listdir(folder))


if __name__ == "__main__":
    unittest.main()
