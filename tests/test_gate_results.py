"""BAKE.17: main's map-tier result is found by what a run reads (tools/gate_results.py tree_key()), so a commit that changes
only docs finds its parent's result, and the nearest stored ancestor stands in (said) where neither is stored."""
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


class MainResult(unittest.TestCase):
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

    def test_a_docs_only_commit_finds_its_parents_result(self):
        x = self.commit("src/a.gd", "1")
        gate_results.put_main(x, "a_smoke 1 3\nb_smoke 0 2\n")
        y = self.commit("docs" + "/note.txt", "text")
        z = self.commit("CHANGELOG.md", "entry")
        for sha in (y, z):
            path, how = gate_results.find_main(sha)
            self.assertIsNotNone(path)
            self.assertIn("by key", how)
        known, new, shared, _how, _changed = gate_results.compare(z, "a_smoke 1 3\nc_smoke 1 4\n")
        self.assertEqual((known, new, shared), (True, ["c_smoke"], ["a_smoke"]))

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
        known, new, shared, _how, changed = gate_results.compare(x, here.read_text(), here)
        self.assertEqual((known, new, shared), (True, [], []))
        self.assertEqual(changed, {"g_smoke": {"main": ["stand apart only across a closed side"],
                                               "here": ["No seam between open grounds within 2.0"]}})
        same = self.logged(Path(self.tmp.name) / "same", {"g_smoke": "FAILED CHECK: stand apart only across a closed side: 5 (y)\n"},
                           "g_smoke 1 3\n")
        self.assertEqual(gate_results.compare(x, same.read_text(), same)[2:], (["g_smoke"], "", {}))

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

    def test_a_red_that_waits_for_the_bake_is_recorded_and_is_no_new_red(self):
        self.commit("a.txt", "a")
        results = Path(self.tmp.name) / "results.txt"
        results.write_text("entrances_smoke 1\nother_smoke 1\nfine_smoke 0\n")
        with mock.patch.object(sys, "argv", ["gate_results.py", "record", "--results", str(results), "--main=none",
                                             "--needs-bake=bake data/world: stale from land", "--bake-reds=entrances_smoke"]):
            self.assertEqual(gate_results.main(), 0)
        import json
        record = json.loads(next(gate_results.records().glob("*.json")).read_text())
        self.assertEqual(record["bake_reds"], ["entrances_smoke"])
        self.assertEqual(record["new_reds"], ["other_smoke"])
        self.assertEqual(record["needs_bake"], "bake data/world: stale from land")

    def test_nothing_stored_is_unknown(self):
        y = self.commit("src/a.gd", "1")
        self.assertEqual(gate_results.find_main(y), (None, ""))
        self.assertFalse(gate_results.compare(y, "a_smoke 1 3\n")[0])


if __name__ == "__main__":
    unittest.main()


class MainRedAlarm(MainResult):
    """'Main is red' (2026-11-29): one channel line per test newly red on main, naming the landing that first turned it red; once
    until green."""

    def channel(self):
        path = Path(os.environ["MUME_GATE_STORAGE"]).parent / "laptop-channel" / "FROM-LAPTOP.md"
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists():
            path.write_text("")
        return path

    def test_names_the_first_red_landing_once_until_green(self):
        ch = self.channel()
        a = self.commit("src/a.gd", "1")
        gate_results.put_main(a, "x_smoke 0 1\n")
        gate_results.main_red_alarm(a, [], complete=True)
        b = self.commit("src/a.gd", "2")                         # the landing that breaks x_smoke
        gate_results.put_main(b, "x_smoke 1 1\n")
        c = self.commit("src/a.gd", "3")
        gate_results.put_main(c, "x_smoke 1 1\n")
        posted = gate_results.main_red_alarm(c, ["x_smoke"], complete=True)
        self.assertEqual(len(posted), 1)
        self.assertIn(f"first red at {b[:9]}", posted[0])
        self.assertIn(f"last green {a[:9]}", posted[0])
        self.assertIn("x_smoke", ch.read_text())
        self.assertEqual(gate_results.main_red_alarm(c, ["x_smoke"], complete=False), [])   # deduped
        d = self.commit("src/a.gd", "4")
        gate_results.main_red_alarm(d, [], complete=True)                                     # green: forgotten
        e = self.commit("src/a.gd", "5")
        gate_results.put_main(e, "x_smoke 1 1\n")
        self.assertEqual(len(gate_results.main_red_alarm(e, ["x_smoke"], complete=True)), 1)  # red again: said again

    def test_without_a_channel_it_only_prints(self):
        a = self.commit("src/a.gd", "1")
        self.assertEqual(len(gate_results.main_red_alarm(a, ["y_smoke"], complete=False)), 1)


