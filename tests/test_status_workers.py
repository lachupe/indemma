import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_page
import status_store
import status_worker_run as runner
import status_workers as workers
from tests.status_support import patch_status_env


class Workers(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        env = patch_status_env(HOME=temp.name, INDEMMA_STATUS_REPO=str(self.root / "store"))
        env.start()
        self.addCleanup(env.stop)
        self.now = time.time()
        self.board = dict(main="abc", goals="| Topic | Tickets | Owner |\n|---|---|---|\n| Doors | FIX.1, FIX.2 | Team |\n",
                          records=[dict(id=f"FIX.{n}", title="Door", kind="fix", priority="P2", status="open") for n in (1, 2)],
                          events=[], machines=[], notes=[], branches=[])
        self.queue = dict(action="queue", ticket="FIX.1", topic="Doors", revision=0)
        self.capacity = {n: dict(installed=True, windows={k: dict(used=40, at=self.now, reset=self.now+3600)
                                                        for k in ("5h", "weekly")}) for n in ("codex", "claude")}

    def test_usage_counts_only_uncached_input_and_output(self):
        data = dict(tokens=0, cached=0, metered=False)
        usage = dict(input_tokens=18, output_tokens=3, cached_input_tokens=19)
        runner.account(data, dict(type="turn.completed", usage=usage))
        self.assertFalse(data["metered"])
        usage["cached_input_tokens"] = 10
        runner.account(data, dict(type="turn.completed", usage=usage))
        self.assertEqual(data, dict(input=8, output=3, tokens=11, cached=10, metered=True))

    def test_unlimited_default_still_meters_and_obeys_timeout(self):
        data = workers.read()
        self.assertEqual(data["settings"]["budget"], 0)
        self.assertIn('<option value="0" selected>No limit</option>', status_page.status_worker_ui.panel(dict(workers=data), True))
        data["jobs"].append(dict(state="review", finished=self.now, allowance=0, metered=True, tokens=300000))
        self.assertEqual(workers.consumed(data["jobs"], self.now), 300000)
        self.assertEqual(workers.admission(data, self.capacity, self.now, 40)[0], "codex")
        data["settings"]["budget"] = 200000
        self.assertIsNone(workers.admission(data, self.capacity, self.now, 40)[0])
        self.assertFalse(runner.stop_reason(time.monotonic()+10, 0, 300000))
        self.assertTrue(runner.stop_reason(time.monotonic()+10, 50000, 50000))
        self.assertTrue(runner.stop_reason(time.monotonic()-1, 0, 0))
        for bad in (-1, False, 9999):
            self.assertFalse(workers.valid(dict(workers.DEFAULT, budget=bad)))

    def test_running_worker_identity_is_visible_before_settings(self):
        data = workers.read()
        ui = status_page.status_worker_ui
        self.assertIn("No workers running", ui.panel(dict(workers=data), True))
        data["jobs"].append(dict(id="abc", state="running", topic="Doors", ticket="FIX.1",
                                 nickname="Small Arch", provider="prclaude", model="sonnet", started=self.now))
        page = ui.panel(dict(workers=data), True)
        top = page.split("Parallel workers")[0]
        self.assertIn("Small Arch · running", top)
        self.assertIn('href="#assignment-abc"', top)
        self.assertIn('id="assignment-abc"', page)
        self.assertIn("worker-abc", top)
        self.assertNotIn("No workers running", top)

    def test_idle_approval_and_budget(self):
        data = workers.read()
        data["settings"]["budget"] = 200000
        def choose(external=0, free=50):
            return workers.admission(data, self.capacity, self.now, free, external)[0]
        self.assertEqual(choose(), "codex")
        self.assertIsNone(choose(1))
        self.assertIsNone(choose(free=12))
        self.capacity["codex"]["windows"]["weekly"]["used"] = 83
        self.assertIsNone(choose())
        data["settings"]["claude"] = True
        self.assertEqual(choose(), "claude")
        self.capacity["claude"]["windows"]["5h"]["at"] -= 3600
        self.assertIsNone(choose())
        self.capacity["claude"]["windows"]["5h"]["at"] = self.now
        data["jobs"].append(dict(state="review", finished=self.now, allowance=50000, metered=True, tokens=180000))
        self.assertIsNone(choose())
        data["jobs"][0]["finished"] -= 18001
        self.assertEqual(choose(), "claude")
        data["settings"]["limit"] = 0
        self.assertIsNone(choose())

    def test_rename_accounts_without_moving_permissions(self):
        names = dict(codex="Codex", claude="Arch", prclaude="Small Arch", antigravity="AGY (Neon)")
        def save(revision, **changes):
            return workers.control(dict(action="nicknames", revision=revision, nicknames=dict(names, **changes)))[0]
        for bad in ("", " Codex", "codex", "small arch", "X" * 33, False):
            self.assertEqual(save(0, claude=bad), 400)
        self.assertEqual(save(0), 200)
        self.assertEqual(save(0), 409)
        self.assertEqual(save(1, claude="Small Arch", prclaude="Arch"), 200)
        data = workers.read()
        self.assertNotIn("routing", data)
        self.assertNotIn("allowances", data)
        self.assertEqual(data["settings"], workers.DEFAULT)
        data["jobs"].append(dict(id="test", ticket="FIX.1", state="reviewed", topic="Doors",
                                 provider="claude", nickname="Arch", model="sonnet", started=self.now, finished=self.now))
        panel = status_page.status_worker_ui.panel(dict(workers=data), True)
        self.assertIn("Small Arch</b> (claude)", panel)
        self.assertIn("Arch (claude) · sonnet", panel)
        self.assertIn('data-nickname="prclaude" value="Arch"', panel)
        self.assertEqual(save(2, claude='Arch <"test">'), 200)
        self.assertIn("Arch &lt;&quot;test&quot;&gt;", status_page.status_worker_ui.providers(workers.read(), True, self.now, {}))

    def test_configuration_is_atomic_and_does_not_opt_in_to_routing_on_other_edits(self):
        providers = workers.status_providers
        limits = {name: dict(providers.WORKER_LIMITS, starts=4) for name in providers.LABELS}
        action = dict(action="configure", settings=dict(limit=2, budget=0, reserve=30), revision=0,
                      allowances=limits, nicknames=dict(providers.LABELS, claude="Arch"),
                      routing=providers.preferences(workers.read()))
        before = workers.read()
        self.assertEqual(workers.control(dict(action, routing={}))[0], 400)
        self.assertEqual(workers.read(), before)
        self.assertEqual(workers.control(action)[0], 200)
        saved = workers.read()
        self.assertNotIn("routing", saved)
        self.assertEqual(saved["allowances"], limits)
        self.assertEqual(saved["nicknames"]["claude"], "Arch")
        self.assertEqual(saved["settings"]["reserve"], 30)
        self.assertEqual(workers.control(action)[0], 409)
        action["routing"]["workers"] = ["claude"]
        self.assertEqual(workers.control(dict(action, revision=1))[0], 200)
        self.assertEqual(workers.read()["routing"]["workers"], ["claude"])

    def test_account_controls_and_revision(self):
        providers = workers.status_providers
        limits = {name: dict(providers.WORKER_LIMITS) for name in providers.LABELS}
        action = dict(action="allowances", revision=0, allowances=limits)
        for key, bad in (("parallel", 11), ("parallel", None), ("starts", -1), ("topics", False), ("reserve", 101)):
            limits["codex"][key] = bad
            self.assertEqual(workers.control(action)[0], 400)
            limits["codex"][key] = providers.WORKER_LIMITS[key]
        limits["codex"].update(parallel=0, starts=4, topics=2, reserve=5)
        self.assertEqual(workers.control(action)[0], 200)
        self.assertEqual(workers.control(action)[0], 409)
        data = workers.read()
        self.assertNotIn("routing", data)
        self.assertEqual(data["allowances"], limits)
        self.assertIsNone(workers.admission(data, self.capacity, self.now, 40)[0])
        panel = status_page.status_worker_ui.panel(dict(workers=data), True)
        self.assertIn('data-account="codex" aria-label="Codex Starts / 5h" value="4"', panel)
        self.assertEqual(panel.count("Save changes"), 1)
        self.assertEqual(panel.count('class="provider"'), 4)
        self.assertNotIn("Save priorities", panel)
        self.assertIn("Queue worker", panel)

    def test_account_fallback_topics_and_expiry(self):
        providers = workers.status_providers
        limits = {name: dict(providers.WORKER_LIMITS) for name in providers.LABELS}
        limits["codex"].update(parallel=1, starts=2, topics=1, reserve=5)
        data = dict(workers.read(), allowances=limits, routing=dict(workers=["codex", "claude"], coordinator=["codex"]))
        self.capacity["codex"]["windows"]["weekly"]["used"] = 90
        def choose(topic, active=()):
            return providers.choose(data, "workers", self.capacity, self.now, active, topic)
        job = dict(provider="codex", topic="Doors", started=self.now-100, state="reviewed")
        data["jobs"].append(job)
        self.assertEqual(choose("Doors"), "codex")
        self.assertEqual(choose("Walls"), "claude")
        self.assertEqual(choose("Doors", [job]), "claude")
        self.assertIsNone(providers.choose(data, "coordinator", self.capacity, self.now))
        data["jobs"].append(dict(job, failed=True, finished=self.now-1000, started=self.now-1500))
        self.assertEqual(choose("Doors"), "claude")
        self.now += workers.WINDOW
        for window in self.capacity["codex"]["windows"].values():
            window.update(at=self.now, reset=self.now+3600)
        self.assertEqual(choose("Walls"), "codex")

    def test_parent_can_pick_only_explicitly_linked_children(self):
        self.board["goals"] = ("| # | Goal | Tickets |\n|---|---|---|\n| 2 | Finish | the list below |\n"
                               "## Groups (goal 2)\n| Group | Tickets |\n|---|---|\n| Doors | FIX.1 |\n| Walls | FIX.1 |\n"
                               "### Later\n| Topic | Tickets |\n|---|---|\n| Extras | FIX.2 |\n")
        listed = workers.status_board.tracks(self.board["goals"], self.board["records"])
        self.assertEqual([t["id"] for t in listed[0]["tickets"]], ["FIX.1"])
        self.board["events"].append(dict(kind="message", actor="user", to="coordinator", id="p", request=True,
                                         topic="Finish", work_action="topic", at=status_store.stamp()))
        action = dict(self.queue, topic="Finish", request="p")
        self.assertEqual(workers.control(dict(action, ticket="FIX.2"), self.board)[0], 409)
        self.assertEqual(workers.control(action, self.board)[0], 200)

    def test_holds_checked_while_capacity_is_missing(self):
        self.assertEqual(workers.control(self.queue, self.board)[0], 200)
        self.board["records"][0]["depends"] = ["FIX.9"]
        with patch.object(workers.status_service, "health", return_value=dict(automatic_wake=True, state="online")), \
                patch.object(workers, "board_at", return_value=self.board), patch.object(workers, "launch") as launch:
            workers.tick(self.root, {})
            data = workers.read()
            self.assertEqual(data["jobs"][0]["hold"], "Waiting for FIX.9")
            self.assertEqual(workers.ticket_checks(self.board, data["jobs"])["FIX.2"][0], "ready")
            self.board["records"][0]["depends"] = []
            workers.tick(self.root, {})
            self.assertEqual(workers.read()["jobs"][0]["hold"], "")
            launch.assert_not_called()

    def test_held_queue_head_does_not_prevent_independent_pickup(self):
        self.assertEqual(workers.control(self.queue, self.board)[0], 200)
        self.assertEqual(workers.control(dict(self.queue, ticket="FIX.2", revision=1), self.board)[0], 200)
        self.board["records"][0]["depends"] = ["FIX.2"]
        with patch.object(workers.status_service, "health", return_value=dict(automatic_wake=True, state="online")), \
                patch.object(workers, "board_at", return_value=self.board), \
                patch.object(workers.shutil, "disk_usage", return_value=type("Disk", (), {"free": 50e9})), \
                patch.object(workers, "launch") as start:
            workers.tick(self.root, self.capacity)
            self.assertEqual(start.call_args.args[1]["ticket"], "FIX.2")
            self.assertEqual(workers.read()["jobs"][0]["hold"], "Waiting for FIX.2")

    def test_topic_limit_skips_blocked_head(self):
        self.board["goals"] = self.board["goals"].replace("FIX.1, FIX.2", "FIX.1") + "| Walls | FIX.2 | Team |\n"
        self.assertEqual(workers.control(self.queue, self.board)[0], 200)
        self.assertEqual(workers.control(dict(self.queue, topic="Walls", ticket="FIX.2", revision=1), self.board)[0], 200)
        with workers.locked() as data:
            data["allowances"] = {n: dict(workers.status_providers.WORKER_LIMITS, topics=1)
                                  for n in workers.status_providers.LABELS}
            data["jobs"].append(dict(state="reviewed", provider="codex", topic="Walls", started=self.now-60))
        with patch.object(workers.status_service, "health", return_value=dict(automatic_wake=True, state="online")), \
                patch.object(workers, "board_at", return_value=self.board), \
                patch.object(workers.shutil, "disk_usage", return_value=type("Disk", (), {"free": 50e9})), \
                patch.object(workers, "launch") as start:
            workers.tick(self.root, self.capacity)
            self.assertEqual(start.call_args.args[1]["ticket"], "FIX.2")
            self.assertIn("Topic limit", workers.read()["jobs"][0]["hold"])

    def test_missing_window_and_running_reservations(self):
        data = workers.read()
        data["settings"]["limit"] = 2
        data["jobs"] = [dict(state="running", provider="codex", allowance=50000)]
        self.assertEqual(workers.consumed(data["jobs"], self.now), 50000)
        def choose():
            return workers.admission(data, self.capacity, self.now, 40)[0]
        self.assertEqual(choose(), "codex")
        self.capacity["codex"]["windows"]["5h"]["used"] = 67
        self.assertIsNone(choose())
        del self.capacity["codex"]["windows"]["5h"]
        self.assertEqual(choose(), "codex")
        data["jobs"].clear()
        self.assertEqual(choose(), "codex")
        self.capacity["codex"]["windows"].clear()
        self.assertIsNone(choose())

    def test_the_user_can_allow_up_to_ten_workers_at_once(self):
        for limit, code in ((10, 200), (11, 400)):
            settings = {**workers.read()["settings"], "limit": limit}
            self.assertEqual(workers.control(dict(revision=workers.read()["revision"], action="settings", settings=settings))[0], code)
        self.assertEqual(workers.read()["settings"]["limit"], 10)

    def test_controls_reject_duplicates_stale_posts_and_unsafe_limits(self):
        submit = lambda **data: workers.control({**self.queue, **data}, self.board)[0]
        self.assertEqual(submit(ticket="bad"), 400)
        self.assertEqual(submit(topic="unknown"), 409)
        self.assertEqual(submit(action="settings", settings={**workers.DEFAULT, "limit": 11}), 400)
        self.assertEqual(submit(), 200)
        self.assertEqual(submit(), 409)
        self.assertEqual(submit(revision=1), 409)
        ident = workers.read()["jobs"][0]["id"]
        self.assertEqual(submit(action="cancel", id=ident, revision=1), 200)
        self.assertEqual(submit(revision=2), 200)

    def test_clear_is_ticket_specific_and_preserves_independent_holds(self):
        stage = dict(kind="stage", ticket="FIX.1", stage="fixing")
        clear = dict(stage, stage="none")
        records = {"FIX.1": self.board["records"][0]}
        self.assertFalse(workers.eligible("FIX.1", records, [stage, clear]))
        for changes in ([dict(kind="note", handoff=True, about="FIX.1", blocked="waiting"), clear],
                        [stage, dict(clear, ticket="FIX.2")], [clear, dict(stage, stage="gate")],
                        [dict(kind="status", ticket="FIX.1", status="blocked"), clear],
                        [stage, dict(kind="status", ticket="FIX.1", status="open")]):
            self.assertTrue(workers.eligible("FIX.1", records, changes))
        for field in ("hold", "blocked_on", "branch", "covered_by", "dependency_notes", "assignment"):
            row = {**records["FIX.1"], field: "pending"}
            self.assertTrue(workers.eligible("FIX.1", {"FIX.1": row}, [clear]))

    def test_assignment_requires_an_open_ticket_and_current_request(self):
        row = self.board["records"][0]
        for hold in [dict(owner="Someone"), dict(status="blocked"), dict(stage="fixing"), dict(depends=["FIX.2"]), dict(questions=1)]:
            self.assertTrue(workers.eligible("FIX.1", {"FIX.1": {**row, **hold}}, []))
        event = dict(kind="message", to="coordinator", actor="user", request=True, id="a", work_action="next",
                     topic="Doors", about="FIX.1", at=status_store.stamp())
        self.board["events"].append(event)
        self.assertEqual(workers.control({**self.queue, "request": "a"}, self.board)[0], 200)
        self.board["events"].append(dict(kind="message_state", of="a", state="superseded", at=status_store.stamp()))
        self.assertFalse(workers.authorized(workers.read()["jobs"][0], self.board["events"]))

    def test_supervisor_does_not_duplicate_a_running_worker_or_restart_a_lost_one(self):
        workers.control(self.queue, self.board)
        workers.control({**self.queue, "ticket": "FIX.2", "revision": 1}, self.board)
        def launch(root, job):
            job.update(pid=99, process_start="abc")
        with patch.object(workers.status_capacity, "snapshot", return_value=self.capacity), \
                patch.object(workers.status_service, "health", return_value=dict(automatic_wake=True, state="online")), \
                patch.object(workers, "board_at", return_value=self.board), \
                patch.object(workers.shutil, "disk_usage", return_value=type("Disk", (), {"free": 50e9})), \
                patch.object(workers.status_service, "started", return_value="abc") as started, \
                patch.object(workers, "launch", side_effect=launch) as start:
            workers.tick(self.root)
            workers.tick(self.root)
            self.assertEqual(start.call_count, 1)
            started.return_value = "other"
            workers.tick(self.root)
            data = workers.read()
            self.assertEqual(data["jobs"][0]["state"], "review")
            self.assertEqual(start.call_count, 2)
            self.assertEqual(data["jobs"][1]["ticket"], "FIX.2")

    def test_a_reviewed_run_frees_its_ticket_and_a_run_in_review_keeps_it(self):
        pickup = dict(session="worker-a", machine="host", started=status_store.stamp())
        self.board["records"][0]["record_blob"] = "abc"
        self.assertEqual(workers.control(self.queue, self.board)[0], 200)
        self.board["events"].append(dict(kind="hello", ticket="FIX.1", stage="fixing", basis="abc", branch="worker/a",
                                         pickup=pickup, session="worker-a", at=status_store.stamp()))
        with workers.locked() as data:
            data["jobs"][0].update(state="review", branch="worker/a", basis="abc", pickup=pickup)
        def checks():
            board = workers.status_reconcile.project(json.loads(json.dumps(self.board)))
            return workers.ticket_checks(board, workers.read()["jobs"])["FIX.1"]
        self.assertEqual(checks(), ("assigned", "Worker review"))
        def append(kind, fields):
            event = dict(kind=kind, at=status_store.stamp(), **{k: v for k, v in fields.items() if v is not None})
            self.board["events"].append(event)
            return event
        with patch.object(status_store, "append", side_effect=append):
            ident = workers.read()["jobs"][0]["id"]
            self.assertEqual(workers.control(dict(action="reviewed", id=ident, revision=1), self.board)[0], 200)
        self.assertEqual(checks(), ("ready", ""))
        self.assertTrue(workers.read()["jobs"][0]["released"])

    def test_release_writes_one_event_and_cancel_of_a_queued_job_writes_none(self):
        appended = []
        def append(kind, fields):
            appended.append(dict(kind=kind, **fields))
            return appended[-1]
        job = dict(id="a", ticket="FIX.1", branch="worker/a", basis="abc", pickup=dict(session="worker-a"))
        with patch.object(status_store, "append", side_effect=append):
            self.assertTrue(workers.release(job))
            self.assertTrue(workers.release(job))
            self.assertEqual(len(appended), 1)
            self.assertEqual(workers.control(self.queue, self.board)[0], 200)
            ident = workers.read()["jobs"][0]["id"]
            self.assertEqual(workers.control(dict(action="cancel", id=ident, revision=1), self.board)[0], 200)
        self.assertEqual(len(appended), 1)
        self.assertEqual(workers.read()["jobs"][0]["state"], "cancelled")

    def test_an_unsettled_store_at_the_end_keeps_the_review_and_leaves_the_release_to_reviewed(self):
        events = []
        script = "import json; print(json.dumps(dict(type='item.completed',item=dict(type='agent_message',text='Nothing to do'))))"
        def unsettled(job):
            raise status_store.Unsettled("not settled")
        with patch.object(workers, "release", side_effect=unsettled):
            with self.assertRaises(status_store.Unsettled):
                self.worker_run(script, events)
        job = workers.read()["jobs"][0]
        self.assertEqual((job["state"], job["released"], job["report"]), ("review", False, "Nothing to do"))
        self.assertTrue(events[-1]["request"])
        with patch.object(status_store, "append", side_effect=lambda kind, fields: dict(kind=kind, **fields)):
            self.assertEqual(workers.control(dict(action="reviewed", id=job["id"], revision=workers.read()["revision"]), self.board)[0], 200)
        self.assertTrue(workers.read()["jobs"][0]["released"])

    def worker_run(self, script, events):
        for folder in ("docs/plan", "docs/adr", "docs/tasks/backlog/fixes"):
            (self.root / folder).mkdir(parents=True)
        (self.root / "docs/plan/goals.md").write_text(self.board["goals"])
        (self.root / "docs/adr/INDEX.md").write_text("")
        row = self.board["records"][0]
        contents = "".join(f"{key}: {json.dumps(value)}\n" for key, value in row.items())
        (self.root / "docs/tasks/backlog/fixes/FIX.1.md").write_text("---\n" + contents + "---\n# FIX.1 — Door\n")
        def git(*args):
            return subprocess.check_output(["git", "-C", str(self.root), *args], text=True).strip()
        git("init", "-q")
        git("add", "docs")
        git("-c", "user.name=test", "-c", "user.email=test@example.org", "commit", "-qm", "test")
        workers.control(self.queue, self.board)
        with workers.locked() as data:
            job = data["jobs"][0]
            job.update(main=git("rev-parse", "HEAD"), branch="worker/test", state="starting", pid=os.getpid(),
                       started=self.now, allowance=50000, provider="codex", model="fixture")
        def append(kind, fields):
            events.append(dict(kind=kind, at=status_store.stamp(), **fields))
            return events[-1]
        with patch.object(status_store, "ROOT", self.root), patch.object(status_store, "read_events", return_value=events), \
                patch.object(runner, "arguments", side_effect=lambda job, text: ([sys.executable, "-c", script], text)), \
                patch.object(status_store, "append", side_effect=append):
            runner.run(job["id"])
        return workers.read()["jobs"][0]

    def test_worker_launch_and_handover_with_isolated_git_and_cli(self):
        events = [dict(kind="note", topic="Doors", handoff=True, text="Existing hinge approved", at=status_store.stamp())]
        script = """import sys,json,pathlib
assert "Existing hinge approved" in sys.stdin.read()
pathlib.Path('.godot/worker-estimate').write_text('12')
pathlib.Path('made.txt').write_text('door')
print(json.dumps(dict(type='item.completed',item=dict(type='agent_message',text='Ready <test>'))))
print(json.dumps(dict(type='turn.completed',usage=dict(input_tokens=20,cached_input_tokens=5,output_tokens=9))))"""
        job = self.worker_run(script, events)
        self.assertEqual((job["state"], job["tokens"], job["estimate"], job["released"], job["report"]),
                         ("review", 24, 12, False, "Ready <test>"))
        self.assertFalse(any(e.get("relinquish") for e in events))
        self.assertTrue((Path(job["path"]) / "made.txt").exists())
        self.assertFalse((self.root / "made.txt").exists())
        self.assertTrue(events[-1]["request"])
        self.assertEqual(events[-1]["to"], "coordinator")
        data = workers.read()
        data["jobs"].append(dict(id="active", ticket="FIX.2", topic="Doors", state="running", provider="codex",
                                 nickname="Codex <active>", model="fixture", started=self.now))
        html = status_page.page({**self.board, "workers": data}, status_store.now(), token="test")
        self.assertNotIn('data-tab="workers"', html)
        self.assertNotIn('id="panel-workers"', html)
        self.assertNotIn('<a href="#workers">Controls</a>', html)
        self.assertIn("FIX.2 · Codex &lt;active&gt; · running", html)
        self.assertNotIn('href="#workers"', html)
        self.assertNotIn("Ready &lt;test&gt;", html)
        self.assertNotIn("estimate 12 min", html)
        self.assertNotIn('data-worker="configure"', html)
        panel = status_page.status_worker_ui.panel({"workers": workers.read()}, True)
        self.assertIn("Ready &lt;test&gt;", panel)
        self.assertIn("estimate 12 min", panel)
        self.assertIn('data-worker="configure"', panel)

    def test_a_run_that_changed_nothing_frees_its_ticket_when_it_ends(self):
        events = []
        script = "import json; print(json.dumps(dict(type='item.completed',item=dict(type='agent_message',text='Nothing to do'))))"
        job = self.worker_run(script, events)
        self.assertEqual((job["state"], job["released"]), ("review", True))
        pickup = next(e for e in events if e.get("pickup"))
        release = next(e for e in events if e.get("relinquish"))
        self.assertEqual((release["stage"], release["relinquish"], release["assigned_branch"]),
                         ("none", pickup["pickup"], pickup["branch"]))
        row = dict(self.board["records"][0])
        self.assertTrue(workers.status_reconcile.held(row, [pickup]))
        self.assertFalse(workers.status_reconcile.held(row, [pickup, release]))
