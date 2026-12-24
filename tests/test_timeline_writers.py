"""The writers behind the topic timeline (FEAT.771, step B): each tool that does a thing writes its board event, to a store in a
temporary folder, and a failing write never fails the tool."""
import datetime
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import indemma_libs
import status_providers
import status_run_records
import status_store
import status_timeline
import status_timeline_git
import task_index
import ticket_review
from tests.records_support import AUTHOR, git, ledger_checkout
from tests.status_support import patch_status_env
from tests.test_accept import write_record


class Writers(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.tmp = Path(folder.name)
        self.store = self.tmp / "store"
        self.store.mkdir()
        git(self.store, "init", "-q", "-b", "main")
        git(self.store, "config", "user.email", "t@t")
        git(self.store, "config", "user.name", "t")
        git(self.store, "commit", "-q", "--allow-empty", "-m", "seed")
        (self.tmp / "sessions").mkdir()
        self.enterContext(patch_status_env(INDEMMA_STATUS_REPO=str(self.store), INDEMMA_MACHINE="test",
                                           INDEMMA_SESSIONS_DIR=str(self.tmp / "sessions"), **AUTHOR))
        self.enterContext(mock.patch.object(status_store, "push_later"))

    def events(self, kind=None):
        found = []
        for path in sorted((self.store / "events").glob("*/*.jsonl")):
            found += [json.loads(line) for line in path.read_text().splitlines()]
        return [event for event in found if kind in (None, event["kind"])]

    def checkout(self):
        root = ledger_checkout(self.tmp)
        return root

    def row(self, root, ident="FIX.1", **more):
        write_record(root, ident, "fix", **more)
        return next(r for r in task_index.load(root) if r["id"] == ident)

    def test_emit_returns_the_event_and_swallows_every_failure(self):
        self.assertEqual(status_store.emit("hold", {"ticket": "FIX.1", "state": "asked"})["ticket"], "FIX.1")
        with mock.patch.object(status_store, "append", side_effect=OSError("disk full")):
            self.assertIsNone(status_store.emit("hold", {"ticket": "FIX.1"}))
        with patch_status_env(INDEMMA_STATUS_REPO=str(self.tmp / "no-store"), INDEMMA_SESSIONS_DIR=str(self.tmp / "sessions")):
            self.assertIsNone(status_store.emit("hold", {"ticket": "FIX.1"}))

    def test_a_status_change_writes_its_event_once(self):
        root = self.checkout()
        task_index.set_status(root, self.row(root), "parked")
        found = self.events("status")
        self.assertEqual([(e["ticket"], e["status"]) for e in found], [("FIX.1", "parked")])

    def test_a_failing_write_does_not_fail_the_status_change(self):
        root = self.checkout()
        with mock.patch.object(status_store, "append", side_effect=OSError("disk full")):
            task_index.set_status(root, self.row(root), "parked")
        self.assertEqual(next(r for r in task_index.load(root) if r["id"] == "FIX.1")["status"], "parked")
        self.assertEqual(self.events("status"), [])

    def test_block_and_unblock_write_a_hold_with_its_time(self):
        root = self.checkout()
        row = self.row(root)
        task_index.block(root, row, "Which door?")
        task_index.unblock(root, task_index.fresh(root, row))
        self.assertEqual([(e["state"], e["on"]) for e in self.events("hold")], [("asked", "user"), ("cleared", "user")])
        index = status_timeline.build_index(self.events())
        self.assertEqual([state for _, state, _ in index["holds"]["FIX.1"]], ["asked", "cleared"])

    def test_a_review_verdict_writes_a_review_event(self):
        root = self.checkout()
        row = self.row(root)
        git(root, "commit", "-q", "--allow-empty", "-m", "work")
        sha = git(root, "rev-parse", "HEAD")
        ticket_review.record(root, row, reviewer="fresh", day=datetime.date.today().isoformat(), sha=sha, verdict="hold",
                             source="reviews/one.md", note=False)
        found = self.events("review")
        self.assertEqual([(e["ticket"], e["phase"], e["verdict"]) for e in found], [("FIX.1", "verdict", "hold")])
        self.assertTrue(indemma_libs.short(found[0]["reviewed_sha"]))

    def test_asking_a_reviewer_writes_the_asked_event_and_a_dry_run_none(self):
        with mock.patch("context_pack.types", return_value=["reviewer", "fixer"]), mock.patch("context_pack.worker"), \
                mock.patch("context_pack.pack", return_value="p"), mock.patch("context_pack.named_files", return_value=[]), \
                mock.patch.object(status_providers, "typed_command", return_value=(["x"], None)), \
                mock.patch.object(status_providers, "worker_environment", return_value={}), \
                mock.patch.object(status_providers, "model", return_value="m"), \
                mock.patch.object(status_providers, "subprocess") as spawned:
            spawned.run.return_value = mock.Mock(returncode=0)
            status_providers.start("claude", "fixer", "FIX.1")
            self.assertEqual(self.events("review"), [])
            self.assertEqual(status_providers.start("claude", "reviewer", "FIX.1"), 0)
        self.assertEqual([(e["ticket"], e["phase"]) for e in self.events("review")], [("FIX.1", "asked")])

    def test_the_end_of_an_outermost_test_run_writes_one_run_event_with_its_queue_time(self):
        folder = self.tmp / "run-records"
        folder.mkdir()
        pid = str(os.getpid())
        started = datetime.datetime(2026, 12, 24, 10, 0, tzinfo=datetime.timezone.utc).timestamp()
        file = folder / f"{pid}-1.json"
        file.write_text(json.dumps({"kind": "tests", "what": "run_all.sh", "branches": ["fix/1-x"], "asked": started - 300,
                                    "started": started, "session": "s1"}))
        status_run_records.note_run(pid, file, folder)
        (found,) = self.events("run")
        self.assertEqual((found["run"], found["branches"], found["asked"], found["started"]),
                         ("tests", ["fix/1-x"], "2026-12-24T09:55:00Z", "2026-12-24T10:00:00Z"))
        marks, waits = status_timeline.marks_of({"id": "FIX.1", "branch": "fix/1-x"}, status_timeline.build_index(self.events()),
                                                ["fix/1-x"], {})
        self.assertEqual([m[1] for m in marks], ["run"])
        self.assertEqual(waits[0]["until"] - waits[0]["since"], datetime.timedelta(minutes=5))

    def test_jobs_and_nested_runs_write_no_run_event(self):
        folder = self.tmp / "run-records"
        folder.mkdir()
        pid = str(os.getpid())
        file = folder / f"{pid}-1.json"
        file.write_text(json.dumps({"kind": "job", "asked": 1, "started": 2}))
        status_run_records.note_run(pid, file, folder)
        file.write_text(json.dumps({"kind": "tests", "asked": 1, "started": 2}))
        with mock.patch.object(status_run_records, "has_outer_record", return_value=True):
            status_run_records.note_run(pid, file, folder)
        self.assertEqual(self.events("run"), [])

    def test_a_failing_run_event_never_fails_the_run_record(self):
        folder = self.tmp / "run-records"
        folder.mkdir()
        pid = str(os.getpid())
        file = folder / f"{pid}-1.json"
        file.write_text(json.dumps({"kind": "tests", "asked": 1, "started": 2}))
        with mock.patch.object(status_store, "append", side_effect=OSError("disk full")), \
                mock.patch.object(status_run_records, "records_dir", return_value=folder), \
                mock.patch.object(status_run_records, "stat", return_value=("1", "1", 0)):
            status_run_records.write("ended", pid, {})
        self.assertFalse(file.exists())

    def test_a_landing_names_its_branches_and_tickets_from_the_merge_commits(self):
        repo = self.tmp / "repo"
        repo.mkdir()
        git(repo, "init", "-q", "-b", "main")
        git(repo, "commit", "-q", "--allow-empty", "-m", "base")
        git(repo, "checkout", "-q", "-b", "fix/12-door-1224")
        git(repo, "commit", "-q", "--allow-empty", "-m", "door\n\nFixes: FIX.12")
        git(repo, "checkout", "-q", "main")
        git(repo, "checkout", "-q", "-b", "land/pk1")
        git(repo, "merge", "-q", "--no-ff", "fix/12-door-1224", "-m", "Merge branch 'fix/12-door-1224' into land/pk1")
        found = status_timeline_git.landing_members(repo, "land/pk1")
        self.assertEqual(found, {"branches": ["fix/12-door-1224"], "tickets": ["FIX.12"]})
        index = status_timeline.build_index([dict(kind="landed", at="2026-12-24T10:00:00Z", branch="land/pk1", **found)])
        self.assertEqual(index["ticket_landed"]["FIX.12"].hour, 10)
        self.assertEqual(index["branch_landed"]["fix/12-door-1224"].hour, 10)

    def test_the_landed_command_writes_the_members(self):
        import status
        repo = self.tmp / "repo2"
        repo.mkdir()
        git(repo, "init", "-q", "-b", "main")
        git(repo, "commit", "-q", "--allow-empty", "-m", "base")
        with mock.patch.object(status, "ROOT", repo), mock.patch.object(status_timeline_git, "landing_members",
                                                                       return_value={"branches": ["fix/1-a"], "tickets": ["FIX.1"]}):
            status.event(["landed", "branch=land/p9", "landed=abc"])
        (found,) = self.events("landed")
        self.assertEqual((found["branches"], found["tickets"], found["branch"]), (["fix/1-a"], ["FIX.1"], "land/p9"))

    def test_an_old_event_without_the_new_fields_still_reads(self):
        old = [dict(kind="landed", at="2026-12-09T20:20:02Z", branch="land1/status583"),
               dict(kind="status", at="2026-12-09T21:17:20Z", ticket="FIX.1", status="done"),
               dict(kind="review", at="2026-12-09T21:00:00Z", ticket="FIX.1")]
        index = status_timeline.build_index(old, None)
        self.assertEqual(index["branch_landed"], {})
        row = status_timeline.rows([{"id": "FIX.1", "title": "x", "status": "open"}], old, {}, datetime.datetime(2026, 12, 10, tzinfo=datetime.timezone.utc))[0]
        self.assertEqual(row["id"], "FIX.1")


if __name__ == "__main__":
    unittest.main()
