# guards: tests/test_support.gd tests/run_all.sh tests/shared_split.py tools/test_cache.py tools/py_tests.sh tools/part_cache.py tools/gate_results.py tools/gate_json.py tools/verify_tickets.py tests/python_test_timeout.py tools/python_test_timeout.py
# preflight: change-only
import json
import os
import sys
from unittest import mock

from tests import part_cache_support
from tests.quick_gate_support import ENGINE, Scratch, test_cache
from tools import gate_results, verify_tickets


class Outcomes(Scratch):
    def test_isolated_and_shared_skips_run_again_but_their_passes_are_held(self):
        names = ("alpha_smoke", "beta_smoke", "gamma_smoke")
        engine = self.tmp / "engine.sh"
        for name in ("alpha_smoke", "gamma_smoke"):
            (self.repo / f"tests/{name}.gd").write_text("# log: test_support: SKIPPED missing\n")
        engine.write_text("""#!/bin/bash
if [[ -f "$ENGINE_LOG.available" ]]; then
    exec > >(sed '/^test_support: SKIPPED /d')
fi
""" + ENGINE)
        done, rows = self.run_all(*names)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), list(names))
        self.assertIn("SKIPPED", rows["alpha_smoke"])
        self.assertIn("SKIPPED", rows["gamma_smoke"])
        self.assertNotIn("SKIPPED", rows["beta_smoke"])
        out = self.tmp / "out-0"
        self.assertTrue(list(out.glob("shared-*.txt.*.log")))
        self.assertEqual(gate_results.parse((out / "results.txt").read_text()), {"beta_smoke": 0})
        summary = json.loads((out / "summary.json").read_text())
        self.assertEqual((summary["passed"], summary["failed"]), (1, []))
        self.assertEqual(sorted(summary["skipped"]), ["alpha_smoke", "gamma_smoke"])
        self.engine_log.with_suffix(".log.available").touch()
        done, rows = self.run_all(*names)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "gamma_smoke"])
        self.assertIn("CACHED", rows["beta_smoke"])
        self.assertTrue(all("CACHED" in row for row in self.run_all(*names)[1].values()))
        self.assertEqual(self.engine_ran(), [])

    def test_failure_after_a_skip_is_still_red(self):
        for name in ("alpha_smoke", "gamma_smoke"):
            (self.repo / f"tests/{name}.gd").write_text("# log: test_support: SKIPPED missing\n# FAIL\n")
        done, rows = self.run_all("alpha_smoke", "beta_smoke", "gamma_smoke")
        self.assertEqual(done.returncode, 1)
        for name in ("alpha_smoke", "gamma_smoke"):
            self.assertTrue(rows[name].startswith("1 "))
            self.assertNotIn("SKIPPED", rows[name])

    def test_previous_cache_generation_is_not_a_pass(self):
        keys = test_cache.Keys(self.repo)
        entries = [("f", "tests/alpha_smoke.gd")]
        with mock.patch.object(test_cache, "KEY_VERSION", "2"):
            coarse, fine = keys.coarse("alpha_smoke"), keys.fine_key("alpha_smoke", entries)
        self.assertNotEqual(keys.coarse("alpha_smoke"), coarse)
        self.assertNotEqual(keys.fine_key("alpha_smoke", entries), fine)


