import contextlib
import datetime
import http.client
import io
import json
import os
import sqlite3
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import agent_efficiency as efficiency
import status_page
import status_store as store


NOW = store.moment("2026-12-15T12:00:00Z")
END = NOW.timestamp()


def at(offset):
    return store.stamp(NOW + datetime.timedelta(seconds=offset))


def event(offset, kind, **fields):
    entry = dict(timestamp=at(offset), type="event_msg", payload=dict(type=kind, **fields))
    return json.dumps(entry).encode() + b"\n"


def tokens(offset, total, last):
    def usage(n):
        return dict(input_tokens=10 * n, cached_input_tokens=7 * n, output_tokens=2 * n, reasoning_output_tokens=n)
    return event(offset, "token_count", info=dict(total_token_usage=usage(total), last_token_usage=usage(last)))


def stage(offset, ticket, value, branch="topic"):
    return dict(at=at(offset), kind="stage", ticket=ticket, session="worker", harness_session="native",
                branch=branch, stage=value)


class Measurement(unittest.TestCase):
    def test_window_baseline_repeats_cache_resets_and_elapsed_time(self):
        lines = [tokens(-65, 20, 2), tokens(-55, 24, 4), tokens(-54, 24, 4), tokens(-48, 3, 1),
                 event(-47, "task_complete", duration_ms=22000, last_agent_message="private"),
                 json.dumps(dict(type="compacted", timestamp=at(-40))).encode(),
                 event(-35, "token_count", info=None), b'{"type":"token_count",', tokens(3, 9, 6)]
        usage, tickets = efficiency.measure(lines, END - 60, END, [])
        self.assertEqual((usage["input"], usage["cached_input"], usage["output"], usage["tokens"]), (50, 35, 10, 60))
        self.assertEqual((usage["turn_ms"], usage["completed_turns"], usage["compactions"]), (13000, 1, 1))
        self.assertEqual((usage["invalid_events"], usage["discontinuities"]), (1, 1))
        self.assertFalse(tickets)

    def test_unfinished_cross_branch_and_overlapping_stages_stay_unassigned(self):
        events = [stage(-100, "A", "fixing"), stage(-45, "B", "fixing"), stage(-35, "B", "gate"),
                  stage(-25, "C", "fixing"), stage(-24, "C", "gate", "else"), stage(-5, "A", "gate")]
        windows = efficiency.stage_windows(events, END)
        lines = [tokens(-50 + i * 10, i + 1, 1) for i in range(5)]
        usage, tickets = efficiency.measure(lines, END - 60, END, windows["native"])
        self.assertEqual((usage["tokens"], tickets), (60, {"A": 24}))

    def test_copied_parent_history_is_baseline_only(self):
        meta = dict(timestamp=at(-35), type="session_meta", payload=dict(id="child", timestamp=at(-36)))
        history = [tokens(-45, 8, 8), event(-40, "task_complete", duration_ms=1000)]
        for lines in ([json.dumps(meta).encode(), *history], [*history, json.dumps(meta).encode()]):
            usage, tickets = efficiency.measure([*lines, tokens(-22, 10, 2)], END - 60, END, [], "child")
            self.assertEqual((usage["tokens"], usage["completed_turns"]), (24, 0))

    def test_counter_gap_across_ticket_and_report_boundaries(self):
        lines = [tokens(-70, 1, 1), tokens(-30, 20, 1)]
        for start, expected in [(-60, 12), (-80, 240)]:
            usage, tickets = efficiency.measure(lines, END + start, END, [(END - 50, END - 20, "A")])
            self.assertEqual((usage["tokens"], usage["discontinuities"], tickets), (expected, 1, {"A": 12}))

    def test_no_branch_means_no_ticket_match(self):
        events = [stage(-50, "A", "fixing", ""), stage(-5, "A", "gate", "")]
        windows = efficiency.stage_windows(events, END)
        usage, tickets = efficiency.measure([tokens(-30, 2, 2)], END - 60, END, windows["native"])
        self.assertEqual((usage["tokens"], tickets), (24, {}))

    def test_index_scope_and_unreadable_or_outside_rollouts(self):
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder)
            file = home / "archived_sessions" / "entry.jsonl"
            file.parent.mkdir()
            file.write_bytes(tokens(-15, 5, 2) + event(-10, "agent_message", text="PRIVATE"))
            other = home / "elsewhere.jsonl"
            other.write_bytes(tokens(-15, 500, 500))
            with contextlib.closing(sqlite3.connect(home / "state_1.sqlite")) as db:
                db.execute("CREATE TABLE threads(id, rollout_path, cwd, updated_at)")
                db.executemany("INSERT INTO threads VALUES(?,?,?,?)", [
                    ("native", str(file), "mume", END), ("foreign", str(other), "mume", END),
                    ("other", str(file), "other", END), ("old", str(file), "mume", END - 80),
                    ("missing", None, "mume", END)])
                db.commit()
            events = [stage(-90, "A", "fixing"), stage(-8, "A", "gate")]
            with mock.patch.object(efficiency, "history", return_value={"done": ["A", "B"]}):
                data = efficiency.report(60, now=NOW, events=events, home=home)
            usage = data["usage"]
            self.assertEqual((usage["sessions"], usage["measured"], usage["missing"]), (3, 1, 2))
            self.assertEqual((usage["tokens"], usage["by_ticket"], usage["unassigned"]), (24, {"A": 24}, 0))
            self.assertEqual(data["period_tokens_per_done"], 12)
            self.assertTrue(data["warnings"])
            self.assertNotIn("PRIVATE", json.dumps(data))

    def test_missing_sources_do_not_become_zero_cost(self):
        with tempfile.TemporaryDirectory() as folder:
            data = efficiency.report(now=NOW, events=[], root=folder, home=Path(folder))
        for key in ("usage", "delivery", "period_tokens_per_done", "gates"):
            self.assertIsNone(data[key])
        self.assertTrue(data["warnings"])
        with mock.patch.object(efficiency, "report", return_value=data) as report:
            for args in (["--json"], []):
                with contextlib.redirect_stdout(io.StringIO()) as output:
                    efficiency.main(["--since=7d", *args])
                report.assert_called_with(604800)
                if args:
                    self.assertEqual(json.loads(output.getvalue()), data)
                else:
                    self.assertEqual(output.getvalue().strip(), efficiency.summary(data))


