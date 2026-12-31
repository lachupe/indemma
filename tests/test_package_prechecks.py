"""A package's pre-checks run once: tools/preflight.sh holds every part that passed and whose reads have not moved (BAKE.171), names every fault of
one run, and probes the side rules and rehearses the bake only when bake/needs.py says a bake follows. A scratch repository holds the real scripts and
stand-ins for the tier rule, the bake's freshness, the probe, the rehearsal and strace.

    python3 -m unittest tests.test_package_prechecks
"""
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL))
from tests import part_cache_support as support  # noqa: E402

MODULE = "# reads: data/{name}.txt\nimport os, unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        self.assertNotIn('PY_TEST_REUSE', os.environ)\n        open(os.environ['RAN_LOG'], 'a').write('{name}\\n')\n        self.assertNotIn('RED', open('data/{name}.txt').read())\n"
PREFLIGHT = """# reads sides: data/layout.txt
# reads map-bound: data/map.txt
# reads checks: data/checks.txt
import sys
if sys.argv[1] == "modules":
    print("test_tier.py")
    if "--bake" in sys.argv:
        print("test_other.py")
elif sys.argv[1] == "map-bound":
    red = "RED" in open("data/map.txt").read()
    print("map-bound: a stale file" if red else "map-bound: ok")
    sys.exit(int(red))
elif sys.argv[1] == "checks":
    red = "RED" in open("data/checks.txt").read()
    print("checks: FAILED: deck_ends" if red else "checks: 46 checks hold")
    sys.exit(int(red))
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
GUARDS = """# reads: data/guards.txt
import sys
red = "RED" in open("data/guards.txt").read()
print("input guards: a broken input" if red else "input guards: ok")
sys.exit(int(red))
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
                     "tools/status_harnesses.py", "tools/part_cache.py", "tests/python_test_timeout.py", "tools/test_cache.py"):
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(REAL / name, self.repo / name)
        (self.repo / "bake").mkdir()
        (self.repo / "data").mkdir()
        for name in ("test_tier", "test_other", "layout", "map", "checks", "guards"):
            (self.repo / f"data/{name}.txt").write_text("first\n")
        for name in ("test_tier", "test_other"):
            (self.repo / "tests" / f"{name}.py").write_text(MODULE.format(name=name))
        (self.repo / "tools/preflight.py").write_text(PREFLIGHT)
        (self.repo / "tools/rehearsal.py").write_text(REHEARSAL)
        (self.repo / "tools/input_guards.py").write_text(GUARDS)
        (self.repo / "bake/__init__.py").write_text("")
        (self.repo / "bake/needs.py").write_text(NEEDS)
        (self.repo / ".gitignore").write_text("__pycache__/\n")
        self.ran = self.tmp / "ran.log"
        self.sides = self.tmp / "sides.log"
        self.rehearsed = self.tmp / "rehearsed.log"
        self.env = support.bare_env(RAN_LOG=str(self.ran), SIDES_LOG=str(self.sides), REHEARSAL_LOG=str(self.rehearsed), TMPDIR=str(self.tmp), TEST_RECORD="1",
                                    MUME_MACHINE_CONF=str(self.tmp / "machine.conf"))
        support.install(self.tmp / "bin")
        self.env["PATH"] = f"{self.tmp / 'bin'}:{self.env['PATH']}"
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

    def test_a_module_that_passed_is_not_run_again(self):
        self.assertEqual(self.py_tests("one"), ["test_other", "test_tier"])
        self.assertEqual(self.py_tests("two"), [])
        self.assertEqual((self.tmp / "two/reused.txt").read_text().split(), ["test_tier.py", "test_other.py"])

    def test_no_reuse_runs_both_and_does_not_change_nested_runners(self):
        self.py_tests("seed")
        self.env["PY_TEST_REUSE"] = "0"
        self.assertEqual(self.py_tests("fresh"), ["test_other", "test_tier"])
        self.assertFalse((self.tmp / "fresh/reused.txt").exists())

    def test_a_changed_read_runs_its_module_again_and_a_commit_alone_runs_none(self):
        self.py_tests("one")
        (self.repo / "data/test_tier.txt").write_text("second\n")
        self.assertEqual(self.py_tests("dirty"), ["test_tier"])
        self.git("commit", "-q", "-am", "second")
        self.assertEqual(self.py_tests("second"), [])

    def parts(self, out):
        found = dict(line.removeprefix("part: ").split(" ", 1) for line in out.splitlines() if line.startswith("part: "))
        return sorted(name for name, said in found.items() if said.startswith("asked")), sorted(name for name, said in found.items() if said.startswith("held from "))

    def test_after_a_repair_the_preflight_asks_only_what_read_the_changed_file(self):
        every = ["preflight.checks", "preflight.input-guards", "preflight.map-bound", "preflight.rehearsal", "preflight.sides", "test_other.py", "test_tier.py"]
        _probed, out = self.preflight(1)
        self.assertEqual(self.parts(out), (every, []))
        self.assertIn("preflight: parts: 7 asked, 0 held", out)
        said = {"REHEARSAL_SAYS": "rehearsal: passed before, held from 11:09, nothing it copies or runs has changed since: 30 steps"}
        for name, asked in (("nothing", []), ("layout", ["preflight.sides"]), ("map", ["preflight.map-bound"]), ("guards", ["preflight.input-guards"]),
                            ("checks", ["preflight.checks"]),
                            ("test_tier", ["test_tier.py"])):
            (self.repo / f"data/{name}.txt").write_text("a repair\n")
            self.git("add", "data")
            self.git("commit", "-q", "-m", name)
            probed, out = self.preflight(1, **said)
            self.assertEqual(self.parts(out), (asked, sorted(set(every) - set(asked))), name)
            self.assertEqual(probed, ["probed"] if name == "layout" else [])
            self.assertIn(f"preflight: parts: {len(asked)} asked, {7 - len(asked)} held", out)
            self.assertIn("part: preflight.rehearsal held from 11:09", out)
            self.assertIn("preflight: sides: T0-T10 hold", out)

    def test_one_red_preflight_names_every_fault_and_asks_the_red_ones_again(self):
        for name in ("map", "checks", "guards", "test_tier", "test_other"):
            (self.repo / f"data/{name}.txt").write_text("RED\n")
        env = {**self.env, "NEEDS_CODE": "1", "SIDES_CODE": "1", "SIDES_SAYS": "\n".join(f"sides: FAILED: T{n}" for n in range(30)), "REHEARSAL_CODE": "1",
               "REHEARSAL_SAYS": "rehearsal: FAILED: step 5 stopped"}
        for _ in range(2):
            self.ran.write_text("")
            done = subprocess.run(["tools/preflight.sh", f"--out={self.tmp / 'pre'}"], cwd=self.repo, env=env, capture_output=True, text=True)
            self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
            for fault in ("a stale file", "checks: FAILED: deck_ends", "a broken input", "test_tier: ", "test_other: ", "step 5 stopped", *(f"FAILED: T{n}\n" for n in range(30))):
                self.assertIn(fault, done.stdout)
            self.assertEqual(sorted(set(self.ran.read_text().split())), ["test_other", "test_tier"])
            self.assertEqual(self.parts(done.stdout)[1], [])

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
            probed, _ = self.preflight(code, PY_TEST_REUSE="0")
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
