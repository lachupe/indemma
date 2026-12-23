import contextlib
import datetime
import io
import os
import shlex
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_run_records
import status
import status_board
import status_dispatch
import status_page
import status_providers as providers
import status_store
import status_worker_run
import status_workers
from tests.status_support import patch_status_env


class Providers(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        env = patch_status_env(HOME=tmp.name, INDEMMA_STATUS_REPO=tmp.name)
        env.start()
        self.addCleanup(env.stop)
        self.now = datetime.datetime.fromisoformat("2026-12-15T17:00:00+00:00").timestamp()
        self.cap = {n: dict(installed=True, windows={k: dict(at=self.now, used=22, reset=self.now+600)
                                                     for k in ("weekly", "5h")}) for n in providers.LABELS}
        self.routes = {"workers": ["prclaude", "antigravity"], "coordinator": ["codex", "claude"]}

    def test_usage_reading_ignores_model_only_limits_and_missing_sessions(self):
        text = ("Current session: 4% used · resets Dec 15, 10pm (Europe/Berlin)\n"
                "Current week (all models): 95% used · resets Dec 19, 11:59am (Europe/Berlin)\n"
                "Current week (Fable): 10% used · resets Dec 16, 6:59am (Europe/Berlin)")
        samples = providers.claude_windows(dict(result=text, num_turns=0), self.now)
        self.assertEqual(samples["5h"]["used"], 4)
        self.assertEqual(samples["weekly"]["used"], 95)
        self.assertEqual(samples["weekly"]["reset"], datetime.datetime.fromisoformat("2026-12-19T10:59:00+00:00").timestamp())
        self.assertEqual(providers.claude_windows(dict(result=text, num_turns=1), self.now), {})
        del samples["5h"]
        self.assertEqual(providers.available("prclaude", dict(installed=True, windows=samples), 20, self.now),
                         "At or below reserve")

    def test_accounts_without_a_five_hour_window_start_on_their_weekly_reading(self):
        weekly = dict(weekly=dict(at=self.now, used=5, reset=self.now + 600))
        for name in providers.LABELS:
            account = dict(installed=True, windows=weekly)
            self.assertEqual(providers.available(name, account, 20, self.now), "")
            self.assertEqual(providers.available(name, account, 20, self.now, running=1), "")
        self.assertEqual(providers.available("claude", dict(installed=True, windows={}), 20, self.now), "Usage unknown")

    def test_malformed_windows_are_not_a_reading(self):
        for used in (200, -2, None, "0", False, float("nan")):
            self.assertEqual(providers.reading([{"window_minutes": 300, "used_percent": used, "resets_at": 100}], 1), {})
        for window in ({"window_minutes": 60, "used_percent": 10, "resets_at": 100},
                       {"window_minutes": 300, "used_percent": 10, "resets_at": True},
                       {"window_minutes": True, "used_percent": 10, "resets_at": 100},
                       {"window_minutes": 300, "used_percent": 10, "resets_at": 0},
                       {"window_minutes": 300, "used_percent": 10, "resets_at": 2 ** 34},
                       None, "x"):
            self.assertEqual(providers.reading([window], 1), {})
        self.assertEqual(providers.reading([{"window_minutes": 300, "used_percent": 10, "resets_at": 100}], 1),
                         {"5h": {"used": 10, "reset": 100, "at": 1}})

    def test_antigravity_separates_pools_and_ignores_disabled_buckets(self):
        groups = [dict(buckets=[dict(id=name+"-weekly", window="weekly", remaining_fraction=value,
                                     reset_time="2026-12-18T23:17:47Z"), dict(disabled=True)])
                  for name, value in (("gemini", 0), ("3p", .75))]
        result = providers.agy_groups(dict(command=dict(data=dict(groups=groups))), self.now)
        self.assertEqual(result["gemini"]["weekly"]["used"], 100)
        self.assertEqual(result["3p"]["weekly"]["used"], 25)
        self.assertNotIn("5h", result["3p"])

    def test_only_save_priorities_changes_legacy_routing(self):
        with status_workers.locked() as data:
            data["settings"]["claude"] = True
        for name, usage in (("codex", 75), ("claude", 10)):
            for window in self.cap[name]["windows"].values():
                window["used"] = usage
        def choose():
            return providers.choose(status_workers.read(), "workers", self.cap, self.now)
        self.assertEqual(choose(), "claude")
        for revision, extra in enumerate(({}, {"claude": False})):
            limits = dict(limit=2, reserve=20, budget=150000, **extra)
            self.assertEqual(status_workers.control(dict(revision=revision, action="settings", settings=limits))[0], 200)
            ledger = status_workers.read()
            self.assertNotIn("routing", ledger)
            self.assertTrue(ledger["settings"]["claude"])
            self.assertEqual(choose(), "claude")
        routes = dict(workers=["codex", "claude"], coordinator=["codex"])
        self.assertEqual(status_workers.control(dict(revision=2, action="routing", routing=routes))[0], 200)
        self.assertEqual(choose(), "codex")

    def test_provider_order_is_persistent_separate_and_skips_stale_or_exhausted(self):
        def save(routes):
            return status_workers.control(dict(revision=0, action="routing", routing=routes))[0]
        self.assertEqual(save(dict(self.routes, coordinator=[])), 400)
        self.assertEqual(save(dict(self.routes, workers=["shell"])), 400)
        self.assertEqual(save(dict(self.routes, workers=["codex", "codex"])), 400)
        self.assertEqual(save(self.routes), 200)
        self.assertEqual(save(self.routes), 409)
        ledger = status_workers.read()
        def choose(role):
            return providers.choose(ledger, role, self.cap, self.now)
        self.assertEqual(choose("workers"), "prclaude")
        self.assertEqual(choose("coordinator"), "codex")
        self.cap["prclaude"]["windows"]["weekly"]["used"] = 80
        self.cap["codex"]["windows"]["weekly"]["at"] -= 3600
        self.assertEqual(choose("workers"), "antigravity")
        self.assertEqual(choose("coordinator"), "claude")
        self.cap["antigravity"]["installed"] = False
        self.assertIsNone(choose("workers"))

    def test_profile_isolation_and_commands(self):
        base = dict(ANTHROPIC_API_KEY="test", CLAUDE_CONFIG_DIR="other")
        for name, profile in (("prclaude", ".claudepr"), ("claude", ".claude")):
            env = providers.environment(name, base)
            self.assertEqual(Path(env["CLAUDE_CONFIG_DIR"]), self.root / profile)
            self.assertNotIn("ANTHROPIC_API_KEY", env)
            command, stdin = status_worker_run.arguments(dict(provider=name, model="sonnet"), "P")
            self.assertIn("Worker size: small", stdin)
            self.assertEqual(stdin.splitlines()[-1], "P")
            self.assertEqual(command[0], "claude")
            self.assertIn("Bash", command[command.index("--tools") + 1].split(","))
        self.assertEqual(base["CLAUDE_CONFIG_DIR"], "other")
        argv, stdin = status_dispatch.command(dict(adapter="antigravity", model="model"), self.root, self.root, "P")
        self.assertEqual((argv[0], argv[-1], stdin), ("agy", "--print=P", None))
        self.assertEqual(argv[argv.index("--effort") + 1], "medium")

    def test_one_start_may_name_its_model_and_effort(self):
        def said(*options):
            out, err = io.StringIO(), io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err), \
                    patch("context_pack.worker", return_value=SimpleNamespace(tier="standard", name="indemma-fixer")), \
                    patch("context_pack.pack", return_value="P"), patch("context_pack.named_files", return_value=[]):
                code = providers.main(["start", options[0], "fixer", "FIX.1", "--dry-run", *options[1:]])
            return code, shlex.split(out.getvalue().splitlines()[0]) if out.getvalue() else [], err.getvalue()
        code, plain, _ = said("claude")
        self.assertEqual((code, plain[plain.index("--model") + 1]), (0, "sonnet"))
        self.assertNotIn("--effort", plain)
        code, chosen, _ = said("claude", "--model=opus", "--effort=medium")
        self.assertEqual((code, chosen[chosen.index("--model") + 1], chosen[chosen.index("--effort") + 1]), (0, "opus", "medium"))
        code, argv, err = said("codex", "--effort=medium")
        self.assertEqual((code, argv), (2, []))
        self.assertIn("--effort", err)

    def test_coordinator_uses_low_effort_and_cheaper_routine_checks(self):
        self.assertEqual(providers.model("codex", {}, "coordinator"), "gpt-6.2-sol")
        self.assertEqual(providers.model("claude", {}, "coordinator"), "sonnet")
        self.assertEqual(providers.model("prclaude", {}, "coordinator"), "sonnet")
        self.assertEqual(providers.model("antigravity", {}, "coordinator"), "gemini-helium-medium")
        self.assertEqual(providers.model("antigravity", {"group": "3p"}, "coordinator"), "claude-sonnet-5-5-medium")
        self.assertEqual(providers.model("codex", {}), "gpt-6.3-astra")
        self.assertEqual(providers.model("antigravity", {}), "gemini-4-neon-medium")
        codex_argv, _ = status_dispatch.command(dict(adapter="codex", executable="codex"), self.root, self.root, "P")
        self.assertEqual(codex_argv[codex_argv.index("--model") + 1], "gpt-6.2-sol")
        self.assertIn('model_reasoning_effort="low"', codex_argv)
        claude_argv, _ = status_dispatch.command(dict(adapter="claude", model="sonnet"), self.root, self.root, "P")
        self.assertEqual(claude_argv[claude_argv.index("--model") + 1], "sonnet")
        self.assertEqual(claude_argv[claude_argv.index("--effort") + 1], "low")
        self.assertEqual(providers.model("prclaude", {}, "check"), "haiku")
        self.assertEqual(providers.model("prclaude", {}), "sonnet")
        agy_argv, _ = status_dispatch.command(dict(adapter="antigravity", model="gemini-helium-medium"), self.root, self.root, "P")
        self.assertEqual(agy_argv[agy_argv.index("--model") + 1], "gemini-helium-medium")
        self.assertEqual(agy_argv[agy_argv.index("--effort") + 1], "medium")

    def test_small_arch_skips_old_timer_and_runs_on_direct_message(self):
        home = status_dispatch.folder()
        home.mkdir(parents=True)
        status_dispatch.save(home / "config.json", dict(enabled=True, adapter="codex"))
        status_dispatch.save(home / "state.json", dict(signals=["old"], next_check=self.now))
        with status_workers.locked() as data:
            data.update(routing=dict(workers=["codex"], coordinator=["prclaude"]), capacity=self.cap)
        event = dict(id="old", kind="message", text="test", session="other", at=status_store.stamp(), to="coordinator", request=True)
        with patch.object(status_dispatch.subprocess, "Popen") as run, patch.object(status_store, "append"):
            run.return_value.returncode = 0
            result = status_dispatch.tick(self.root, [event], [], self.now)
            run.assert_not_called()
            result = status_dispatch.tick(self.root, [event, dict(event, id="new")], [], self.now + 1)
            self.assertEqual((result["provider"], result["model"]), ("prclaude", "sonnet"))

    def test_coordinator_holds_and_continues_under_same_assignment(self):
        home = status_dispatch.folder()
        home.mkdir(parents=True)
        config = dict(enabled=True, adapter="codex")
        status_dispatch.save(home / "config.json", config)
        with status_workers.locked() as data:
            data.update(routing=self.routes, capacity={})
        event = dict(id="pick", kind="message", text="test", session="other", at=status_store.stamp(), to="coordinator", request=True)
        with patch.object(status_dispatch.subprocess, "Popen") as run, patch.object(status_store, "append"):
            result = status_dispatch.tick(self.root, [event], [], self.now)
            self.assertEqual(result["state"], "waiting")
            run.assert_not_called()
            self.cap["codex"]["installed"] = False
            with status_workers.locked() as data:
                data["capacity"] = self.cap
            run.return_value.returncode = 0
            result = status_dispatch.tick(self.root, [event], [], self.now)
            self.assertEqual(result["provider"], "claude")
            self.assertEqual(run.call_args.args[0][0], "claude")
            self.assertEqual(status_dispatch.read(home / "config.json"), config)


