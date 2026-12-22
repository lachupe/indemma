"""A package's pre-checks run once: tools/py_tests.sh does not run again a module of the preflight tier that passed on the same
tree, and tools/preflight.sh probes the side rules and rehearses the bake only when bake/needs.py says a bake follows. A scratch repository
holds the real scripts and stand-ins for the tier rule, the bake's freshness, the probe and the rehearsal.

    python3 -m unittest tests.test_package_prechecks
"""
import os
import shutil
import subprocess
import tempfile
import time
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
REHEARSAL = """import os, sys, time
open(os.environ["REHEARSAL_LOG"], "a").write("%d\\n" % os.getpid())
print(os.environ.get("REHEARSAL_SAYS", "rehearsal: passed: 30 steps"), flush=True)
time.sleep(float(os.environ.get("REHEARSAL_SLEEPS", "0")))
sys.exit(int(os.environ.get("REHEARSAL_CODE", "0")))
"""
NEEDS = "import os, sys\nsys.exit(int(os.environ.get('NEEDS_CODE', '0')))\n"


def until(holds, said, seconds=30):
    end = time.monotonic() + seconds
    while not holds():
        if time.monotonic() > end:
            raise AssertionError(said)
        time.sleep(0.05)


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
        (self.repo / "tools/rehearsal.py").write_text(REHEARSAL)
        (self.repo / "tools/input_guards.py").write_text("print('input guards: ok')\n")
        (self.repo / "bake/__init__.py").write_text("")
        (self.repo / "bake/needs.py").write_text(NEEDS)
        (self.repo / ".gitignore").write_text("__pycache__/\n")
        self.ran = self.tmp / "ran.log"
        self.sides = self.tmp / "sides.log"
        self.rehearsed = self.tmp / "rehearsed.log"
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "MUME", "NICE", "SCRATCH", "PYTHON_JOBS"))}
        self.env.update(RAN_LOG=str(self.ran), SIDES_LOG=str(self.sides), REHEARSAL_LOG=str(self.rehearsed), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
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

    def rehearsal(self, code, says, *flags, needs="1"):
        self.rehearsed.write_text("")
        done = subprocess.run(["tools/preflight.sh", f"--out={self.tmp / 'pre'}", *flags], cwd=self.repo, capture_output=True, text=True,
                              env={**self.env, "NEEDS_CODE": needs, "REHEARSAL_CODE": str(code), "REHEARSAL_SAYS": says})
        return done.returncode, done.stdout, len(self.rehearsed.read_text().split())

    def test_the_rehearsal_runs_only_when_a_bake_follows(self):
        self.assertEqual(self.rehearsal(1, "rehearsal: FAILED: a step", needs="0")[::2], (0, 0))
        code, out, runs = self.rehearsal(0, "rehearsal: note: step 5: x differs no more: take it out of KNOWN (FIX.1)\nrehearsal: passed: 30 steps")
        self.assertEqual((code, runs), (0, 1))
        self.assertIn("preflight: rehearsal: passed: 30 steps", out)
        self.assertIn("take it out of KNOWN (FIX.1)", out)
        self.assertNotIn("WARN", out)

    def test_a_step_that_fails_in_the_rehearsal_fails_unless_it_is_held(self):
        said = "rehearsal: FAILED: run `first`, step 5 stopped (exit 1)"
        code, out, _runs = self.rehearsal(1, said)
        self.assertEqual(code, 1, out)
        self.assertIn(said, out)
        code, out, _runs = self.rehearsal(1, said, "--rehearsal=warn")
        self.assertEqual(code, 0, out)
        self.assertIn(said, out)
        self.assertIn("REHEARSAL FAILED, held as a warning", out.splitlines()[-1])

    def test_a_difference_in_the_rehearsal_warns_and_passes(self):
        said = "rehearsal: DIFFERS: run `again`, step 5 moved pieces"
        for flags in ((), ("--rehearsal=warn",)):
            code, out, _runs = self.rehearsal(4, said, *flags)
            self.assertEqual(code, 0, out)
            self.assertIn("preflight: WARN: REHEARSAL DIFFERS", out)
            self.assertIn(said, out)
            self.assertIn("REHEARSAL DIFFERS", out.splitlines()[-1])

    def test_a_rehearsal_that_cannot_run_is_said_and_passes(self):
        code, out, _runs = self.rehearsal(3, "rehearsal: NOT RUN: the system refuses bwrap")
        self.assertEqual(code, 0, out)
        self.assertIn("REHEARSAL NOT RUN (the system refuses bwrap)", out.splitlines()[-1])

    def test_a_stopped_preflight_stops_the_rehearsal(self):
        self.rehearsed.write_text("")
        child = subprocess.Popen(["tools/preflight.sh", f"--out={self.tmp / 'pre'}"], cwd=self.repo, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                 env={**self.env, "NEEDS_CODE": "1", "REHEARSAL_SLEEPS": "60"})
        until(lambda: self.rehearsed.read_text().strip(), "the rehearsal did not start")
        pid = int(self.rehearsed.read_text())
        child.terminate()
        self.assertEqual(child.wait(timeout=30), 143)
        until(lambda: not Path(f"/proc/{pid}").exists(), "the rehearsal outlives its preflight")


if __name__ == "__main__":
    unittest.main()
