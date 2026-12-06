"""The result cache, the quick gate and the verifier without Godot (2026-10-07): a scratch repository holding the real
tests/run_all.sh, run.sh, tools/godot_slot.sh, tools/test_cache.py, tools/pick_tests.py, tools/quick_gate.sh and
tools/verifier.sh, a few made-up tests, and as GODOT_BIN a script that passes a test unless its file holds the word
FAIL. So everything but the engine is the real thing: the slots, the shared runner's split, the cache, the bisect.

    python3 -m unittest tests.test_quick_gate
"""
# reads: world
import fcntl
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import pick_tests  # noqa: E402
import test_cache  # noqa: E402

COPIED = ["tests/run_all.sh", "tests/shared_split.py", "run.sh", "map.conf", "tools/godot_slot.sh", "tools/machine.sh", "tools/lib/machine.sh", "tools/lib/gate_phase.sh", "tools/gate_json.py", "tools/test_cache.py",
          "tools/pick_tests.py", "tools/pick_walks.py", "tools/gate_auto.py", "bake/__init__.py", "bake/manifest.py", "bake/godot_variant.py", "bake/hand_layers.py", "bake/common.py", "bake/vocab.py", "data/vocab/terrain_kinds.json", "data/vocab/step_words.json", "data/vocab/directions.json", "tools/gate_results.py", "tools/quick_gate.sh", "tools/verifier.sh", "tools/worktree_setup.sh", "tools/py_tests.sh", "tools/uid_check.py"]
ENGINE = r'''#!/bin/bash
# Stands in for Godot: a test passes unless its file holds the word FAIL.
script="" list="" previous=""
for a in "$@"; do
  [[ "$previous" == --script ]] && script="$a"
  [[ "$a" == --tests=* ]] && list="${a#--tests=}"
  previous="$a"
done
if [[ "$script" == tests/shared_runner.gd ]]; then
  while read -r name; do
    [[ -z "$name" ]] && continue
    echo "$name" >> "$ENGINE_LOG"
    code=0; grep -q FAIL "tests/$name.gd" && code=1
    echo "@@shared begin $name"; sed -n 's/^# log: //p' "tests/$name.gd"; echo "@@shared end $name $code 0.1 0 $(grep -c '^# log: ERROR' "tests/$name.gd")"
  done < "$list"
  exit 0
fi
echo "$(basename "$script" .gd)" >> "$ENGINE_LOG"
sed -n 's/^# log: //p' "$script"
# What the test's file says it touches: `# reads: FILE`, `# lists: FOLDER`, `# asks: PATH`.
while read -r _ verb path; do
  case "$verb" in
    reads:) cat "$path" > /dev/null 2>&1 ;;
    lists:) ls "$path" > /dev/null 2>&1 ;;
    asks:) test -e "$path" ;;
  esac
done < <(grep -E '^# (reads|lists|asks): ' "$script")
[[ -z "${ENGINE_SLEEP:-}" ]] || { echo $$ > "$ENGINE_LOG.pid"; exec sleep "$ENGINE_SLEEP"; }
killed="$(sed -n 's/^# killed: //p' "$script")"
[[ -z "$killed" ]] || exit "$killed"
grep -q FAIL "$script" && exit 1
exit 0
'''
TIERS = """alpha_smoke fast
beta_smoke fast
gamma_smoke map
timed_smoke fast serial
scripts_compile_smoke fast
"""


class Scratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="quick-gate-test-"))
        self.repo = self.tmp / "repo"
        for folder in ("tests", "tools", "src", "data", "scenes", "assets", "bin", ".godot"):
            (self.repo / folder).mkdir(parents=True)
        for name in COPIED:
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(REAL / name, self.repo / name)
        for name in ("alpha_smoke", "beta_smoke", "gamma_smoke", "timed_smoke", "scripts_compile_smoke", "shared_runner",
                     "test_support"):
            (self.repo / "tests" / f"{name}.gd").write_text(f"# {name}\n")
        (self.repo / "tests/tiers.txt").write_text(TIERS)
        (self.repo / "tests/leaks.txt").write_text("")
        (self.repo / "src/thing.gd").write_text("# a script\n")
        (self.repo / "data/thing.json").write_text('{"a": 1}\n')
        (self.repo / "project.godot").write_text("; scratch\n")
        (self.repo / "tests/test_fine.py").write_text(
            "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        pass\n")
        (self.repo / ".gitignore").write_text(".godot/\n__pycache__/\n")
        engine = self.tmp / "engine.sh"
        engine.write_text(ENGINE)
        engine.chmod(0o755)
        profile = self.tmp / "bin"
        profile.mkdir()
        (profile / "powerprofilesctl").write_text("#!/bin/sh\necho balanced\n")
        (profile / "powerprofilesctl").chmod(0o755)
        (self.tmp / "map.xml").write_text("<map/>\n")
        self.engine_log = self.tmp / "engine.log"
        self.env = {k: v for k, v in os.environ.items()
                    if not k.startswith(("GODOT_SLOT", "VERIFIER", "TEST_CACHE", "MUME", "SHARED_GROUPS", "GIT_", "GATE_JOBS", "NICE", "SCRATCH", "STAGGER", "GATE_OUT_DIR"))}
        self.env.update(
            PATH=f"{profile}:{self.env['PATH']}", GODOT_BIN=str(engine), ENGINE_LOG=str(self.engine_log),
            MUME_MAP=str(self.tmp / "map.xml"), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), INDEMMA_TEST_DATA=str(self.tmp / "user"), TMPDIR=str(self.tmp),
            GODOT_SLOT_DIR=str(self.tmp / "slots"), GODOT_SLOT_THERMAL_DIR=str(self.tmp / "none"),
            GODOT_SLOT_LOAD="100000", GODOT_SLOT_MEM_GB="0", STAGGER="0", GODOT_SLOT_POLL="0.05",
            GODOT_SLOT_WAIT="30", VERIFIER_RECORD_BUDGET="0", VERIFIER_WORKTREE=str(self.tmp / "verifier-wt"), VERIFIER_REF="main",
            GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        self.git("init", "-q", "-b", "main")
        self.commit("first")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def git(self, *args, cwd=None):
        return subprocess.run(["git", *args], cwd=cwd or self.repo, env=self.env, capture_output=True, text=True,
                              check=True).stdout.strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)
        return self.git("rev-parse", "HEAD")

    def run_in(self, *command, cwd=None, **env):
        return subprocess.run(command, cwd=cwd or self.repo, env={**self.env, **env}, capture_output=True, text=True,
                              timeout=120)

    def run_all(self, *args):
        out = self.tmp / f"out-{len(list(self.tmp.glob('out-*')))}"
        done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={out}", *args)
        results = {}
        for line in (out / "results.txt").read_text().splitlines():
            words = line.split()
            results[words[0]] = " ".join(w for w in words[1:] if not w.startswith("wait="))
        return done, results

    def engine_ran(self):
        ran = self.engine_log.read_text().split() if self.engine_log.exists() else []
        self.engine_log.unlink(missing_ok=True)
        return sorted(ran)


