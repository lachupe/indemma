"""A package's pre-checks run once: tools/py_tests.sh does not run again a module of the preflight tier that passed on the same
tree, and tools/preflight.sh probes the side rules only when bake/needs.py says a bake follows. A scratch repository holds the real
scripts and stand-ins for the tier rule, the bake's freshness and the probe.

    python3 -m unittest tests.test_package_prechecks
"""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
MODULE = "import os, unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        self.assertNotIn('PY_TEST_REUSE', os.environ)\n        open(os.environ['RAN_LOG'], 'a').write('{name}\\n')\n"
PREFLIGHT = """import sys
if sys.argv[1] == "modules":
    print("test_tier.py")
    if "--bake" in sys.argv:
        print("test_other.py")
elif sys.argv[1] == "map-bound":
    print("map-bound: ok")
elif sys.argv[1] == "sides":
    import os
    open(os.environ["SIDES_LOG"], "a").write("probed\\n")
    print(os.environ.get("SIDES_SAYS", "sides: T0-T10 hold"))
    sys.exit(int(os.environ.get("SIDES_CODE", "0")))
"""
NEEDS = "import os, sys\nsys.exit(int(os.environ.get('NEEDS_CODE', '0')))\n"


class Scratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="prechecks-test-"))
        self.repo = self.tmp / "repo"
        for name in ("tools/py_tests.sh", "tools/preflight.sh", "tools/machine.sh", "tools/lib/machine.sh", "tools/status_store.py",
                     "tools/status_harnesses.py"):
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(REAL / name, self.repo / name)
        (self.repo / "tests").mkdir()
        (self.repo / "bake").mkdir()
        for name in ("test_tier", "test_other"):
            (self.repo / "tests" / f"{name}.py").write_text(MODULE.format(name=name))
        (self.repo / "tools/preflight.py").write_text(PREFLIGHT)
        (self.repo / "tools/input_guards.py").write_text("print('input guards: ok')\n")
        (self.repo / "bake/__init__.py").write_text("")
        (self.repo / "bake/needs.py").write_text(NEEDS)
        (self.repo / ".gitignore").write_text("__pycache__/\n")
        self.ran = self.tmp / "ran.log"
        self.sides = self.tmp / "sides.log"
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "MUME", "NICE", "SCRATCH", "PYTHON_JOBS"))}
        self.env.update(RAN_LOG=str(self.ran), SIDES_LOG=str(self.sides), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
                        TMPDIR=str(self.tmp), GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t",
                        GIT_COMMITTER_EMAIL="t@t")
        self.git("init", "-q", "-b", "main")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, env=self.env, capture_output=True, text=True, check=True).stdout

    def py_tests(self, out):
        self.ran.write_text("")
        done = subprocess.run(["tools/py_tests.sh", str(self.tmp / out), "test_tier.py", "test_other.py"], cwd=self.repo,
                              env=self.env, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return sorted(self.ran.read_text().split())

    def test_a_tier_module_passed_on_this_tree_is_not_run_again(self):
        self.assertEqual(self.py_tests("one"), ["test_other", "test_tier"])
        self.assertEqual(self.py_tests("two"), ["test_other"])
        self.assertEqual((self.tmp / "two/reused.txt").read_text().split(), ["test_tier.py"])

    def test_no_reuse_runs_both_and_does_not_change_nested_runners(self):
        self.py_tests("seed")
        self.env["PY_TEST_REUSE"] = "0"
        self.assertEqual(self.py_tests("fresh"), ["test_other", "test_tier"])
        self.assertFalse((self.tmp / "fresh/reused.txt").exists())

    def test_another_tree_or_a_changed_file_runs_it_again(self):
        self.py_tests("one")
        (self.repo / "tools/input_guards.py").write_text("print('changed')\n")
        self.assertEqual(self.py_tests("dirty"), ["test_other", "test_tier"])
        self.git("commit", "-q", "-am", "second")
        self.assertEqual(self.py_tests("second"), ["test_other", "test_tier"])
        self.assertEqual(self.py_tests("third"), ["test_other"])

    def preflight(self, needs_code, **env):
        self.sides.write_text("")
        done = subprocess.run(["tools/preflight.sh", f"--out={self.tmp / 'pre'}"], cwd=self.repo,
                              env={**self.env, "NEEDS_CODE": str(needs_code), **env}, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return self.sides.read_text().split(), done.stdout

    def test_a_bake_that_follows_brings_every_module_that_needs_no_baked_world(self):
        for needs, ran in ((0, ["test_tier"]), (1, ["test_other", "test_tier"])):
            self.ran.write_text("")
            self.preflight(needs, PY_TEST_REUSE="0")
            self.assertEqual(sorted(self.ran.read_text().split()), ran)

    def test_a_layout_change_is_its_own_outcome_and_passes_without_an_override(self):
        said = "sides: LAYOUT CHANGED: the kept world predates frame_land.bin (this code's bake writes it)"
        probed, out = self.preflight(1, SIDES_CODE="3", SIDES_SAYS=said)
        self.assertEqual(probed, ["probed"])
        self.assertIn("preflight: " + said, out)
        self.assertNotIn("WARN", out)
        self.assertNotIn("SIDES PROBE NOT RUN", out)
        self.assertIn("layout changed", out.splitlines()[-1])

    def test_a_side_rule_red_still_fails(self):
        self.sides.write_text("")
        done = subprocess.run(["tools/preflight.sh", f"--out={self.tmp / 'pre'}"], cwd=self.repo,
                              env={**self.env, "NEEDS_CODE": "1", "SIDES_CODE": "1", "SIDES_SAYS": "sides: FAILED: T10 90"},
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)

    def test_the_side_probe_runs_only_when_a_bake_follows(self):
        probed, out = self.preflight(0)
        self.assertEqual(probed, [])
        self.assertIn("no bake needed", out)
        self.assertNotIn("SIDES PROBE NOT RUN", out)
        for code in (1, 2, 3):
            probed, _ = self.preflight(code)
            self.assertEqual(probed, ["probed"], f"bake/needs.py exit {code}")


if __name__ == "__main__":
    unittest.main()
