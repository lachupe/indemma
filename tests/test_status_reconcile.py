import datetime
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import records
import status_board
import status_dispatch
import status_page
import status_reconcile as reconcile
import status_service
import status_store as store
import status_workers
import task_index
from tests.status_support import copy_status_tools, patch_status_env
from tests.records_support import ledger_checkout
from tests.test_accept import write_record


class Assignment(unittest.TestCase):
    def setUp(self):
        self.now = store.now().replace(microsecond=0)
        self.ticket = "FIX.1"
        self.owner = dict(session="reader", machine="host", started=self.at(74))
        self.row = dict(id=self.ticket, stage="fixing", branch="work", assignment=self.owner, status="open",
                        owner="Sound", record_blob="abc", title="Door")
        self.machine = dict(machine="host", at=self.at(0), worktrees_at=self.at(0), worktrees=[])
        self.events = []

    def at(self, hours):
        return store.stamp(self.now - datetime.timedelta(hours=hours))

    def result(self, jobs=None, machines=None, branches=None):
        return reconcile.decide(self.row, self.events, [self.machine] if machines is None else machines, jobs or [],
                                branches or {}, self.now)

    def save(self, result):
        self.events.append(dict(kind="message" if result.get("to") else "reconcile", at=self.at(0), **result))

    def test_inactive_warning_is_once_and_only_the_matching_assignment_expires(self):
        self.owner["started"] = self.at(23)
        self.assertIsNone(self.result())
        self.owner["started"] = self.at(24)
        notice = self.result()
        self.assertEqual(notice["to"], "reader")
        self.save(notice)
        self.assertIsNone(self.result())
        self.now += datetime.timedelta(hours=48)
        self.machine.update(at=self.at(0), worktrees_at=self.at(0))
        release = self.result()
        self.assertEqual(release["action"], "released")
        self.save(release)
        self.assertIsNone(self.result())
        board = reconcile.project(dict(records=[dict(self.row)], events=self.events), self.now)
        row = board["records"][0]
        self.assertEqual(row["owner"], "Sound")
        self.assertNotIn("stage", row)
        self.assertNotIn("branch", row)
        self.assertIn("released", board["reconciliation"][0]["title"])
        for change in (dict(record_blob="changed"), dict(assignment=dict(self.owner, session="new"))):
            newer = reconcile.project(dict(records=[{**self.row, **change}], events=self.events))
            self.assertEqual(newer["records"][0]["stage"], "fixing")

    def test_protect_work_holds_missing_snapshots_and_newer_commits(self):
        for fields in (dict(hold=True), dict(blocked_on="user"), dict(stage_note="Hold until review"), dict(questions=1)):
            with patch.dict(self.row, fields):
                self.assertNotEqual(self.result()["action"], "released")
        for machines in ([], [dict(self.machine, at=self.at(1))], [dict(self.machine, worktrees_at=self.at(1))],
                         [dict(self.machine, worktrees=[dict(branch="work", dirty=1)])]):
            self.assertNotEqual(self.result(machines=machines)["action"], "released")
        for m in (dict(jobs=[dict(session="reader")]), dict(sessions=[dict(id="reader", status="working")]),
                  dict(queue=["work @ ffff"])):
            self.assertIsNone(self.result(machines=[dict(self.machine, **m)]))
        for state in ("review", "starting", "running", "queued"):
            self.assertIsNone(self.result(jobs=[dict(state=state, ticket=self.ticket)]))
        self.assertIsNone(self.result(branches={"work": {"committed": self.now.timestamp()}}))
        self.events.append(dict(kind="message", at=self.at(73), request=True, id="land", about=self.ticket, to="coordinator"))
        self.assertIsNone(self.result())

    def test_stopped_session_requests_one_bounded_check_without_retrying_it(self):
        self.events.append(dict(kind="session", session="reader", state="closed", branch="work", at=self.at(1)))
        action = self.result()
        self.assertTrue(action["request"])
        self.save(action)
        self.assertFalse(status_dispatch.signals(self.events, []))
        self.assertIsNone(self.result())
        self.events.append(dict(kind="message_state", of=action["id"], state="blocked", at=self.at(0)))
        self.assertFalse(status_dispatch.signals(self.events, []))
        self.assertIsNone(self.result())

    def test_pickup_updates_assignment_and_only_matching_backlog_revision(self):
        self.row.pop("assignment")
        self.row.pop("stage")
        self.row.pop("branch")
        self.events.append(dict(kind="stage", pickup=self.owner, ticket=self.ticket, branch="work",
                                stage="fixing", basis="abc", at=self.at(1)))
        board = reconcile.project(dict(records=[dict(self.row)], events=self.events))
        row = board["records"][0]
        self.assertEqual(row["assignment"], self.owner)
        self.assertEqual(row["branch"], "work")
        page = status_page.ticket_lane(dict(row, column="fixing"), board, self.now, {})
        self.assertIn("reader", page)
        self.assertIn("Sound", page)
        for stage in ("live", "user", "shots", "package", "baking"):
            row = dict(self.row, stage=stage)
            self.assertFalse(list(reconcile.assignments([row], self.events)))
        self.assertFalse(list(reconcile.assignments([dict(self.row, record_blob="changed")], self.events)))

    def test_a_worker_release_ends_the_projected_pickup_only_for_its_own_run(self):
        for field in ("assignment", "stage", "branch"):
            self.row.pop(field)
        worker = dict(session="worker-a", machine="host", started=self.at(1))
        self.events.append(dict(kind="hello", pickup=worker, ticket=self.ticket, branch="worker/a",
                                stage="fixing", basis="abc", at=self.at(1)))
        self.assertEqual([r["assignment"] for r in reconcile.assignments([dict(self.row)], self.events)], [worker])
        job = dict(id="a", ticket=self.ticket, branch="worker/a", basis="abc")
        appended = []
        with patch.object(store, "append", side_effect=lambda kind, fields: appended.append(dict(fields, kind=kind)) or fields):
            status_workers.release(dict(job, pickup=dict(worker, started=self.at(2))))
            status_workers.release(dict(job, branch="worker/b", pickup=worker))
            for event in appended:
                self.assertTrue(list(reconcile.assignments([dict(self.row)], [*self.events, event])))
            status_workers.release(dict(job, pickup=worker))
        self.assertFalse(list(reconcile.assignments([dict(self.row)], [*self.events, appended[-1]])))

    def test_new_pickup_on_unchanged_branch_has_not_landed(self):
        for stage in ("gate", "fixing"):
            self.row.update(stage=stage, _projected=True)
            self.assertIsNone(self.result(branches={"work": dict(merged=True, committed=self.now.timestamp())}))

    def test_hold_survives_timeout_and_ack_does_not_repeat_dispatch(self):
        self.events.append(dict(kind="session", session="reader", state="closed", branch="work", at=self.at(1)))
        action = self.result()
        self.save(action)
        self.events.append(dict(kind="ack", of=[action["id"]], at=self.at(0)))
        self.assertFalse(status_dispatch.signals(self.events, []))
        self.events.append(dict(kind="message_state", of=action["id"], state="blocked", at=self.at(0)))
        self.now += datetime.timedelta(hours=80)
        self.machine.update(at=self.at(0), worktrees_at=self.at(0))
        self.assertIsNone(self.result())

    def test_request_and_hold_follow_assignment_across_edits_but_release_is_exact(self):
        self.events.append(dict(kind="session", session="reader", state="closed", branch="work", at=self.at(1)))
        action = self.result()
        self.save(action)
        def issue():
            board = reconcile.project(dict(records=[dict(self.row)], events=self.events), self.now)
            return board["reconciliation"][0]["source"]
        source = issue()
        self.row.update(record_blob="new", stage="gate")
        self.assertIsNone(self.result())
        self.assertEqual(issue(), source)
        self.events.append(dict(kind="message_state", of=action["id"], state="blocked", at=self.at(0)))
        self.now += datetime.timedelta(hours=74)
        self.machine.update(at=self.at(0), worktrees_at=self.at(0))
        self.assertIsNone(self.result())
        self.row["record_blob"] = "newer"
        self.assertIsNone(self.result())
        self.events.append(dict(kind="message_state", of=action["id"], state="done", at=self.at(0)))
        self.assertEqual(self.result()["action"], "released")

    def test_explicit_handoff_hold_from_another_branch(self):
        self.events.append(dict(kind="note", handoff=True, about=self.ticket, session="lead", branch="main",
                                blocked="waiting for decision", at=self.at(2)))
        self.assertEqual(self.result()["action"], "check assignment")
        self.events.append(dict(self.events[0], blocked="none", at=self.at(1)))
        self.assertEqual(self.result()["action"], "released")

    def test_partial_landing_clears_gate_without_a_pass(self):
        self.row.update(stage="gate")
        partial = self.result(branches={"work":dict(merged=True, committed=self.now.timestamp())})
        self.assertEqual(partial["action"], "released")
        self.save(partial)
        board = reconcile.project(dict(records=[dict(self.row)], events=self.events))
        self.assertEqual(board["records"][0]["status"], "open")
        self.assertNotIn("landed", board["records"][0])