class NativeInputs(Scratch):
    def test_traced_and_coarse_results_depend_on_the_actual_build(self):
        part_cache_support.install(self.tmp / "bin")
        self.env["TEST_RECORD"] = "1"
        (self.repo / ".gitignore").write_text("native/bin/\n.godot/\n__pycache__/\n")
        binary = self.repo / "native/bin/libband_body.so"
        source = self.repo / "native/band_body/body.cpp"
        service = self.repo / "services/worker/src/index.js"
        build = binary.with_suffix(".so.key")
        for path in (binary, source, service, build):
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("first")
        self.commit("native inputs")
        self.assertFalse(self.git("ls-files", "native/bin"))
        self.assert_retested()
        self.assert_held("fine")
        self.assert_held("coarse")
        for setting in ("INDEMMA_NATIVE_BANDS", "INDEMMA_PLAN_WORKERS"):
            self.env[setting] = "1" if self.env.get(setting) != "1" else "0"
            self.assert_retested()
        stamp = binary.stat().st_mtime_ns
        binary.write_text("other")
        os.utime(binary, ns=(stamp, stamp))
        self.assert_retested()
        for path in (build, source, service):
            path.write_text("other")
            self.assert_retested()
        binary.unlink()
        self.assert_retested()

    def assert_retested(self):
        done, rows = self.run_all("alpha_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("CACHED", rows["alpha_smoke"])
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])

    def assert_held(self, kind):
        out = self.tmp / f"cached-{kind}"
        flags = ["--coarse"] if kind == "coarse" else []
        done = self.run_in("tests/run_all.sh", f"--out={out}", *flags, "alpha_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual((out / "cache-hits.txt").read_text().split()[-1], kind)
        self.assertEqual(self.engine_ran(), [])


class PythonInputs(Scratch):
    def setUp(self):
        super().setUp()
        self.env["PY_TEST_REUSE"] = "1"
        self.script = self.repo / "tests/test_fine.py"
        self.helper = self.repo / "tests/local_input.py"
        self.bake = self.repo / "data/world/ground.bin"
        self.bake.parent.mkdir()
        self.map_path = self.tmp / "map.xml"
        (self.repo / ".gitignore").write_text("data/world/\n.godot/\n__pycache__/\n")
        (self.repo / "tools/preflight.py").write_text("print('test_fine.py')\n")
        self.script.write_text(f"""# reads: tests/local_input.py data/world/ground.bin {self.map_path}
import os, unittest
from pathlib import Path
import local_input

class TestInputs(unittest.TestCase):
    def test_reads(self):
        self.assertTrue(local_input.valid)
        self.assertEqual(Path('data/world/ground.bin').read_text(), 'world')
        self.assertEqual(Path(os.environ['MUME_MAP']).read_text().strip(), '<map/>')
""")
        self.commit("read inputs outside the git tree")
        self.helper.write_text("valid = True\n")
        self.bake.write_text("world")

    def test_untracked_import_cannot_hide_behind_legacy_tree_or_suite_pass(self):
        done, rows = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("CACHED", rows["python_unittests"])
        passes = self.repo / ".git/python-passes"
        passes.mkdir(exist_ok=True)
        (passes / self.git("rev-parse", "HEAD^{tree}")).write_text("test_fine.py\n")
        self.helper.write_text("valid = False\n")
        done, rows = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertNotIn("CACHED", rows["python_unittests"])

    def test_runner_does_not_invalidate_bake_import_data(self):
        part_cache_support.install(self.tmp / "bin")
        self.script.write_text("""import unittest
from bake.shared import code_ran

class TestRecord(unittest.TestCase):
    def test_unchanged(self):
        with code_ran.Run("fixture", spooled=False) as run:
            pass
        self.assertNotIn(code_ran.CHANGED, run.data_sums().values())
""")
        for mode in ("0", "1"):
            self.env["TEST_RECORD"] = mode
            self.check_module(0, 0)
        self.check_module(0, 1)
        self.assertTrue(verify_tickets.run_test(self.script.name, self.repo))

    def test_same_size_edit_with_preserved_mtime_cannot_reuse_stale_bytecode(self):
        part_cache_support.install(self.tmp / "bin")
        self.helper.write_text("valid = 1\n")
        stamp = self.helper.stat().st_mtime_ns
        compiled = self.run_in(sys.executable, "-m", "compileall", "-q", "--invalidation-mode", "timestamp", str(self.helper))
        self.assertEqual(compiled.returncode, 0, compiled.stdout + compiled.stderr)
        self.assertTrue(list((self.helper.parent / "__pycache__").glob("local_input.*.pyc")))
        self.env["TEST_RECORD"] = "1"
        self.check_module(0, 0)
        self.check_module(0, 1)
        self.helper.write_text("valid = 0\n")
        os.utime(self.helper, ns=(stamp, stamp))
        for mode in ("0", "1", "1"):
            self.env["TEST_RECORD"] = mode
            self.check_module(1, 0)

    def test_traced_python_uses_the_import_the_map_and_the_bake(self):
        part_cache_support.install(self.tmp / "bin")
        self.env["TEST_RECORD"] = "1"
        self.check_module(0, 0)
        self.check_module(0, 1)
        for path, invalid in ((self.helper, "valid = False\n"), (self.map_path, "<bad/>\n"), (self.bake, "other")):
            with self.subTest(path=path):
                good = path.read_bytes()
                path.write_text(invalid)
                self.check_module(1, 0)
                path.write_bytes(good)

    def test_skipped_modules_are_neither_reused_nor_ticket_proof(self):
        part_cache_support.install(self.tmp / "bin")
        (self.tmp / "python-modules.txt").write_text("tests.test_fine\n")
        record = self.tmp / "record.json"
        skip = "import unittest\nclass Case(unittest.TestCase):\n    def test_it(self): self.skipTest('not available')\n"
        self.script.write_text(skip)
        self.assertFalse(verify_tickets.run_test(self.script.name, self.repo))
        for mode in ("0", "1", "1"):
            self.env["TEST_RECORD"] = mode
            self.check_module(0, 0)
            self.assertEqual(gate_results.python_skipped(record), {self.script.name})
            self.assertEqual(gate_results.python_passes(record), set())
            self.assertEqual(gate_results.python_reds(record), [])
        done, rows = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("SKIPPED", rows["python_unittests"], "another module of the suite passed")
        (self.repo / "tests/test_store_paths.py").unlink()
        done, rows = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("SKIPPED", rows["python_unittests"])
        self.script.write_text(skip + "    def test_real(self): self.assertEqual(2 + 2, 4)\n")
        self.assertTrue(verify_tickets.run_test(self.script.name, self.repo))
        for mode in ("0", "1", "1"):
            self.env["TEST_RECORD"] = mode
            self.check_module(0, 0)
            self.assertEqual(gate_results.python_skipped(record), set())
            self.assertEqual(gate_results.python_passes(record), {self.script.name})

    def check_module(self, code, held):
        done = self.run_in("tools/py_tests.sh", str(self.tmp / "python"), self.script.name)
        self.assertEqual(done.returncode, code, done.stdout + done.stderr + (self.tmp / "python/python.log").read_text())
        self.assertIn(f"{held} held", done.stdout)
        if code:
            self.assertIn("AssertionError", (self.tmp / "python/python.log").read_text())

    def test_new_interpreter_on_the_same_path_runs_the_module_again(self):
        part_cache_support.install(self.tmp / "bin")
        self.env["TEST_RECORD"] = "1"
        self.check_module(0, 0)
        self.check_module(0, 1)
        (self.tmp / "bin/python3").symlink_to(sys.executable)
        self.check_module(0, 0)
        self.check_module(0, 1)
