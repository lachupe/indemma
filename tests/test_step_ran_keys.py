"""A release step's freshness counts only the code it ran (ADR 0355, bake/step_folders.py ran_moved()): fixture steps run through
bake/shared/step_record.py as the release runs them; an edit of a file the step never ran keeps it done, an edit of code it ran, of a value
that code read or of a data file it read makes it run, and NEEDS BAKE (bake/needs.py) names exactly the steps that would run."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import needs, recipe, step_folders  # noqa: E402
from bake.shared import code_ran, manifest  # noqa: E402
from tests import scratch_tree  # noqa: E402

ENTRY = """\
import os
import subprocess
import sys
from {pkg} import helpers, idle, tables, guard, put
from {pkg}.tables import LIMIT


def typed(x: int) -> None:
    return None


def main(out):
    if typed.__annotations__["x"] is not int:
        raise SystemExit("the entry inherited the launcher's future flags")
    value = helpers.used() + LIMIT + late_vals.SCALE
    pid = os.fork()
    if pid == 0:
        from {pkg} import worker
        from bake.shared import code_ran
        worker.work()
        code_ran.settle()
        os._exit(0)
    os.waitpid(pid, 0)
    from {pkg} import memo
    value += memo.filled(1) + memo.filled(1)
    from bake.shared import step_record
    subprocess.run(step_record.command("{pkg}.child"), check=True)
    answer = os.path.join(os.path.dirname(os.path.dirname(out)), "tmp", "answer.txt")
    subprocess.run(step_record.asked("{pkg}.question", answer, "3"), check=True)
    with open(answer) as handle:
        value += int(handle.read())
    if os.environ.get("ASK_THEN_PUT"):
        put.put(2)
    if len(sys.argv) > 2:
        with open(sys.argv[2]) as handle:
            value += len(handle.read())
    with open(out, "w") as handle:
        handle.write("%d\\n" % value)


if __name__ == "__main__":
    from {pkg} import late_vals
    main(sys.argv[1] + guard.SUFFIX)
"""
QUESTION = """\
import sys
from . import asked_more, put


def answer(x):
    return x + asked_more.more() + put.seen()


if __name__ == "__main__":
    with open(sys.argv[1], "w") as handle:
        handle.write("%d" % answer(int(sys.argv[2])))
"""
PUT = """\
import os
from bake.shared import paths, store


def seen():
    if not os.environ.get("ASK_THEN_PUT"):
        return 0
    held = store.Store(paths.bake_store())
    try:
        return len(dict(held.reader().all("thing")))
    finally:
        held.close()


def put(value):
    held = store.Store(paths.bake_store())
    try:
        with held.tx() as tx:
            tx.put("thing", "one", {"value": value}, by="fixture")
    finally:
        held.close()
