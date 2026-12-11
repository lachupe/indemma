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

    def test_a_step_run_again_in_a_failed_runs_folder_is_neither_restored_nor_kept(self):
        self.release()
        work = os.path.join(self.base, "resumed")
        os.makedirs(os.path.join(work, "inputs"))
        self.write(work, release_resume.FAILED, '{"tag": "b", "done": ["a"]}')
        self.write(os.path.join(work, "inputs"), "a.txt", "ONE")
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(step_run.run("b", work, os.path.join(work, "stepb.log"), self.commands(work)["b"]), 0)
        self.assertFalse(os.path.exists(os.path.join(work, step_run.MARKER % "b")))
        self.assertEqual(self.why(work, "b"), step_run.resumed(work, "b"))
        self.assertFalse(os.path.exists(os.path.join(paths.bake_steps(), "release_b")))

    def failed_at_c(self):
        work = os.path.join(self.base, "failed")
        os.makedirs(os.path.join(work, "inputs"))
        commands = self.commands(work)
        with contextlib.redirect_stdout(io.StringIO()):
            for tag in "ab":
                self.assertEqual(step_run.run(tag, work, os.path.join(work, "step%s.log" % tag), commands[tag]), 0)
        self.write(work, release_resume.FAILED, '{"tag": "c", "done": ["a", "b"]}')
        return work, commands

    def resume(self, work, commands):
        ran = []
        with contextlib.redirect_stdout(io.StringIO()):
            for tag in "abc":
                marker = os.path.join(work, step_run.MARKER % tag)
                if os.path.exists(marker):
                    os.remove(marker)
                self.assertEqual(step_run.run(tag, work, os.path.join(work, "step%s.log" % tag), commands[tag]), 0)
                if not os.path.exists(marker):
                    ran.append(tag)
        return ran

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

    def test_a_resume_runs_again_only_the_step_that_failed(self):
        work, commands = self.failed_at_c()
        self.assertEqual(self.resume(work, commands), ["c"])
        self.assertEqual((self.text(work, "a.txt"), self.text(work, "b.txt"), self.text(work, "c.txt")), ("ONE", "ONE!", "twoone"))

    def test_a_finished_step_whose_output_changed_in_the_failed_folder_runs_again(self):
        work, commands = self.failed_at_c()
        self.write(os.path.join(work, "inputs"), "b.txt", "left over")
        self.assertEqual(self.resume(work, commands), ["b", "c"])

    def test_a_finished_step_runs_again_when_a_step_before_it_changed_a_file_it_reads_in_the_folder(self):
        recipe.RELEASE_STEPS["b"] = recipe.Code(python=(self.modules["b"],))
        work, commands = self.failed_at_c()
        self.edit("a", "text.upper()", "text.upper() + '?'")
        self.assertEqual(self.resume(work, commands), ["a", "b", "c"])
        self.assertEqual(self.text(work, "b.txt"), "ONE?!")

    def test_a_finished_step_whose_input_changed_since_runs_again(self):
        work, commands = self.failed_at_c()
        self.write(self.data, "d.txt", "uno")
        self.assertEqual(self.resume(work, commands), ["a", "b", "c"])

    def test_a_resume_checks_the_steps_before_it_by_their_records(self):
        _, _, work = self.release()
        map_file = os.path.join(self.base, "map.xml")
        self.write(self.base, "map.xml", "<map/>")
        failed = {"tag": "c", "done": ["a", "b"], "left_out": [], "code": release_resume.code_sums(), "code_error": "",
                  "inputs": release_resume.input_sums(map_file), "records": release_resume.step_records(["a", "b"])}
        self.write(work, release_resume.FAILED, json.dumps(failed))
        self.assertEqual(release_resume.check(work, "c", map_file, []), ("c", None))
        self.write(self.data, "d.txt", "uno")
        start, why = release_resume.check(work, "c", map_file, [])
        self.assertEqual(start, "a", why)

    def test_a_kept_copy_replaces_the_step_s_last_one(self):
        self.release()
        self.write(self.data, "e.txt", "three")
        self.release()
        self.assertEqual(sorted(os.listdir(paths.bake_steps())), ["release_a", "release_b", "release_c"])
        self.assertFalse([name for name in os.listdir(os.path.join(paths.bake_steps())) if name.endswith(".new")])


if __name__ == "__main__":
    unittest.main()
