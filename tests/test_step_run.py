"""bake/step_run.py (PERF.91 B4, ADR 0314): an unchanged release step runs nothing and its files come back; an edit runs the steps it reaches and
only those. A fixture release of three steps: a (reads data d, writes a.txt and the piece kind fx.a), b (reads a.txt, writes b.txt) and c (reads data
e and the piece kind fx.a, writes c.txt), each a process of its own launched through bake/shared/step_record.py. Steps d (reads a data file at import) and e (starts a Python child that reads
a data file) hold what a record begun late or a child unrecorded would miss."""
import contextlib
import importlib
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, release_resume, step_run  # noqa: E402
from tests import scratch_tree  # noqa: E402
from bake.shared import paths, store as store_mod  # noqa: E402

A = '''import sys
from bake.shared import store


def make(text):
    return text.upper()


def main():
    source, out, data = sys.argv[1:4]
    with open(source) as handle:
        text = handle.read()
    with open(out, "w") as handle:
        handle.write(make(text))
    handle = store.Store(data)
    with handle.tx() as tx:
        tx.put("fx.a", "k", {"text": text}, "fx_a")
    handle.close()


main()
'''
B = '''import sys


def main():
    source, out = sys.argv[1:3]
    with open(source) as handle:
        text = handle.read()
    with open(out, "w") as handle:
        handle.write(text + "!")


main()
'''
C = '''import sys
from bake.shared import store


def main():
    source, out, data = sys.argv[1:4]
    with open(source) as handle:
        text = handle.read()
    handle = store.Store(data, create=False)
    held = handle.reader().get("fx.a", "k")
    extra = handle.reader().get("fx.ext", "k")
    handle.close()
    with open(out, "w") as handle:
        handle.write(text + str(held["text"]) + (extra["text"] if extra else ""))


main()
'''


D = '''import sys

with open(%r) as handle:
    WORD = handle.read()


def main():
    with open(sys.argv[1], "w") as handle:
        handle.write(WORD)


main()
'''
E = '''import subprocess
import sys
from bake.shared import step_record


def main():
    source, out = sys.argv[1:3]
    middle = out + ".child"
    subprocess.run(step_record.command(%r, source, middle), check=True)
    with open(middle) as handle:
        text = handle.read()
    with open(out, "w") as handle:
        handle.write(text + ".")


main()
'''
CHILD = '''import sys


def main():
    source, out = sys.argv[1:3]
    with open(source) as handle:
        text = handle.read()
    with open(out, "w") as handle:
        handle.write(text.upper())


main()
'''


