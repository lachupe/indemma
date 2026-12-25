import datetime as dt
import http.client
import json
import sys
import tempfile
import threading
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_page
import status_usage as usage


class TokenUsage(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.day = dt.date(2026, 12, 20)
        self.at = "2026-12-20T12:00:00Z"
        self.event = dict(kind="session", at=self.at, session="coordinator-0123456789ab",
                          harness="codex", harness_session="one")

    def codex(self, ident, role):
        path = self.home / ".codex/sessions/2026/12/20" / (ident + ".jsonl")
        path.parent.mkdir(parents=True, exist_ok=True)
        meta = dict(id=ident, timestamp=self.at, cwd=str(self.home / "mume3d"), agent_role=role)
        counts = dict(input_tokens=79, cached_input_tokens=20, output_tokens=6)
        payload = dict(type="token_count", info=dict(total_token_usage=counts, last_token_usage=counts))
        rows = [dict(type="session_meta", payload=meta)] + [dict(type="event_msg", timestamp=self.at, payload=payload)] * 2
        path.write_text("".join(json.dumps(row) + "\n" for row in rows))

    def test_exact_session_match_review_and_unique_landings(self):
        self.codex("one", None)
        self.codex("two", "indemma-reviewer")
        self.codex("three", "indemma-reader")
        landing = dict(self.event, kind="landed", landed="abc1234567")
        rows = usage.collect(self.day, [self.event, self.event, landing, landing], self.home, self.home)
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[0][3:], ((59, 20, 6), {"abc1234567"}))
        self.assertEqual(rows[1][3:], ((59, 20, 6), None))
        page = usage.render(self.day, rows, [], "")
        self.assertIn("65</b><span>Tokens per landing", page)
        self.assertIn("65</b><span>Reviewer tokens", page)

    def test_reviewer_without_counters_is_visible_and_excluded_from_average(self):
        self.codex("measured", "indemma-reviewer")
        self.codex("missing", "indemma-reviewer")
        path = self.home / ".codex/sessions/2026/12/20/missing.jsonl"
        path.write_text(path.read_text().splitlines()[0] + "\n")
        rows = usage.collect(self.day, [], self.home, self.home)
        self.assertEqual(len(rows), 2)
        self.assertIsNone(next(row[3] for row in rows if row[2] == "missing"))
        page = usage.render(self.day, rows, [], "")
        self.assertIn("1</b><span>Missing counters", page)
        self.assertIn("65</b><span>Reviewer tokens", page)
        self.assertIn("<td>65</td><td>65</td>", page)

    def test_claude_counts_writes_once_and_excludes_missing(self):
        ident = "a" * 36
        folder = self.home / ".claudepr/projects" / usage.agent_cost.project_slug(self.home)
        folder.mkdir(parents=True)
        data = dict(input_tokens=5, cache_creation_input_tokens=13, cache_read_input_tokens=40, output_tokens=2)
        item = dict(type="assistant", timestamp=self.at, message=dict(id="same", usage=data, content="private"))
        (folder / (ident + ".jsonl")).write_text((json.dumps(item) + "\n") * 2)
        event = dict(self.event, harness="prclaude", harness_session=ident)
        events = [event, dict(self.event, session="coordinator-other")]
        rows = usage.collect(self.day, events, self.home, self.home)
        self.assertEqual(rows[0][3], (18, 40, 2))
        page = usage.render(self.day, rows, [("abc", "<script>", 6, "Pending")], "")
        self.assertIn("1</b><span>Missing counters", page)
        self.assertIn("1</b><span>Runs without landing", page)
        self.assertIn("&lt;script&gt;", page)
        self.assertNotIn("private", page)

    def test_the_header_keeps_the_board_tabs_and_a_back_link(self):
        page = usage.render(self.day, [], [], "", status_page.nav({}, True, "usage"))
        header = page.split("<header>", 1)[1].split("</header>", 1)[0]
        self.assertIn("data-back>", header)
        for name, _ in status_page.TABS:
            self.assertIn(f'href="/#{name}"', header)
        self.assertIn('href="/usage" aria-selected="true"', header)

    def test_usage_route_on_demand(self):
        source = status_page.Source(collect=lambda: {}, say=lambda: None)
        server = status_page.server(source, "127.0.0.1", 0)
        threading.Thread(target=server.serve_forever, kwargs=dict(poll_interval=0.01), daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        with mock.patch.object(usage, "page", return_value="usage") as render:
            for path, code in [("/usage?day=oops", 400), ("/usage?day=2026-12-20", 200)]:
                client = http.client.HTTPConnection(*server.server_address, timeout=3)
                self.addCleanup(client.close)
                client.request("GET", path)
                self.assertEqual(client.getresponse().status, code)
            render.assert_called_once_with(self.day, status_page.STYLE, mock.ANY)