class Service(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home = Path(temp.name)
        self.state = home / "store"
        self.base_env = dict(HOME=temp.name, INDEMMA_STATUS_REPO=str(self.state),
                             INDEMMA_MACHINE="test", INDEMMA_SESSION_ID="builder",
                             GIT_AUTHOR_NAME="test", GIT_COMMITTER_NAME="test",
                             GIT_AUTHOR_EMAIL="test@example.com", GIT_COMMITTER_EMAIL="test@example.com")
        env = self.env()
        env.start()
        self.addCleanup(env.stop)
        self.state.mkdir()
        self.git(self.state, "init", "-q", "-b", "work")
        self.root = ledger_checkout(home, "repo")
        self.git(self.root, "checkout", "-qb", "work")
        self.path = write_record(self.root, "FIX.1", "fix")
        copy_status_tools(self.root / "tools")
        for tool in ("task_index.py", "verification_routes.py", "request_cameras.py", "indemma_libs.py"):
            shutil.copy(ROOT / "tools" / tool, self.root / "tools")
        (self.root / ".git/info/exclude").write_text("tools/\n")
        self.commit()

    def env(self, **more):
        return patch_status_env(self.base_env, **more)

    def git(self, folder, *args):
        return subprocess.run(["git", *args], cwd=folder, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self):
        records.commit(self.root, ["docs/tasks/backlog/fixes/FIX.1.md"], "record")

    def stage(self, stage, check=True):
        return subprocess.run([sys.executable, "tools/task_index.py", "stage", "FIX.1", stage],
                              cwd=self.root, capture_output=True, text=True, check=check).returncode

    def test_real_stage_clear_and_hold_in_isolated_board(self):
        self.stage("fixing")
        board = status_workers.board_at(self.root)
        self.assertEqual(board["records"][0]["assignment"]["session"], "builder")
        self.stage("none")
        board = status_workers.board_at(self.root)
        row = board["records"][0]
        events = board["events"]
        self.assertFalse(status_workers.eligible("FIX.1", {"FIX.1": row}, events))
        self.assertTrue(status_workers.eligible("FIX.1", {"FIX.1": dict(row, owner="other")}, events))
        self.stage("gate")
        self.assertTrue(status_workers.eligible("FIX.1", {"FIX.1": row}, store.read_events()))

    def second_checkout(self):
        other = self.root.parent / "other"
        self.git(self.root, "worktree", "add", "-qb", "other", str(other))
        shutil.copytree(self.root / "tools", other / "tools")
        records.ensure(other)
        return other

    def assert_assigned(self, owner):
        board = status_workers.board_at(self.root)
        row = board["records"][0]
        self.assertEqual(row["assignment"]["session"], owner)
        raw = status_board.records_at(self.root)[0]
        self.assertTrue(status_workers.eligible("FIX.1", {"FIX.1": raw}, board["events"]))

    def test_an_older_checkout_writes_on_the_published_record(self):
        other = self.second_checkout()
        self.path.write_text(self.path.read_text() + "\nChanged requirement\n")
        self.commit()
        self.stage("fixing")
        with patch.object(self, "root", other), self.env(INDEMMA_SESSION_ID="oldreader"):
            self.stage("gate")
        self.assert_assigned("oldreader")
        self.assertIn("Changed requirement", (other / "docs/tasks/backlog/fixes/FIX.1.md").read_text())

    def test_previous_worker_cannot_gate_or_release_a_handover(self):
        other = self.second_checkout()
        self.stage("fixing")
        with patch.object(self, "root", other), self.env(INDEMMA_SESSION_ID="newreader"):
            self.stage("fixing")
        self.assert_assigned("newreader")
        self.assertEqual(self.stage("gate", check=False), 1)
        self.assert_assigned("newreader")
        self.assertEqual(self.stage("none", check=False), 1)
        self.assert_assigned("newreader")
        with patch.object(self, "root", other), self.env(INDEMMA_SESSION_ID="newreader"):
            self.stage("none")
        board = status_workers.board_at(self.root)
        self.assertFalse(status_workers.eligible("FIX.1", {"FIX.1": board["records"][0]}, board["events"]))

    def test_a_cleared_assignment_is_published_at_once(self):
        self.stage("fixing")
        self.stage("none")
        board = status_workers.board_at(self.root)
        row = board["records"][0]
        self.assertNotIn("assignment", row)
        self.assertNotIn("stage", row)
        self.assertNotIn("branch", row)
        self.assertFalse(status_workers.eligible("FIX.1", {"FIX.1": row}, board["events"]))

    def test_transferred_clear_never_resurrects_previous_assignee(self):
        self.stage("fixing")
        self.commit()
        other = self.second_checkout()
        with patch.object(self, "root", other), self.env(INDEMMA_SESSION_ID="newreader"):
            self.stage("fixing")
            self.assert_assigned("newreader")
            self.stage("none")
        store.append("session", dict(state="closed", branch="work"), root=self.root, push=False)
        now = store.stamp()
        store.put_machine(dict(machine="test", at=now, worktrees_at=now, worktrees=[]), push=False)
        self.assertEqual(reconcile.tick(self.root, {}, store.now())["corrections"], 0)
        board = status_workers.board_at(self.root)
        row = board["records"][0]
        self.assertNotIn("assignment", row)
        self.assertNotIn("stage", row)
        self.assertFalse(status_dispatch.signals(board["events"], []))
        self.assertFalse(status_workers.eligible("FIX.1", {"FIX.1": row}, board["events"]))
        with patch.object(self, "root", other), self.env(INDEMMA_SESSION_ID="nextreader"):
            self.stage("fixing")
        self.assert_assigned("nextreader")

    def test_gate_is_on_the_record_after_a_code_commit(self):
        self.stage("fixing")
        (self.root / "work.py").write_text("x = 1\n")
        self.git(self.root, "add", "work.py")
        self.git(self.root, "commit", "-qm", "working")
        self.stage("gate")
        projected = status_workers.board_at(self.root)["records"][0]
        self.assertEqual(projected["stage"], "handed-over")
        self.assertEqual(projected["assignment"]["session"], "builder")
        self.assertFalse(projected["_projected"])

    def test_pickup_projects_owner_and_worktree_and_release_clears_session_owner(self):
        self.stage("fixing")
        row = status_workers.board_at(self.root)["records"][0]
        self.assertEqual(row["owner"], "builder")
        self.assertTrue(row["worktree"])
        self.stage("none")
        row = status_workers.board_at(self.root)["records"][0]
        self.assertEqual(row["owner"], "unassigned")
        self.assertNotIn("worktree", row)

    def test_release_checks_local_edits_and_rechecks_before_append(self):
        self.stage("gate")
        self.commit()
        now = store.now()
        store.put_machine(dict(machine="test", at=store.stamp(now), worktrees_at=store.stamp(now), worktrees=[]), push=False)
        real = store.append
        dirty = self.root / "work.txt"
        def race(*args, **kwargs):
            dirty.write_text("untracked")
            return real(*args, **kwargs)
        with patch.object(store, "append", race):
            self.assertEqual(reconcile.tick(self.root, {}, now), {})
        self.assertFalse(any(e.get("reconciliation") for e in store.read_events()))
        self.assertEqual(reconcile.tick(self.root, {}, now)["corrections"], 1)
        self.assertEqual(store.read_events()[-1]["action"], "check assignment")
        dirty.unlink()
        def reassigned(*args, **kwargs):
            real("stage", dict(ticket="FIX.1", stage="fixing", branch="new"), root=self.root, push=False)
            return real(*args, **kwargs)
        with patch.object(store, "append", reassigned):
            self.assertEqual(reconcile.tick(self.root, {}, now), {})
        self.assertFalse(any(e.get("action") == "released" for e in store.read_events()))

    def test_pending_issue_survives_resume_reclose_block_and_restart_until_resolved(self):
        self.stage("fixing")
        now = store.stamp()
        store.put_machine(dict(machine="test", at=now, worktrees_at=now, worktrees=[]), push=False)

        def refresh(kind, **fields):
            store.append(kind, fields, root=self.root, push=False)
            reconcile.tick(self.root, {}, store.now())
            board = status_workers.board_at(self.root)
            board.update(machines=store.read_machines(), branches=[], notes=[])
            return [issue["key"] for issue in status_board.attention(board, store.now())
                    if issue.get("about") == "FIX.1"]

        first = refresh("session", state="closed", branch="work")
        self.assertEqual(len(first), 1)
        self.assertEqual(refresh("session", state="working", branch="work"), first)
        self.assertEqual(refresh("session", state="closed", branch="work"), first)
        requests = [e for e in store.read_events() if e.get("reconciliation") and e.get("request")]
        self.assertEqual(len(requests), 1)
        ident = requests[0]["id"]
        self.assertEqual(refresh("message_state", of=ident, state="blocked", text="Wait for lead"), first)
        self.assertEqual(refresh("session", state="closed", branch="work"), first)
        self.assertFalse(refresh("message_state", of=ident, state="done", text="Handed over"))

    def test_paused_service_only_refreshes(self):
        with patch.object(store, "sync", return_value=(True, "")), patch.object(status_dispatch, "read", return_value={}), patch.object(reconcile, "tick") as tick:
            state = status_service.refresh({}, lambda: dict(machine="test"), self.root)
        self.assertEqual(state["state"], "online")
        tick.assert_not_called()

    def test_refresh_ignores_reconciliation_and_tick_keeps_restart_and_writeback(self):
        self.stage("gate")
        self.commit()
        now = store.now()
        snapshot = dict(machine="test", at=store.stamp(now), worktrees_at=store.stamp(now), worktrees=[])
        with patch.object(store, "sync", return_value=(True, "")), patch.object(status_dispatch, "read", return_value={"enabled": True}):
            state = status_service.refresh({}, lambda: snapshot.copy(), self.root)
        self.assertEqual(state["state"], "online")
        first = state["reconciliation"]
        self.assertEqual(first, {})
        self.assertFalse(any(e.get("reconciliation") for e in store.read_events()))
        self.assertEqual(len(status_workers.board_at(self.root)["reconciliation"]), 0)
        first = reconcile.tick(self.root, first, now)
        self.assertEqual(first["corrections"], 1)
        self.assertEqual(reconcile.tick(self.root, first, now + datetime.timedelta(seconds=1)), first)
        self.assertEqual(reconcile.tick(self.root, {}, now)["corrections"], 0)
        board = status_workers.board_at(self.root)
        self.assertEqual(len(board["reconciliation"]), 1)
        self.assertNotIn("stage", board["records"][0])
        text = self.path.read_text()
        self.path.write_text(text + "\nNew decision\n")
        self.assertFalse(reconcile.clear_released(self.root, task_index.load(self.root)))
        self.path.write_text(text)
        self.assertTrue(reconcile.clear_released(self.root, task_index.load(self.root)))
        self.assertNotIn("stage", task_index.load(self.root)[0])
        self.assertFalse(reconcile.clear_released(self.root, task_index.load(self.root)))