class Release(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = os.path.realpath(self.tmp.name)
        self.folder = scratch_tree.folder("fixture_release_")
        self.addCleanup(shutil.rmtree, self.folder, True)
        self.name = os.path.basename(self.folder)
        self.write(self.folder, "__init__.py", "")
        self.write(self.folder, "step_a.py", A)
        self.write(self.folder, "step_b.py", B)
        self.write(self.folder, "step_c.py", C)
        self.data = os.path.join(self.base, "data")
        os.makedirs(self.data)
        self.write(self.data, "d.txt", "one")
        self.write(self.data, "e.txt", "two")
        env = unittest.mock.patch.dict(os.environ, {"SCRATCH": os.path.join(self.base, "scratch"), paths.STORE_ENV: os.path.join(self.base, "store", "pieces.sqlite"),
                                                    "PYTHONPATH": scratch_tree.child_env()["PYTHONPATH"]})
        env.start()
        self.addCleanup(env.stop)
        modules = {tag: "%s.step_%s" % (self.name, tag) for tag in "abc"}
        steps = {tag: recipe.Code(python=(module,), entry=module) for tag, module in modules.items()}
        steps["z"] = recipe.Code(python=(modules["a"],), always="a fixture's always step")
        patch = unittest.mock.patch.dict(recipe.RELEASE_STEPS, steps, clear=True)
        patch.start()
        self.addCleanup(patch.stop)
        self.modules = modules
        importlib.invalidate_caches()
        self.releases = 0

    def write(self, folder, name, text):
        with open(os.path.join(folder, name), "w") as handle:
            handle.write(text)

    def edit(self, tag, old, new):
        path = os.path.join(self.folder, "step_%s.py" % tag)
        with open(path) as handle:
            text = handle.read()
        self.write(self.folder, "step_%s.py" % tag, text.replace(old, new))

    def commands(self, work):
        data = paths.bake_store()
        inputs = os.path.join(work, "inputs")
        return {"a": [sys.executable, "-m", self.modules["a"], os.path.join(self.data, "d.txt"), os.path.join(inputs, "a.txt"), data],
                "b": [sys.executable, "-m", self.modules["b"], os.path.join(inputs, "a.txt"), os.path.join(inputs, "b.txt")],
                "c": [sys.executable, "-m", self.modules["c"], os.path.join(self.data, "e.txt"), os.path.join(inputs, "c.txt"), data]}

    def release(self):
        """One release: a new work folder, the three steps in order; returns (the tags that ran, the tags kept, the work folder)."""
        self.releases += 1
        work = os.path.join(self.base, "work%d" % self.releases)
        os.makedirs(os.path.join(work, "inputs"))
        ran, kept = [], []
        for tag, command in self.commands(work).items():
            log = os.path.join(work, "step%s.log" % tag)
            said = io.StringIO()
            with contextlib.redirect_stdout(said):
                code = step_run.run(tag, work, log, command)
            self.said = getattr(self, "said", []) + [line for line in said.getvalue().splitlines() if line.startswith("step_run:")]
            self.assertEqual(code, 0, tag)
            (kept if os.path.exists(os.path.join(work, step_run.MARKER % tag)) else ran).append(tag)
        return ran, kept, work

    def text(self, work, name):
        with open(os.path.join(work, "inputs", name)) as handle:
            return handle.read()


class Reaches(Release):
    def setUp(self):
        super().setUp()
        self.write(self.data, "f.txt", "at import")
        self.write(self.data, "g.txt", "child")
        self.write(self.folder, "step_d.py", D % os.path.join(self.data, "f.txt"))
        self.write(self.folder, "step_e.py", E % ("%s.child" % self.name))
        self.write(self.folder, "child.py", CHILD)
        for tag in "de":
            self.modules[tag] = "%s.step_%s" % (self.name, tag)
            recipe.RELEASE_STEPS[tag] = recipe.Code(python=(self.modules[tag],), entry=self.modules[tag])

    def commands(self, work):
        inputs = os.path.join(work, "inputs")
        return {"d": [sys.executable, "-m", self.modules["d"], os.path.join(inputs, "d.txt")],
                "e": [sys.executable, "-m", self.modules["e"], os.path.join(self.data, "g.txt"), os.path.join(inputs, "e.txt")]}

    def test_data_a_step_reads_at_import_is_in_its_record(self):
        self.assertEqual(self.release()[:2], (["d", "e"], []))
        self.assertEqual(self.release()[:2], ([], ["d", "e"]))
        self.write(self.data, "f.txt", "changed")
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["d"], ["e"]))
        self.assertEqual(self.text(work, "d.txt"), "changed")

    def test_a_step_whose_child_reads_a_changed_file_is_redone(self):
        self.assertEqual(self.release()[:2], (["d", "e"], []))
        self.assertEqual(self.release()[:2], ([], ["d", "e"]))
        self.write(self.data, "g.txt", "other")
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["e"], ["d"]))
        self.assertEqual(self.text(work, "e.txt"), "OTHER.")

    def test_a_childs_code_edit_redoes_the_step(self):
        self.release()
        with open(os.path.join(self.folder, "child.py")) as handle:
            text = handle.read()
        self.write(self.folder, "child.py", text.replace("text.upper()", "text.lower() + ''"))
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["e"], ["d"]))
        self.assertEqual(self.text(work, "e.txt"), "child.")


