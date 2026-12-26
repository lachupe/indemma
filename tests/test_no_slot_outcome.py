# guards: run.sh tests/run_all.sh tests/shared_split.py tools/lib/log_guard.py tools/place_by_hand.py tools/preflight.sh tools/py_tests.sh tests/python_test_timeout.py tools/python_test_timeout.py tools/typing_warnings.py tests/test_step_folders_godot.py
"""No slot (exit 75) is neither pass nor failure outside the landing's own tools too (FIX.1459): run.sh's import, on its own and under
tests/run_all.sh, the preflight's place_by_hand probe and apply, and a Godot test's Python module. The slot tool is a stub; no Godot runs.

    python3 -m unittest tests.test_no_slot_outcome
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import place_by_hand  # noqa: E402
import typing_warnings  # noqa: E402

SLOT = '#!/usr/bin/env bash\nexit "${STUB_SLOT:-0}"\n'
MODULE = """# runs: godot
import unittest
from tools.python_test_timeout import NoSlot

class Example(unittest.TestCase):
    def test_slot(self):
        raise NoSlot("nothing proved")
"""
FAILING = MODULE + "\n    def test_red(self):\n        self.fail('a real failure')\n"
PASSING = "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        pass\n"
IMPORT_SLOT_REFUSED = """#!/usr/bin/env bash
[[ "$1" != --limit ]] || { echo 4; exit 0; }
[[ "$1" != --exclusive ]] || exit 75
exec "$@"
"""
ONE_TEST_THEN_A_NEW_CLASS = """#!/usr/bin/env bash
for argument in "$@"; do [[ "$argument" != --tests=* ]] || first="$(head -n 1 "${argument#--tests=}")"; done
printf 'Godot Engine v4\\n@@shared begin %s\\n@@shared end %s 0 1 0\\n' "$first" "$first"
echo 'class_name Later' > src/later.gd
"""


def copy(repo, *names):
    for name in names:
        (repo / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / name, repo / name)


def write(repo, name, text):
    path = repo / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    if name.endswith(".sh"):
        path.chmod(0o755)


class Scratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.repo = self.tmp / "repo"
        dropped = ("GIT_", "GODOT", "MUME", "INDEMMA", "NICE", "SCRATCH", "PYTHON_JOBS", "PY_TEST")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(dropped)}
        self.env.update(MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), TMPDIR=str(self.tmp), SCRATCH=str(self.tmp),
                        GIT_CEILING_DIRECTORIES=str(self.tmp))


class TypingWarnings(unittest.TestCase):
    def test_an_editor_without_a_slot_ends_75_and_a_broken_one_stays_an_error(self):
        for ended, code in ((75, 75), (1, "typing_warnings: the editor ended (exit 1) before its language server answered")):
            editor = mock.Mock(returncode=ended, **{"poll.return_value": ended})
            with self.assertRaises(SystemExit) as stopped, mock.patch("sys.stderr"):
                typing_warnings.Lsp(0, 5, editor)
            self.assertEqual(stopped.exception.code, code)


class RunShImport(Scratch):
    def setUp(self):
        super().setUp()
        copy(self.repo, "run.sh", "tools/machine.sh", "tools/lib/machine.sh", "tools/lib/tool_user.sh")
        write(self.repo, "map.conf", "MUME_MAP=/nowhere\n")
        write(self.repo, "src/a.gd", "class_name Missing\n")
        write(self.repo, "tools/stale_imports.py", "")
        write(self.repo, "tools/godot_slot.sh", SLOT)
        write(self.repo, "engine.sh", '#!/usr/bin/env bash\necho ran >> "$ENGINE_LOG"\n')
        self.env.update(GODOT_BIN=str(self.repo / "engine.sh"), ENGINE_LOG=str(self.tmp / "engine.log"), INDEMMA_MAP_CHECK="0")

    def run_sh(self, slot, script):
        return subprocess.run(["./run.sh", "--headless", "--script", script], cwd=self.repo, capture_output=True, text=True,
                              env={**self.env, "STUB_SLOT": str(slot)}, timeout=30)

    def test_an_import_without_a_slot_ends_75_for_a_test_and_for_a_tool_script_and_starts_no_engine(self):
        for script in ("tests/a_smoke.gd", "tools/place_by_hand_probe.gd"):
            done = self.run_sh(75, script)
            self.assertEqual(done.returncode, 75, script + done.stderr)
            self.assertIn("NO SLOT", done.stderr)
        self.assertFalse((self.tmp / "engine.log").exists())

    def test_a_test_whose_assets_import_got_no_slot_ends_75(self):
        write(self.repo, ".godot/global_script_class_cache.cfg", '"class": &"Missing"\n')
        write(self.repo, "tools/stale_imports.py", "raise SystemExit(1)\n")
        done = self.run_sh(75, "tests/a_smoke.gd")
        self.assertEqual(done.returncode, 75, done.stderr)
        self.assertFalse((self.tmp / "engine.log").exists())

    def test_a_failed_import_stays_red_for_a_test(self):
        for slot in (0, 1, 124):
            done = self.run_sh(slot, "tests/a_smoke.gd")
            self.assertEqual(done.returncode, 1, done.stderr)
            self.assertNotIn("NO SLOT", done.stderr)


class RunAll(Scratch):
    def setUp(self):
        super().setUp()
        copy(self.repo, "run.sh", "tests/run_all.sh", "tests/shared_split.py", "tools/lib/log_guard.py", "tools/machine.sh",
             "tools/lib/machine.sh", "tools/lib/tool_user.sh")
        write(self.repo, "map.conf", "MUME_MAP=/nowhere\n")
        write(self.repo, "project.godot", 'config/name="scratch"\n')
        write(self.repo, "src/a.gd", "class_name Missing\n")
        write(self.repo, "tools/stale_imports.py", "")
        write(self.repo, "tools/godot_slot.sh", IMPORT_SLOT_REFUSED)
        write(self.repo, "tests/tiers.txt", "alpha_smoke fast\nbeta_smoke fast\n")
        write(self.repo, "tests/leaks.txt", "")
        write(self.repo, "tests/alpha_smoke.gd", "extends SceneTree\n")
        write(self.repo, "tests/beta_smoke.gd", "extends SceneTree\n")
        self.engine('echo ran >> "$ENGINE_LOG"\n')
        self.env.update(GODOT_BIN=str(self.repo / "engine.sh"), ENGINE_LOG=str(self.tmp / "engine.log"), INDEMMA_MAP_CHECK="0",
                        XDG_DATA_HOME=str(self.tmp / "data"), SHARED_GROUPS="1")

    def engine(self, script):
        write(self.repo, "engine.sh", script if script.startswith("#!") else "#!/usr/bin/env bash\n" + script)

    def current_cache(self):
        write(self.repo, ".godot/global_script_class_cache.cfg", '"class": &"Missing"\n')

    def run_all(self, *names):
        done = subprocess.run(["tests/run_all.sh", "--no-cache", f"--out={self.tmp / 'out'}", *names], cwd=self.repo,
                              env=self.env, capture_output=True, text=True, timeout=60)
        results = (self.tmp / "out" / "results.txt").read_text().splitlines()
        return done, {words[0]: (words[1], "NOSLOT" in words) for words in map(str.split, results)}

    def test_a_test_whose_import_got_no_slot_is_not_run_alone_or_in_a_group(self):
        for names in (("alpha_smoke",), ("alpha_smoke", "beta_smoke")):
            done, results = self.run_all(*names)
            self.assertEqual(results, {name: ("75", True) for name in names}, done.stdout + done.stderr)
            self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
            self.assertNotIn("Failed:", done.stdout)
        self.assertFalse((self.tmp / "engine.log").exists())

    def test_a_group_keeps_the_result_of_a_test_that_ran_before_the_import_was_refused(self):
        self.current_cache()
        self.engine(ONE_TEST_THEN_A_NEW_CLASS)
        done, results = self.run_all("alpha_smoke", "beta_smoke")
        self.assertEqual(sorted(results.values()), [("0", False), ("75", True)], done.stdout + done.stderr)
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)

    def test_an_engine_that_ends_75_without_that_line_stays_red(self):
        self.current_cache()
        self.engine("exit 75\n")
        for names in (("alpha_smoke",), ("alpha_smoke", "beta_smoke")):
            done, results = self.run_all(*names)
            self.assertEqual(results, {name: ("75", False) for name in names}, done.stdout + done.stderr)
            self.assertEqual(done.returncode, 1, done.stdout + done.stderr)


class PlaceByHandApply(unittest.TestCase):
    def setUp(self):
        layer = Path(self.enterContext(tempfile.TemporaryDirectory())) / "layer.json"
        layer.write_text("{}")
        self.spec = layer.with_name("spec.json")
        self.spec.write_text("{}")
        self.enterContext(mock.patch.multiple(place_by_hand, LAYER=str(layer), restore_backup=mock.DEFAULT,
                                              end_trial=mock.DEFAULT))

    def test_no_slot_in_the_apply_of_a_spec_ends_75_and_names_no_failed_spec(self):
        with mock.patch.object(place_by_hand, "why_not_held", return_value="changed"), \
                mock.patch.object(place_by_hand, "apply", side_effect=SystemExit(75)), mock.patch("sys.stdout") as said, \
                self.assertRaises(SystemExit) as stop:
            place_by_hand.apply_files([str(self.spec)])
        self.assertEqual(stop.exception.code, 75)
        self.assertNotIn("FAILED", "".join(call.args[0] for call in said.write.call_args_list))

    def test_a_failed_spec_wins_over_a_later_one_without_a_slot(self):
        later = self.spec.with_name("later.json")
        later.write_text("{}")
        with mock.patch.object(place_by_hand, "why_not_held", return_value="changed"), \
                mock.patch.object(place_by_hand, "apply", side_effect=[SystemExit("a real fault"), SystemExit(75)]), \
                mock.patch("sys.stdout"), self.assertRaises(SystemExit) as stop:
            place_by_hand.apply_files([str(self.spec), str(later)])
        self.assertEqual(stop.exception.code, "a real fault")
        self.assertEqual(place_by_hand.end_trial.call_count, 2, "the layer is put back")

    def test_no_slot_while_judging_a_spec_ends_75(self):
        with mock.patch.multiple(place_by_hand, stated=lambda spec: set(), written_by=lambda spec: set(),
                                 placing_rooms=lambda spec: {"1"}), self.assertRaises(SystemExit) as stop:
            place_by_hand.why_not_held({}, "", mock.Mock(side_effect=SystemExit(75)))
        self.assertEqual(stop.exception.code, 75)


class PlaceByHandProbe(unittest.TestCase):
    def ask(self, code):
        done = subprocess.CompletedProcess([], code, "", "stub says why")
        with mock.patch.object(place_by_hand.subprocess, "run", return_value=done):
            with self.assertRaises(SystemExit) as stop, mock.patch("sys.stderr"):
                place_by_hand.probe(["1"])
            return stop.exception.code

    def test_no_slot_ends_75_and_a_failed_probe_does_not(self):
        self.assertEqual(self.ask(75), 75)
        self.assertIn("place_by_hand_probe failed: stub says why", self.ask(1))


class Preflight(Scratch):
    def setUp(self):
        super().setUp()
        copy(self.repo, "tools/py_tests.sh", "tools/preflight.sh", "tests/python_test_timeout.py", "tools/python_test_timeout.py", "tools/machine.sh",
             "tools/lib/machine.sh", "tools/status_store.py", "tools/status_harnesses.py", "tools/part_cache.py",
             "tools/test_cache.py")
        write(self.repo, "tools/preflight.py", "import sys\nif sys.argv[1] == 'modules':\n    print('test_tier.py')\n")
        write(self.repo, "tools/input_guards.py", "print('input guards: ok')\n")
        write(self.repo, "tools/place_by_hand.py", "import os, sys\nprint('stub probe')\nsys.exit(int(os.environ.get('PROBE', '1')))\n")
        write(self.repo, "tools/godot_slot.sh", '#!/bin/sh\nexec "$@"\n')
        write(self.repo, "bake/__init__.py", "")
        write(self.repo, "bake/needs.py", "")
        write(self.repo, "tests/test_tier.py", PASSING)
        write(self.repo, "one.json", "{}\n")

    def preflight(self, probe, *specs):
        return subprocess.run(["tools/preflight.sh", f"--out={self.tmp / 'pre'}", *specs], cwd=self.repo, capture_output=True,
                              text=True, env={**self.env, "PROBE": str(probe)}, timeout=60)

    def test_a_probe_without_a_slot_is_no_slot_and_a_failed_one_is_red(self):
        done = self.preflight(75, "one.json")
        self.assertEqual(done.returncode, 75, done.stdout)
        self.assertNotIn("FAILED", done.stdout)
        self.assertIn("NO SLOT", done.stdout.splitlines()[-1])
        done = self.preflight(1, "one.json")
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("did not finish", done.stdout)

    def test_a_python_run_that_names_no_module_without_a_slot_is_never_a_pass(self):
        write(self.repo, "tools/py_tests.sh", "#!/bin/sh\nmkdir -p \"$1\"\nexit 75\n")
        done = self.preflight(0)
        self.assertEqual(done.returncode, 75, done.stdout)
        self.assertNotIn("PASSED", done.stdout)

    def test_a_module_without_a_slot_is_no_slot_and_a_real_red_beside_it_wins(self):
        write(self.repo, "tests/test_tier.py", MODULE)
        done = self.preflight(0)
        self.assertEqual(done.returncode, 75, done.stdout)
        self.assertNotIn("modules passed", done.stdout)
        done = self.preflight(1, "one.json")
        self.assertEqual(done.returncode, 1, done.stdout)
        write(self.repo, "tests/test_tier.py", FAILING)
        done = self.preflight(0)
        self.assertEqual(done.returncode, 1, done.stdout)


class PythonRunner(Scratch):
    def setUp(self):
        super().setUp()
        copy(self.repo, "tools/py_tests.sh", "tests/python_test_timeout.py", "tools/python_test_timeout.py", "tools/machine.sh", "tools/lib/machine.sh",
             "tools/status_store.py", "tools/status_harnesses.py")

    def run_module(self, text):
        write(self.repo, "tests/test_example.py", text)
        done = subprocess.run(["tools/py_tests.sh", str(self.tmp / "out"), "test_example.py"], cwd=self.repo, env=self.env,
                              capture_output=True, text=True, timeout=30)

        def read(name):
            path = self.tmp / "out" / name
            return path.read_text().split() if path.exists() else []
        return done.returncode, read("noslot.txt"), read("failed.txt"), read("test_example.py.log")

    def test_no_slot_is_75_and_neither_passed_nor_failed(self):
        code, noslot, failed, log = self.run_module(MODULE)
        self.assertEqual((code, noslot, failed), (75, ["test_example.py"], []), log)

    def test_a_failure_beside_it_and_an_ordinary_skip_keep_their_outcome(self):
        self.assertEqual(self.run_module(FAILING)[:3], (1, [], ["test_example.py"]))
        skipping = MODULE.replace('raise NoSlot("nothing proved")', "self.skipTest('no map')")
        self.assertEqual(self.run_module(skipping)[:3], (0, [], []))


class ColdGodotTest(unittest.TestCase):
    def outcome(self, code):
        import tests.test_step_folders_godot as module

        class Case(module.ColdGodotUnderBwrap):
            __unittest_skip__ = False

        case = Case("test_real_cold_godot_import_and_class_name_run_passes_through_godot_slot")
        result = unittest.TestResult()
        with mock.patch.object(module.step_folders, "run", return_value=code), mock.patch.object(case, "log", return_value=""), \
                mock.patch.object(module.step_folders.paths, "machine", return_value=sys.executable):
            case.run(result)
        return result

    def test_no_slot_is_said_and_any_other_exit_is_red(self):
        result = self.outcome(75)
        self.assertEqual((result.failures, result.errors), ([], []))
        self.assertIn("NO SLOT", result.skipped[0][1])
        self.assertEqual(len(self.outcome(1).failures), 1)


if __name__ == "__main__":
    unittest.main()
