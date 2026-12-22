import json
import sys
import unittest

from pathlib import Path
from tests.quick_gate_support import REAL, Scratch
import gate_results


class WorkerGate(Scratch):
    def write(self, name, text):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def test_quick_and_landing_select_fixed_lists_and_defer_world_or_slot_tests(self):
        stub = "import unittest\nclass T(unittest.TestCase):\n    def test_ok(self):\n        pass\n"
        self.write("tools/python_test_timeout.py", (Path(REAL) / "tools/python_test_timeout.py").read_text())
        self.write("tests/test_quick_py.py", stub)
        self.write("tests/test_land_py.py", stub)
        self.write("tests/test_world.py", "# reads: world\n" + stub)
        self.write("tests/test_slot.py", "# runs: godot\n" + stub)
        self.write("tests/prop_footprint_smoke.gd", "")
        self.write("tests/props_smoke.gd", "")
        with (self.repo / "tests/tiers.txt").open("a") as out:
            out.write("prop_footprint_smoke fast\nprops_smoke map\n")
        self.write("tests/quick_tests.txt", "prop_footprint_smoke props\ntest_quick_py.py py\n")
        self.write("tests/land_tests.txt", "props_smoke props\ntest_land_py.py py\n")
        base = self.commit("fixed lists")
        self.git("update-ref", "refs/remotes/origin/main", base)
        self.write("data/props/rules.json", json.dumps({"kinds": {"cart": {"pieces": [{"piece": "kit", "yaw": 1.57}]}}}))
        self.write("tools/tool.py", "x = 1\n")
        self.write("tests/test_world.py", "# reads: world\n# changed\n" + stub)
        self.write("tests/test_slot.py", "# runs: godot\n# changed\n" + stub)
        quick = self.run_in("tools/quick_gate.sh", "--no-fetch", "--no-cache")
        self.assertEqual(quick.returncode, 0, quick.stdout)
        self.assertEqual(self.engine_ran(), ["prop_footprint_smoke"])
        self.assertIn("test_world.py runs at landing", quick.stdout)
        self.assertIn("test_slot.py runs at landing", quick.stdout)
        land = self.run_in("tools/quick_gate.sh", "--no-fetch", "--no-cache", "--landing")
        self.assertEqual(land.returncode, 0, land.stdout)
        self.assertEqual(self.engine_ran(), ["prop_footprint_smoke", "props_smoke"])
        self.assertIn("4 modules passed", land.stdout)

    def test_lint_failure_blocks_the_worker_even_with_a_passing_extra(self):
        self.write("tools/gdlint_check.py", "import sys\nsys.exit(int(sys.argv[1] == 'check'))\n")
        self.write("tests/alpha_smoke.gd", "# changed\n")
        done = self.run_in("tools/quick_gate.sh", "--no-fetch", "--add-test=gamma_smoke")
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("gamma_smoke", self.engine_ran())
        record = json.loads((self.repo / ".git/gate-results" / f"{self.git('rev-parse', 'HEAD')}.json").read_text())
        self.assertIn("gdlint", record["bad_checks"])
        self.assertFalse(gate_results.accepted(record, handover=True)[0])

    def test_ruff_failure_blocks_the_worker_and_only_changed_python_is_checked(self):
        self.write("tools/ruff_check.py", "import sys\nprint('ruff: args', sys.argv[1:])\nsys.exit(int(sys.argv[1] == 'check'))\n")
        self.git("update-ref", "refs/remotes/origin/main", self.commit("fake ruff"))
        self.write("tools/tool.py", "x = 1\n")
        done = self.run_in("tools/quick_gate.sh", "--no-fetch", "--no-cache")
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("ruff-files.txt", done.stdout)
        record = json.loads((self.repo / ".git/gate-results" / f"{self.git('rev-parse', 'HEAD')}.json").read_text())
        self.assertIn("ruff", record["bad_checks"])
        self.assertFalse(gate_results.accepted(record, handover=True)[0])

    def test_worker_record_cannot_authorize_landing_and_phases_keep_map_checks(self):
        self.write("tests/architecture_smoke.gd", "# architecture\n")
        with (self.repo / "tests/tiers.txt").open("a") as out:
            out.write("architecture_smoke fast\n")
        base = self.commit("landing checks")
        self.git("update-ref", "refs/remotes/origin/main", base)
        self.write("tests/gamma_smoke.gd", "# changed\n")
        self.write("tests/test_slow.py", "# reads: world\nimport unittest\nclass Test(unittest.TestCase):\n    def test_fail(self): self.fail('after only')\n")
        head = self.commit("edit map tests")
        result = self.run_in("tools/quick_gate.sh", "--no-fetch")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.engine_ran(), ["scripts_compile_smoke"])
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertTrue(gate_results.accepted(record, handover=True)[0])
        self.assertFalse(record["full_gate"])
        self.assertNotEqual(self.run_in(sys.executable, "tools/gate_results.py", "accept").returncode, 0)
        for phase in ("before", "after", ""):
            with self.subTest(phase=phase):
                done = self.run_in("tools/quick_gate.sh", f"--base={base}", "--no-cache", GATE_MAIN_REF=base, GATE_PHASE=phase)
                self.assertEqual(done.returncode, 0 if phase == "before" else 1, done.stdout)
                ran = self.engine_ran()
                self.assertEqual("architecture_smoke" in ran, phase != "after")
                self.assertEqual("gamma_smoke" in ran, phase != "before")
                self.assertEqual("after only" in done.stdout, phase != "before")


if __name__ == "__main__":
    unittest.main()
