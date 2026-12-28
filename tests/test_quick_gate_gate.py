"""The quick gate without Godot: the real tools/quick_gate.sh in a scratch repository (tests/quick_gate_support.py).

    python3 -m unittest tests.test_quick_gate_gate
"""
# preflight: change-only
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tests.quick_gate_support import REAL, TIERS, ParallelSuite, Scratch
from tests.status_support import board_writes, parent_board


class Gate(Scratch):
    def gate(self, *args):
        done = self.run_in("tools/quick_gate.sh", *args)
        return done.returncode, done.stdout + done.stderr

    def test_nothing_changed(self):
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), [])
        self.assertIn("PASSED", said)

    def test_every_gate_scans_the_tracked_files_for_a_home_folder(self):
        scans = ("no_committed_file_spells_a_machine", "no_data_file_names_a_home_folder", "every_exemption_is_still_used")
        (self.repo / "tests/test_store_paths.py").write_text(
            "# reads: world\nimport pathlib\nimport unittest\nclass Guard(unittest.TestCase):\n" + "".join(
                f"    def test_{name}(self):\n        self.assertFalse(pathlib.Path('{name}').exists(), 'kept.gd: line 7')\n"
                for name in scans))
        self.commit("the scan")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertIn("home paths: none", said)
        for name in scans:
            with self.subTest(scan=name):
                (self.repo / name).write_text("")
                code, said = self.gate()
                self.assertEqual(code, 1, said)
                self.assertIn("FAILED: a tracked file spells a home folder", said)
                self.assertIn("kept.gd: line 7", said)
                (self.repo / name).unlink()

    def test_the_gate_after_a_bake_scans_too_because_a_bake_writes_tracked_files(self):
        (self.repo / "tests/test_store_paths.py").write_text(
            "import pathlib\nimport unittest\nclass Guard(unittest.TestCase):\n" + "".join(
                f"    def test_{name}(self):\n        self.assertFalse(pathlib.Path('baked').exists())\n"
                for name in ("no_committed_file_spells_a_machine", "no_data_file_names_a_home_folder", "every_exemption_is_still_used")))
        head = self.commit("the scan")
        (self.repo / "baked").write_text("")
        done = self.run_in("tools/quick_gate.sh", "--no-fetch", "--no-cache", f"--base={head}", GATE_MAIN_REF=head, GATE_PHASE="after")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("FAILED: a tracked file spells a home folder", done.stdout)

    def test_a_gate_without_the_scan_says_so_and_fails(self):
        (self.repo / "tests/test_store_paths.py").unlink()
        self.commit("no scan")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("home paths: NOT scanned", said)

    def test_the_gate_leaves_gate_json_and_run_all_summary_json(self):
        logs = self.tmp / "gate-out"
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/beta_smoke.gd").write_text("# changed\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "beta")
        done = self.run_in("tools/quick_gate.sh", "gamma_smoke", GATE_OUT_DIR=str(logs))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        gate = json.loads((logs / "gate.json").read_text())
        self.assertEqual((gate["status"], gate["verdict"], gate["logs"], gate["kind"]), (0, "PASSED", str(logs), "named"))
        self.assertEqual(gate["head"], self.git("rev-parse", "HEAD"))
        self.assertTrue(gate["fingerprint"])
        self.assertEqual((gate["tests"]["passed"], gate["tests"]["total"]), (1, 1))
        self.assertTrue(gate["line"].startswith("quick_gate: PASSED"))
        summary = json.loads((logs / "tests/summary.json").read_text())
        self.assertEqual((summary["passed"], summary["total"], summary["failed"], summary["noslot"], summary["incomplete"]),
                         (1, 1, [], [], False))
        self.assertIn("1 of 1 passed", summary["line"])
        got = subprocess.run([sys.executable, str(REAL / "tools/gate_json.py"), "get", str(logs / "gate.json"), "tests.passed", "logs"],
                             capture_output=True, text=True)
        self.assertEqual(got.stdout.split(), ["1", str(logs)])

    def test_a_named_gate_skips_automatic_godot_and_python_tests(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "src/thing.gd").write_text("changed\n")
        (self.repo / "tests/beta_smoke.gd").write_text("changed\n")
        (self.repo / "tests/test_fine.py").write_text(
            "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        self.fail('picker ran')\n")
        head = self.commit("changed script and tests")
        code, said = self.gate("--auto", "gamma_smoke", "alpha_smoke")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), ["alpha_smoke", "gamma_smoke"])
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertEqual(record["named"], ["gamma_smoke", "alpha_smoke"])
        self.assertFalse(record["full_gate"])
        refused = self.run_in("python3", "tools/gate_results.py", "accept")
        self.assertEqual(refused.returncode, 1, refused.stdout + refused.stderr)
        self.assertIn("not a full gate", refused.stdout)

    def test_a_gate_waits_for_its_token_and_a_package_member_takes_none(self):
        tokens = self.tmp / "tokens"
        tokens.mkdir()
        ahead = subprocess.Popen(["sleep", "60"])
        self.addCleanup(ahead.wait)
        self.addCleanup(ahead.kill)
        born = Path(f"/proc/{ahead.pid}/stat").read_text().rsplit(") ", 1)[1].split()[19]
        (tokens / f"{1:016d}{ahead.pid:08d}").write_text(f"{ahead.pid} {born}\n")
        wait = dict(GATE_TOKEN_DIR=str(tokens), GATE_TOKENS="1", GATE_TOKEN_WAIT="1", GATE_TOKEN_POLL="0.05")
        done = self.run_in("tools/quick_gate.sh", "alpha_smoke", **wait)
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO GATE TOKEN", done.stdout)
        self.assertEqual(self.engine_ran(), [])
        self.assertEqual(len(list(tokens.iterdir())), 1)
        done = self.run_in("tools/quick_gate.sh", "alpha_smoke", GODOT_SLOT_PACKAGE="1", **wait)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_ran(), ["alpha_smoke"])
        ahead.kill()
        ahead.wait()
        done = self.run_in("tools/quick_gate.sh", "alpha_smoke", **wait)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(list(tokens.iterdir()), [], "the stale token is removed and the gate's own given back")

    def test_full_gate_can_add_tests_for_landing(self):
        (self.repo / "tests/beta_smoke.gd").write_text("changed\n")
        head = self.commit("changed test")
        code, said = self.gate("--landing", "--add-test=gamma_smoke")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), ["beta_smoke", "gamma_smoke", "scripts_compile_smoke"])
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertTrue(record["full_gate"])

    def test_gate_exit_uses_the_stored_main_verdict(self):
        base = self.git("rev-parse", "origin/main")
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/gamma_smoke.gd").write_text("FAIL\n")
        head = self.commit("test red")
        results = self.tmp / "main.txt"
        for main_results, expected in ((None, 1), ("gamma_smoke 0 1s\n", 1), ("gamma_smoke 1 1s\n", 0)):
            with self.subTest(main_results=main_results):
                if main_results:
                    results.write_text(main_results)
                    stored = self.run_in("python3", "tools/gate_results.py", "main-put", str(results), f"--sha={base}")
                    self.assertEqual(stored.returncode, 0, stored.stderr)
                code, said = self.gate("--landing")
                self.assertEqual(code, expected, said)
                record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
                self.assertEqual(record["status"], expected)
                self.assertEqual(record["shared_reds"], [] if expected else ["gamma_smoke"])
        self.assertIn(f"shared reds at main {base[:9]}: gamma_smoke", said)

    def test_a_changed_nightly_test_runs_only_when_named(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/perf_smoke.gd").write_text("# a check by the clock\n")
        (self.repo / "tests/perf_smoke.gd.uid").write_text("uid://perf\n")
        self.git("add", "tests/perf_smoke.gd.uid")
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("perf_smoke nightly idle\ndraw_smoke capture\n")
        (self.repo / "tests/draw_smoke.gd").write_text("extends SceneTree\n")
        (self.repo / "tests/draw_smoke.gd.uid").write_text("uid://draw\n")
        self.git("add", "tests/draw_smoke.gd.uid")
        code, said = self.gate()
        self.assertEqual(code, 0, said)
        self.assertFalse({"perf_smoke", "draw_smoke"} & set(self.engine_ran()))
        self.assertIn("perf_smoke is in the nightly, live, capture or parked tier: not run unless named", said)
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
        code, said = self.gate("--landing")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), [], "text alone runs nothing")
        (self.repo / "data/thing.json").write_text('{"a": 2}\n')
        code, said = self.gate("--landing")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.engine_ran(), ["architecture_smoke", "overlay_source_smoke"])
        self.git("checkout", "-q", "--", "data/thing.json")
        (self.repo / "src/thing.gd").write_text("# changed\n")
        code, said = self.gate("--landing")
        self.assertEqual(self.engine_ran(), ["architecture_smoke", "overlay_source_smoke", "scripts_compile_smoke"])
        (self.repo / "tests/architecture_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate("--landing")
        self.assertEqual(code, 1, said)
        self.assertIn("architecture_smoke 1", said)

    def test_a_failed_test_prints_its_error_lines(self):
        self.git("checkout", "-q", "-b", "work")
        lines = ["# FAIL", "# log: ok: fine", "# log: FAILED CHECK: the door is open", "# log:   at: res://a.gd:3", "# log: FAILED: bad state"]
        lines += [f"# log: ERROR: line {n}" for n in range(12)]
        (self.repo / "tests/beta_smoke.gd").write_text("\n".join(lines) + "\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        shown = [line for line in said.splitlines() if line.startswith("quick_gate:   beta_smoke: ")]
        self.assertEqual(len(shown), 15, said)
        self.assertIn("quick_gate:   beta_smoke: FAILED: bad state", shown)
        self.assertEqual(shown[0], "quick_gate:   beta_smoke: FAILED CHECK: the door is open")
        self.assertNotIn("ok: fine", said)
        self.assertTrue(said.strip().splitlines()[-1].startswith("quick_gate: FAILED in"), "the verdict stays last")

    def test_a_red_check_of_the_baked_world_waits_for_the_bake_and_any_other_red_still_fails(self):
        """NEEDS BAKE: the branch's own bake is pending (bake/needs.py exit 1), so the map test's red is the bake's to settle."""
        self.git("checkout", "-q", "-b", "work")
        results = self.tmp / "main.txt"
        results.write_text("gamma_smoke 0 1s\n")
        stored = self.run_in("python3", "tools/gate_results.py", "main-put", str(results), "--sha=origin/main")
        self.assertEqual(stored.returncode, 0, stored.stderr)
        (self.repo / "bake/needs.py").write_text("import sys\nprint('bake data/world: needs a bake (world)')\nsys.exit(1)\n")
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate("--landing")
        self.assertEqual(code, 0, said)
        self.assertIn("NEEDS BAKE: 1 check(s) of the baked world are red and wait for the package's bake (gamma_smoke)", said)
        self.assertTrue(said.strip().splitlines()[-1].startswith("quick_gate: PASSED in"), said)
        head = self.git("rev-parse", "HEAD")
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertEqual(record["bake_reds"], ["gamma_smoke"])
        self.assertEqual(record["needs_bake"], "bake data/world: needs a bake (world)")
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")
        code, said = self.gate("--landing")
        self.assertEqual(code, 1, said)
        self.assertNotIn("NEEDS BAKE", said)
        (self.repo / "tests/beta_smoke.gd").write_text("# fine\n")
        (self.repo / "bake/needs.py").write_text("import sys\nprint('bake data/world: fresh')\nsys.exit(0)\n")
        code, said = self.gate("--landing")
        self.assertEqual(code, 1, "a fresh world: the map test's red is a failure")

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
        line and exit 5 (not a failure) before any test runs."""
        (self.repo / ".gitignore").write_text(".godot/\n__pycache__/\nnative/bin/\n")
        self.commit("ignore native")
        (self.repo / "native/bin").mkdir(parents=True)
        (self.repo / "native/bin/libx.so").write_text("so")
        wt = self.tmp / "wt"
        self.git("worktree", "add", "-q", "-b", "side", str(wt))
        done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={self.tmp / 'out-wt'}", "alpha_smoke", "python_unittests", cwd=wt)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("run_all.sh: NOT READY (not a test failure)", done.stderr)
        self.assertIn("libx.so", done.stderr)
        self.assertEqual(self.engine_ran(), [])
        self.assertFalse((self.tmp / "out-wt/results.txt").exists())

    def test_a_worktree_that_is_unready_only_at_the_tests_ends_the_gate_with_5_unless_something_is_red(self):
        run_all = self.repo / "tests/run_all.sh"
        run_all.write_text('#!/usr/bin/env bash\necho "run_all.sh: NOT READY (not a test failure): missing: pack x" >&2\nexit 5\n')
        done = self.run_in("tools/quick_gate.sh", "alpha_smoke")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("missing: pack x", done.stdout)
        self.assertIn("quick_gate: NOT READY in", done.stdout)
        refused = self.run_in("python3", "tools/gate_results.py", "accept")
        self.assertEqual(refused.returncode, 1, refused.stdout + refused.stderr)
        (self.repo / "data").mkdir(exist_ok=True)
        (self.repo / "data/broken.json").write_text("{\n")
        done = self.run_in("tools/quick_gate.sh", "alpha_smoke")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)

    def test_a_killed_test_is_killed_never_waiting_for_the_bake(self):
        """Fable's lane-4 review (2026-12-04): a map test the HANG stopper ended (exit 143) was counted as NEEDS BAKE."""
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "bake/needs.py").write_text("import sys\nprint('bake data/world: needs a bake (world)')\nsys.exit(1)\n")
        for code, word in (("143", "KILLED"), ("124", "TIMED OUT")):
            with self.subTest(code=code):
                (self.repo / "tests/gamma_smoke.gd").write_text(f"# killed: {code}\n")
                said_code, said = self.gate("--landing")
                self.assertEqual(said_code, 1, said)
                self.assertIn(f"{word}: gamma_smoke (exit {code}", said)
                self.assertNotIn("NEEDS BAKE", said)
        self.assertIn("may be the branch's: run it alone", said, "a timeout is not sent back to re-gating")

    def test_a_killed_python_module_is_killed_never_waiting_for_the_bake(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "bake/needs.py").write_text("import sys\nprint('bake data/world: needs a bake (world)')\nsys.exit(1)\n")
        (self.repo / "tests/test_world_read.py").write_text(
            "import os, signal, unittest\nWORLD = 'data/world/'\nclass T(unittest.TestCase):\n"
            "    def test_it(self):\n        os.kill(os.getpid(), signal.SIGTERM)\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("KILLED: test_world_read (exit 143", said)
        self.assertNotIn("NEEDS BAKE", said)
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
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n# log: FAILED CHECK: the door is open\n# log: FAILED: bad state\n")
        done, results = self.run_all("beta_smoke")
        self.assertEqual(done.returncode, 1)
        self.assertIn("  beta_smoke: FAILED: bad state", done.stdout)
        self.assertIn("  beta_smoke: FAILED CHECK: the door is open", done.stdout)

    def test_a_pass_with_errors_is_explained(self):
        self.git("checkout", "-q", "-b", "work")
        (self.repo / "tests/beta_smoke.gd").write_text("# log: ERROR: the pack is missing\n# log: ERROR: again\n")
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
        code, said = self.gate("--no-fetch")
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
        (self.repo / "data/overlays/heights_hand.json").write_text("{}\n")
        code, said = self.gate("--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("plan = bake", said)
        self.assertIn("needs a bake (the package bakes)", said)
        self.assertNotIn("trial", said)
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
        (self.repo / "src/thing.gd").write_text("# changed\n")
        done = self.run_in("tools/quick_gate.sh", "--record-main", "--no-fetch", **env)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)

    def test_a_broken_json_a_failing_test_and_a_failing_python_module(self):
        (self.repo / "data/thing.json").write_text('{"a": 1,}\n')
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("data/thing.json does not parse", said)
        head = self.git("rev-parse", "HEAD")
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertEqual(record["bad_checks"], ["json:data/thing.json"])
        self.assertIn("failed checks: json:data/thing.json", record["summary"])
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

    def test_the_gate_hands_the_runner_the_switch_off_unless_it_is_set(self):
        runner = self.repo / "tests/run_all.sh"
        shutil.copy2(runner, self.repo / "tests/run_all_real.sh")
        seen = self.tmp / "switch.txt"
        runner.write_text(f'#!/bin/bash\nprintf "%s\\n" "${{TEST_RECORD-unset}}" >> "{seen}"\nexec tests/run_all_real.sh "$@"\n')
        env = {k: v for k, v in self.env.items() if k != "TEST_RECORD"}
        for given, wanted in ((None, "0"), ("1", "1")):
            seen.unlink(missing_ok=True)
            (self.repo / "tests/alpha_smoke.gd").write_text(f"# {given}\n")
            done = subprocess.run(["tools/quick_gate.sh"], cwd=self.repo, env={**env, **({} if given is None else {"TEST_RECORD": given})},
                                  capture_output=True, text=True, timeout=120)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertEqual(seen.read_text().split(), [wanted] * len(seen.read_text().split()), given)
            self.assertTrue(seen.exists(), given)

    def test_the_gate_runs_a_process_per_picked_module_through_the_one_runner(self):
        """TEST.1: the gate and run_all share tools/py_tests.sh; neither runs unittest itself."""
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
        self.assertNotIn("quick_gate: part: ", said, "recording is off unless TEST_RECORD=1")
        runs = [line for line in (self.tmp / "python3.log").read_text().splitlines() if "-m tests.python_test_timeout --plain" in line]
        self.assertEqual(sorted(line.split()[-1] for line in runs), ["test_one.py", "test_three.py", "test_two.py"])
        done = self.run_in("tests/run_all.sh", "test_two.py", "test_three.py", PATH=f"{shim}:{self.env['PATH']}")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        after = [line for line in (self.tmp / "python3.log").read_text().splitlines() if "-m tests.python_test_timeout --plain" in line]
        self.assertEqual(sorted(line.split()[-1] for line in after[len(runs):]), ["test_three.py", "test_two.py"])
        times = (self.repo / ".git/python-durations").read_text().split()
        self.assertIn("test_two.py", times, "the run's times are kept for the next one's order")

    def test_a_python_module_that_got_no_slot_is_neither_passed_nor_failed(self):
        (self.repo / "tests/test_waits.py").write_text(
            "# runs: godot\nimport unittest\nfrom tools.python_test_timeout import NoSlot\nclass T(unittest.TestCase):\n"
            "    def test_it(self):\n        raise NoSlot('none came')\n")
        shutil.copy2(REAL / "tools/python_test_timeout.py", self.repo / "tools/python_test_timeout.py")
        code, said = self.gate("--landing")
        self.assertEqual(code, 75, said)
        self.assertIn("NO SLOT for test_waits", said)
        self.assertNotIn("modules passed", said)
        done, results = self.run_all("python_unittests")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NOSLOT", results["python_unittests"])

    def test_a_malformed_gate_list_fails_the_gate(self):
        (self.repo / "tests/quick_tests.txt").write_text("test_bad.py unknown_scope\n")
        code, said = self.gate()
        self.assertEqual(code, 1, said)
        self.assertIn("FAILED: the gate test lists", said)


class AParentBoard(unittest.TestCase):
    """FIX.1170: a direct unittest run from a session whose board and identity are set (the coordinator's) left 37 gate
    events and two false MAIN IS RED messages on that board."""

    def test_a_direct_run_with_a_simulated_main_failure_leaves_the_callers_board_alone(self):
        tmp = Path(tempfile.mkdtemp(prefix="parent-board-"))
        self.addCleanup(shutil.rmtree, tmp, True)
        env, board = parent_board(tmp)
        test = "tests.test_quick_gate_gate.Gate.test_record_main_keeps_main_s_map_tier_per_sha_and_a_branch_is_compared_with_it"
        done = subprocess.run([sys.executable, "-m", "unittest", test], cwd=REAL, env=env, capture_output=True, text=True,
                              timeout=300)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(board_writes(board), [])


def load_tests(loader, standard_tests, pattern):
    return ParallelSuite(standard_tests, heavy={
        "test_a_direct_run_with_a_simulated_main_failure_leaves_the_callers_board_alone",
        "test_a_red_check_of_the_baked_world_waits_for_the_bake_and_any_other_red_still_fails",
        "test_the_always_pair_runs_when_a_script_or_data_changed",
        "test_gate_exit_uses_the_stored_main_verdict",
        "test_a_gate_waits_for_its_token_and_a_package_member_takes_none",
    })


if __name__ == "__main__":
    unittest.main()
