import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import indemma_libs
import land_stages
import records
import request_cameras
import task_index
import verification_routes as routes

from tests.records_support import AUTHOR, ROOT, git, ledger_checkout
from tests.test_accept import write_record
from tests.test_closing_rule import Ground
from tests.test_request_cameras import ONE, request


class StartedAsCommands(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        tmp = Path(folder.name)
        self.env = {**{k: v for k, v in os.environ.items() if k != "PYTHONPATH"}, **AUTHOR, "MUME_STORAGE": str(tmp / "storage"),
                    "INDEMMA_STATUS_REPO": str(tmp / "no-board"), "PYTHONDONTWRITEBYTECODE": "1"}
        self.enterContext(mock.patch.dict(os.environ, AUTHOR))
        self.root = ledger_checkout(tmp)
        for name in ("tools", "bake/shared"):
            shutil.copytree(ROOT / name, self.root / name, ignore=lambda where, names: [
                n for n in names if n == "__pycache__" or (Path(where) == ROOT / "tools" and (ROOT / "tools" / n).is_dir())])
        store = tmp / "keep/finds/remote/records"
        store.mkdir(parents=True)
        (store / "one.jsonl").write_text(json.dumps({"id": ONE, "kind": "request", "payload": request()}) + "\n")

    def tool(self, *args):
        done = subprocess.run([sys.executable, *args], cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return done.stdout

    def test_the_landing_and_the_review_tool_read_the_kept_finds(self):
        path = write_record(self.root, "FIX.1", "fix")
        path.write_text(path.read_text().replace('owner: "unassigned"', f'owner: "unassigned"\nrequests: ["{ONE}"]'))
        records.commit(self.root, [path.relative_to(self.root).as_posix()], "fixture")
        base = git(self.root, "rev-parse", "HEAD")
        git(self.root, "commit", "-q", "--allow-empty", "-m", "the work\n\nFixes: FIX.1")
        git(self.root, "push", "-q", "origin", "HEAD:main")
        self.tool("tools/land_stages.py", f"--base={base}")
        self.assertEqual(next(r for r in task_index.load(self.root) if r["id"] == "FIX.1")["stage"], "shots")
        said = self.tool("tools/ticket_review.py", "closing", "FIX.1")
        self.assertIn(routes.PICTURES, said)
        self.assertNotIn("camera unknown", said)


class Dropping(Ground):
    def test_dropping_a_ticket_leaves_no_request_of_it_in_the_note(self):
        store = self.root.parent / "finds"
        store.mkdir()
        (store / "one.jsonl").write_text(json.dumps({"id": ONE, "kind": "request", "payload": request()}) + "\n")
        self.enterContext(mock.patch.object(request_cameras, "finds_dir", return_value=store))
        write_record(self.root, "FIX.6", "fix", body=f"Request {ONE}.\n")
        row = self.ticket("FIX.1", extra="\n## Goal and scope\n\nRequest: found while working on FIX.6\n")
        path = self.root / row["path"]
        self.assertTrue(request_cameras.request_cameras(self.root, row, path.read_text()).unclear)
        said = task_index.link_requests(self.root, row, [], ["FIX.6"], "a session found it", task_index.load(self.root))
        self.assertIn("not settled", said)
        self.assertEqual(request_cameras.request_cameras(self.root, self.get("FIX.1"), path.read_text()), ([], []))


class Libraries(Ground):
    def setUp(self):
        super().setUp()
        self.libs = self.root.parent / "libs"
        self.libs.mkdir()
        git(self.libs, "init", "-q", "-b", "main")
        (self.libs / "CMakeLists.txt").write_text("add_test(NAME TestDoors COMMAND TestDoors)\nmumetext_test(TestLines)\n# TestOld\n")
        git(self.libs, "add", "-A")
        self.landed = self.libs_commit("the fix")
        git(self.libs, "update-ref", "refs/remotes/origin/main", "HEAD")
        self.enterContext(mock.patch.dict(os.environ, {"INDEMMA_LIBS_DIR": str(self.libs)}))

    def libs_commit(self, message):
        git(self.libs, "commit", "-q", "--allow-empty", "-m", message)
        return git(self.libs, "rev-parse", "HEAD")

    def land_there(self, ident="FIX.1", commit=None):
        land_stages.libs_landing(self.root, [ident], commit or self.landed, "2026-12-22")
        return self.get(ident)

    def judged(self, ident="FIX.1", **changes):
        return self.review(ident, **{"sha": f"indemma-libs:{self.landed[:12]}", "check": "indemma-libs:TestLines", **changes})

    def test_a_ticket_of_the_libraries_closes_on_their_suite_and_their_main(self):
        self.ticket()
        self.judged()
        row = self.land_there()
        self.assertEqual((row["status"], row["landed"]), ("done", f"indemma-libs:{self.landed[:12]} 2026-12-22"))

    def test_only_a_registered_suite_and_a_commit_on_their_main_count(self):
        side = self.libs_commit("not landed")
        self.ticket()
        for wrong in (side, "0" * 12, "looks fine"):
            with self.subTest(wrong), self.assertRaises(ValueError):
                self.land_there(commit=wrong)
        self.land_there()
        for check in ("indemma-libs:TestOld", "indemma-libs:TestLine", "indemma-libs:TestGone"):
            with self.subTest(check):
                self.judged(check=check)
                self.refused()
        self.judged(sha=f"indemma-libs:{side[:12]}")
        self.refused()
        self.judged(sha=git(self.root, "rev-parse", "HEAD"))
        self.refused()
        self.judged(check="indemma-libs:TestDoors")
        self.assertEqual(self.get()["status"], "done")

    def test_their_code_after_the_judged_commit_needs_a_new_review(self):
        for name, status in (("NOTES.md", "done"), ("Lines.cpp", "needs-verification")):
            with self.subTest(name):
                before = git(self.libs, "rev-parse", "HEAD")
                (self.libs / name).write_text("x")
                git(self.libs, "add", "-A")
                self.landed = self.libs_commit("one more")
                git(self.libs, "update-ref", "refs/remotes/origin/main", "HEAD")
                ident = f"FIX.{len(name)}"
                self.ticket(ident)
                self.judged(ident, sha=f"indemma-libs:{before}")
                self.assertEqual(self.land_there(ident)["status"], status)

    def test_a_landing_here_may_be_proven_by_their_suite(self):
        self.ticket()
        self.land()
        self.review(check="indemma-libs:TestDoors")
        self.assertEqual(self.get()["status"], "done")

    def test_without_their_repository_the_answer_is_unknown_and_the_ticket_stays_open(self):
        self.ticket()
        self.land_there()
        self.judged(check="")
        task_index.set_field(self.root, self.get(), "review", {**self.get()["review"], "check": ["indemma-libs:TestDoors"]})
        self.assertEqual(self.gaps(), [])
        with mock.patch.dict(os.environ, {"INDEMMA_LIBS_DIR": str(self.root.parent / "nowhere")}):
            self.assertIsNone(indemma_libs.repo())
            self.assertEqual(sum("unknown" in gap for gap in self.gaps()), 2)
            self.refused()
            with self.assertRaises(ValueError):
                self.land_there()


if __name__ == "__main__":
    unittest.main()