def made_record(**fields):
    record = {"head": "a" * 40, "status": 1, "dirty": False, "main": "b" * 40, "main_known": True, "recorded": 100,
              "reds": ["sloping_runs_smoke"], "new_reds": [], "shared_reds": ["sloping_runs_smoke"], "checks_failed": False}
    record.update(fields)
    return record


class AGateOfMainsOwnRedsLands(unittest.TestCase):
    def accept(self, record, *extra):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as handle:
            handle.write(__import__("json").dumps(record))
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
        done = self.accept(made_record(main_known=False, shared_reds=[], new_reds=["sloping_runs_smoke"]))
        self.assertEqual(done.returncode, 1)
        self.assertIn("no stored result of main", done.stdout)

    def test_a_failed_check_other_than_the_tests_stops(self):
        self.assertEqual(self.accept(made_record(checks_failed=True)).returncode, 1)
        record = made_record()
        del record["checks_failed"]
        self.assertEqual(self.accept(record).returncode, 1)

    def test_a_dirty_tree_or_another_status_stops(self):
        self.assertEqual(self.accept(made_record(dirty=True)).returncode, 1)
        self.assertEqual(self.accept(made_record(status=75)).returncode, 1)

    def test_a_failure_with_no_test_red_stops(self):
        self.assertEqual(self.accept(made_record(reds=[], shared_reds=[])).returncode, 1)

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


class LandTakesTheGateThroughAccept(unittest.TestCase):
    def run_gate(self, record, gate_exit):
        import json
        import re
        import shutil
        text = Path(ROOT, "tools", "land.sh").read_text()
        body = re.search(r"^quick_gate\(\) \{\n.*?^\}\n", text, re.S | re.M).group(0)
        tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, tmp)
        git(tmp, "init", "-q")
        for key, value in (("user.email", "t@example.com"), ("user.name", "t"), ("commit.gpgsign", "false")):
            git(tmp, "config", key, value)
        git(tmp, "commit", "-q", "--allow-empty", "-m", "x")
        head = git(tmp, "rev-parse", "HEAD")
        (tmp / "tools").mkdir()
        shutil.copy(Path(ROOT, "tools", "gate_results.py"), tmp / "tools")
        records = Path(git(tmp, "rev-parse", "--path-format=absolute", "--git-common-dir")) / "gate-results"
        records.mkdir()
        gate = tmp / "tools" / "quick_gate.sh"
        gate.write_text("#!/bin/bash\nsleep 1\ncp %s %s\nexit %d\n" % (tmp / "record.json", records / (head + ".json"), gate_exit))
        gate.chmod(0o755)
        (tmp / "record.json").write_text(json.dumps(dict(record, head=head, recorded=int(__import__("time").time()) + 5)))
        script = 'note() { echo "land.sh: $*"; }\ntests=""\n' + body + 'quick_gate base\n'
        return subprocess.run(["bash", "-c", script], cwd=tmp, capture_output=True, text=True)

    def test_a_gate_red_only_with_mains_reds_lands_and_names_them(self):
        done = self.run_gate(made_record(), 1)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("land.sh: ACCEPTED shared red: sloping_runs_smoke (main bbbbbbbbb)", done.stdout)

    def test_a_new_red_stops_the_landing(self):
        done = self.run_gate(made_record(new_reds=["x_smoke"], reds=["x_smoke"], shared_reds=[]), 1)
        self.assertEqual(done.returncode, 1)
        self.assertNotIn("ACCEPTED", done.stdout)

    def test_no_slot_is_handed_on(self):
        self.assertEqual(self.run_gate(made_record(), 75).returncode, 75)
