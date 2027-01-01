"""The runner's verdicts, the result cache and the fine key without Godot (split from test_quick_gate): the real tests/run_all.sh, tools/test_cache.py and tools/pick_tests.py in a scratch repository (tests/quick_gate_support.py).

    python3 -m unittest tests.test_quick_gate_cache
"""
# preflight: change-only
import os
import re
import shutil
import subprocess
import sys
import time
import unittest
from pathlib import Path

from tests import part_cache_support
from tests.quick_gate_support import TIERS, MANIFEST, ParallelSuite, Scratch, pick_tests, test_cache


class Runner(Scratch):
    """Every requested test needs exactly one verdict before a run can succeed or cache passes."""

    def test_invalid_options_are_rejected_before_scheduling(self):
        for argument in ("--jobs=invalid", "--jobs=0", "--jobs=-1", "--tier=unknown", "--out=", "--typo",
                         "missing_smoke", "alpha_smoke@unknown", "test_missing.py"):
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
        self.assertEqual({name for name in names if "CACHED" in results[name]}, set(names[:3]))
        self.assertIn("5 of 5 passed", done.stdout)

    def test_named_python_does_not_read_or_write_the_suite_pass(self):
        done, _ = self.run_all("test_fine.py")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        done, results = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("CACHED", results["python_unittests"])
        (self.repo / "tests/test_extra.py").write_text("raise AssertionError('red')\n")
        self.commit("a red module")
        done, _ = self.run_all("test_extra.py")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)

    def test_a_crash_while_closing_stays_red_and_the_tests_not_begun_are_run(self):
        engine = Path(self.env["GODOT_BIN"])
        engine.write_text(engine.read_text().replace(
            '  done < "$list"\n  exit 0\n',
            '    [[ -e "$ENGINE_LOG.crashed" ]] || { touch "$ENGINE_LOG.crashed"; echo "@@shared restart rss over 1 MB after $name"; exit 134; }\n'
            '  done < "$list"\n  exit 0\n'))
        done, results = self.run_all("alpha_smoke", "beta_smoke")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "beta_smoke"])
        self.assertEqual(sorted(line.split()[0] for line in results.values()), ["0", "134"])
        self.assertIn("ended while closing", done.stdout)
        self.assertNotIn("INCOMPLETE", done.stderr)

    def test_a_second_run_is_refused_the_output_folder_of_a_running_one(self):
        out, hold = self.tmp / "shared-out", self.tmp / "go"
        env = {**self.env, "ENGINE_HOLD": str(hold), "ENGINE_HOLD_TEST": "timed_smoke"}
        command = ["tests/run_all.sh", "--no-cache", "--jobs=1", f"--out={out}", "timed_smoke"]
        first = subprocess.Popen(command, cwd=self.repo, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        try:
            limit = time.monotonic() + 60
            while not (self.engine_log.exists() and "timed_smoke" in self.engine_log.read_text()):
                self.assertLess(time.monotonic(), limit, "the first run never reached its engine")
                time.sleep(0.05)
            second = self.run_in("tests/run_all.sh", "--no-cache", "--jobs=1", f"--out={out}", "alpha_smoke")
            self.assertEqual(second.returncode, 5, second.stdout + second.stderr)
            self.assertIn("another run", second.stderr)
        finally:
            hold.touch()
            said = first.communicate(timeout=60)[0]
        self.assertEqual(first.returncode, 0, said)
        self.assertEqual([line.split()[0] for line in (out / "results.txt").read_text().splitlines()], ["timed_smoke"])

    def test_capture_is_opt_in_and_only_its_renderer_variants_run(self):
        (self.repo / "tests/draw_smoke.gd").write_text("extends SceneTree\n")
        (self.repo / "tests/tiers.txt").write_text(TIERS + "draw_smoke capture\ndraw_smoke@device capture -- --draw\n")
        self.commit("capture")
        done, results = self.run_all("--tier=all")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertFalse(any(n.startswith("draw_smoke") for n in results))
        done, results = self.run_all("--tier=capture")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(set(results), {"draw_smoke@device"})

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
        common = self.repo / ".git"
        self.assertIn("cached=2", (common / "test-runs.log").read_text().splitlines()[-1])
        done, results = self.run_all("--no-cache", "alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        self.assertNotIn("CACHED", results["alpha_smoke"])
        (self.repo / "src/thing.gd").write_text("# a script, changed\n")
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), [])
        os.utime(self.tmp / "map.xml", (1, 1))
        done, results = self.run_all("alpha_smoke")
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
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

    def settings_keys(self, **settings):
        script = """
import os
from pathlib import Path
from tools.test_cache import Keys
current = Keys(Path.cwd(), os.environ["MUME_MAP"])
print(current.coarse("alpha_smoke"), current.fine_key("alpha_smoke", []))
"""
        done = self.run_in(sys.executable, "-c", script, **settings)
        self.assertEqual(done.returncode, 0, done.stderr)
        coarse, fine = done.stdout.split()
        return coarse, fine

    def test_direct_and_runner_default_room_budgets_share_both_keys(self):
        self.env.pop("TEST_ROOM_BUDGET_GB", None)
        direct = self.settings_keys()
        for value in ("", "2"):
            self.assertEqual(self.settings_keys(TEST_ROOM_BUDGET_GB=value), direct)
        for left, right in zip(direct, self.settings_keys(TEST_ROOM_BUDGET_GB="3"), strict=True):
            self.assertNotEqual(left, right)

    def test_room_and_water_settings_change_both_keys(self):
        before = self.settings_keys()
        for name in ("TEST_ROOM_BUDGET_GB", "INDEMMA_ROOM_BUDGET_GB", "MUME_WATER"):
            for left, right in zip(before, self.settings_keys(**{name: "variant"}), strict=True):
                self.assertNotEqual(left, right, name)

    def test_parallel_settings_leave_the_parent_keys_unchanged(self):
        from concurrent.futures import ThreadPoolExecutor

        def parent_key():
            return test_cache.Keys(self.repo, str(self.tmp / "map.xml")).key("alpha_smoke")

        first = parent_key()
        with ThreadPoolExecutor(max_workers=2) as pool:
            probes = [pool.submit(self.settings_keys, TEST_ROOM_BUDGET_GB=value) for value in ("3", "4")]
            self.assertEqual(parent_key(), first)
            for left, right in zip(*(probe.result() for probe in probes), strict=True):
                self.assertNotEqual(left, right)
        self.assertEqual(parent_key(), first)

    def test_keys(self):
        keys = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertEqual(keys.key("timed_smoke"), "-")
        self.assertEqual(keys.key("missing_smoke"), "-")
        self.assertEqual(keys.key("alpha_smoke@variant"), "-")
        self.assertFalse(keys.dirty)
        first = keys.key("alpha_smoke")
        self.assertNotEqual(first, keys.key("beta_smoke"))
        self.assertEqual(first, test_cache.Keys(self.repo, str(self.tmp / "map.xml")).key("alpha_smoke"))
        (self.repo / "tests/tiers.txt").write_text(TIERS.replace("beta_smoke fast", "beta_smoke fast own"))
        (self.repo / "tools/land.sh").write_text("# changed\n")
        (self.repo / "assets/model.glb.import").write_text("rewritten by the importer\n")
        again = test_cache.Keys(self.repo, str(self.tmp / "map.xml"))
        self.assertEqual(again.key("alpha_smoke"), first)
        self.assertNotEqual(again.key("beta_smoke"), keys.key("beta_smoke"))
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