class Skips(Release):
    def test_a_second_run_with_nothing_changed_runs_no_step_and_brings_every_file_back(self):
        ran, kept, _ = self.release()
        self.assertEqual((ran, kept), (["a", "b", "c"], []))
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), ([], ["a", "b", "c"]))
        self.assertEqual((self.text(work, "a.txt"), self.text(work, "b.txt"), self.text(work, "c.txt")), ("ONE", "ONE!", "twoone"))

    def test_an_edit_that_changes_no_output_runs_that_step_only(self):
        self.release()
        self.edit("a", "text.upper()", "text.upper() + ''")
        ran, kept, _ = self.release()
        self.assertEqual((ran, kept), (["a"], ["b", "c"]))
        self.assertEqual(self.release()[:2], ([], ["a", "b", "c"]))

    def test_an_edit_that_changes_an_output_runs_the_steps_that_read_it(self):
        self.release()
        self.edit("a", "text.upper()", "text.upper() + '?'")
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["a", "b"], ["c"]))
        self.assertEqual(self.text(work, "b.txt"), "ONE?!")

    def test_a_comment_edit_runs_nothing(self):
        self.release()
        self.edit("a", "def make(text):", "def make(text):\n    # a note")
        self.assertEqual(self.release()[:2], ([], ["a", "b", "c"]))

    def test_an_edit_of_the_data_one_step_reads_runs_that_step_only(self):
        self.release()
        self.write(self.data, "e.txt", "three")
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["c"], ["a", "b"]))
        self.assertEqual(self.text(work, "c.txt"), "threeone")

    def test_each_step_says_kept_or_why_it_ran(self):
        _, _, work = self.release()
        self.assertEqual(self.why(work, "a"), "no record")
        self.write(self.data, "e.txt", "three")
        _, _, work = self.release()
        self.assertEqual([self.why(work, tag) for tag in "ab"], ["kept", "kept"])
        self.assertTrue(self.why(work, "c").startswith("a file it was handed changed: "), self.why(work, "c"))

    def why(self, work, tag):
        with open(os.path.join(work, step_run.WHY % tag)) as handle:
            return handle.read().strip()

    def test_a_change_of_the_data_the_first_step_reads_runs_every_step_it_reaches_through_files_and_pieces(self):
        self.release()
        self.write(self.data, "d.txt", "uno")
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["a", "b", "c"], []))
        self.assertEqual(self.text(work, "c.txt"), "twouno")

    def test_a_piece_kind_a_step_read_that_changed_runs_it_even_when_no_file_it_was_handed_did(self):
        self.release()
        handle = store_mod.Store(paths.bake_store())
        with handle.tx() as tx:
            tx.put("fx.ext", "k", {"text": "+"}, "ext")
        handle.close()
        ran, kept, work = self.release()
        self.assertEqual((ran, kept), (["c"], ["a", "b"]))
        self.assertEqual(self.text(work, "c.txt"), "twoone+")

    def test_an_always_step_runs_every_time_and_keeps_nothing(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(step_run.run("z", self.base, os.path.join(self.base, "z.log"), [sys.executable, "-c", "pass"]), 0)
        self.assertFalse(os.path.exists(os.path.join(paths.bake_steps(), "release_z")))

    def test_a_damaged_kept_copy_runs_the_step_and_says_why(self):
        self.release()
        kept = os.path.join(paths.bake_steps(), "release_b", "files", "inputs", "b.txt")
        with open(kept) as handle:
            text = handle.read()
        self.write(os.path.dirname(kept), "b.txt", text.replace("!", "?"))
        ran, kept_tags, work = self.release()
        self.assertEqual((ran, kept_tags), (["b"], ["a", "c"]))
        self.assertEqual(self.text(work, "b.txt"), "ONE!")
        self.assertEqual(self.why(work, "b"), "its kept copy is damaged: inputs/b.txt")

    def test_a_handed_snapshot_run_counts_only_what_the_kept_copy_restores(self):
        work = os.path.join(self.base, "work")
        run = os.path.join(work, "runs", "r1")
        os.makedirs(os.path.join(run, "a-land"))
        self.write(run, "run.json", "{}")
        self.write(os.path.join(run, "a-land"), "h.bin", "h")
        self.write(run, "trace.txt", "one")
        before = step_run.handed(["--snapshot-run=" + run], work)
        self.write(run, "trace.txt", "two")
        self.assertEqual(step_run.handed(["--snapshot-run=" + run], work), before)
        self.assertEqual(sorted(before), ["<work>/runs/<run>/a-land/h.bin", "<work>/runs/<run>/run.json"])

    def again_in(self, work):
        ran, kept = [], []
        for tag, command in self.commands(work).items():
            marker = os.path.join(work, step_run.MARKER % tag)
            if os.path.exists(marker):
                os.remove(marker)
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(step_run.run(tag, work, os.path.join(work, "step%s.log" % tag), command), 0, tag)
            (kept if os.path.exists(marker) else ran).append(tag)
        return ran, kept

    def test_a_file_a_step_writes_is_its_output_not_a_file_it_was_handed(self):
        work = self.release()[2]
        self.edit("a", "text.upper()", "text.upper() + '?'")
        self.assertEqual(self.again_in(work), (["a", "b"], ["c"]))
        self.assertEqual(self.again_in(work), ([], ["a", "b", "c"]))

    def test_a_kept_copy_replaces_the_step_s_last_one(self):
        self.release()
        self.write(self.data, "e.txt", "three")
        self.release()
        self.assertEqual(sorted(os.listdir(paths.bake_steps())), ["release_a", "release_b", "release_c"])
        self.assertFalse([name for name in os.listdir(os.path.join(paths.bake_steps())) if name.endswith(".new")])


LOOKS = '''import os
import sys


def main():
    source, out = sys.argv[1:3]
    with open(source) as handle:
        text = handle.read()
    left = os.path.exists(out)
    with open(out, "w") as handle:
        handle.write(text.lower() + ("+left" if left else ""))


main()
'''
SEATS = '''import sys


def main():
    path = sys.argv[1]
    with open(path) as handle:
        text = handle.read()
    with open(path, "w") as handle:
        handle.write(text + "~")


main()
'''
SCRATCHES = '''import os
import shutil
import subprocess
import sys
import tempfile
from bake.shared import paths


def main():
    source, out = sys.argv[1:3]
    folder = tempfile.mkdtemp(prefix="fixture-run-", dir=paths.scratch())
    middle = os.path.join(folder, "drawn.bin")
    subprocess.run([sys.executable, "-c", "import shutil, sys; shutil.copy(sys.argv[1], sys.argv[2])", source, middle], check=True)
    with open(middle) as handle:
        text = handle.read()
    shutil.rmtree(folder)
    with open(out, "w") as handle:
        handle.write(text + "#")


main()
'''
KEYS = '''import json
import sys
from bake.shared import manifest


def main():
    out = sys.argv[1].partition("=")[2]
    with open(out, "w") as handle:
        json.dump(manifest.godot_file_sums(("bake/step.gd",), project=%r), handle)


main()
'''


class Resumes(Release):
    """A failed run resumed as bake/release.sh does it: release_resume.check(), rewind(), then the steps from the start, each through step_run.
    Steps: a, b, c of Release; l (looks whether its output is there before it writes it), m (changes a's a.txt in place, as step 8r does the
    ways), t (works in a folder it makes in the scratch), g (works out a Godot step's code sums)."""

    def setUp(self):
        super().setUp()
        self.project = os.path.join(self.base, "project")
        for tag, text in (("l", LOOKS), ("m", SEATS), ("t", SCRATCHES), ("g", KEYS % self.project)):
            self.write(self.folder, "step_%s.py" % tag, text)
            self.modules[tag] = "%s.step_%s" % (self.name, tag)
            recipe.RELEASE_STEPS[tag] = recipe.Code(python=(self.modules[tag],), entry=self.modules[tag])
        for rel, text in (("project.godot", "[autoload]\\n"), ("bake/step.gd", "extends Node\\n"), ("tests/other_smoke.gd", "extends Node\\n")):
            os.makedirs(os.path.dirname(os.path.join(self.project, rel)), exist_ok=True)
            self.write(self.project, rel, text)
        self.every = dict(recipe.RELEASE_STEPS)
        self.ordered("a", "b", "c")
        self.work = os.path.join(self.base, "failed")
        os.makedirs(os.path.join(self.work, "inputs"))
        self.map = os.path.join(self.base, "map.xml")
        self.write(self.base, "map.xml", "<map/>")

    def commands(self, work):
        inputs = os.path.join(work, "inputs")
        python = [sys.executable, "-m"]
        out = dict(super().commands(work))
        out.update({"l": python + [self.modules["l"], os.path.join(self.data, "d.txt"), os.path.join(inputs, "l.txt")],
                    "m": python + [self.modules["m"], os.path.join(inputs, "a.txt")],
                    "t": python + [self.modules["t"], os.path.join(self.data, "d.txt"), os.path.join(inputs, "t.txt")],
                    "g": python + [self.modules["g"], "--out=" + os.path.join(inputs, "g.json")]})
        return out

    def ordered(self, *tags):
        self.order = list(tags)
        recipe.RELEASE_STEPS.clear()
        recipe.RELEASE_STEPS.update({tag: self.every[tag] for tag in tags})

    @contextlib.contextmanager
    def quiet(self, failing):
        """The failing step's traceback kept off the test's stderr."""
        if not failing:
            yield
            return
        held = os.dup(2)
        with open(os.devnull, "w") as null:
            os.dup2(null.fileno(), 2)
            try:
                yield
            finally:
                os.dup2(held, 2)
                os.close(held)

    def steps(self, start, fails=""):
        """The steps of the order from `start`, each through step_run, up to the one that fails (`fails`: it is handed a file that is not there;
        failed.json is written as bake/release.sh's finish does). Returns (the tags that ran, the tags kept)."""
        commands = self.commands(self.work)
        ran, kept, done = [], [], self.order[:self.order.index(start)]
        for tag in self.order[self.order.index(start):]:
            marker = os.path.join(self.work, step_run.MARKER % tag)
            if os.path.exists(marker):
                os.remove(marker)
            command = commands[tag][:3] + [os.path.join(self.data, "none.txt")] + commands[tag][4:] if tag == fails else commands[tag]
            with contextlib.redirect_stdout(io.StringIO()), self.quiet(tag == fails):
                code = step_run.run(tag, self.work, os.path.join(self.work, "step%s.log" % tag), command)
            if code != 0:
                failed = {"tag": tag, "done": done, "left_out": [], "code": {}, "code_error": "", "inputs": {},
                          "records": release_resume.step_records(done)}
                self.write(self.work, release_resume.FAILED, json.dumps(failed))
                return ran, kept
            done.append(tag)
            (kept if os.path.exists(marker) else ran).append(tag)
        return ran, kept

    def resume(self, start="", fails=""):
        """(the tags that ran, the tags kept) of a resume from `start` (default: the failed step), or the refusal (the step to start from, why)."""
        start, why = release_resume.check(self.work, start, self.map, [])
        if why:
            return start, why
        release_resume.rewind(self.work, start)
        return self.steps(start, fails)

    def texts(self, *names):
        return tuple(self.text(self.work, name) for name in names)

    def test_a_resume_runs_again_only_the_step_that_failed_and_its_leftover_is_gone_before_it_runs(self):
        self.assertEqual(self.steps("a", fails="c"), (["a", "b"], []))
        self.write(os.path.join(self.work, "inputs"), "c.txt", "half")
        os.makedirs(os.path.join(self.work, "inputs", "half"))
        self.assertEqual(self.resume(), (["c"], []))
        self.assertEqual(self.texts("a.txt", "b.txt", "c.txt"), ("ONE", "ONE!", "twoone"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "inputs", "half")))

    def test_an_untouched_finished_step_of_a_resume_from_an_earlier_step_is_kept(self):
        self.steps("a", fails="c")
        self.assertEqual(self.resume("a"), (["c"], ["a", "b"]))
        self.assertEqual(self.texts("a.txt", "b.txt", "c.txt"), ("ONE", "ONE!", "twoone"))

    def test_fail_resume_fail_and_resume_again(self):
        self.ordered("l", "a", "b", "c")
        self.steps("l", fails="b")
        self.edit("l", "text.lower()", "text.lower() + '.'")
        self.assertEqual(self.resume()[0], "l")
        self.assertEqual(self.resume("l", fails="c"), (["l", "b"], ["a"]))
        self.assertEqual(self.text(self.work, "l.txt"), "one.")
        self.assertEqual(self.resume(), (["c"], []))
        self.assertEqual(self.resume("l"), ([], ["l", "a", "b", "c"]))

    def test_a_file_a_later_step_changed_in_place_is_back_as_its_maker_made_it(self):
        self.ordered("a", "b", "m", "c")
        self.steps("a", fails="c")
        self.assertEqual(self.text(self.work, "a.txt"), "ONE~~")
        made = step_run.begun(self.work)["files"]["b"]["inputs/a.txt"]
        self.edit("b", 'text + "!"', 'text + "!!"')
        self.assertEqual(self.resume("b"), (["b", "m", "c"], []))
        self.assertEqual(self.texts("a.txt", "b.txt"), ("ONE~", "ONE!!"))
        back = step_run.begun(self.work)["files"]["b"]["inputs/a.txt"]
        self.assertEqual(back[0], made[0])
        self.assertGreater(back[1], made[1], "the copy brought back is noted with its own time, not the kept file's")

    def test_a_second_resume_rewinds_to_its_own_start_and_no_further(self):
        self.ordered("a", "b", "t", "c")
        self.assertEqual(self.steps("a", fails="b"), (["a"], []))
        self.assertEqual(self.resume(fails="t"), (["b"], []))
        after_b = step_run.state(self.work)
        self.write(os.path.join(self.work, "inputs"), "t.txt", "half")
        self.assertEqual(release_resume.check(self.work, "", self.map, []), ("t", None))
        plan = release_resume.rewound(self.work, "t")
        self.assertEqual((plan["remove"], plan["back"]), (["inputs/t.txt"], {}))
        self.assertEqual(self.resume(fails="c"), (["t"], []))
        self.assertEqual({rel: stamp for rel, stamp in step_run.state(self.work)[0].items() if rel != "inputs/t.txt"}, after_b[0])
        self.assertEqual(self.resume(), (["c"], []))
        self.assertEqual(self.texts("a.txt", "b.txt", "t.txt", "c.txt"), ("ONE", "ONE!", "one#", "twoone"))

    def test_a_file_changed_in_place_with_no_kept_copy_of_its_maker_starts_at_the_maker(self):
        self.ordered("a", "b", "m", "c")
        self.steps("a", fails="c")
        shutil.rmtree(os.path.join(paths.bake_steps(), "release_a"))
        start, why = self.resume("b")
        self.assertEqual(start, "a", why)
        self.assertIn("inputs/a.txt", why)
        self.assertEqual(self.resume("a"), (["a", "m", "c"], ["b"]))
        self.assertEqual(self.texts("a.txt", "b.txt"), ("ONE~", "ONE!"))

    def test_a_kept_folder_with_no_note_of_its_steps_starts_is_not_resumed(self):
        self.steps("a", fails="c")
        os.remove(os.path.join(self.work, step_run.BEGUN))
        start, why = self.resume()
        self.assertIn(step_run.BEGUN, why)
        self.assertIn("run the bake anew", why)
        self.assertEqual(self.text(self.work, "b.txt"), "ONE!")

    def test_a_finished_step_with_no_record_of_its_own_runs_again_when_a_step_before_it_changed_what_it_reads(self):
        recipe.RELEASE_STEPS["b"] = recipe.Code(python=(self.modules["b"],))
        self.steps("a", fails="c")
        self.edit("a", "text.upper()", "text.upper() + '?'")
        self.assertEqual(self.resume()[0], "a")
        self.assertEqual(self.resume("a"), (["a", "b", "c"], []))
        self.assertEqual(self.text(self.work, "b.txt"), "ONE?!")

    def test_a_finished_step_whose_input_changed_since_is_where_the_resume_starts(self):
        self.steps("a", fails="c")
        self.write(self.data, "d.txt", "uno")
        self.assertEqual(self.resume()[0], "a")
        self.assertEqual(self.resume("a"), (["a", "b", "c"], []))

    def test_a_step_s_own_output_named_by_an_option_is_no_file_it_was_handed(self):
        self.ordered("g", "a", "b", "c")
        self.steps("g", fails="c")
        self.assertEqual(self.resume("g"), (["c"], ["g", "a", "b"]))

    def test_an_edit_of_a_script_outside_a_step_s_godot_reach_leaves_the_resume_where_it_failed(self):
        self.ordered("g", "a", "b", "c")
        self.steps("g", fails="c")
        self.write(os.path.join(self.project, "tests"), "other_smoke.gd", "extends Node\\nvar merged = 1\\n")
        self.assertEqual(self.resume(), (["c"], []))

    def test_a_step_that_works_in_a_folder_it_makes_in_the_scratch_is_kept_and_resumed_past(self):
        self.ordered("t", "a", "b", "c")
        self.assertEqual(self.steps("t", fails="c"), (["t", "a", "b"], []))
        self.assertTrue(os.path.isdir(os.path.join(paths.bake_steps(), "release_t")))
        self.assertEqual(self.resume(), (["c"], []))
        self.assertEqual(self.text(self.work, "t.txt"), "one#")

    def manual(self, start):
        start, reasons = release_resume.override(self.work, start, self.map, [])
        release_resume.rewind(self.work, start, manual=True)
        return reasons, self.steps(start)

    def test_a_manual_resume_continues_from_its_step_past_a_changed_code_and_records_why(self):
        self.steps("a", fails="c")
        self.edit("a", "text.upper()", "text.upper() + '?'")
        self.assertEqual(self.resume()[0], "a")
        reasons, ran = self.manual("c")
        self.assertEqual(ran, (["c"], []))
        self.assertIn("a", [step for step, _ in reasons])
        overrides = release_resume._record(self.work)["overrides"]
        self.assertEqual(overrides[-1]["from"], "c")
        self.assertEqual([row["step"] for row in overrides[-1]["reasons"]], [step for step, _ in reasons])

    def test_a_manual_resume_past_a_changed_input_and_a_lost_kept_copy_takes_the_folder_as_it_is(self):
        self.ordered("a", "b", "m", "c")
        self.steps("a", fails="c")
        shutil.rmtree(os.path.join(paths.bake_steps(), "release_a"))
        self.write(self.data, "d.txt", "uno")
        reasons, ran = self.manual("b")
        self.assertEqual(ran[0][0], "b")
        whys = " ".join(why for _, why in reasons)
        self.assertIn("d.txt", whys)
        self.assertIn("inputs/a.txt", whys)
        self.assertEqual(self.text(self.work, "a.txt"), "ONE~~")

    def test_without_manual_the_same_resume_is_still_refused(self):
        self.steps("a", fails="c")
        self.write(self.data, "d.txt", "uno")
        self.assertEqual(self.resume("c")[0], "a")
        self.assertNotIn("overrides", release_resume._record(self.work))


if __name__ == "__main__":
    unittest.main()
