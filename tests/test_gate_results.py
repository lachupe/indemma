import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gate_results  # noqa: E402


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=True).stdout.strip()


class MainPutNamesTheTestedCommit(unittest.TestCase):
    def test_main_put_without_the_tested_commit_is_refused(self):
        with tempfile.NamedTemporaryFile("w", suffix=".txt") as results:
            done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gate_results.py"), "main-put", results.name],
                                  capture_output=True, text=True)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("--sha", done.stderr)


class GateRepository:
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.repo = Path(self.tmp.name) / "repo"
        self.repo.mkdir()
        git(self.repo, "init", "-q", "-b", "main")
        for key, value in (("user.email", "t@example.com"), ("user.name", "t"), ("commit.gpgsign", "false")):
            git(self.repo, "config", key, value)
        patches = [mock.patch.object(gate_results, "ROOT", self.repo),
                   mock.patch.dict(os.environ, {"MUME_GATE_STORAGE": str(Path(self.tmp.name) / "store")})]
        for p in patches:
            p.start()
            self.addCleanup(p.stop)

    def commit(self, rel, text):
        path = self.repo / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        git(self.repo, "add", rel)
        git(self.repo, "commit", "-q", "-m", rel)
        return git(self.repo, "rev-parse", "HEAD")


class MainResult(GateRepository, unittest.TestCase):
    def test_a_docs_only_commit_finds_its_parents_result(self):
        x = self.commit("src/a.gd", "1")
        gate_results.put_main(x, "a_smoke 1 3\nb_smoke 0 2\n")
        y = self.commit("docs" + "/note.txt", "text")
        z = self.commit("CHANGELOG.md", "entry")
        for sha in (y, z):
            path, how = gate_results.find_main(sha)
            self.assertIsNotNone(path)
            self.assertIn("by key", how)
        self.assertEqual(gate_results.compare(z, "a_smoke 1 3\nc_smoke 1 4\n"), (True, ["c_smoke"], ["a_smoke"], {}))

    def logged(self, folder, logs, results):
        folder.mkdir(parents=True, exist_ok=True)
        for name, text in logs.items():
            (folder / f"{name}.log").write_text(text)
        path = folder / "results.txt"
        path.write_text(results)
        return path

    def test_a_red_main_has_for_another_check_is_not_shared(self):
        x = self.commit("src/a.gd", "1")
        main_results = self.logged(Path(self.tmp.name) / "main", {"g_smoke": "FAILED CHECK: stand apart only across a closed side: 3 (x)\n"},
                                   "g_smoke 1 3\n")
        gate_results.put_main(x, main_results.read_text(), results=main_results)
        here = self.logged(Path(self.tmp.name) / "here", {"g_smoke": "FAILED CHECK: No seam between open grounds within 2.0: room|foot (1)\n"},
                           "g_smoke 1 3\n")
        known, new, shared, changed = gate_results.compare(x, here.read_text(), here)
        self.assertEqual((known, new, shared), (True, [], []))
        self.assertEqual(changed, {"g_smoke": {"main": ["stand apart only across a closed side"],
                                               "here": ["No seam between open grounds within 2.0"]}})
        same = self.logged(Path(self.tmp.name) / "same", {"g_smoke": "FAILED CHECK: stand apart only across a closed side: 5 (y)\n"},
                           "g_smoke 1 3\n")
        self.assertEqual(gate_results.compare(x, same.read_text(), same)[2:], (["g_smoke"], {}))

    def test_a_red_python_suite_names_its_modules_and_a_new_one_is_not_mains(self):
        suite = "=== test_%s.py.log\nFAIL: a rule the test printed: 3\nFAIL: test_it (test_%s.Case.test_it)\n=== FAILED modules:\ntest_%s.py\npy_tests.sh: 1 modules, 1 failed\n"
        x = self.commit("src/a.gd", "1")
        main = self.logged(Path(self.tmp.name) / "main", {"python_unittests": suite % ("a", "a", "a")}, "python_unittests 1 3\n")
        gate_results.put_main(x, main.read_text(), results=main)
        self.assertEqual(json.loads(gate_results.main_file(x).read_text())["failed_checks"],
                         {"python_unittests": ["test_a.py", "test_it (test_a.Case.test_it)"]})
        here = self.logged(Path(self.tmp.name) / "here", {"python_unittests": suite % ("b", "b", "b")}, "python_unittests 1 3\n")
        _known, _new, shared, changed = gate_results.compare(x, here.read_text(), here)
        self.assertEqual((shared, list(changed)), ([], ["python_unittests"]))

    def test_a_main_record_without_check_lines_is_compared_by_name(self):
        x = self.commit("src/a.gd", "1")
        gate_results.put_main(x, "g_smoke 1 3\n")
        here = self.logged(Path(self.tmp.name) / "here", {"g_smoke": "FAILED CHECK: anything: 1\n"}, "g_smoke 1 3\n")
        self.assertEqual(gate_results.compare(x, here.read_text(), here)[2], ["g_smoke"])

    def test_a_code_change_takes_the_nearest_ancestor_and_says_so(self):
        x = self.commit("src/a.gd", "1")
        gate_results.put_main(x, "a_smoke 1 3\n")
        y = self.commit("src/a.gd", "2")
        path, how = gate_results.find_main(y)
        self.assertEqual(path, gate_results.main_file(x))
        self.assertIn("nearest stored ancestor", how)
        self.assertNotEqual(gate_results.tree_key(x), gate_results.tree_key(y))

    def record(self, results, *flags):
        path = Path(self.tmp.name) / "results.txt"
        path.write_text(results)
        argv = ["gate_results.py", "record", "--results", str(path), "--status=1", "--checks-failed=0", *flags]
        with mock.patch.object(sys, "argv", argv):
            self.assertEqual(gate_results.main(), 0)
        return json.loads(gate_results.record_path(gate_results.git("rev-parse", "HEAD")).read_text())

    def test_gate_requires_exact_main_base_evidence_for_each_red(self):
        older = self.commit("src/a", "old")
        base = self.commit("src/a", "base")
        tip = self.commit("src/a", "tip")
        git(self.repo, "update-ref", "refs/remotes/origin/main", tip)
        git(self.repo, "checkout", "-qb", "work", base)
        self.commit("client", "branch")
        gate_results.put_main(older, "a_smoke 1\n")
        gate_results.put_main(tip, "a_smoke 1\n")
        missing = self.record("a_smoke 1\n")
        self.assertEqual(missing["main"], base)
        self.assertEqual(missing["status"], 1)
        self.assertEqual(missing["shared_reds"], [])
        self.assertFalse(gate_results.accepted(missing)[0])

        gate_results.put_main(base, "a_smoke 1\nb_smoke 0\n")
        shared = self.record("a_smoke 1\n")
        self.assertEqual(shared["status"], 0)
        self.assertEqual(shared["shared_reds"], ["a_smoke"])
        self.assertTrue(gate_results.accepted(shared)[0])
        for extra in ("b_smoke", "a_smoke@different"):
            with self.subTest(extra=extra):
                new = self.record(f"a_smoke 1\n{extra} 1\n")
                self.assertEqual(new["status"], 1)
                self.assertEqual(new["new_reds"], [extra])
                self.assertFalse(gate_results.accepted(new)[0])

    def test_shared_test_does_not_cover_incomplete_or_failed_checks(self):
        base = self.commit("base", "a")
        git(self.repo, "update-ref", "refs/remotes/origin/main", base)
        gate_results.put_main(base, "a_smoke 1\nscripts_compile_smoke 1\n")
        for results, flags in (
            ("a_smoke 1\nb_smoke 75\n", ()),
            ("a_smoke 124\n", ()),
            ("scripts_compile_smoke 1\n", ()),
            ("a_smoke 1\n", ("--checks-failed=1",)),
            ("a_smoke 1\n", ("--dirty",)),
            ("", ()),
        ):
            with self.subTest(results=results, flags=flags):
                self.assertEqual(self.record(results, *flags)["status"], 1)

    def test_a_red_that_waits_for_the_bake_is_recorded_and_is_no_new_red(self):
        self.commit("a.txt", "a")
        results = Path(self.tmp.name) / "results.txt"
        results.write_text("entrances_smoke 1\nother_smoke 1\nfine_smoke 0\n")
        with mock.patch.object(sys, "argv", ["gate_results.py", "record", "--results", str(results), "--main=none",
                                             "--needs-bake=bake data/world: stale from land", "--bake-reds=entrances_smoke"]):
            self.assertEqual(gate_results.main(), 0)
        record = json.loads(next(gate_results.records().glob("*.json")).read_text())
        self.assertEqual(record["bake_reds"], ["entrances_smoke"])
        self.assertEqual(record["new_reds"], ["other_smoke"])
        self.assertEqual(record["needs_bake"], "bake data/world: stale from land")

    def test_nothing_stored_is_unknown(self):
        y = self.commit("src/a.gd", "1")
        self.assertEqual(gate_results.find_main(y), (None, ""))
        self.assertFalse(gate_results.compare(y, "a_smoke 1 3\n")[0])