class Resumed(Scratch):
    """A landing's run holds a pass on the files the test touched (a stand-in strace writes the traces)."""

    def setUp(self):
        super().setUp()
        self.strace = part_cache_support.install(self.tmp / "bin")
        self.env["TEST_RECORD"] = "1"
        (self.repo / "data/folder").mkdir()
        (self.repo / "data/folder/one.json").write_text("{}\n")
        (self.repo / "data/room.json").write_text("{}\n")
        (self.repo / "tests/alpha_smoke.gd").write_text(MANIFEST)
        (self.repo / "tests/beta_smoke.gd").write_text("# beta\n# reads: data/room.json\n")
        self.commit("the tests")

    def land(self, *names):
        done, results = self.run_all(*(names or ("alpha_smoke", "beta_smoke")))
        return done, results, self.engine_ran()

    def test_only_the_changed_test_and_what_reads_the_change_is_asked(self):
        done, _, ran = self.land()
        self.assertEqual((done.returncode, ran), (0, ["alpha_smoke", "beta_smoke"]), done.stdout + done.stderr)
        self.assertIn("part: alpha_smoke asked\n", done.stdout)
        steps = (("tests/beta_smoke.gd", "# repaired\n# reads: data/room.json\n", ["beta_smoke"]),
                 ("data/room.json", '{"b": 1}\n', ["beta_smoke"]),
                 ("data/folder/two.json", "{}\n", ["alpha_smoke"]),
                 ("data/maybe.json", "{}\n", ["alpha_smoke"]),
                 ("src/thing.gd", "# another script\n", []))
        for path, text, asked in steps:
            with self.subTest(path=path):
                (self.repo / path).write_text(text)
                self.commit(path)
                done, results, ran = self.land()
                self.assertEqual((done.returncode, ran), (0, asked), done.stdout + done.stderr)
                for name in ("alpha_smoke", "beta_smoke"):
                    said = rf"(?m)^part: {name} asked$" if name in asked else rf"(?m)^part: {name} held from \d\d:\d\d$"
                    self.assertRegex(done.stdout, said)
                    self.assertEqual("CACHED" in results[name], name not in asked)

    def test_a_red_is_asked_until_it_passes(self):
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")
        self.commit("a red test")
        for _ in range(2):
            done, _, ran = self.land()
            self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
            self.assertIn("beta_smoke", ran)
            self.assertIn("part: beta_smoke asked\n", done.stdout)
        self.assertNotIn("alpha_smoke", ran)
        self.assertFalse((self.repo / ".git/test-deps/sealed/beta_smoke").exists())

    def test_a_run_without_a_slot_is_asked_again(self):
        slot = self.repo / "tools/godot_slot.sh"
        real = slot.read_text()
        slot.write_text("#!/bin/sh\nexit 75\n")
        for _ in range(2):
            done, _, ran = self.land("beta_smoke")
            self.assertEqual((done.returncode, ran), (75, []), done.stdout + done.stderr)
            self.assertIn("part: beta_smoke asked (no slot)\n", done.stdout)
        slot.write_text(real)
        done, _, ran = self.land("beta_smoke")
        self.assertEqual((done.returncode, ran), (0, ["beta_smoke"]), done.stdout + done.stderr)

    def test_a_test_that_is_red_only_under_the_tracer_passes_noted_and_is_never_held(self):
        self.strace.write_text("#!/bin/sh\nexit 9\n")
        done, results, ran = self.land("beta_smoke")
        self.assertEqual((done.returncode, ran), (0, ["beta_smoke"]), done.stdout + done.stderr)
        self.assertIn("beta_smoke failed under strace (exit 9) and passed without it", done.stdout)
        self.assertIn("TRACED-RED=9", results["beta_smoke"])
        for _ in range(2):
            self.assertEqual(self.land("beta_smoke")[2], ["beta_smoke"])
        self.assertFalse((self.repo / ".git/test-deps/sealed/beta_smoke").exists())
        self.assertEqual(list((self.repo / ".git/test-results").glob("*")) if (self.repo / ".git/test-results").exists() else [], [])

    def test_without_the_switch_nothing_is_traced_and_the_engine_is_not_wrapped(self):
        del self.env["TEST_RECORD"]
        log = self.tmp / "strace.log"
        self.env["STRACE_LOG"] = str(log)
        for _ in range(2):
            done, _, ran = self.land("beta_smoke")
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertNotIn("no strace here", done.stdout)
        self.assertFalse(log.exists())
        self.assertEqual(ran, [])
        self.env["TEST_RECORD"] = "1"
        (self.repo / "src/thing.gd").write_text("# another script\n")
        self.commit("elsewhere")
        self.land("beta_smoke")
        self.assertTrue(log.exists())

    def test_a_pass_older_than_a_day_is_asked_again(self):
        self.land("beta_smoke")
        self.assertEqual(self.land("beta_smoke")[2], [])
        for entry in (self.repo / ".git/test-results").iterdir():
            entry.write_text(re.sub(r"when=\d{4}", "when=2020", entry.read_text()))
        self.assertEqual(self.land("beta_smoke")[2], ["beta_smoke"])

    def test_without_a_tracer_a_pass_is_held_on_the_identical_tree_alone(self):
        self.strace.unlink()
        self.env["PATH"] = str(self.bare_path())
        done, _, _ = self.land()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("no strace here", done.stdout)
        self.assertEqual(self.land()[2], [])
        (self.repo / "src/thing.gd").write_text("# another script\n")
        self.commit("elsewhere")
        self.assertEqual(self.land()[2], ["alpha_smoke", "beta_smoke"])

    def bare_path(self):
        folder = self.tmp / "tools-without-strace"
        folder.mkdir()
        for place in self.env["PATH"].split(":"):
            for tool in Path(place).iterdir() if Path(place).is_dir() else ():
                if tool.name != "strace" and not (folder / tool.name).is_symlink():
                    (folder / tool.name).symlink_to(tool)
        return folder


