"""The rehearsal bake (FEAT.708, tools/rehearsal.py): no step of the recipe is forgotten, a planted fault stops its step and is named, a difference
that no table names is told apart from a failure, and a run neither meets nor touches what lies beside its own folder."""
# preflight: change-only
import contextlib
import io
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.shared import manifest, paths  # noqa: E402
from tools import rehearsal, rehearsal_world  # noqa: E402

PLANTED = {
    "a missing field": ("1m", "bake/inputs/area_masks.py", 'out["border"] =', 'out["borders"] =', "KeyError: 'border'"),
    "a NameError": ("1r", "bake/land/relief.py", 'area = data.get("area")', 'area = dat.get("area")', "NameError"),
    "a changed call": ("2", "bake/facts/transform_facts.py", "T.reading_facts(*inputs, T.EVERYWHERE)", "T.reading_facts(*inputs)", "TypeError"),
    "a step that hangs": ("1m", "bake/inputs/area_masks.py", 'out["border"] =', '__import__("time").sleep(600); out["border"] =', "it ran over 15 s"),
}


class Tables(unittest.TestCase):
    def test_what_is_left_out_is_a_step_and_has_a_reason(self):
        self.assertEqual(set(rehearsal.LEFT_OUT) - set(recipe.RELEASE_STEPS), set(), "LEFT_OUT names a step the recipe has not")
        self.assertEqual([tag for tag, why in rehearsal.LEFT_OUT.items() if not why.strip()], [])

    def test_a_step_that_may_make_nothing_is_rehearsed_and_has_a_reason(self):
        self.assertLessEqual(set(rehearsal.MAKES_NOTHING), set(rehearsal.steps()))
        self.assertEqual([tag for tag, why in rehearsal.MAKES_NOTHING.items() if not why.strip()], [])

    def test_a_step_that_runs_godot_is_left_out(self):
        commands = step_folders.release_commands("/nowhere/work", "/nowhere/map")
        godot = [tag for tag in recipe.RELEASE_STEPS if tag not in step_folders.OUTSIDE and step_folders.uses_godot(step_folders._code(tag), commands[tag])]
        self.assertIn("8f", godot)
        self.assertEqual([tag for tag in godot if tag not in rehearsal.LEFT_OUT], [])

    def test_a_known_difference_names_a_rehearsed_step_and_a_compared_run(self):
        for row in rehearsal.KNOWN:
            self.assertIn(row.tag, rehearsal.steps())
            self.assertLessEqual(set(row.runs), {"again", "edited"})
            self.assertTrue(row.names and row.why.strip())
            self.assertRegex(row.ticket, r"^(FIX|FEAT)\.\d+$")

    def test_no_switch_of_the_callers_shell_reaches_a_step(self):
        switches = {*manifest.KNOBS, "GIT_DIR", "GIT_WORK_TREE", "RING_DEBUG", "SIDE_CLOSURE_LIST", "OMP_NUM_THREADS", "PYTHONPATH"}
        with mock.patch.dict(os.environ, {name: "the caller's" for name in switches}):
            held = rehearsal.environment("folder", 1)
        self.assertEqual([name for name, value in held.items() if value == "the caller's"], [])
        self.assertIn("PATH", held)

    def test_one_run_has_another_number_of_workers_than_the_one_it_is_compared_with(self):
        self.assertNotEqual(rehearsal.RUNS["cold"].workers, rehearsal.RUNS["edited"].workers)

    def test_a_system_that_refuses_bwrap_does_not_run(self):
        with tempfile.TemporaryDirectory() as folder:
            stub = os.path.join(folder, "bwrap")
            for body, said in (("echo 'no permissions to create a new namespace' >&2; exit 1", "no permissions"), (None, "not on PATH")):
                if body:
                    with open(stub, "w", encoding="utf-8") as handle:
                        handle.write("#!/bin/sh\n%s\n" % body)
                    os.chmod(stub, 0o755)
                else:
                    os.remove(stub)
                out = io.StringIO()
                with mock.patch.dict(os.environ, {"PATH": folder}), mock.patch.object(signal, "signal"), contextlib.redirect_stdout(out):
                    self.assertEqual(rehearsal.main(["--out=" + os.path.join(folder, "out")]), rehearsal.NOT_RUN)
                self.assertIn("rehearsal: NOT RUN: ", out.getvalue())
                self.assertIn(said, out.getvalue())


ROW = {"tag": "2", "code": 0, "files": {"a": "1"}, "pieces": {"kind k": "1"}, "moved": ["kind k"], "cpu": 1.0, "mb": 1}
RAN = {"first": {}, "again": {"moved": []}, "edited": {}, "cold": {}}