class MainRedAlarm(GateRepository, unittest.TestCase):
    @mock.patch("status_messages.notify", return_value=True)
    def test_parallel_reports_keep_each_alarm_once(self, notify):
        from concurrent.futures import ThreadPoolExecutor
        sha = self.commit("src/a.gd", "1")
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(lambda name: gate_results.main_red_alarm(sha, [name], False), ["a", "b", "b", "a"]))
        self.assertEqual(notify.call_count, 2)
        self.assertEqual(gate_results.main_red_alarm(sha, ["a", "b"], False), [])

    def test_main_records_replace_instead_of_truncating(self):
        sha = self.commit("src/a.gd", "1")
        path = gate_results.put_main(sha, "x_smoke 0 1\n")
        with path.open() as previous:
            before = path.read_text()
            gate_results.put_main(sha, "x_smoke 1 1\n")
            self.assertEqual(previous.read(), before)
            self.assertNotEqual(path.read_text(), before)

    @mock.patch("status_messages.notify", return_value=True)
    def test_names_the_first_red_landing_once_until_green(self, notify):
        a = self.commit("src/a.gd", "1")
        gate_results.put_main(a, "x_smoke 0 1\n")
        gate_results.main_red_alarm(a, [], complete=True)
        b = self.commit("src/a.gd", "2")
        gate_results.put_main(b, "x_smoke 1 1\n")
        c = self.commit("src/a.gd", "3")
        gate_results.put_main(c, "x_smoke 1 1\n")
        posted = gate_results.main_red_alarm(c, ["x_smoke"], complete=True)
        self.assertEqual(len(posted), 1)
        self.assertIn(f"first red at {b[:9]}", posted[0])
        self.assertIn(f"last green {a[:9]}", posted[0])
        notify.assert_called_once_with("gate", posted[0], root=self.repo)
        self.assertEqual(gate_results.main_red_alarm(c, ["x_smoke"], complete=False), [])
        d = self.commit("src/a.gd", "4")
        gate_results.main_red_alarm(d, [], complete=True)
        e = self.commit("src/a.gd", "5")
        gate_results.put_main(e, "x_smoke 1 1\n")
        self.assertEqual(len(gate_results.main_red_alarm(e, ["x_smoke"], complete=True)), 1)

    @mock.patch("status_messages.notify", side_effect=[False, True])
    def test_a_failed_notice_is_still_due(self, notify):
        a = self.commit("src/a.gd", "1")
        self.assertEqual(gate_results.main_red_alarm(a, ["y_smoke"], complete=False), [])
        self.assertEqual(len(gate_results.main_red_alarm(a, ["y_smoke"], complete=False)), 1)