class Trace(Scratch):
    """What a Godot run's strace trace is taken to say, from text alone."""

    def test_a_new_uid_or_import_file_in_a_listed_folder_counts(self):
        (self.repo / "data/folder").mkdir()
        (self.repo / "data/folder/one.json").write_text("{}\n")
        self.commit("a folder")
        seen = [test_cache.Keys(self.repo, "")._state("d", "data/folder")]
        for name in ("data/folder/two.gd.uid", "data/folder/three.png.import"):
            (self.repo / name).write_text("uid://abc\n")
            seen.append(test_cache.Keys(self.repo, "")._state("d", "data/folder"))
        self.assertEqual(len(set(seen)), 3)

    def test_a_compiled_python_file_is_a_read_of_the_source_beside_it(self):
        root = self.tmp / "pyc-root"
        (root / "tools/__pycache__").mkdir(parents=True)
        (root / "tools/helper.py").write_text("X = 1\n")
        trace = f"""
1 openat(AT_FDCWD, "{root}/tools/__pycache__/helper.cpython-312.pyc", O_RDONLY|O_CLOEXEC) = 3
1 openat(AT_FDCWD, "{root}/tools/__pycache__", O_RDONLY|O_DIRECTORY) = 4
1 +++ exited with 0 +++
"""
        self.assertEqual(pick_tests.touched(trace, root), [("f", "tools/helper.py")])
        for name in ("gone.cpython-312.pyc", "helper.pyc", "he.lper.cpython-312.pyc"):
            with self.subTest(name), self.assertRaises(ValueError):
                pick_tests.touched(trace.replace("helper.cpython-312.pyc", name), root)

    def reading(self, *lines):
        root = self.tmp / "read-root"
        (root / "data/sub").mkdir(parents=True, exist_ok=True)
        text = "".join(f"1 {line.replace('ROOT', str(root))}\n" for line in lines) + "1 +++ exited with 0 +++\n"
        self.assertEqual(pick_tests.whole(text), "", text)
        return root, text

    def test_a_read_below_a_folder_handle_is_placed_by_the_name_strace_gives_it(self):
        root, text = self.reading('openat(5<ROOT/data>, "x.json", O_RDONLY) = 3')
        self.assertEqual(pick_tests.touched(text, root), [("f", "data/x.json")])
        root, text = self.reading('openat(5, "x.json", O_RDONLY) = 3')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)
        root, text = self.reading('openat(5<pipe:[9]>, "x.json", O_RDONLY) = 3')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_relative_read_is_placed_by_the_working_directory_strace_gives_it(self):
        away = 'chdir("/srv/user/.local/share/godot/logs") = 0'
        root, text = self.reading(away, 'openat(AT_FDCWD</srv/user/.local/share/godot/logs>, "x.json", O_RDONLY) = 3',
                                  'openat(AT_FDCWD<ROOT/data>, "x.json", O_RDONLY) = 3', 'newfstatat(AT_FDCWD<ROOT>, "y.json", {}, 0) = 0')
        self.assertEqual(pick_tests.touched(text, root), [("e", "y.json"), ("f", "data/x.json")])
        root, text = self.reading(away, 'stat("y.json", {}) = 0')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_change_of_working_directory_that_is_put_back_is_recorded(self):
        for there in ("ROOT/data", "/srv/user/.local/share/godot/logs"):
            with self.subTest(there):
                away = [f'chdir("{there}") = 0', 'openat(AT_FDCWD, "ROOT/data/y.json", O_RDONLY) = 3']
                back = ['chdir("ROOT") = 0', 'openat(AT_FDCWD, "x.json", O_RDONLY) = 3']
                root, text = self.reading(*away, *back)
                self.assertEqual(pick_tests.touched(text, root), [("f", "data/y.json"), ("f", "x.json")])
                root, text = self.reading(*away, back[1], back[0])
                with self.assertRaises(ValueError):
                    pick_tests.touched(text, root)
                root, text = self.reading(*away, back[0])
                with self.assertRaises(ValueError):
                    pick_tests.touched(text + '2 openat(AT_FDCWD, "x.json", O_RDONLY) = 3\n', root)

    def test_a_change_of_working_directory_is_unrecorded_unless_it_stays_in_the_root(self):
        for line in ('chdir("data") = 0', 'fchdir(5<ROOT/data>) = 0', 'fchdir(5) = 0'):
            with self.subTest(line):
                root, text = self.reading(line, 'openat(AT_FDCWD, "x.json", O_RDONLY) = 3')
                with self.assertRaises(ValueError):
                    pick_tests.touched(text, root)
        root, text = self.reading('chdir("data") = -1 ENOENT (No such file or directory)',
                                  'chdir("ROOT") = 0', 'openat(AT_FDCWD, "x.json", O_RDONLY) = 3')
        self.assertEqual(pick_tests.touched(text, root), [("f", "x.json")])

    def test_a_path_through_a_link_that_leaves_the_repository_is_unrecorded(self):
        root, text = self.reading('openat(AT_FDCWD, "ROOT/data/out/x.json", O_RDONLY) = 3')
        (self.tmp / "elsewhere").mkdir(exist_ok=True)
        (root / "data/out").symlink_to(self.tmp / "elsewhere")
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)
        (root / "data/out").unlink()
        (root / "data/out").symlink_to(root / "data/sub")
        self.assertEqual(pick_tests.touched(text, root), [("f", "data/out/x.json")])

    def test_a_read_by_a_name_outside_that_leads_into_the_repository_is_placed(self):
        root, text = self.reading('openat(AT_FDCWD, "ALIAS/x.json", O_RDONLY) = 3')
        alias = self.tmp / "alias-into-root"
        alias.symlink_to(root / "data")
        text = text.replace("ALIAS", str(alias))
        self.assertEqual(pick_tests.touched(text, root), [("f", "data/x.json")])

    def test_a_read_through_a_link_the_test_made_is_unrecorded_wherever_the_link_is_afterwards(self):
        read = 'openat(AT_FDCWD, "/scratch/{}/x.json", O_RDONLY) = 3'
        for lines in (('symlink("ROOT/data", "/scratch/a") = 0', read.format("a"), 'unlink("/scratch/a") = 0'),
                      ('symlinkat("ROOT/data", AT_FDCWD<ROOT>, "/scratch/a") = 0', read.format("a")),
                      ('symlinkat("ROOT/data", 5</scratch>, "a") = 0', read.format("a")),
                      ('symlink("ROOT/data", "/scratch/a") = 0', 'rename("/scratch/a", "/scratch/b") = 0', read.format("b")),
                      ('symlink("ROOT/data", "/scratch/a/in") = 0', 'renameat2(AT_FDCWD<ROOT>, "/scratch/a", AT_FDCWD<ROOT>, "/scratch/b", 0) = 0',
                       read.format("b/in")),
                      ('renameat2(AT_FDCWD<ROOT>, "/scratch/a", AT_FDCWD<ROOT>, "/scratch/b", RENAME_EXCHANGE) = 0',),
                      ('symlinkat("ROOT/data", 5, "a") = 0',)):
            with self.subTest(lines):
                root, text = self.reading(*lines)
                with self.assertRaises(ValueError):
                    pick_tests.touched(text, root)
        root, text = self.reading('symlink("ROOT/data", "/scratch/a") = -1 EEXIST (File exists)', 'rename("/scratch/c", "/scratch/d") = 0',
                                  read.format("d"), 'openat(AT_FDCWD, "ROOT/x.json", O_RDONLY) = 3')
        self.assertEqual(pick_tests.touched(text, root), [("f", "x.json")])

    def test_a_read_through_a_handle_of_a_process_is_unrecorded(self):
        for path in ("/proc/self/fd/5/x.json", "/proc/self/cwd/x.json", "/proc/77/root/x.json", "/proc/self/cwd/../x.json", "/proc/./self/cwd/x.json", "//proc//self/cwd/x.json", "/dev/fd/5/x.json"):
            with self.subTest(path):
                root, text = self.reading(f'openat(AT_FDCWD, "{path}", O_RDONLY) = 3')
                with self.assertRaises(ValueError):
                    pick_tests.touched(text, root)
        root, text = self.reading('openat(AT_FDCWD, "/proc/self/fd", O_RDONLY|O_DIRECTORY) = 3', 'readlink("/proc/self/fd/5", "x", 9) = 1',
                                  'openat(AT_FDCWD, "/proc/self/maps", O_RDONLY) = 3', 'openat(AT_FDCWD, "/dev/fd/63", O_RDONLY) = 3')
        self.assertEqual(pick_tests.touched(text, root), [])

    def test_an_open_counts_for_the_file_the_kernel_names_whatever_way_led_there(self):
        for line in ('openat(AT_FDCWD</>, "/scratch/gone/x.json", O_RDONLY) = 3<ROOT/data/x.json>',
                     'open("/scratch/gone/../x.json", O_RDONLY) = 3<ROOT/data/x.json>(deleted)'):
            with self.subTest(line):
                root, text = self.reading(line)
                self.assertEqual(pick_tests.touched(text, root), [("f", "data/x.json")])
        root, text = self.reading('openat(AT_FDCWD</>, "/proc/self/cwd", O_RDONLY|O_DIRECTORY) = 3<ROOT/data>',
                                  'openat(AT_FDCWD</>, "/scratch/a", O_RDONLY <unfinished ...>', '<... openat resumed>) = 4<ROOT/x.json>',
                                  'openat(AT_FDCWD</>, "/scratch/b", O_RDONLY) = 5</scratch/b>')
        self.assertEqual(pick_tests.touched(text, root), [("d", "data"), ("f", "x.json")])
        root, text = self.reading('openat(AT_FDCWD</>, "/scratch/a", O_RDONLY) = 3<ROOT/x (deleted)>')
        self.assertEqual(pick_tests.touched(text, root), [("f", "x (deleted)")])
        root, text = self.reading('openat(AT_FDCWD</>, "/scratch/a", O_RDONLY) = 3<ROOT/.git/HEAD>')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_second_name_for_a_file_of_the_repository_is_unrecorded(self):
        root, text = self.reading('link("ROOT/x.json", "/scratch/a") = 0')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_path_that_turns_back_behind_a_link_is_unrecorded(self):
        root, text = self.reading('openat(AT_FDCWD, "ROOT/turn/../x.json", O_RDONLY) = 3')
        (self.tmp / "far/deep").mkdir(parents=True, exist_ok=True)
        self.assertEqual(pick_tests.touched(text, root), [("f", "x.json")])
        (root / "turn").symlink_to(self.tmp / "far/deep")
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_name_strace_escapes_is_the_files_own_name(self):
        root, text = self.reading(r'openat(AT_FDCWD, "ROOT/data/\303\251.json", O_RDONLY) = 3', r'openat(5<ROOT/\303\251>, "y.json", O_RDONLY) = 3')
        self.assertEqual(pick_tests.touched(text, root), [("f", "data/\u00e9.json"), ("f", "\u00e9/y.json")])
        root, text = self.reading(r'openat(AT_FDCWD, "ROOT/data/a\nb.json", O_RDONLY) = 3')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_change_of_working_directory_another_process_cuts_in_two_is_not_missed(self):
        root, text = self.reading('chdir("ROOT/data" <unfinished ...>', 'openat(AT_FDCWD, "x.json", O_RDONLY) = 3')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_a_read_of_the_git_state_is_unrecorded(self):
        for call in ('openat(AT_FDCWD, "ROOT/.git/HEAD", O_RDONLY) = 3', 'newfstatat(AT_FDCWD, ".git", {}, 0) = 0'):
            with self.subTest(call):
                root, text = self.reading(call)
                with self.assertRaises(ValueError):
                    pick_tests.touched(text, root)

    def test_a_network_connection_is_unrecorded_and_a_socket_outside_the_repository_is_not(self):
        inet = 'connect(4, {sa_family=AF_INET, sin_port=htons(80), sin_addr=inet_addr("1.2.3.4")}, 16) = 0'
        root, text = self.reading(inet)
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)
        root, text = self.reading('connect(4, {sa_family=AF_UNIX, sun_path="/run/display/X99"}, 20) = 0')
        self.assertEqual(pick_tests.touched(text, root), [])
        root, text = self.reading('connect(4, {sa_family=AF_UNIX, sun_path="ROOT/data/s.sock"}, 20) = 0')
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_an_unfinished_open_the_reader_cannot_place_is_unrecorded(self):
        root = self.tmp / "read-root"
        text = '1 openat(5, "x.json", O_RDONLY <unfinished ...>\n1 <... openat resumed>) = 3\n1 +++ exited with 0 +++\n'
        with self.assertRaises(ValueError):
            pick_tests.touched(text, root)

    def test_the_runner_asks_strace_to_name_folder_handles_and_to_show_connections(self):
        script = (Path(__file__).resolve().parents[1] / "tests/run_all.sh").read_text()
        line = next(x for x in script.splitlines() if "INDEMMA_ENGINE_WRAP=strace" in x)
        for word in (" -y ", " -q ", "%file", "fchdir", "connect"):
            self.assertIn(word, line)
        self.assertNotIn("-qq", line)

    def test_a_trace_is_kept_only_whole(self):
        whole = '1 clone(child_stack=NULL, flags=SIGCHLD) = 2\n2 openat(AT_FDCWD, "/repo/a.json", O_RDONLY) = 3\n1 +++ exited with 0 +++\n2 +++ exited with 0 +++\n'
        self.assertEqual(pick_tests.whole(whole), "")
        for cut in (whole.replace("2 +++ exited with 0 +++\n", ""), whole.rstrip("\n"), whole.replace("= 3", "= "),
                    whole + "garbage that is no call\n", whole.replace('"/repo/a.json"', '"/repo/a.js"...')):
            self.assertNotEqual(pick_tests.whole(cut), "", cut)
        trace = self.tmp / "godot.strace"
        trace.write_text(whole.replace("2 +++ exited with 0 +++\n", ""))
        done = self.run_in(sys.executable, "tools/pick_tests.py", f"--record={trace}")
        self.assertEqual((done.returncode, done.stdout), (1, ""))
        self.assertIn("no list kept", done.stderr)
        trace.write_text(whole)
        done = self.run_in(sys.executable, "tools/pick_tests.py", f"--record={trace}")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertTrue(done.stdout.startswith("# deps 2"))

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
1 openat(AT_FDCWD, "relative/file.json", O_RDONLY <unfinished ...>
1 openat(9</repo/src>, "below.gd", O_RDONLY) = 3
1 openat(AT_FDCWD, "/etc/passwd", O_RDONLY) = 3
1 unlink("/repo/data/removed.json") = 0
1 openat(AT_FDCWD, "/repo/data/../data/thing.json", O_RDONLY) = 3
"""
        self.assertEqual(pick_tests.touched(trace, root), [
            ("d", "data/folder"), ("e", "assets/pack"), ("f", "assets/tree.glb"), ("f", "assets/tree.glb.import"),
            ("f", "data/thing.json"), ("f", "relative/file.json"), ("f", "src/a.gd"), ("f", "src/below.gd"),
            ("f", "src/missing.gd")])

    def test_a_trace_that_read_the_git_state_makes_no_list(self):
        with self.assertRaisesRegex(ValueError, "it reads the git state: .git/HEAD"):
            pick_tests.touched('1 openat(AT_FDCWD, "/repo/.git/HEAD", O_RDONLY) = 8\n', Path("/repo"))

    def test_a_path_below_a_folder_the_trace_does_not_name_makes_no_list(self):
        with self.assertRaisesRegex(ValueError, "a folder the trace does not name"):
            pick_tests.touched('1 openat(9, "inside/an/open/folder", O_RDONLY) = 3\n', Path("/repo"))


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
        self.assertFalse(self.ran())
        (self.repo / "src/thing.gd").write_text("# changed\n")
        (self.repo / "src/new.gd").write_text("# new\n")
        (self.repo / "tests/beta_smoke.gd").write_text("# another test changed\n")
        self.assertFalse(self.ran(), "a change outside the list must stay CACHED")
        self.commit("outside the list")
        self.assertFalse(self.ran())
        self.assertTrue(self.ran("--coarse"))
        self.assertEqual(self.kind(TEST_CACHE_COARSE="1")[0], "coarse")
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
        sealed.write_text(text.replace("# deps 2", "# deps 1"))
        self.assertEqual(self.kind()[0], "coarse")
        sealed.write_text(text.replace("f data/thing.json\n", ""))
        self.assertEqual(self.kind()[0], "coarse")
        sealed.write_text(text)
        self.assertEqual(self.kind()[0], "fine")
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


def load_tests(loader, standard_tests, pattern):
    return ParallelSuite(standard_tests, heavy={
        "test_only_the_changed_test_and_what_reads_the_change_is_asked",
        "test_inside_the_list_runs_and_outside_it_stays_cached",
        "test_second_run_is_cached_and_an_input_runs_it_again",
        "test_a_new_file_in_a_listed_folder_and_a_path_asked_about",
        "test_the_nightly_tier_runs_only_when_asked_and_is_never_cached",
        "test_a_test_that_is_red_only_under_the_tracer_passes_noted_and_is_never_held",
    })


if __name__ == "__main__":
    unittest.main()