class Delivery(unittest.TestCase):
    def test_merged_outcomes_and_gate_commits(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            def git(*args):
                return subprocess.check_output(["git", "-C", folder, "-c", "user.name=Test", "-c",
                                                "user.email=test@example.org", *args], text=True).strip()

            git("init", "-q", "-b", "main")
            path = root / "docs/tasks/backlog/fixes"
            path.mkdir(parents=True)

            def save(ticket, status, stage=None):
                fields = dict(id=ticket, status=status, stage=stage)
                (path / f"{ticket}.md").write_text("---\n" + "".join(
                    f"{k}: {json.dumps(v)}\n" for k, v in fields.items()) + "---\n# Ticket\n")

            def commit():
                git("add", "docs")
                git("commit", "-qm", "records")

            save("A", "needs-verification", "user")
            save("B", "needs-verification", "shots")
            save("C", "open")
            save("F", "done")
            with mock.patch.dict(os.environ, GIT_COMMITTER_DATE="2000-01-01T00:00:00Z"):
                commit()
            git("checkout", "-qb", "worker")
            save("E", "open")
            save("A", "done")
            save("B", "open", "fixing")
            save("C", "superseded")
            save("D", "done")
            commit()
            git("checkout", "-q", "main")
            git("merge", "--no-ff", "-qm", "package", "worker")
            moved = path.parent / "other"
            moved.mkdir()
            (path / "F.md").rename(moved / "F.md")
            (path / "E.md").rename(moved / "E.md")
            changed = moved / "E.md"
            changed.write_text(changed.read_text().replace('"open"', '"done"'))
            save("A", "open", "fixing")
            commit()
            save("A", "done")
            commit()
            sha = git("rev-parse", "HEAD")
            git("update-ref", "refs/remotes/origin/ledger", sha)
            end = store.now().timestamp() + 5
            result = efficiency.history(root, end - 120, end)
            self.assertEqual(result, dict(main=sha[:10], done=["A", "D", "E"], from_user=["A"],
                                          reopened=["A"], added_done=["D"], returned=["B"]))
            checks = [dict(kind="gate", sha=value, result=outcome) for value, outcome in
                      [(sha, "failed"), (sha, "passed"), ("f" * 40, "failed"), (sha, "no-slot")]]
            self.assertEqual(efficiency.gate_results(root, checks), dict(passed=1, failed=1, unknown=1))


class Board(unittest.TestCase):
    def test_live_link_scans_only_on_request_and_escapes_results(self):
        board = dict(main="abc", notes=[], records=[], branches=[], machines=[], events=[])
        source = status_page.Source(collect=lambda: board, say=lambda: None)
        with mock.patch.object(efficiency, "report", return_value=dict(
                usage=None, delivery=None, gates=None, since="start", until="end", warnings=["<unsafe>"],
                period_tokens_per_done=None)) as report:
            self.assertNotIn('href="/efficiency"', status_page.page(board, NOW))
            self.assertIn('href="/efficiency"', source.text())
            report.assert_not_called()
            with status_page.server(source, port=0) as server:
                thread = threading.Thread(target=server.serve_forever)
                thread.start()
                try:
                    with contextlib.closing(http.client.HTTPConnection(*server.server_address, timeout=5)) as conn:
                        conn.request("GET", "/efficiency", headers={"Host": "invalid"})
                        self.assertEqual(conn.getresponse().status, 403)
                        conn.request("GET", "/efficiency")
                        response = conn.getresponse()
                        self.assertEqual(response.status, 200)
                        self.assertIn(b"&lt;unsafe&gt;", response.read())
                finally:
                    server.shutdown()
                    thread.join()
            report.assert_called_once_with()