"""
FILES = {
    "__init__.py": "",
    "helpers.py": "def used():\n    return 1\n\n\ndef unused():\n    return 2\n",
    "idle.py": "def never():\n    return 3\n",
    "tables.py": "LIMIT = 4\n",
    "guard.py": "SUFFIX = ''\n",
    "late_vals.py": "SCALE = 1\n",
    "worker.py": "def work():\n    return 5\n",
    "fill.py": "def fill(x):\n    return x + 6\n",
    "memo.py": "from bake.shared import code_ran\nfrom . import fill\n\n\n@code_ran.memo()\ndef filled(x):\n    return fill.fill(x)\n",
    "put.py": PUT,
    "question.py": QUESTION,
    "asked_more.py": "def more():\n    return 9\n",
    "child.py": "def run():\n    return 7\n\n\nif __name__ == '__main__':\n    run()\n",
}


class RanKeys(unittest.TestCase):
    asks = staticmethod(needs.asks_for_bake)

    def asks_for_bake(self, name):
        return name.startswith(self.name("")) or self.asks(name)

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.work = os.path.join(self.tmp, "work")
        self.project = os.path.join(self.tmp, "checkout")
        os.makedirs(self.work)
        os.makedirs(os.path.join(self.project, "data", "world"))
        self.fixture = scratch_tree.folder("ran_keys_")
        self.addCleanup(shutil.rmtree, self.fixture, True)
        self.pkg = os.path.basename(self.fixture)
        for name, text in FILES.items():
            self.write(name, text)
        self.write("entry.py", ENTRY.format(pkg=self.pkg))
        self.data = os.path.join(self.project, "data", "extra.json")
        with open(self.data, "w") as handle:
            handle.write("{}\n")
        self.steps = {
            "a": recipe.Code(entry=self.pkg + ".entry", writes=("one.txt",)),
            "b": recipe.Code(entry=self.pkg + ".entry", writes=("one.txt",)),
            "m": recipe.Code(reads=(("done", "*"),), writes=("manifest.json",)),
        }
        env = scratch_tree.child_env({k: v for k, v in os.environ.items() if k not in ("BAKE_LOCK_HELD", "MUME_STEP_PARENT")})
        env["PYTHONPATH"] = os.pathsep.join([env["PYTHONPATH"], ROOT])
        env.update({"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"), "BAKE_LOCK": os.path.join(self.tmp, "bake.lock"),
                    "MUME_CACHE": os.path.join(self.tmp, "cache")})
        patches = [mock.patch.dict(os.environ, env, clear=True),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(needs, "asks_for_bake", self.asks_for_bake),
                   mock.patch.object(manifest, "PROJECT", self.project),
                   mock.patch.object(manifest, "godot_engine", return_value="engine 1"),
                   mock.patch.object(step_folders, "WORLD", os.path.join(self.project, "data", "world")),
                   mock.patch.object(step_folders, "ASSETS", os.path.join(self.project, "assets"))]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(lambda: subprocess.run(["chmod", "-R", "u+w", self.tmp], check=False))

    def write(self, name, text):
        with open(os.path.join(self.fixture, name), "w") as handle:
            handle.write(textwrap.dedent(text))

    def edit(self, name, old, new):
        with open(os.path.join(self.fixture, name)) as handle:
            text = handle.read()
        self.assertIn(old, text)
        self.write(name, text.replace(old, new))

    def command(self, tag, *more):
        return [sys.executable, "-m", self.pkg + ".entry", os.path.join(self.work, tag, "out", "one.txt")] + list(more)

    def run_step(self, tag="a", *more):
        status = step_folders.run(tag, self.work, self.command(tag, *more))
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            log = handle.read()
        self.assertEqual(status, 0, log)
        self.assertEqual(step_folders.why_not(self.work, tag, self.command(tag, *more)), "")

    def why(self, tag="a", *more):
        return step_folders.why_not(self.work, tag, self.command(tag, *more))

    def name(self, file):
        return "%s/%s" % (os.path.relpath(self.fixture, ROOT).replace(os.sep, "/"), file)

    def test_an_edit_of_a_file_the_step_imported_and_never_ran_keeps_it_done(self):
        self.run_step()
        self.edit("idle.py", "return 3", "return 33")
        self.assertEqual(self.why(), "")

    def test_an_edit_of_a_file_it_ran_runs_it_and_names_the_file(self):
        self.run_step()
        self.edit("helpers.py", "return 2", "return 22")
        self.assertIn(self.name("helpers.py"), self.why(), "Phase A is per file: an edit of a function that did not run in a file that ran counts")

    def test_an_edit_of_a_value_a_ran_function_reads_runs_it(self):
        self.run_step()
        self.edit("tables.py", "LIMIT = 4", "LIMIT = 44")
        self.assertIn(self.name("tables.py"), self.why())

    def test_an_edit_of_a_value_the_entrys_main_guard_reads_runs_it(self):
        self.run_step()
        self.edit("guard.py", "SUFFIX = ''", "SUFFIX = '' + ''")
        self.assertIn(self.name("guard.py"), self.why())

    def test_a_value_a_ran_function_reads_through_an_import_the_main_guard_made_runs_it(self):
        self.run_step()
        self.edit("late_vals.py", "SCALE = 1", "SCALE = 12")
        self.assertIn(self.name("late_vals.py"), self.why())

    def test_a_forked_workers_function_counts(self):
        self.run_step()
        self.edit("worker.py", "return 5", "return 55")
        self.assertIn(self.name("worker.py"), self.why())

    def test_code_run_only_in_a_memo_fill_counts(self):
        self.run_step()
        self.edit("fill.py", "return x + 6", "return x + 66")
        self.assertIn(self.name("fill.py"), self.why())

    def test_a_child_started_through_the_launcher_counts(self):
        self.run_step()
        self.edit("child.py", "return 7", "return 77")
        self.assertIn(self.name("child.py"), self.why())

    def test_another_interpreter_runs_the_step(self):
        self.run_step()
        with mock.patch.object(code_ran, "interpreter", return_value="another python"):
            self.assertIn(code_ran.INTERPRETER, self.why())

    def test_an_undeclared_data_read_that_changes_runs_it(self):
        self.run_step("a", self.data)
        with open(self.data, "w") as handle:
            handle.write('{"moved": 1}\n')
        self.assertIn("data/extra.json", self.why("a", self.data))

    def test_a_changed_declared_data_file_still_runs_it(self):
        self.steps["a"] = self.steps["a"]._replace(data=(self.data,))
        self.run_step()
        with open(self.data, "w") as handle:
            handle.write('{"moved": 2}\n')
        self.assertIn("its sources changed", self.why())

    def test_a_godot_script_edit_runs_a_godot_step(self):
        self.write("fixture.gd", "extends Node\nfunc run():\n\treturn 1\n")
        self.steps["a"] = self.steps["a"]._replace(godot=(self.name("fixture.gd"),))
        self.run_step()
        self.write("fixture.gd", "extends Node\nfunc run():\n\treturn 22\n")
        self.assertIn(self.name("fixture.gd"), self.why())

    def test_a_done_json_of_the_old_format_runs_the_step(self):
        self.run_step()
        path = os.path.join(self.work, "a", step_folders.DONE)
        os.chmod(os.path.dirname(path), 0o755)
        with open(path) as handle:
            done = json.load(handle)
        del done["format"]
        with open(path, "w") as handle:
            json.dump(done, handle)
        self.assertIn("format", self.why())

    def test_needs_names_exactly_the_steps_their_done_json_would_run(self):
        self.run_step("a")
        self.run_step("b", self.data)
        step_folders.prepare(self.work, "m", ["true"])
        old = {"code": step_folders.ran_records(os.path.join(self.work, "m", "in", step_folders.DONE_LINKS))}
        self.assertEqual(sorted(old["code"]), ["a", "b"])
        self.assertEqual(needs.code_differences(old), [])
        for edit, expected in ((("idle.py", "return 3", "return 33"), []), (("helpers.py", "return 2", "return 22"), ["a", "b"])):
            self.edit(*edit)
            rerun = [tag for tag in ("a", "b") if self.why(tag, *((self.data,) if tag == "b" else ()))]
            self.assertEqual(rerun, expected)
            self.assertEqual([tag for tag, _why in needs.code_differences(old)], rerun)
        self.edit("helpers.py", "return 22", "return 2")
        with open(self.data, "w") as handle:
            handle.write('{"moved": 3}\n')
        self.assertEqual([tag for tag, _why in needs.code_differences(old)], ["b"])
        self.assertEqual(self.why("a"), "")
        self.assertIn("data/extra.json", self.why("b", self.data))

    def test_the_manifest_refuses_a_missing_or_partial_set_of_records(self):
        self.run_step("a")
        with self.assertRaises(step_folders.Broke):
            step_folders.ran_records(os.path.join(self.work, "m", "in", step_folders.DONE_LINKS))
        folder = os.path.join(self.tmp, "partial")
        os.makedirs(folder)
        shutil.copy(os.path.join(self.work, "a", step_folders.DONE), os.path.join(folder, "a.json"))
        with self.assertRaises(step_folders.Broke) as caught:
            step_folders.ran_records(folder)
        self.assertIn("not of a b", str(caught.exception))

    def test_the_manifest_step_runs_again_when_a_step_it_records_ran_other_code(self):
        self.run_step("a")
        self.run_step("b")
        step_folders.prepare(self.work, "m", ["true"])
        with open(os.path.join(self.work, "m", "out", "manifest.json"), "w") as handle:
            handle.write("{}\n")
        step_folders.check(self.work, "m")
        self.assertEqual(step_folders.why_not(self.work, "m"), "")
        self.edit("helpers.py", "return 2", "return 22")
        self.run_step("a")
        self.assertIn("a step it reads ran again: done:a", step_folders.why_not(self.work, "m"))

    def ran(self, *more):
        """run() again: whether the step ran, by its output's mtime; its done.json must hold either way."""
        out = os.path.join(self.work, "a", "out", "one.txt")
        before = os.stat(out).st_mtime_ns
        self.run_step("a", *more)
        return os.stat(out).st_mtime_ns != before

    def held(self):
        with open(os.path.join(self.work, "a", step_folders.DONE)) as handle:
            return json.load(handle)

    def test_a_questions_code_stands_apart_from_the_steps(self):
        self.run_step()
        held = self.held()
        [row] = held["asked"]
        self.assertEqual((row["entry"], row["args"]), (self.pkg + ".question", ["3"]))
        self.assertIn(self.name("asked_more.py"), row["code"])
        self.assertNotIn(self.name("asked_more.py"), held["code"])
        self.assertIn(self.name("child.py"), held["code"])
        self.assertEqual(step_folders.ran_of(held)["asked"], held["asked"])

    def test_a_question_that_gives_the_same_answer_keeps_the_step_done(self):
        self.run_step()
        first = self.held()
        self.edit("asked_more.py", "return 9", "return 4 + 5")
        self.assertIn(self.name("asked_more.py"), self.why())
        self.assertEqual([names for _what, names in step_folders.moved_parts("a", first)], [[self.name("asked_more.py")]], "needs.py and the manifest see it")
        self.assertFalse(self.ran())
        second = self.held()
        self.assertNotEqual(first["asked"][0]["code"], second["asked"][0]["code"])
        self.assertEqual(dict(first, asked=0), dict(second, asked=0))
        self.assertFalse(os.path.exists(os.path.join(self.work, "a", "tmp")))
        self.assertNotEqual(step_folders._ran_sum(first), step_folders._ran_sum(second), "the manifest step records the new code")

    def test_a_question_that_gives_another_answer_runs_the_step(self):
        self.run_step()
        self.edit("asked_more.py", "return 9", "return 10")
        self.assertTrue(self.ran())

    def test_a_question_that_reads_a_new_file_runs_the_step(self):
        self.run_step()
        self.edit("asked_more.py", "return 9", "return 9 + 0 * len(open(%r).read())" % self.data)
        self.assertTrue(self.ran())
        self.edit("asked_more.py", "return 9 + 0", "return 9 - 0")
        self.assertFalse(self.ran(), "the file is watched now")

    def test_a_question_that_reads_the_steps_own_output_runs_the_step(self):
        self.run_step()
        out = os.path.join(self.work, "a", "out")
        self.edit("asked_more.py", "return 9", "return 9 + 0 * len(__import__('os').listdir(%r))" % out)
        self.assertTrue(self.ran())

    def test_a_question_that_fails_runs_the_step(self):
        self.run_step()
        self.edit("asked_more.py", "return 9", "raise SystemExit(3)")
        with self.assertRaises(AssertionError):
            self.ran()
        self.edit("asked_more.py", "raise SystemExit(3)", "return 9")
        self.run_step()

    def test_a_question_over_a_kind_the_step_writes_afterwards_is_an_ordinary_child(self):
        self.steps["a"] = self.steps["a"]._replace(writes=("one.txt", "thing"))
        with mock.patch.dict(os.environ, {"ASK_THEN_PUT": "1"}), mock.patch.object(step_folders, "kind_writes", lambda tag: ("thing",) if tag == "a" else ()), \
                mock.patch.object(step_folders, "file_writes", return_value=("one.txt",)):
            self.run_step()
            self.assertNotIn("asked", self.held(), "the step wrote the kind after it asked: the question cannot be asked again over the same store")
            self.assertIn(self.name("asked_more.py"), self.held()["code"])

    def test_the_steps_own_code_moving_with_the_questions_runs_the_step(self):
        self.run_step()
        self.edit("asked_more.py", "return 9", "return 4 + 5")
        self.edit("helpers.py", "return 2", "return 22")
        self.assertIn(self.name("helpers.py"), self.why())
        self.assertTrue(self.ran())


class AskedArgs(unittest.TestCase):
    def test_the_record_of_a_question_spells_neither_the_checkout_nor_the_work_folder(self):
        work = tempfile.gettempdir()
        args = [os.path.join(manifest.PROJECT, "data", "map"), os.path.join(work, "in")]
        kept = step_folders._asked_args(args, work)
        self.assertEqual(kept, [os.path.join("<project>", "data", "map"), os.path.join("<work>", "in")])
        self.assertEqual(step_folders._placed_args(kept, work), args)


if __name__ == "__main__":
    unittest.main()