def made_record(**fields):
    record = {"head": "a" * 40, "status": 0, "full_gate": True, "dirty": False, "main": "b" * 40, "main_known": True, "recorded": 100,
              "reds": ["waterfalls_smoke"], "new_reds": [], "shared_reds": ["waterfalls_smoke"], "checks_failed": False}
    record.update(fields)
    return record


class AGateOfMainsOwnRedsLands(unittest.TestCase):
    def accept(self, record, *extra):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as handle:
            handle.write(json.dumps(record))
        self.addCleanup(os.remove, handle.name)
        return subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gate_results.py"), "accept", "--record", handle.name, *extra],
                              capture_output=True, text=True)

    def test_only_reds_main_shares_pass_and_each_is_named(self):
        done = self.accept(made_record(reds=["a_smoke", "b_smoke"], shared_reds=["a_smoke", "b_smoke"]))
        self.assertEqual(done.returncode, 0)
        self.assertEqual(done.stdout.splitlines(), ["ACCEPTED shared red: a_smoke (main bbbbbbbbb)",
                                                    "ACCEPTED shared red: b_smoke (main bbbbbbbbb)"])

    def test_a_new_red_stops(self):
        done = self.accept(made_record(reds=["a_smoke", "b_smoke"], shared_reds=["a_smoke"], new_reds=["b_smoke"]))
        self.assertEqual(done.returncode, 1)
        self.assertIn("b_smoke", done.stdout)
        self.assertNotIn("ACCEPTED", done.stdout)

    def test_a_red_main_has_for_other_checks_stops_naming_both(self):
        done = self.accept(made_record(reds=["g_smoke"], shared_reds=[],
                                       changed_reds={"g_smoke": {"main": ["stand apart"], "here": ["No seam between open grounds"]}}))
        self.assertEqual(done.returncode, 1)
        self.assertIn("main: stand apart", done.stdout)
        self.assertIn("here: No seam between open grounds", done.stdout)
        self.assertNotIn("ACCEPTED", done.stdout)

    def test_main_unknown_stops(self):
        done = self.accept(made_record(main_known=False, shared_reds=[], new_reds=["waterfalls_smoke"]))
        self.assertEqual(done.returncode, 1)
        self.assertIn("no stored result of main", done.stdout)

    def test_a_failed_check_other_than_the_tests_stops(self):
        self.assertEqual(self.accept(made_record(checks_failed=True)).returncode, 1)
        named = self.accept(made_record(checks_failed=True, bad_checks=["json:tests/frame_pieces_ratchet.json"]))
        self.assertEqual(named.returncode, 1)
        self.assertIn("json:tests/frame_pieces_ratchet.json", named.stdout)
        record = made_record()
        self.assertEqual(self.accept(record | {"status": 1}).returncode, 1)

    def test_a_dirty_tree_or_another_status_stops(self):
        self.assertEqual(self.accept(made_record(dirty=True)).returncode, 1)
        self.assertEqual(self.accept(made_record(status=75)).returncode, 1)

    def test_a_failure_with_no_test_red_stops(self):
        self.assertEqual(self.accept(made_record(status=1, reds=[], shared_reds=[])).returncode, 1)

    def test_a_record_older_than_the_gate_stops(self):
        self.assertEqual(self.accept(made_record(), "--since=101").returncode, 1)
        self.assertEqual(self.accept(made_record(), "--since=100").returncode, 0)

    def test_a_passed_gate_passes_and_says_nothing(self):
        done = self.accept(made_record(status=0, reds=[], shared_reds=[]))
        self.assertEqual((done.returncode, done.stdout), (0, ""))

    def test_no_record_stops(self):
        done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gate_results.py"), "accept", "--record", os.path.join(ROOT, "none.json")],
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 1)


    def test_a_passing_named_run_and_a_phase_are_not_full_gates(self):
        green = made_record(reds=[], shared_reds=[], full_gate=False)
        self.assertEqual(self.accept(green | {"named": ["a_smoke"]}).returncode, 1)
        self.assertEqual(self.accept(green | {"phase": "before"}).returncode, 1)
        self.assertEqual(self.accept(green | {"phase": "before"}, "--phase=before").returncode, 0)
        self.assertEqual(self.accept(green | {"phase": "before", "named": ["a_smoke"]}, "--phase=before").returncode, 1)

    def test_ordinary_whole_skip_lands_while_sandbox_skip_is_partial_and_rejected(self):
        import argparse

        import gate_json
        import gate_results as gr

        ordinary = made_record(status=0, reds=[], shared_reds=[], skipped=["test_cave_shell_shipped.py"],
                               sandbox_skipped=[], needs_machine="", bake_reds=[], needs_bake="")
        self.assertEqual(gr.gate_verdict(ordinary), "PASSED")
        self.assertEqual(gr.gate_summary(ordinary, 12), "PASSED in 12 s")
        self.assertEqual(self.accept(ordinary).returncode, 0)

        sandbox = made_record(status=0, reds=[], shared_reds=[], skipped=[],
                              sandbox_skipped=["test_step_folders.py", "test_look_ahead.py"],
                              needs_machine="arch", bake_reds=[], needs_bake="")
        self.assertEqual(gr.gate_verdict(sandbox), "PARTIAL")
        summary = gr.gate_summary(sandbox, 12)
        self.assertIn("PARTIAL in 12 s", summary)
        self.assertIn("2 not run (test_step_folders.py test_look_ahead.py; must pass on arch)", summary)
        self.assertNotIn("PASSED", summary)
        done = self.accept(sandbox)
        self.assertEqual(done.returncode, 1)
        self.assertIn("must pass on arch", done.stdout)
        self.assertIn("test_step_folders.py", done.stdout)

        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder)
            (out / "gate.line").write_text("quick_gate: " + summary + "\n")
            (out / "record.json").write_text(json.dumps(sandbox))
            args = argparse.Namespace(dir=str(out), status=0, wall=12, kind="landing", tests_line="", changed=1, dirty=False)
            payload = gate_json.gate(args)
            self.assertEqual(payload["verdict"], "PARTIAL")
            self.assertEqual(payload["sandbox_skipped"], ["test_step_folders.py", "test_look_ahead.py"])
            self.assertEqual(payload["needs_machine"], "arch")

            (out / "record.json").write_text(json.dumps(ordinary))
            ordinary_payload = gate_json.gate(args)
            self.assertEqual(ordinary_payload["verdict"], "PASSED")
            self.assertEqual(ordinary_payload["sandbox_skipped"], [])
            self.assertEqual(ordinary_payload["needs_machine"], "")

    def test_sandbox_probe_rehearsal_and_timeout_runner_codes(self):
        from unittest import mock

        from bake import step_folders
        from tests import python_test_timeout
        from tools import rehearsal

        failed = subprocess.CompletedProcess(["bwrap"], 1, stdout="", stderr="bwrap: Creating new namespace failed: Operation not permitted\n")
        with mock.patch.object(step_folders.shutil, "which", return_value="/usr/bin/bwrap"), \
                mock.patch.object(step_folders.subprocess, "run", return_value=failed) as run_mock:
            reason = step_folders.sandbox_reason()
            self.assertIn("Operation not permitted", reason)
            self.assertFalse(step_folders.sandbox_available())
            self.assertEqual(run_mock.call_args.kwargs.get("timeout"), step_folders.SANDBOX_PROBE_TIMEOUT)
            pid_reason = rehearsal.bwrap_reason()
            self.assertIn("Operation not permitted", pid_reason)
            self.assertIn("--unshare-pid", run_mock.call_args.args[0])
        with mock.patch.object(step_folders.shutil, "which", return_value="/usr/bin/bwrap"), \
                mock.patch.object(step_folders.subprocess, "run", side_effect=subprocess.TimeoutExpired(["bwrap"], 15)):
            self.assertIn("timed out", step_folders.sandbox_reason())
        with tempfile.TemporaryDirectory() as folder:
            tdir = os.path.join(folder, "tests")
            os.makedirs(tdir)
            with open(os.path.join(tdir, "test_mixed_sandbox.py"), "w") as handle:
                handle.write(
                    "import unittest\n"
                    "from tests import python_test_timeout\n"
                    "class Mixed(unittest.TestCase):\n"
                    "    def test_ok(self):\n"
                    "        self.assertTrue(True)\n"
                    "    @python_test_timeout.skip_without_sandbox(reason='bwrap cannot start namespaces')\n"
                    "    def test_box(self):\n"
                    "        pass\n"
                )
            with open(os.path.join(tdir, "test_plain_skip.py"), "w") as handle:
                handle.write(
                    "import unittest\n"
                    "class Plain(unittest.TestCase):\n"
                    "    @unittest.skip('no fixture here')\n"
                    "    def test_only(self):\n"
                    "        pass\n"
                )
            old_cwd = os.getcwd()
            os.chdir(folder)
            try:
                sandbox_code = python_test_timeout.run_tests("test_mixed_sandbox.py", proof=None)
                plain_code = python_test_timeout.run_tests("test_plain_skip.py", proof=None)
            finally:
                os.chdir(old_cwd)
            self.assertEqual(sandbox_code, python_test_timeout.NO_SANDBOX_EXIT)
            self.assertEqual(plain_code, 77)


if __name__ == "__main__":
    unittest.main()