def ran(folder, **more):
    """The rows of four runs of one step in `folder`: `more` {run: what its row has otherwise, None for no row}."""
    for name, said in RAN.items():
        if more.get(name, {}) is not None:
            rehearsal.note(folder, name, {**ROW, **said, **more.get(name, {})})


class OneStep(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(rehearsal_world.remove, self.root)
        patched = mock.patch.object(rehearsal, "steps", return_value=["2"])
        patched.start()
        self.addCleanup(patched.stop)


class Verdict(OneStep):
    def said(self, rows=(), **more):
        folder = tempfile.mkdtemp(dir=self.root)
        ran(folder, **more)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            outcome = rehearsal.verdict(folder, rows)
        return outcome, out.getvalue()

    def test_equal_runs_pass(self):
        self.assertEqual(self.said(), (rehearsal.PASSED, ""))

    def test_a_piece_moved_with_nothing_changed_differs(self):
        outcome, said = self.said(again={"moved": ["kind k"]})
        self.assertEqual(outcome, rehearsal.DIFFERS)
        self.assertIn("run `again`, step 2", said)

    def test_an_edited_run_unlike_the_cold_one_differs(self):
        for part in ({"files": {"a": "2"}}, {"pieces": {"kind k": "1", "kind stale": "1"}}):
            outcome, said = self.said(edited=part)
            self.assertEqual(outcome, rehearsal.DIFFERS)
            self.assertIn("run `edited`, step 2", said)

    def test_a_step_the_runner_would_run_again_differs(self):
        folder = tempfile.mkdtemp(dir=self.root)
        ran(folder)
        rehearsal.note(folder, "woken", {"tag": "2", "why": "its code moved"})
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(rehearsal.verdict(folder, ()), rehearsal.DIFFERS)

    def test_a_run_without_a_row_for_a_step_fails(self):
        for missing in ({"cold": None}, dict.fromkeys(RAN)):
            outcome, said = self.said(**missing)
            self.assertEqual(outcome, rehearsal.FAILED)
            self.assertIn("run `cold` did not get to: 2", said)

    def test_a_step_that_stopped_fails(self):
        outcome, said = self.said(cold={"code": 1})
        self.assertEqual(outcome, rehearsal.FAILED)
        self.assertIn("run `cold`, step 2 stopped", said)

    def test_a_step_that_makes_nothing_warns(self):
        nothing = {"files": {}, "pieces": {}, "moved": []}
        outcome, said = self.said(**dict.fromkeys(RAN, nothing))
        self.assertEqual(outcome, rehearsal.DIFFERS)
        self.assertIn("step 2 made no file and no piece", said)
        with mock.patch.object(rehearsal, "MAKES_NOTHING", {"2": "why"}):
            self.assertEqual(self.said(**dict.fromkeys(RAN, nothing))[0], rehearsal.PASSED)
            self.assertIn("take it out of MAKES_NOTHING", self.said()[1])

    def test_a_step_the_edit_does_not_reach_is_named(self):
        outcome, said = self.said(edited={"moved": []})
        self.assertEqual(outcome, rehearsal.PASSED)
        self.assertIn("not reached by the edit, so not tried by it: 2", said)

    def test_a_known_row_holds_its_own_names_only_and_is_reported_when_it_is_gone(self):
        row = rehearsal.Known(("edited",), "2", ("kind",), "FIX.1", "why")
        self.assertEqual(self.said((row,), edited={"pieces": {}})[0], rehearsal.PASSED)
        self.assertEqual(self.said((row,), edited={"pieces": {"kind k": "1", "kinds k": "1"}})[0], rehearsal.DIFFERS)
        self.assertIn("take it out of KNOWN (FIX.1)", self.said((row,))[1])


class Folder(OneStep):
    """tools/rehearsal.py run on made-up runs: what it leaves in --out, what it remembers."""

    def setUp(self):
        super().setUp()
        self.out, self.more, self.met = os.path.join(self.root, "out"), {}, []
        os.mkdir(self.out)
        for name, put in (("lay", lambda folder: os.mkdir(os.path.join(folder, rehearsal.NEW))), ("rehearse", self.rehearse), ("sums", lambda folder: "sum"),
                          ("passes", lambda: os.path.join(self.root, "passes")), ("refused", lambda: ""), ("KNOWN", ())):
            patched = mock.patch.object(rehearsal, name, put)
            patched.start()
            self.addCleanup(patched.stop)

    def rehearse(self, folder, _beside):
        self.met.append((folder, sorted(os.listdir(folder))))
        if isinstance(self.more, BaseException):
            raise self.more
        ran(folder, **self.more)

    def run_it(self, *more):
        out = io.StringIO()
        with mock.patch.object(signal, "signal"), contextlib.redirect_stdout(out):
            code = rehearsal.main(["--out=" + self.out, *more])
        return code, out.getvalue()

    def run_as(self, session, *more):
        with mock.patch.dict(os.environ, {"INDEMMA_SESSION_ID": session}):
            return self.run_it(*more)

    def left(self, name, side, **said):
        folder = os.path.join(self.out, name)
        os.makedirs(os.path.join(folder, side))
        with open(os.path.join(folder, side, "old"), "w", encoding="utf-8") as handle:
            handle.write("OLD CODE")
        os.chmod(os.path.join(folder, side), 0o500)
        if said:
            rehearsal.own(folder, **said)
        return folder

    def test_what_lies_beside_the_run_stays(self):
        with open(os.path.join(self.out, "store.sqlite"), "w", encoding="utf-8") as handle:
            handle.write("another's")
        others = [self.left("first", "store"), self.left(rehearsal.PREFIX + "of-nobody", "store")]
        for more in ({}, {"cold": {"code": 1}}):
            self.more = more
            self.run_it("--fresh")
            with open(os.path.join(self.out, "store.sqlite"), encoding="utf-8") as handle:
                self.assertEqual(handle.read(), "another's")
            self.assertEqual([os.path.isfile(os.path.join(folder, "store", "old")) for folder in others], [True, True])

    def test_a_left_over_side_is_not_used_and_a_dead_run_is_swept(self):
        dead = self.left(rehearsal.PREFIX + "dead", "first", pid=os.getpid(), start="another process")
        live = self.left(rehearsal.PREFIX + "live", "first", pid=os.getpid(), start=paths._start_time(os.getpid()))
        self.assertEqual(self.run_it()[0], rehearsal.PASSED)
        (folder, held), = self.met
        self.assertNotIn(folder, (dead, live, self.out))
        self.assertEqual(held, sorted([paths.OWNER_FILE, rehearsal.NEW]))
        self.assertEqual(os.listdir(self.out), [os.path.basename(live)])

    def test_a_failure_and_a_difference_keep_their_folder(self):
        for more, code in (({"cold": {"code": 1}}, rehearsal.FAILED), ({"again": {"moved": ["kind k"]}}, rehearsal.DIFFERS),
                           (rehearsal.Failed("run `first`, step 2 stopped"), rehearsal.FAILED), (KeyError("border"), rehearsal.FAILED)):
            self.more = more
            got, said = self.run_it()
            folder = self.met[-1][0]
            self.assertEqual(got, code)
            self.assertIn(os.path.basename(folder), os.listdir(self.out))
            self.assertIn("rehearsal: kept: " + folder, said)
        self.assertEqual(len(self.met), 4, "a rehearsal that did not pass was remembered as passed")
        self.assertEqual(len(os.listdir(self.out)), 4)

    def test_a_stopped_rehearsal_leaves_nothing(self):
        self.more = SystemExit(143)
        with self.assertRaises(SystemExit):
            self.run_it()
        self.assertEqual(os.listdir(self.out), [])

    def test_a_pass_is_remembered_by_its_sums(self):
        self.assertEqual(self.run_it()[0], rehearsal.PASSED)
        code, said = self.run_it()
        self.assertEqual((code, len(self.met)), (rehearsal.PASSED, 1))
        self.assertIn("passed before", said)
        self.assertEqual(os.listdir(self.out), [])
        self.assertEqual((self.run_it("--fresh")[0], len(self.met)), (rehearsal.PASSED, 2))
        with mock.patch.object(rehearsal, "sums", return_value="another sum"):
            self.assertEqual((self.run_it()[0], len(self.met)), (rehearsal.PASSED, 3))

    def test_only_a_kept_folder_is_looked_at_again(self):
        for what in (["verdict", self.out], ["one", self.out, "first", "2"]):
            code, said = self.run_it(*what)
            self.assertEqual(code, rehearsal.FAILED)
            self.assertIn("no folder a rehearsal kept", said)

    def test_two_sessions_keep_both_folders_after_a_red_run(self):
        cases = (({"cold": {"code": 1}}, ()), ({"again": {"moved": ["kind k"]}}, ()), ({}, ("--keep",)))
        for index, (more, flags) in enumerate(cases):
            self.out = os.path.join(self.root, "out-%d" % index)
            os.mkdir(self.out)
            shutil.rmtree(os.path.join(self.root, "passes"), ignore_errors=True)
            self.more = {"cold": {"code": 1}}
            self.assertEqual(self.run_as("session-a", "--fresh")[0], rehearsal.FAILED)
            first = self.met[-1][0]
            self.more = more
            expected = rehearsal.DIFFERS if "again" in more else rehearsal.FAILED if more else rehearsal.PASSED
            self.assertEqual(self.run_as("session-b", "--fresh", *flags)[0], expected)
            second = self.met[-1][0]
            self.assertEqual(sorted(os.listdir(self.out)), sorted([os.path.basename(first), os.path.basename(second)]))
            self.assertEqual(rehearsal.owner(second).get("maker"), "session-b")

    def test_the_same_makers_older_green_folder_goes_and_a_red_one_stays(self):
        self.more = {}
        self.run_as("session-a", "--fresh", "--keep")
        green = self.met[-1][0]
        self.more = {"cold": {"code": 1}}
        self.run_as("session-a", "--fresh")
        red = self.met[-1][0]
        self.run_as("session-a", "--fresh")
        newest = self.met[-1][0]
        self.assertFalse(os.path.exists(green))
        self.assertEqual(sorted(os.listdir(self.out)), sorted(os.path.basename(folder) for folder in (red, newest)))

    def kept_by(self, name, maker, **said):
        folder = self.left(rehearsal.PREFIX + name, "first", kept=True, **({"maker": maker} if maker else {}), **said)
        return folder

    def test_at_the_limit_what_has_no_maker_goes_first_then_ended_sessions_and_never_a_live_ones_red_run(self):
        self.more = {"cold": {"code": 1}}
        nobody = self.kept_by("1", "")
        ended = self.kept_by("2", "gone")
        alive = self.kept_by("3", "alive")
        with mock.patch.object(rehearsal, "kept_limit", return_value=3), mock.patch.object(rehearsal, "live_makers", return_value={"alive"}):
            code, said = self.run_as("session-a", "--fresh")
        mine = self.met[-1][0]
        self.assertEqual(code, rehearsal.FAILED)
        self.assertEqual(sorted(os.listdir(self.out)), sorted(os.path.basename(folder) for folder in (alive, mine, ended)))
        self.assertIn("rehearsal: removed: " + nobody, said)
        self.assertNotIn(ended + ",", said)

    def test_at_the_limit_an_ended_sessions_folder_goes_when_none_lacks_a_maker(self):
        self.more = {"cold": {"code": 1}}
        ended = self.kept_by("2", "gone")
        alive = self.kept_by("3", "alive")
        with mock.patch.object(rehearsal, "kept_limit", return_value=2), mock.patch.object(rehearsal, "live_makers", return_value={"alive"}):
            code, said = self.run_as("session-a", "--fresh")
        self.assertEqual(sorted(os.listdir(self.out)), sorted([os.path.basename(alive), os.path.basename(self.met[-1][0])]))
        self.assertIn("rehearsal: removed: " + ended, said)

    def test_without_the_board_a_folder_older_than_two_days_is_an_ended_sessions(self):
        self.more = {"cold": {"code": 1}}
        old = self.kept_by("2", "gone")
        os.utime(old, (0, 0))
        young = self.kept_by("3", "young")
        with mock.patch.object(rehearsal, "kept_limit", return_value=2), mock.patch.object(rehearsal, "live_makers", return_value=None):
            self.run_as("session-a", "--fresh")
        self.assertEqual(sorted(os.listdir(self.out)), sorted([os.path.basename(young), os.path.basename(self.met[-1][0])]))

    def test_when_nothing_may_give_way_the_rehearsal_is_refused_before_it_starts(self):
        first = self.kept_by("1", "alive")
        second = self.kept_by("2", "alive-too")
        with mock.patch.object(rehearsal, "kept_limit", return_value=2), mock.patch.object(rehearsal, "live_makers", return_value={"alive", "alive-too"}):
            code, said = self.run_as("session-a", "--fresh")
        self.assertEqual((code, self.met), (rehearsal.NOT_RUN, []))
        self.assertEqual(sorted(os.listdir(self.out)), sorted(os.path.basename(folder) for folder in (first, second)))
        for name in (first, second, "alive-too", "rm -r", "REHEARSAL_KEEPS=2"):
            self.assertIn(name, said)

    def test_the_session_is_the_one_the_status_store_names(self):
        with mock.patch.object(rehearsal, "maker", wraps=rehearsal.maker), mock.patch.object(rehearsal.status_tool("status_store"), "session", return_value={"session": "from-the-store"}), \
                mock.patch.dict(os.environ, {"INDEMMA_SESSION_NAME": "a name"}):
            self.assertEqual(rehearsal.maker(), "from-the-store")


class Models(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(rehearsal_world.remove, self.root)
        os.makedirs(os.path.join(self.root, "assets", "kit"))
        with open(os.path.join(self.root, "assets", "kit", "present.glb"), "wb") as handle:
            handle.write(b"x")
        world = os.path.join(self.root, "data", "world")
        os.makedirs(world)
        with open(os.path.join(world, "manifest.json"), "w", encoding="utf-8") as handle:
            handle.write('{"code": {"5": {"reads": [["f", "assets/kit/present.glb", "x"], ["s", "assets/kit/missing.glb", "x"], ["f", "data/table.json", "x"], ["s", "assets/kit/absent-when-baked.glb", "none"]]}, "8f": {"reads": []}}}')

    def test_missing_models_come_from_the_steps_read_records(self):
        self.assertEqual(rehearsal.missing_models(self.root), ["assets/kit/missing.glb"])

    def test_a_row_whose_sum_is_none_is_not_missing(self):
        self.assertNotIn("assets/kit/absent-when-baked.glb", rehearsal.missing_models(self.root))

    def test_a_checkout_without_a_model_is_not_run_before_the_first_step(self):
        out = os.path.join(self.root, "out")
        printed = io.StringIO()
        with mock.patch.object(rehearsal, "PROJECT", self.root), mock.patch.object(rehearsal, "bwrap_reason", return_value=""), mock.patch.object(signal, "signal"), contextlib.redirect_stdout(printed):
            code = rehearsal.main(["--out=" + out])
        self.assertEqual(code, rehearsal.NOT_RUN)
        self.assertIn("assets/kit/missing.glb", printed.getvalue())
        self.assertFalse(os.path.exists(out))

    def test_without_a_record_the_model_check_is_left_out(self):
        empty = tempfile.mkdtemp(dir=self.root)
        self.assertIsNone(rehearsal.recorded_models(empty))
        stderr = io.StringIO()
        with mock.patch.object(rehearsal, "PROJECT", empty), mock.patch.object(rehearsal, "bwrap_reason", return_value=""), contextlib.redirect_stderr(stderr):
            self.assertEqual(rehearsal.refused(), "")
        self.assertIn("no record of the steps' reads", stderr.getvalue())


class Sums(unittest.TestCase):
    def test_the_sums_follow_every_file_and_no_compiled_one(self):
        with tempfile.TemporaryDirectory() as side:
            os.makedirs(os.path.join(side, "bake", "__pycache__"))
            for rel in ("bake/step.py", "bake/__pycache__/step.pyc"):
                with open(os.path.join(side, rel), "w", encoding="utf-8") as handle:
                    handle.write("one")
            said = [rehearsal_world.summed(side)]
            for rel in ("bake/__pycache__/step.pyc", "bake/step.py"):
                with open(os.path.join(side, rel), "w", encoding="utf-8") as handle:
                    handle.write("two")
                said.append(rehearsal_world.summed(side))
        self.assertEqual(said[0], said[1])
        self.assertNotEqual(said[1], said[2])


@unittest.skipUnless(shutil.which("bwrap"), "no bwrap: the rehearsal does not run here")
class Planted(unittest.TestCase):
    def test_a_planted_fault_stops_its_step_and_names_it(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(rehearsal_world.remove, self.root)
        folder = rehearsal.new_folder(self.root)
        rehearsal.lay(folder)
        rehearsal.make(folder, "first")
        driver = os.path.join(folder, "first", "checkout", "tools", "rehearsal.py")
        with open(driver, encoding="utf-8") as handle:
            source = handle.read()
        with open(driver, "w", encoding="utf-8") as handle:
            handle.write(source.replace("STEP_LIMIT = %d" % rehearsal.STEP_LIMIT, "STEP_LIMIT = 15"))
        for fault, (tag, rel, held, planted, error) in PLANTED.items():
            with self.subTest(fault):
                path = os.path.join(folder, "first", "checkout", rel)
                with open(path, encoding="utf-8") as handle:
                    source = handle.read()
                self.assertIn(held, source, "%s: the line this test plants its fault in is gone" % rel)
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(source.replace(held, planted))
                child = rehearsal.driver(folder, "first", "1m", "2p", stdout=subprocess.PIPE)
                said = child.communicate()[0]
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(source)
                self.assertEqual(child.returncode, 1, said)
                self.assertIn("run `first`, step %s stopped" % tag, said)
                self.assertIn(error, said)
                self.assertNotIn("step 2p: exit", said)


if __name__ == "__main__":
    unittest.main()