class Queue(unittest.TestCase):
    def test_watchers_and_nested_package_are_not_extra_active_jobs(self):
        jobs = [dict(name=name, what=what, minutes=5, folder="mume3d") for name, what in (
            ("gate-queue", "gate-queue.sh"), ("codex-queue", "queue.sh"), ("listener", "tools/status.py wait"),
            ("launch-a", "tools/land_package.sh a feat/example"), ("package-a", "land_package a"),
            ("status-gate", "tools/quick_gate.sh"))]
        active, background = status_board.job_groups(jobs)
        self.assertEqual([j["name"] for j in active], ["package-a", "status-gate"])
        self.assertIn("feat/example", active[0]["what"])
        self.assertEqual(len(background), 3)
        machine = dict(machine="arch", jobs=jobs, at=status_store.stamp(), worktrees=[
            dict(name="mume3d", branch="fix/FIX.1"), dict(name="mume3d", branch="fix/FIX.2")])
        queue = status_board.queue(dict(events=[], machines=[machine], branches=[], records=[]), status_store.now())
        self.assertFalse(any(row["tickets"] for row in queue["in progress"]))

    def test_slot_identifiers_and_separate_wait_time(self):
        with tempfile.TemporaryDirectory() as tmp:
            file = Path(tmp)/"slot.1"
            file.touch()
            data = file.stat()
            key = f"{os.major(data.st_dev):x}:{os.minor(data.st_dev):x}:{data.st_ino}"
            self.assertEqual(status_run_records.locked_slots(file.parent, f"1: FLOCK ADVISORY WRITE 42 {key} 0 EOF"), [1])
        slots = dict(limit=2, occupied=1, held=[1], waiting=1, waiters=[dict(seconds=65, what="next")],
                     holders=[dict(slot=1, seconds=34, what="test <one>")])
        text = status_page.slot_view(dict(slots=slots))
        for value in ("Slot 1 · Open", "Slot 2 · Occupied", "34s running", "Waiting 1m 05s", "test &lt;one&gt;"):
            self.assertIn(value, text)

    def test_resources_show_slots_without_worker_accounts_or_limits(self):
        machine = dict(machine="arch", at=status_store.stamp(), jobs=[dict(name="check", minutes=3)],
                       sessions=[dict(id="abc", status="working", role="worker", topics=["Workflow"], observed_jobs=["check"])])
        data = dict(external=1, jobs=[], settings=dict(limit=1))
        text = status_page.resources(dict(machines=[machine], workers=data), status_store.now())
        self.assertIn("Slots and wait times", text)
        for gone in ("External worker", "0 open", "limit", "active", "Workflow"):
            self.assertNotIn(gone, text)
