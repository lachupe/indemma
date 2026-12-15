from http.client import HTTPConnection
import sys
import tempfile
import threading
import unittest
from contextlib import closing
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_page
import status_runs
import status_store


class RunHistory(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.ident = "123456abcdef"
        self.path = self.root / (self.ident + ".result")
        self.path.write_text("Finished <script>bad()</script>")
        self.path.with_suffix(".log").write_text("private terminal")
        event = dict(session="coordinator-" + self.ident, at="2026-12-15T12:00:00Z")
        self.events = [dict(event, kind="hello"), dict(event, kind="package", package="one", step="start"),
                       dict(event, kind="note", name="Coordinator service", actor="tool", text=f"Coordinator run {self.ident}: OK"),
                       dict(event, kind="landed", landed="1234567890", branch="fix/<alert>", at="2026-12-15T13:00:00Z"),
                       dict(event, kind="landed", landed="abcde98765", branch="other", session="other")]
        self.data = {"events": self.events}
        self.source = status_page.Source(collect=lambda: self.data, run_folder=self.root, quick=0)

    def test_detached_landing(self):
        board = self.source.current(status_store.now())
        runs = board["runs"]
        self.assertEqual(runs[self.ident]["state"], "Finished")
        self.assertNotIn("runs", self.data)
        self.assertEqual(status_runs.related(runs, {"sha": "1234567890abc"}), [self.ident])
        self.assertEqual(status_runs.related(runs, {"sha": "abcde98765"}), [])
        self.assertEqual(status_runs.related(runs, {"sha": "abcde98765", "package": "one"}), [self.ident])
        self.assertIn("/run/" + self.ident, status_page.run_history(board))
        self.assertEqual(status_page.run_history(self.data), "")

    def test_missing_and_linked_result(self):
        self.path.unlink()
        self.data["service"] = {"coordinator": {"run": self.ident, "state": "running"}}
        self.assertIn(b"Running", self.source.run_report(self.ident))
        self.path.symlink_to(self.path.with_suffix(".log"))
        self.assertNotIn(b"private terminal", self.source.run_report(self.ident))
        self.assertIsNone(status_page.Source(collect=lambda: self.data).run_report(self.ident))

    def test_report_endpoint(self):
        http = status_page.server(self.source, "127.0.0.1", 0)
        threading.Thread(target=http.serve_forever, daemon=True).start()
        self.addCleanup(http.server_close)
        self.addCleanup(http.shutdown)
        with closing(HTTPConnection(*http.server_address, timeout=5)) as client:
            client.request("GET", "/run/" + self.ident)
            reply = client.getresponse()
            self.assertEqual(reply.status, 200)
            self.assertEqual(reply.getheader("Cache-Control"), "no-store")
            page = reply.read()
            self.assertIn(b"&lt;script&gt;", page)
            self.assertIn(b"fix/&lt;alert&gt;", page)
            self.assertNotIn(b"other", page)
            self.assertNotIn(b"private terminal", page)
            for path in ("../secret", "a" * 12, self.ident + ".log"):
                client.request("GET", "/run/" + path)
                self.assertEqual(client.getresponse().status, 404)
            client.request("GET", "/run/" + self.ident, headers={"Host": "invalid.example"})
            self.assertEqual(client.getresponse().status, 403)