class Runner(Scratch):
    """Every requested test needs exactly one verdict before a run can succeed or cache passes."""

    def test_invalid_options_are_rejected_before_scheduling(self):
        for argument in ("--jobs=invalid", "--jobs=0", "--jobs=-1", "--tier=unknown", "--out=", "--typo",
                         "missing_smoke", "alpha_smoke@unknown"):
            with self.subTest(argument=argument):
                done = self.run_in("tests/run_all.sh", argument, "alpha_smoke")
                self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
                self.assertEqual(self.engine_ran(), [])
        done = self.run_in("tests/run_all.sh", "alpha_smoke", SHARED_GROUPS="0")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)

    def test_shared_python_serial_and_cached_verdicts_are_complete(self):
        names = ("alpha_smoke", "beta_smoke", "gamma_smoke", "timed_smoke", "python_unittests")
        done, results = self.run_all(*names, "alpha_smoke.gd", "python_unittests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(set(results), set(names))
        self.assertIn("5 of 5 passed", done.stdout)
        self.assertEqual(self.engine_ran(), sorted(names[:-1]))
        done, results = self.run_all(*names)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["timed_smoke"])
        self.assertTrue(all("CACHED" in results[n] for n in names if n != "timed_smoke"))
        self.assertIn("5 of 5 passed", done.stdout)

    def splitter(self, rows, code=0):
        (self.repo / "tests/shared_split.py").write_text(
            "import sys\nfrom pathlib import Path\n"
            f"with (Path(sys.argv[4]) / 'results.txt').open('a') as out: out.write({rows!r})\n"
            "Path(sys.argv[2]).write_text('')\n"
            f"sys.exit({code})\n")

    def assert_incomplete(self, done):
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("INCOMPLETE", done.stderr)
        self.assertFalse(list((self.repo / ".git/test-results").glob("*")), "an incomplete run caches no passes")
        self.assertIn("incomplete=1", (self.repo / ".git/test-runs.log").read_text().splitlines()[-1])

    def test_missing_duplicate_unexpected_and_malformed_rows_fail_without_caching(self):
        cases = (
            ("alpha_smoke 0 1s\n", "missing result for beta_smoke"),
            ("alpha_smoke 0 1s\nalpha_smoke 0 1s\nbeta_smoke 0 1s\n", "duplicate result for alpha_smoke"),
            ("alpha_smoke 0 1s\nbeta_smoke 0 1s\ngamma_smoke 0 1s\n", "unexpected result for gamma_smoke"),
            ("alpha_smoke 0 invalid\nbeta_smoke 0 1s\n", "malformed result"),
        )
        for rows, message in cases:
            with self.subTest(message=message):
                self.splitter(rows)
                done, _ = self.run_all("alpha_smoke", "beta_smoke")
                self.assert_incomplete(done)
                self.assertIn(message, done.stderr)

    def test_worker_failure_fails_even_with_all_passing_rows(self):
        self.splitter("alpha_smoke 0 1s\nbeta_smoke 0 1s\n", code=1)
        done, _ = self.run_all("alpha_smoke", "beta_smoke")
        self.assert_incomplete(done)
        self.assertIn("scheduling or worker failed", done.stderr)

    def test_scheduler_failure_and_a_splitter_that_makes_no_progress_fail(self):
        fake = self.tmp / "bin/xargs"
        fake.write_text("#!/bin/sh\nexit 123\n")
        fake.chmod(0o755)
        done, _ = self.run_all("gamma_smoke")
        self.assert_incomplete(done)
        self.assertEqual(self.engine_ran(), [])
        fake.unlink()
        (self.repo / "tests/shared_split.py").write_text("# splitter returned without consuming any tests\n")
        done, _ = self.run_all("alpha_smoke", "beta_smoke")
        self.assert_incomplete(done)
        self.assertIn("made no progress", done.stderr)

    def test_no_slot_remains_exit_75_and_test_failure_remains_exit_1(self):
        slot = self.repo / "tools/godot_slot.sh"
        real = slot.read_text()
        slot.write_text("#!/bin/sh\nexit 75\n")
        done, results = self.run_all("gamma_smoke")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NOSLOT", results["gamma_smoke"])
        self.assertNotIn("INCOMPLETE", done.stderr)
        slot.write_text(real)
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        done, results = self.run_all("gamma_smoke")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertTrue(results["gamma_smoke"].startswith("1 "))
        self.assertNotIn("INCOMPLETE", done.stderr)


