import http.client
import threading
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_page
import status_reports as reports
import status_worker_ui as ui


class Reports(unittest.TestCase):
    def setUp(self):
        self.at = "2026-12-15T17:08:40Z"
        self.record = dict(id="FIX.1", title="FIX.1 — A ridge <test>", pictures=[
            dict(name="finds/request-pictures/FIX.1.webp", label="Original view")])
        self.fields = dict(topic="Terrain", tickets="FIX.1", change="Keep hills", effect="Depth", remaining="Measure")
        self.tip = dict(kind="landed", at=self.at, sha="merge", landed="merge", branch="land1/atlas")
        self.report = dict(self.fields, kind="report", at=self.at, sha="a", id="one", session="author",
                           pictured="FIX.1", picture=self.record["pictures"][0]["name"])
        self.report["tickets"] = ["FIX.1"]
        self.report["digest"] = reports.picture_digest(self.report["picture"], b"image")

    def test_only_merged_reports_and_latest_correction_per_session(self):
        events = [self.report, self.tip, dict(self.report, change="Correction"), dict(self.report, sha="b", session="second"),
                  dict(self.report, sha="other", change="Draft"), dict(self.tip, sha="later", landed="later")]
        graph = "later merge\nmerge a b\na base\nb base\nbase"
        result = reports.linked(events, graph)
        self.assertEqual(sorted(r["change"] for r in result["merge"]), ["Correction", "Keep hills"])
        self.assertEqual(result["later"], [])
        body = ui.journal(dict(events=events, records=[self.record], main_graph=graph))
        self.assertIn("Session report missing", body)
        self.assertIn("FIX.1 — A ridge &lt;test&gt;", body)
        self.assertIn("Original view", body)
        self.assertNotIn("Draft", body)
        self.assertIn('src="/pic/FIX.1/0/', body)
        self.assertIn("Correction", body)

    def test_picture_follows_filename_and_never_switches_to_a_replacement(self):
        images = self.record["pictures"]
        images.insert(0, dict(name="finds/other.webp", label="Different"))
        self.assertIn('src="/pic/FIX.1/1/', reports.card(self.report, {"FIX.1": self.record}))
        images.pop()
        self.assertNotIn("<img", reports.card(self.report, {"FIX.1": self.record}))

    def test_submit_selects_a_recorded_picture_and_rejects_unsafe_input(self):
        with patch.object(reports, "picture_data", return_value=b"image"), patch.object(reports.status_store, "git") as git, patch.object(reports.status_store, "place", return_value={}), \
                patch.object(reports.status_board, "records_at", return_value=[self.record]), \
                patch.object(reports.status_store, "append", return_value=dict(id="id")) as append:
            git.return_value.returncode = 0
            git.return_value.stdout = "a"*40
            for bad in (dict(tickets="FIX.2"), dict(picture="FIX.1:99"), dict(change=" "), dict(effect="x"*201),
                        dict(sha="--help"), dict(picture="../../private")):
                with self.assertRaises(ValueError):
                    reports.publish(".", {**self.fields, **bad}, [])
            append.assert_not_called()
            self.assertEqual(reports.publish(".", dict(self.fields, picture="FIX.1:0"), []), 0)
            self.assertEqual(append.call_args.args[1]["picture"], self.report["picture"])

    def test_serve_exact_bytes_or_no_picture_even_after_render(self):
        image = b"image"
        source = status_page.Source(pictures=lambda name: (image, "image/webp") if image else None)
        source.board = (None, {"records": [self.record]})
        server = status_page.server(source, "127.0.0.1", 0)
        self.addCleanup(server.server_close)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.shutdown)
        def get():
            client = http.client.HTTPConnection("127.0.0.1", server.server_port, timeout=5)
            client.request("GET", "/pic/FIX.1/0/" + self.report["digest"])
            reply = client.getresponse()
            reply.read()
            client.close()
            return reply.status
        self.assertEqual(get(), 200)
        image = b"replacement"
        self.assertEqual(get(), 404)
        image = None
        self.assertEqual(get(), 404)
        image = b"image"
        self.record["pictures"].insert(0, dict(name="finds/other.webp", label="Different"))
        self.assertEqual(get(), 404)
        del self.report["digest"]
        self.assertNotIn("<img", reports.card(self.report, {"FIX.1": self.record}))
