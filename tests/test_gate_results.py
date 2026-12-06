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
        known, new, shared, _how = gate_results.compare(z, "a_smoke 1 3\nc_smoke 1 4\n")
        self.assertEqual((known, new, shared), (True, ["c_smoke"], ["a_smoke"]))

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