class Cache(Scratch):
    def test_second_run_is_cached_and_an_input_runs_it_again(self):
        done, results = self.run_all("alpha_smoke", "gamma_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "gamma_smoke"])
        done, results = self.run_all("alpha_smoke", "gamma_smoke")
        self.assertEqual(done.returncode, 0)
        self.assertEqual(results, {"alpha_smoke": "0 0s CACHED", "gamma_smoke": "0 0s CACHED"})
        self.assertEqual(self.engine_ran(), [])
        self.assertIn("2 of 2 passed", done.stdout)
        self.assertIn("2 of them CACHED", done.stdout)
        # The times of the tests are those of the runs, not 0 from the cached lines.
        common = self.repo / ".git"
        self.assertIn("cached=2", (common / "test-runs.log").read_text().splitlines()[-1])
        # --no-cache runs them.
        done, results = self.run_all("--no-cache", "alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        self.assertNotIn("CACHED", results["alpha_smoke"])
        # An input touched (uncommitted): it runs, and then that tree is cached too.
        (self.repo / "src/thing.gd").write_text("# a script, changed\n")
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), [])
        # The map's time is an input.
        os.utime(self.tmp / "map.xml", (1, 1))
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        # Text outside the hashed folders is not.
        (self.repo / "TODO.md").write_text("later\n")
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), [])

    def test_a_failure_and_a_serial_test_are_never_stored(self):
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")
        for _ in range(2):
            done, results = self.run_all("beta_smoke", "timed_smoke")
            self.assertEqual(done.returncode, 1)
            self.assertTrue(results["beta_smoke"].startswith("1 "))
            self.assertTrue(results["timed_smoke"].startswith("0 "))
            self.assertNotIn("CACHED", results["timed_smoke"])
            self.assertEqual(self.engine_ran(), ["beta_smoke", "timed_smoke"])
        self.assertEqual(list((self.repo / ".git/test-results").glob("*")), [])

    def test_the_nightly_tier_runs_only_when_asked_and_is_never_cached(self):
        (self.repo / "tests/perf_smoke.gd").write_text("# perf_smoke\n")
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("perf_smoke nightly idle\ngamma_smoke@full nightly -- --full\n")
        self.commit("a nightly tier")
        for tier in ("--tier=all", "--tier=map", "--tier=fast"):
            with self.subTest(tier=tier):
                done, results = self.run_all(tier)
                self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                self.assertFalse({"perf_smoke", "gamma_smoke@full"} & set(results), results)
                self.engine_ran()
        for _ in range(2):
            out = self.tmp / f"out-{len(list(self.tmp.glob('out-*')))}"
            done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={out}", "--tier=nightly", TEST_IDLE_WAIT="0")
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            results = {line.split()[0]: line for line in (out / "results.txt").read_text().splitlines()}
            self.assertEqual(set(results), {"perf_smoke", "gamma_smoke@full"})
            self.assertFalse(any("CACHED" in line for line in results.values()), results)
            self.assertEqual(self.engine_ran(), ["gamma_smoke", "perf_smoke"])
            self.assertIn("perf_smoke@idle", (out / "waits.txt").read_text())

    def test_the_shared_runner_and_another_worktree(self):
        done, results = self.run_all("alpha_smoke", "beta_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "beta_smoke"])
        other = self.tmp / "other"
        self.git("worktree", "add", "-q", "--detach", str(other), "HEAD")
        out = self.tmp / "other-out"
        done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={out}", "alpha_smoke", "beta_smoke", cwd=other)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), [])
        self.assertEqual((out / "results.txt").read_text().count("CACHED"), 2)

    def test_keys(self):
        keys = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertEqual(keys.key("timed_smoke"), "-")
        self.assertEqual(keys.key("missing_smoke"), "-")
        self.assertEqual(keys.key("alpha_smoke@variant"), "-")
        self.assertFalse(keys.dirty)
        first = keys.key("alpha_smoke")
        self.assertNotEqual(first, keys.key("beta_smoke"))
        self.assertEqual(first, test_cache.Keys(self.repo, str(self.tmp / "map.xml")).key("alpha_smoke"))
        # A tiers.txt line is the test's own input only; a process script is nobody's.
        (self.repo / "tests/tiers.txt").write_text(TIERS.replace("beta_smoke fast", "beta_smoke fast own"))
        (self.repo / "tools/land.sh").write_text("# changed\n")
        (self.repo / "assets/model.glb.import").write_text("rewritten by the importer\n")
        again = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertEqual(again.key("alpha_smoke"), first)
        self.assertNotEqual(again.key("beta_smoke"), keys.key("beta_smoke"))
        # An untracked file under a hashed folder, a deleted one and a committed change each give a new key.
        (self.repo / "data/new.json").write_text("{}\n")
        untracked = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertTrue(untracked.dirty)
        self.assertNotEqual(untracked.key("alpha_smoke"), first)
        (self.repo / "data/new.json").unlink()
        (self.repo / "data/thing.json").unlink()
        self.assertNotIn(test_cache.Keys(self.repo, "").key("alpha_smoke"), (first, untracked.key("alpha_smoke")))
        self.git("checkout", "-q", "--", "data/thing.json", "tests/tiers.txt")
        (self.repo / "tools/land.sh").unlink()
        (self.repo / "assets/model.glb.import").unlink()
        self.assertEqual(test_cache.Keys(self.repo, str(self.tmp / "map.xml")).key("alpha_smoke"), first)

    def test_the_budget_takes_the_nearest_and_then_the_shortest(self):
        steps = {"own_smoke": -1, "near_long": 1, "near_short": 1, "far_short": 2, "far_long": 2, "named": 3}
        seconds = {"own_smoke": 5000, "near_long": 700, "near_short": 100, "far_short": 50, "far_long": 400, "named": 20}
        kept, left = pick_tests.within_budget(steps, 900, seconds)
        self.assertEqual(kept, ["own_smoke"], "a changed test is kept whatever it costs, and its seconds count")
        kept, left = pick_tests.within_budget({k: v for k, v in steps.items() if k != "own_smoke"}, 900, seconds)
        self.assertEqual(kept, ["near_short", "near_long", "far_short", "named"])
        self.assertEqual(left, ["far_long"])

    def test_python_modules_of_a_change(self):
        (self.repo / "tools/maker.py").write_text("import helper\n")
        (self.repo / "tools/helper.py").write_text("# helper\n")
        (self.repo / "tests/test_maker.py").write_text("import maker\n")
        (self.repo / "tests/test_other.py").write_text("open('data/thing.json')\n")
        pick = lambda *files: pick_tests.python_modules(list(files), self.repo)  # noqa: E731
        self.assertEqual(pick("tools/helper.py"), ["tests.test_maker"])
        self.assertEqual(pick("tests/test_other.py", "docs/x.md"), ["tests.test_other"])
        self.assertEqual(pick("data/thing.json"), ["tests.test_other"])
        self.assertEqual(pick("src/thing.gd"), [])
        (self.repo / "tests/test_guard.py").write_text("# guards: data/*.json\n")
        self.assertEqual(pick("data/props/kits/new.json"), ["tests.test_guard"], "a folder's guard, by its line")
        self.assertEqual(pick("data/thing.json"), ["tests.test_guard", "tests.test_other"])
        self.assertEqual(pick("data/thing.bin", "src/data/x.json"), [])


MANIFEST = "# alpha\n# reads: data/thing.json\n# lists: data/folder\n# asks: data/maybe.json\n"


@unittest.skipUnless(shutil.which("strace"), "strace is not installed")
class Fine(Scratch):
    """The fine key: a test keyed on the list of what it touched when last recorded."""

    def setUp(self):
        super().setUp()
        (self.repo / "tests/alpha_smoke.gd").write_text(MANIFEST)
        (self.repo / "data/folder").mkdir()
        (self.repo / "data/folder/one.json").write_text("{}\n")
        self.commit("alpha reads, lists and asks")

    def kind(self, name="alpha_smoke", **env):
        said = self.run_in(sys.executable, "tools/test_cache.py", "kinds", f"--map={self.tmp / 'map.xml'}", name, **env).stdout
        return said.split()[1], said

    def record(self, *names):
        done, results = self.run_all("--record-deps", *(names or ("alpha_smoke",)))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.engine_ran()

    def ran(self, *args):
        done, results = self.run_all(*args, "alpha_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return self.engine_ran() == ["alpha_smoke"]

    def test_inside_the_list_runs_and_outside_it_stays_cached(self):
        kind, why = self.kind()
        self.assertEqual(kind, "coarse")
        self.assertIn("no recorded list", why)
        self.record()
        kind, why = self.kind()
        self.assertEqual(kind, "fine", why)
        sealed = list((self.repo / ".git/test-deps/sealed/alpha_smoke").glob("*.txt"))
        self.assertEqual(len(sealed), 1)
        entries = sealed[0].read_text().splitlines()
        self.assertEqual(entries[0], "# deps 2 test=alpha_smoke")
        for line in ("f data/thing.json", "d data/folder", "e data/maybe.json", "f tests/alpha_smoke.gd"):
            self.assertIn(line, entries)
        self.assertFalse([e for e in entries if "src/" in e or ".git/" in e], "run.sh's own reads must not be in the list")
        # The record run stored its pass: nothing runs now.
        self.assertFalse(self.ran())
        # Changes outside the list: a script it never opened, a new file in a folder it never listed, a commit.
        (self.repo / "src/thing.gd").write_text("# changed\n")
        (self.repo / "src/new.gd").write_text("# new\n")
        (self.repo / "tests/beta_smoke.gd").write_text("# another test changed\n")
        self.assertFalse(self.ran(), "a change outside the list must stay CACHED")
        self.commit("outside the list")
        self.assertFalse(self.ran())
        # The old key would have run it, and --coarse still does.
        self.assertTrue(self.ran("--coarse"))
        self.assertEqual(self.kind(TEST_CACHE_COARSE="1")[0], "coarse")
        # A file in the list.
        (self.repo / "data/thing.json").write_text('{"a": 2}\n')
        self.assertTrue(self.ran(), "a change to a listed file must run")
        kind, why = self.kind()
        self.assertEqual(kind, "coarse", "a list whose input changed is stale and must be refused")
        self.assertIn("changed since it was recorded", why)
        self.assertFalse(self.ran(), "cached under the coarse key meanwhile")
        (self.repo / "src/thing.gd").write_text("# changed again\n")
        self.assertTrue(self.ran(), "with a stale list every change counts again")

    def test_a_new_file_in_a_listed_folder_and_a_path_asked_about(self):
        self.record()
        (self.repo / "data/folder/two.json").write_text("{}\n")
        self.assertTrue(self.ran(), "a new file in a listed folder must run")
        self.record()
        self.assertEqual(self.kind()[0], "fine")
        self.assertFalse(self.ran())
        (self.repo / "data/folder/one.json").write_text('{"changed": 1}\n')
        self.assertFalse(self.ran(), "a listed folder's file that was never opened is only a name")
        (self.repo / "data/maybe.json").write_text("{}\n")
        self.assertTrue(self.ran(), "a path it asked about, now there, must run")
        self.record()
        # The test's own file and the files that frame every test are always in the key.
        (self.repo / "run.sh").write_text((self.repo / "run.sh").read_text() + "\n# changed\n")
        self.assertEqual(self.kind()[0], "coarse")
        self.assertTrue(self.ran())

    def test_lists_that_are_not_trusted(self):
        deps = self.repo / ".git/test-deps"
        deps.mkdir(parents=True)
        (deps / "alpha_smoke.txt").write_text("data/thing.json\nproject.godot\n")
        kind, why = self.kind()
        self.assertEqual(kind, "coarse")
        self.assertIn("made before 2026-10-07", why)
        self.record()
        folder = deps / "sealed/alpha_smoke"
        (sealed,) = folder.glob("*.txt")
        text = sealed.read_text()
        # Another version of list, a list with an entry taken out, a list under another name: none is taken.
        sealed.write_text(text.replace("# deps 2", "# deps 1"))
        self.assertEqual(self.kind()[0], "coarse")
        sealed.write_text(text.replace("f data/thing.json\n", ""))
        self.assertEqual(self.kind()[0], "coarse")
        sealed.write_text(text)
        self.assertEqual(self.kind()[0], "fine")
        # A trace that did not see the test's own file is not sealed at all.
        (deps / "beta_smoke.txt").write_text("# deps 2\nf data/thing.json\n")
        keys = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertEqual(test_cache.seal(keys, "beta_smoke", deps / "beta_smoke.txt"), "-")
        self.assertEqual(self.kind("timed_smoke")[0], "never")

    def test_each_tree_keeps_its_list(self):
        self.record()
        first = self.git("rev-parse", "HEAD")
        (self.repo / "data/thing.json").write_text('{"a": 3}\n')
        self.commit("the data changed")
        self.record()
        self.assertEqual(len(list((self.repo / ".git/test-deps/sealed/alpha_smoke").glob("*.txt"))), 2)
        self.assertFalse(self.ran())
        self.git("checkout", "-q", "--detach", first)
        self.assertEqual(self.kind()[0], "fine", "the earlier tree's list is still there for it")
        self.assertFalse(self.ran())

    def test_what_a_trace_touched(self):
        root = Path("/repo")
        trace = """
1 execve("/usr/bin/godot", ["godot"], 0x7ff /* 3 vars */) = 0
1 openat(AT_FDCWD, "/repo/src/a.gd", O_RDONLY|O_CLOEXEC) = 5
1 openat(AT_FDCWD, "/repo/src/missing.gd", O_RDONLY) = -1 ENOENT (No such file or directory)
2 openat(AT_FDCWD, "/repo/data/folder", O_RDONLY|O_NONBLOCK|O_CLOEXEC|O_DIRECTORY) = 6
2 newfstatat(AT_FDCWD, "/repo/data/folder", {st_mode=S_IFDIR|0755, st_size=4096, ...}, 0) = 0
2 access("/repo/assets/pack", F_OK) = -1 ENOENT (No such file or directory)
[pid 7] statx(AT_FDCWD, "/repo/src/a.gd", AT_STATX_SYNC_AS_STAT, STATX_ALL, {...}) = 0
1 openat(AT_FDCWD, "/repo/assets/tree.glb.import", O_RDONLY) = 7
1 openat(AT_FDCWD, "/repo/.godot/imported/tree.glb-0123.scn", O_RDONLY) = 8
1 openat(AT_FDCWD, "/repo/.git/HEAD", O_RDONLY) = 8
1 openat(AT_FDCWD, "relative/file.json", O_RDONLY <unfinished ...>
1 openat(9, "inside/an/open/folder", O_RDONLY) = 3
1 openat(AT_FDCWD, "/etc/passwd", O_RDONLY) = 3
1 unlink("/repo/data/removed.json") = 0
1 openat(AT_FDCWD, "/repo/data/../data/thing.json", O_RDONLY) = 3
"""
        self.assertEqual(pick_tests.touched(trace, root), [
            ("d", "data/folder"), ("e", "assets/pack"), ("f", "assets/tree.glb"), ("f", "assets/tree.glb.import"),
            ("f", "data/thing.json"), ("f", "relative/file.json"), ("f", "src/a.gd"), ("f", "src/missing.gd")])


class Gate(Scratch):
    def gate(self, *args):
        done = self.run_in("tools/quick_gate.sh", *args)
        return done.returncode, done.stdout + done.stderr

    def test_nothing_changed(self):
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), [])
        self.assertIn("PASSED", said)

    def test_the_gate_leaves_gate_json_and_run_all_summary_json(self):
        import json
        logs = self.tmp / "gate-out"
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/beta_smoke.gd").write_text("# changed\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "beta")
        done = self.run_in("tools/quick_gate.sh", "gamma_smoke", GATE_OUT_DIR=str(logs))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        gate = json.loads((logs / "gate.json").read_text())
        self.assertEqual((gate["status"], gate["verdict"], gate["logs"], gate["kind"]), (0, "PASSED", str(logs), "manual"))
        self.assertEqual(gate["head"], self.git("rev-parse", "HEAD"))
        self.assertTrue(gate["fingerprint"])
        self.assertEqual((gate["tests"]["passed"], gate["tests"]["total"]), (3, 3))
        self.assertTrue(gate["line"].startswith("quick_gate: PASSED"))
        summary = json.loads((logs / "tests/summary.json").read_text())
        self.assertEqual((summary["passed"], summary["total"], summary["failed"], summary["noslot"], summary["incomplete"]),
                         (3, 3, [], [], False))
        self.assertIn("3 of 3 passed", summary["line"])
        got = subprocess.run([sys.executable, str(REAL / "tools/gate_json.py"), "get", str(logs / "gate.json"), "tests.passed", "logs"],
                             capture_output=True, text=True)
        self.assertEqual(got.stdout.split(), ["3", str(logs)])

    def test_a_changed_script_a_changed_test_and_a_named_one(self):
        (self.repo / "src/thing.gd").write_text("# changed\n")
        (self.repo / "tests/new_smoke.gd").write_text("# new, untracked\n")
        (self.repo / "tests/new_smoke.gd.uid").write_text("uid://new\n")
        self.git("add", "tests/new_smoke.gd.uid")
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/beta_smoke.gd").write_text("# changed and committed\n")
        self.git("add", "tests/beta_smoke.gd")
        self.git("commit", "-q", "-m", "beta")
        code, said = self.gate("gamma_smoke")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), ["beta_smoke", "gamma_smoke", "new_smoke", "scripts_compile_smoke"])
        code, said = self.gate("gamma_smoke")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), [], "the second gate on the same tree runs no Godot")
        self.assertIn("4 of them CACHED", said)

    def test_a_changed_nightly_test_runs_only_when_named(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/perf_smoke.gd").write_text("# a check by the clock\n")
        (self.repo / "tests/perf_smoke.gd.uid").write_text("uid://perf\n")
        self.git("add", "tests/perf_smoke.gd.uid")
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("perf_smoke nightly idle\n")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertNotIn("perf_smoke", self.engine_ran())
        self.assertIn("perf_smoke is in the nightly, live or parked tier: not run unless named", said)
        done = self.run_in("tools/quick_gate.sh", "perf_smoke", TEST_IDLE_WAIT="0")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("perf_smoke", self.engine_ran())

    def test_the_always_pair_runs_when_a_script_or_data_changed(self):
        for name in ("architecture_smoke", "overlay_source_smoke"):
            (self.repo / "tests" / f"{name}.gd").write_text(f"# {name}\n")
        (self.repo / "tests/tiers.txt").write_text(TIERS + "architecture_smoke fast\noverlay_source_smoke fast\n")
        self.commit("the always pair")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        (self.repo / "TODO.md").write_text("only text\n")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), [], "text alone runs nothing")
        (self.repo / "data/thing.json").write_text('{"a": 2}\n')
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), ["architecture_smoke", "overlay_source_smoke"])
        self.git("checkout", "-q", "--", "data/thing.json")
        (self.repo / "src/thing.gd").write_text("# changed\n")
        code, said = self.gate()
        self.assertEqual(self.engine_ran(), ["architecture_smoke", "overlay_source_smoke", "scripts_compile_smoke"])
        # One of the pair red fails the gate.
        (self.repo / "tests/architecture_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("architecture_smoke 1", said)

    def test_a_failed_test_prints_its_error_lines(self):
        self.git("checkout", "-q", "-b", "work")
        lines = ["# FAIL", "# log: ok: fine", "# log: FAILED CHECK: the door is open", "# log:   at: res://a.gd:3"]
        lines += [f"# log: ERROR: line {n}" for n in range(12)]
        (self.repo / "tests/beta_smoke.gd").write_text("\n".join(lines) + "\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        shown = [line for line in said.splitlines() if line.startswith("quick_gate:   beta_smoke: ")]
        self.assertEqual(len(shown), 8, said)
        self.assertEqual(shown[0], "quick_gate:   beta_smoke: FAILED CHECK: the door is open")
        self.assertNotIn("ok: fine", said)
        self.assertTrue(said.strip().splitlines()[-1].startswith("quick_gate: FAILED in"), "the verdict stays last")

    def test_a_red_check_of_the_baked_world_waits_for_the_bake_and_any_other_red_still_fails(self):
        """NEEDS BAKE: the branch's own bake is pending (bake/stale.py exit 1), so the map test's red is the bake's to settle."""
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "bake/stale.py").write_text("import sys\nprint('bake data/world: stale from land')\nsys.exit(1)\n")
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("NEEDS BAKE: 1 check(s) of the baked world are red and wait for the package's bake (gamma_smoke)", said)
        self.assertTrue(said.strip().splitlines()[-1].startswith("quick_gate: PASSED in"), said)
        head = self.git("rev-parse", "HEAD")
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertEqual(record["bake_reds"], ["gamma_smoke"])
        self.assertEqual(record["needs_bake"], "bake data/world: stale from land")
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")   # a fast test reads no baked world
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertNotIn("NEEDS BAKE", said)
        (self.repo / "tests/beta_smoke.gd").write_text("# fine\n")
        (self.repo / "bake/stale.py").write_text("import sys\nprint('bake data/world: fresh')\nsys.exit(0)\n")
        code, said = self.gate()
        self.assertEqual(code, 1, "a fresh world: the map test's red is a failure")

    def test_only_godot_code_changed_the_probe_decides_whether_a_red_waits_for_the_bake(self):
        """2026-12-04: a change of an edges script (src/shared/rooms/way_sides.gd) made stale.py say 3, unknown until probed, and the
        gate could not class the baked world's red. Now the first such red asks stale.py --decide (the probe's one owner)."""
        self.git("checkout", "-q", "-b", "work")
        fake = ("import sys\nif '--decide' in sys.argv:\n    print('bake data/world: ' + %r)\n    sys.exit(%d)\n"
                "print('bake data/world: godot code changed (1 scripts): unknown until probed')\nsys.exit(3)\n")
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        (self.repo / "bake/stale.py").write_text(fake % ("stale: the probe says a Godot step's output changed", 1))
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("NEEDS BAKE: 1 check(s) of the baked world are red and wait for the package's bake (gamma_smoke)", said)
        self.assertIn("the probe says a Godot step's output changed", said)
        (self.repo / "bake/stale.py").write_text(fake % ("fresh (the Godot code change was probed now: outputs unchanged)", 0))
        code, said = self.gate()
        self.assertEqual(code, 1, "the probe found the outputs unchanged: the map test's red is a failure")
        self.assertNotIn("NEEDS BAKE", said)
        # the probe FAILED (Fable's F2): a Godot step of the bake fails with this code, the gate is red and names it
        (self.repo / "bake/stale.py").write_text(fake % ("FAILED: a Godot step of the bake fails with this code (exit 1; probe.log)", 4))
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertNotIn("NEEDS BAKE", said)
        self.assertIn("quick_gate: FAILED: the bake's Godot step fails with this code", said)

    def test_a_compile_error_is_one_report_and_the_other_godot_tests_do_not_run(self):
        """FIX.385: scripts_compile_smoke runs first and alone; red, the other Godot tests are not run nor counted."""
        (self.repo / "tests/scripts_compile_smoke.gd").write_text("# FAIL\n# log: SCRIPT ERROR: Parse Error: x\n")
        done, results = self.run_all("alpha_smoke", "gamma_smoke", "scripts_compile_smoke", "python_unittests")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(set(results), {"scripts_compile_smoke", "python_unittests"}, results)
        self.assertEqual(self.engine_ran(), ["scripts_compile_smoke"])
        self.assertIn("Not run: 2 Godot test(s), the scripts do not compile", done.stdout)
        self.assertIn("  scripts_compile_smoke: SCRIPT ERROR: Parse Error: x", done.stdout)
        self.assertIn("1 of 2 passed", done.stdout)
        (self.repo / "tests/scripts_compile_smoke.gd").write_text("# fine\n")
        done, results = self.run_all("--no-cache", "alpha_smoke", "gamma_smoke", "scripts_compile_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "gamma_smoke", "scripts_compile_smoke"])

    def test_a_compile_check_without_a_slot_is_not_a_compile_failure(self):
        """FIX.385: NOSLOT on the compile check says nothing of the scripts: the other tests still run, nothing says the
        scripts do not compile, and the run is 75 (no slot), not 1."""
        slot = self.repo / "tools/godot_slot.sh"
        slot.write_text("#!/bin/sh\nexit 75\n")
        done, results = self.run_all("alpha_smoke", "gamma_smoke", "scripts_compile_smoke")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertEqual(set(results), {"alpha_smoke", "gamma_smoke", "scripts_compile_smoke"}, results)
        for name in results:
            self.assertIn("NOSLOT", results[name])
        self.assertNotIn("do not compile", done.stdout + done.stderr)

    def test_a_worktree_that_is_not_ready_runs_no_test(self):
        """FIX.384: a worktree without what the main checkout has (a native library here) stops run_all with one NOT READY
        line and exit 75 (not a failure) before any test runs."""
        (self.repo / ".gitignore").write_text(".godot/\n__pycache__/\nnative/bin/\n")
        self.commit("ignore native")
        (self.repo / "native/bin").mkdir(parents=True)
        (self.repo / "native/bin/libx.so").write_text("so")
        wt = self.tmp / "wt"
        self.git("worktree", "add", "-q", "-b", "side", str(wt))
        done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={self.tmp / 'out-wt'}", "alpha_smoke", "python_unittests", cwd=wt)
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("run_all.sh: NOT READY (not a test failure)", done.stderr)
        self.assertIn("libx.so", done.stderr)
        self.assertEqual(self.engine_ran(), [])
        self.assertFalse((self.tmp / "out-wt/results.txt").exists())

    def test_a_killed_test_is_killed_never_waiting_for_the_bake(self):
        """Fable's lane-4 review (2026-12-04): a map test the HANG stopper ended (exit 143) was counted as NEEDS BAKE."""
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "bake/stale.py").write_text("import sys\nprint('bake data/world: stale from land')\nsys.exit(1)\n")
        for code, word in (("143", "KILLED"), ("124", "TIMED OUT")):
            with self.subTest(code=code):
                (self.repo / "tests/gamma_smoke.gd").write_text(f"# killed: {code}\n")
                said_code, said = self.gate()
                self.assertEqual(said_code, 1, said)
                self.assertIn(f"{word}: gamma_smoke (exit {code}", said)
                self.assertNotIn("NEEDS BAKE", said)
        self.assertIn("may be the branch's: run it alone", said, "a timeout is not sent back to re-gating")

    def test_a_killed_python_module_is_killed_never_waiting_for_the_bake(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "bake/stale.py").write_text("import sys\nprint('bake data/world: stale from land')\nsys.exit(1)\n")
        (self.repo / "tests/test_world_read.py").write_text(
            "import os, signal, unittest\nWORLD = 'data/world/'\nclass T(unittest.TestCase):\n"
            "    def test_it(self):\n        os.kill(os.getpid(), signal.SIGTERM)\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("KILLED: test_world_read (exit 143", said)
        self.assertNotIn("NEEDS BAKE", said)
        # The HANG stopper's line written since the gate began is shown under it; an older one is not.
        slots = Path(self.env["GODOT_SLOT_DIR"])
        slots.mkdir(parents=True, exist_ok=True)
        (slots / "runs.log").write_text(
            "2000-01-01T00:00:00 HANG: stopped pid 1 (old), a job running 999 s, over the 900 s cap, for package old (00:00)\n"
            "2999-01-01T00:00:00 HANG: stopped pid 2 (sh -c x), a job running 950 s, over the 900 s cap, for package p (00:00)\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("quick_gate:   2999-01-01T00:00:00 HANG: stopped pid 2", said)
        self.assertNotIn("package old", said)

    def test_run_all_names_the_error_lines_of_a_failed_test(self):
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n# log: FAILED CHECK: the door is open\n")
        done, results = self.run_all("beta_smoke")
        self.assertEqual(done.returncode, 1)
        self.assertIn("  beta_smoke: FAILED CHECK: the door is open", done.stdout)

    def test_a_pass_with_errors_is_explained(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/beta_smoke.gd").write_text("# log: ERROR: the pack is missing\n# log: ERROR: again\n")
        # two tests besides the compile check (which runs first and alone, FIX.385), so that they share a Godot
        (self.repo / "tests/alpha_smoke.gd").write_text("# alpha, changed\n")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        warns = [line for line in said.splitlines() if "WARN beta_smoke" in line]
        self.assertEqual(len(warns), 1, said)
        self.assertIn("(first: ERROR: the pack is missing)", warns[0])
        self.assertTrue(said.strip().splitlines()[-1].startswith("quick_gate: PASSED in"))

    def test_an_untracked_uid_file_fails_the_gate(self):
        (self.repo / "src/new.gd").write_text("# new\n")
        (self.repo / "src/new.gd.uid").write_text("uid://abc\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("1 untracked .uid file(s)", said)
        self.assertIn("src/new.gd.uid", said)
        self.assertIn("committed with it", said)
        self.git("add", "src/new.gd.uid")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("uid: none untracked", said)
        # An ignored folder's are nobody's.
        (self.repo / ".godot/x.gd.uid").write_text("uid://def\n")
        code, said = self.gate()
        self.assertEqual(code, 0, said)

    def test_a_new_script_without_a_tracked_uid_fails_the_gate_and_is_named(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "src/fresh.gd").write_text("# fresh\n")
        self.commit("add a script, no .uid (the import stub makes none)")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("importing once", said)
        self.assertIn("git add src/fresh.gd.uid", said)
        (self.repo / "src/fresh.gd.uid").write_text("uid://fresh\n")
        self.commit("the .uid")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("every new or renamed script has its .uid tracked", said)

    def test_an_unknown_test_name_stops_before_anything_runs(self):
        (self.repo / "tests/new_smoke.gd").write_text("# new\n")
        code, said = self.gate("alpha_smoke", "nosuch_smoke")
        self.assertEqual(code, 5, said)
        self.assertIn("no test tests/nosuch_smoke.gd", said)
        self.assertNotIn("files changed", said)
        self.assertEqual(self.engine_ran(), [])

    def test_a_conflict_marker_or_an_unmerged_index_is_refused(self):
        (self.repo / "src/thing.gd").write_text("a\n<<<<<<< HEAD\nb\n=======\nc\n>>>>>>> other\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("conflict markers", said)
        self.assertEqual(self.engine_ran(), [])
        self.git("checkout", "-q", "--", "src/thing.gd")
        self.git("checkout", "-q", "-b", "side")
        (self.repo / "src/thing.gd").write_text("# side\n")
        self.commit("side")
        self.git("checkout", "-q", "main")
        (self.repo / "src/thing.gd").write_text("# main\n")
        self.commit("main")
        merge = subprocess.run(["git", "merge", "side"], cwd=self.repo, env=self.env, capture_output=True, text=True)
        self.assertNotEqual(merge.returncode, 0)
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("unmerged paths", said)
        self.assertIn("src/thing.gd", said)
        self.assertEqual(self.engine_ran(), [])

    def test_a_stale_base_is_fetched_and_a_big_diff_still_runs(self):
        bare = self.tmp / "origin.git"
        self.git("init", "-q", "--bare", str(bare))
        self.git("remote", "add", "origin", str(bare))
        old = self.git("rev-parse", "HEAD")
        for i in range(5):
            (self.repo / f"data/m{i}.json").write_text("{}\n")
        self.commit("main moves")
        self.git("push", "-q", "origin", "main")
        self.git("update-ref", "refs/remotes/origin/main", old)
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "data/own.json").write_text("{}\n")
        self.commit("own")
        code, said = self.gate("--no-fetch")       # no cap on changed files (the user, 2026-11-30: "Remove the limit")
        self.assertEqual(code, 0, said)
        self.assertNotIn("stale or rewritten", said)
        self.assertIn("6 files changed against", said)
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("1 files changed against", said)

    def test_auto_dry_run_says_what_it_would_run_and_runs_nothing(self):
        (self.repo / "a.md").write_text("text\n")
        code, said = self.gate("--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("docs: 1 text file(s) only: no test", said)
        self.assertIn("dry run: nothing was run", said)
        (self.repo / "data/overlays").mkdir(parents=True, exist_ok=True)
        (self.repo / "data/overlays/heights_hand.json").write_text("{}\n")      # a bake input (bake/manifest.py)
        code, said = self.gate("--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("plan = bake", said)
        self.assertIn("trial bake: yes", said)
        self.assertEqual(self.engine_ran(), [])

    def test_auto_runs_the_picked_tests_and_the_record_names_them(self):
        (self.repo / "tests/alpha_smoke.gd").write_text("# changed\n")
        code, said = self.gate("--auto")
        self.assertEqual(code, 0, said)
        self.assertIn("plan = code", said)
        self.assertIn("alpha_smoke", self.engine_ran())
        head = self.git("rev-parse", "HEAD")
        record = self.repo / ".git/gate-results" / f"{head}.json"
        errors = " ".join(f.read_text() for f in self.tmp.glob("indemma-gate-*/record.err"))
        self.assertTrue(record.is_file(), f"every run leaves a record for HEAD: {errors}")
        self.assertIn('"dirty": true', record.read_text())

    def test_record_main_keeps_main_s_map_tier_per_sha_and_a_branch_is_compared_with_it(self):
        store = self.tmp / "gate-store"
        env = {"MUME_GATE_STORAGE": str(store)}
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        self.commit("gamma is red on main")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        done = self.run_in("tools/quick_gate.sh", "--record-main", "--no-fetch", **env)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        main = self.git("rev-parse", "HEAD")
        stored = json.loads((store / "main" / f"{main}.json").read_text())
        self.assertEqual(stored["reds"], ["gamma_smoke"])
        self.assertEqual(self.engine_ran(), ["gamma_smoke"], "the map tier only")
        results = self.tmp / "branch-results.txt"
        results.write_text("gamma_smoke 1 1s\nalpha_smoke 1 1s\nbeta_smoke 0 1s\n")
        done = self.run_in("python3", "tools/gate_results.py", "compare", str(results), **env)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("new on the branch 1: alpha_smoke; shared with main 1: gamma_smoke", done.stdout)
        # Not at origin/main, or dirty: refused.
        (self.repo / "src/thing.gd").write_text("# changed\n")
        done = self.run_in("tools/quick_gate.sh", "--record-main", "--no-fetch", **env)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)

    def test_a_broken_json_a_failing_test_and_a_failing_python_module(self):
        (self.repo / "data/thing.json").write_text('{"a": 1,}\n')
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("data/thing.json does not parse", said)
        self.git("checkout", "-q", "--", "data/thing.json")
        (self.repo / "tests/alpha_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("alpha_smoke 1", said)
        self.git("checkout", "-q", "--", "tests/alpha_smoke.gd")
        (self.repo / "tests/test_bad.py").write_text(
            "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        self.fail('no')\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: python (test_bad)", said)
        self.assertIn("test_bad: AssertionError: no", said, "the failed module's own log, not the tail of all of them")

    def test_the_gate_runs_a_process_per_picked_module_through_the_one_runner(self):
        """TEST.1: the gate and run_all share tools/py_tests.sh; neither runs unittest itself."""
        for script in ("tools/quick_gate.sh", "tests/run_all.sh"):
            text = (REAL / script).read_text()
            code = "\n".join(line for line in text.splitlines() if not line.lstrip().startswith("#"))
            self.assertEqual(code.count("tools/py_tests.sh "), 1, f"{script}: one call site of tools/py_tests.sh")
            self.assertNotIn("-m unittest", code, f"{script} runs no unittest of its own")
        shim = self.tmp / "shim"
        shim.mkdir()
        (shim / "python3").write_text(f'#!/bin/sh\necho "$*" >> "{self.tmp}/python3.log"\nexec "{sys.executable}" "$@"\n')
        (shim / "python3").chmod(0o755)
        for name in ("test_one", "test_two", "test_three"):
            (self.repo / f"tests/{name}.py").write_text(
                "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        pass\n")
        done = self.run_in("tools/quick_gate.sh", PATH=f"{shim}:{self.env['PATH']}", PYTHON_JOBS="2")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 0, said)
        self.assertIn("python: 3 modules passed (3 modules, 0 failed", said)
        runs = [line for line in (self.tmp / "python3.log").read_text().splitlines() if "-m unittest" in line]
        self.assertEqual(sorted(line.split()[-1] for line in runs), ["test_one.py", "test_three.py", "test_two.py"])
        self.assertEqual(len(runs), 3, "one process per module")
        times = (self.repo / ".git/python-durations").read_text().split()
        self.assertIn("test_two.py", times, "the run's times are kept for the next one's order")

    def test_a_guard_line_that_does_not_parse_fails_the_gate(self):
        (self.repo / "tests/test_guarded.py").write_text("# guards:data/*.json\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: the Python picker", said)


class Verifier(Scratch):
    def verifier(self, *args, **env):
        done = self.run_in("tools/verifier.sh", *args, **env)
        return done.returncode, done.stdout + done.stderr

    def status(self):
        return (self.repo / ".git/verifier/status").read_text()

    def test_green_then_the_landing_that_broke_a_test_is_named(self):
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        # Nothing red, and the one map test was not run: never a bare GREEN.
        self.assertIn("result: PARTIAL: fast 5 of 5, map 0 of 1, serial tests with their tiers (the map budget of 900 s)",
                      self.status())
        self.assertIn("not run this head: 1 tests", self.status())
        self.assertEqual((self.repo / ".git/verifier/runs" / self.git("rev-parse", "--short", "HEAD") / "not-run.txt")
                         .read_text().split(), ["gamma_smoke"])
        self.assertIn("alpha_smoke", self.engine_ran())
        # Four landings; the second breaks beta_smoke, and it stays broken.
        heads = []
        for i, change in enumerate(("src/one.gd", "tests/beta_smoke.gd", "src/three.gd", "src/four.gd")):
            (self.repo / change).write_text("# FAIL\n" if change.endswith("beta_smoke.gd") else f"# {i}\n")
            heads.append(self.commit(f"landing {i}"))
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("result: RED", status)
        self.assertIn("beta_smoke: broken by the landing", status)
        self.assertIn("landing 1", status)
        self.assertEqual((self.repo / ".git/verifier/red/beta_smoke").read_text().strip(), heads[1])
        reports = list((self.repo / ".git/verifier/reports").glob("*-beta_smoke.md"))
        self.assertEqual(len(reports), 1)
        report = reports[0].read_text()
        self.assertIn(heads[1], report)
        self.assertIn("reverted and landed nothing", report)
        # Nothing in the repository moved, and the worktree is back at the head.
        self.assertEqual(self.git("rev-parse", "main"), heads[3])
        self.assertEqual(self.git("rev-parse", "HEAD", cwd=self.tmp / "verifier-wt"), heads[3])
        self.assertEqual(self.git("status", "--porcelain"), "")
        # Still red at the next head: named again, not searched again; green again: forgotten.
        (self.repo / "src/five.gd").write_text("# 5\n")
        self.commit("landing 4")
        self.engine_ran()
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertIn("still red since the landing", self.status())
        self.assertEqual(self.engine_ran().count("beta_smoke"), 1)
        (self.repo / "tests/beta_smoke.gd").write_text("# mended\n")
        self.commit("landing 5")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/beta_smoke").exists())
        self.assertEqual(self.git("rev-parse", "HEAD"), (self.repo / ".git/verifier/last-green").read_text().strip())

    def config(self, text):
        folder = self.repo / ".git/verifier"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "config").write_text(text)

    def red(self, name):
        return (self.repo / ".git/verifier/red" / name).read_text().split()

    def test_the_whole_map_tier_by_the_config(self):
        self.config("# the desktop\njobs = 3\nmap = whole   # every map test\nstagger = 0\nnonsense = 1\nserial_every = many\n")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        status = self.status()
        self.assertIn("result: GREEN: fast 4 of 4, map 1 of 1, serial 1 of 1", status)
        self.assertIn("settings: jobs 3, map whole, serial idle (every 3), stagger 0, 1 slot(s) left free", status)
        self.assertNotIn("not run this head", status)
        self.assertEqual(sorted(set(self.engine_ran())), ["alpha_smoke", "beta_smoke", "gamma_smoke", "scripts_compile_smoke", "timed_smoke"])
        head = self.git("rev-parse", "HEAD")
        self.assertEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), head)
        self.assertIn("serial_every=many is not understood", said)
        # An option replaces the file's line; the status says what holds now.
        code, said = self.verifier("--status", "--map=budget", "--jobs=1")
        self.assertIn("settings now: jobs 1, map budget (900 s), serial with", said)
        code, said = self.verifier("--status")
        self.assertIn("settings now: jobs 3, map whole", said)
        # A map test no landing touches goes red (its file is no input of the picker's graph for src/): the whole
        # tier finds it, names the landing, and the report is one file.
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 0")
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        broke = self.commit("landing 1")
        (self.repo / "src/two.gd").write_text("# 2\n")
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("result: RED: fast 4 of 4, map 1 of 1, serial 1 of 1", status)
        self.assertIn("gamma_smoke: broken by the landing", status)
        self.assertEqual(self.red("gamma_smoke"), [broke])
        reports = list((self.repo / ".git/verifier/reports").glob("*-gamma_smoke.md"))
        self.assertEqual(len(reports), 1, "the report written when it was red twice is the one the search wrote again")
        self.assertIn(broke, reports[0].read_text())
        log = (self.repo / ".git/verifier/verifier.log").read_text()
        self.assertIn("gamma_smoke: RED TWICE at", log)
        self.assertLess(log.index("gamma_smoke: RED TWICE at"), log.index("gamma_smoke: broken by the landing"))
        self.assertNotEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), self.git("rev-parse", "HEAD"))

    def test_a_test_red_before_the_landings_is_remembered_and_run_again(self):
        # gamma is red at the first head already; in the budget mode nothing picks it there.
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        first = self.commit("gamma red from the start")
        code, said = self.verifier("--once", "--base=HEAD")
        self.assertEqual(code, 0, said)
        self.assertIn("result: PARTIAL", self.status())
        # The whole tier at the next head: red there, red at the last head verified, so not searched, and REMEMBERED.
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 0")
        code, said = self.verifier("--once", "--map=whole", "--serial=never")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("already red at the last head verified", status)
        self.assertIn("serial 1 not run this head (serial = never)", status)
        self.assertEqual(self.red("gamma_smoke"), ["before", first])
        # Back in the budget mode, a landing that picks no map test: gamma is run all the same, and said still red.
        (self.repo / "src/two.gd").write_text("# 2\n")
        self.commit("landing 1")
        self.engine_ran()
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertEqual(self.engine_ran().count("gamma_smoke"), 1, "run once, not searched again")
        self.assertIn("gamma_smoke: still red; it was red before the landings looked at", self.status())
        self.assertIn("result: RED: fast 5 of 5, map 1 of 1", self.status())
        code, said = self.verifier("--status")
        self.assertIn("gamma_smoke: red before the landings looked at", said)
        # Mended: forgotten.
        (self.repo / "tests/gamma_smoke.gd").write_text("# mended\n")
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/gamma_smoke").exists())

    def test_a_red_test_not_searched_is_searched_at_the_next_head(self):
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        base = self.git("rev-parse", "HEAD")
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")
        broke = self.commit("landing 0")
        code, said = self.verifier("--once", "--bisects=0")
        self.assertEqual(code, 1, said)
        self.assertIn("beta_smoke: red; not run again nor searched", self.status())
        self.assertEqual(self.red("beta_smoke")[:3], ["unknown", broke, base])
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 1")
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertIn("beta_smoke: broken by the landing", self.status())
        self.assertEqual(self.red("beta_smoke"), [broke], "searched from the base it had when it went red")
        # A test that left the tree is forgotten.
        self.git("rm", "-q", "tests/beta_smoke.gd")
        (self.repo / "tests/tiers.txt").write_text(TIERS.replace("beta_smoke fast\n", ""))
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/beta_smoke").exists())

    def test_the_serial_tests_wait_for_a_quiet_head_and_no_longer_than_the_third(self):
        self.config("jobs = 2\nmap = whole\nserial_every = 2\n")
        heads_dir = self.repo / ".git/verifier/heads"
        seen = self.repo / ".git/verifier/last-seen"
        status = self.repo / ".git/verifier/status"
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo, env={**self.env, "ENGINE_SLEEP": "3"},
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            deadline = time.time() + 100

            def wait_for(what, condition):
                while not condition():
                    self.assertLess(time.time(), deadline, what)
                    self.assertIsNone(loop.poll(), "the loop ended")
                    time.sleep(0.05)

            def in_the_map_tier(sha):
                text = status.read_text() if status.exists() else ""
                return sha[:7] in text and "phase: the whole map tier" in text

            heads = [self.git("rev-parse", "HEAD")]
            # A landing arrives while each of the first two heads is in its map tier.
            for i in range(2):
                wait_for(f"head {i} never reached its map tier", lambda: in_the_map_tier(heads[-1]))
                (self.repo / f"src/more{i}.gd").write_text(f"# {i}\n")
                heads.append(self.commit(f"landing {i}"))
            wait_for("the last head was never verified", lambda: seen.exists() and seen.read_text().strip() == heads[-1])
            said = [(heads_dir / f"{h[:7]}.txt").read_text() for h in heads]
            self.assertIn("serial 1 not run this head (a newer head waited; 1 head(s) without)", said[0])
            self.assertIn("result: GREEN: fast 4 of 4, map 1 of 1, serial 1 not run", said[0])
            self.assertIn("serial 1 of 1", said[1], "the second head in a row runs them whatever waits")
            self.assertIn("serial 1 of 1", said[2], "and a head nothing waits behind runs them")
            self.assertEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), heads[-1])
        finally:
            loop.terminate()
            try:
                loop.wait(timeout=20)
            except subprocess.TimeoutExpired:
                loop.kill()
                loop.wait()

    def test_first_starts_first(self):
        (self.repo / ".git/test-durations").write_text("gamma_smoke 100\ndelta_smoke 50\nomega_smoke 10\n")
        for name in ("delta_smoke", "omega_smoke"):
            (self.repo / "tests" / f"{name}.gd").write_text(f"# {name}\n")
        (self.repo / "tests/tiers.txt").write_text(TIERS + "delta_smoke map\nomega_smoke map\n")
        done, results = self.run_all("--first=omega_smoke,missing_smoke,delta_smoke", "gamma_smoke", "delta_smoke", "omega_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_log.read_text().split(), ["omega_smoke", "delta_smoke", "gamma_smoke"])
        self.engine_log.unlink()
        (self.repo / ".git/test-durations").write_text("gamma_smoke 100\ndelta_smoke 50\nomega_smoke 10\n")
        done, results = self.run_all("--no-cache", "gamma_smoke", "delta_smoke", "omega_smoke")
        self.assertEqual(self.engine_log.read_text().split(), ["gamma_smoke", "delta_smoke", "omega_smoke"])

    def test_one_instance_and_status(self):
        lock = self.repo / ".git/verifier/lock"
        lock.parent.mkdir(parents=True)
        with open(lock, "a") as held:
            fcntl.flock(held, fcntl.LOCK_EX)
            code, said = self.verifier("--once")
            self.assertEqual(code, 2, said)
            self.assertIn("already running", said)
            code, said = self.verifier("--status")
            self.assertEqual(code, 0)
            self.assertIn("verifier: running", said)
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertIn("nothing verified yet", said)

    @unittest.skipUnless(shutil.which("strace"), "strace is not installed")
    def test_it_records_the_lists_of_what_it_ran(self):
        code, said = self.verifier("--once", VERIFIER_RECORD_BUDGET="600")
        self.assertEqual(code, 0, said)
        self.assertIn("lists: 3 of 3 tests without a trusted list traced; now fine-keyed: 3; failed under the tracer: none",
                      self.status())
        # A landing that touches nothing a test opened: the whole head is CACHED, and nothing is traced again.
        self.engine_ran()
        (self.repo / "src/thing.gd").write_text("# changed\n")
        self.commit("a landing outside every list")
        code, said = self.verifier("--once", VERIFIER_RECORD_BUDGET="600")
        self.assertEqual(code, 0, said)
        self.assertEqual([n for n in self.engine_ran() if n != "timed_smoke"], [])
        self.assertNotIn("lists:", self.status())

    def test_the_loop_stops_at_once_and_starts_again(self):
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo, env=self.env,
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            status = self.repo / ".git/verifier/status"
            deadline = time.time() + 60
            while not (status.exists() and "state: idle" in status.read_text()):
                self.assertLess(time.time(), deadline, "the loop never verified the head")
                time.sleep(0.1)
            self.assertIn("result: PARTIAL", status.read_text())
            code, said = self.verifier("--once")
            self.assertEqual(code, 2, said)
            # A new head is picked up by the loop without anyone asking.
            (self.repo / "src/more.gd").write_text("# more\n")
            head = self.commit("a landing")
            seen = self.repo / ".git/verifier/last-seen"
            while seen.read_text().strip() != head:
                self.assertLess(time.time(), deadline, "the loop never saw the new head")
                time.sleep(0.1)
            loop.terminate()
            self.assertEqual(loop.wait(timeout=20), 143)
        finally:
            if loop.poll() is None:
                loop.kill()
                loop.wait()
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertIn("state: stopped", said)
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)


    def test_the_nightly_tier_once_a_day_at_the_last_head_when_idle(self):
        (self.repo / "tests/perf_smoke.gd").write_text("# perf_smoke\n")
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("perf_smoke nightly idle\n")
        head = self.commit("a nightly tier")
        # No Godot of anyone else's counts here: the machine's own would make the scratch wait.
        bin_dir = self.tmp / "bin"
        (bin_dir / "ps").write_text("#!/bin/sh\nexit 0\n")
        (bin_dir / "ps").chmod(0o755)
        self.config("nightly_hour = 0\nnightly_load = 100000\n")
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo, env={**self.env, "TEST_IDLE_WAIT": "0"},
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        last = self.repo / ".git/verifier/nightly/last"
        try:
            deadline = time.time() + 90
            while not last.exists():
                if time.time() > deadline:
                    log = self.repo / ".git/verifier/verifier.log"
                    runs = "".join(f.read_text() for f in (self.repo / ".git/verifier/nightly").glob("*.log"))
                    self.fail("the nightly tier never ran: " + (log.read_text()[-3000:] if log.exists() else "no log") + runs)
                time.sleep(0.2)
            time.sleep(3)
        finally:
            loop.terminate()
            loop.wait(timeout=20)
        words = last.read_text().split()
        self.assertEqual(words[1:3], [head, "0"], last.read_text())
        self.assertIn("1 of 1 passed", last.read_text())
        # Once a day: the loop kept going and did not run it again.
        self.assertEqual(self.engine_ran().count("perf_smoke"), 1)
        code, said = self.verifier("--status")
        self.assertIn("nightly: " + words[0], said)
        self.assertIn("nightly from 0:00", said)

    def test_stopped_in_the_middle_of_a_test_it_takes_the_test_with_it(self):
        loop = subprocess.Popen(["tools/verifier.sh", "--tests=gamma_smoke"], cwd=self.repo,
                                env={**self.env, "ENGINE_SLEEP": "300"}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        marker = Path(str(self.engine_log) + ".pid")
        try:
            deadline = time.time() + 60
            while not (marker.exists() and marker.read_text().strip()):
                self.assertLess(time.time(), deadline, "the test never started")
                time.sleep(0.1)
            engine = int(marker.read_text())
            loop.terminate()
            self.assertEqual(loop.wait(timeout=20), 143)
            for _ in range(100):
                if not Path(f"/proc/{engine}").exists():
                    break
                time.sleep(0.1)
            self.assertFalse(Path(f"/proc/{engine}").exists(), "the test's process outlived the verifier")
        finally:
            if loop.poll() is None:
                loop.kill()
                loop.wait()
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertFalse((self.repo / ".git/verifier/last-seen").exists(), "a head cut short must not count")


if __name__ == "__main__":
    unittest.main()
