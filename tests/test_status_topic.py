import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_board
import status_overview
import status_page
import status_store
import status_topic


class TopicDetail(unittest.TestCase):
    def setUp(self):
        self.now = status_store.moment("2026-12-15T12:00:00Z")
        self.ticket = dict(id="FIX.1", title="Fix <door>", status="open", kind="fix", stage="fixing", priority="P2")
        self.board = dict(records=[self.ticket, dict(id="FIX.2", title="Door frame", status="done", kind="fix", priority="P3")],
                          events=[], machines=[], branches=[], notes=[], main="main",
                          goals="| Topic | Tickets | Owner |\n|---|---|---|\n| Doors | FIX.1, FIX.2 | Builder |\n")

    def test_planning_requires_explicit_values(self):
        plan = status_board.planning("See FIX.5\nDepends on: FIX.2, FIX.1\nBlocked by: a review\nPlanned hours: 2.5\nSpent hours: 0\n"
                                     "Schedule: 2026-12-15 to 2026-12-18", dict(self.ticket, blocked_on="FIX.2"))
        self.assertEqual(plan["depends"], ["FIX.2"])
        self.assertEqual(plan["dependency_notes"], ["a review"])
        self.assertEqual(plan["schedule"], ("2026-12-15", "2026-12-18"))
        self.assertEqual(plan["spent"], 0)
        self.assertEqual(plan["planned"], 2.5)
        for span in ("2026-12-15 to 2026-12-12", "2026-12-32 to 2026-12-33"):
            empty = status_board.planning("Spent hours: -1\nSchedule: " + span, self.ticket)
            self.assertNotIn("schedule", empty)
            self.assertNotIn("spent", empty)

    def test_links_and_groups(self):
        self.ticket.update(depends=["FIX.2", "FIX.9"], planned=3, spent=0)
        text = status_page.page(self.board, self.now, token="live")
        focus = status_overview.key("focus", "Doors")
        self.assertIn(f'href="#{focus}"', text)
        self.assertIn(f'href="#{focus}-FIX.2"', text)
        self.assertNotIn(f'href="#{focus}-FIX.9"', text)
        self.assertIn('FIX.9 · unknown', text)
        self.assertIn('Fix &lt;door&gt;', text)
        self.assertIn('3 h · 1/2 tickets', text)
        self.assertIn('0 h · 1/2 tickets', text)
        self.assertIn('In progress · 1', text)
        self.assertIn('Done / Archive · 1', text)
        self.assertIn('data-ticket="FIX.1"', text.split('class="topic-focus"')[1].split('</section>')[0])
        ids = re.findall(r' id="([^"]+)"', text)
        self.assertEqual(len(ids), len(set(ids)))
        self.assertNotEqual(status_overview.key("focus", "A/B"), status_overview.key("focus", "A B"))

    def test_observations_stop_at_last_record(self):
        self.ticket["schedule"] = ("2026-12-17", "2026-12-20")
        self.board["created"] = {"FIX.2": status_store.moment("2026-12-01T10:00:00Z").timestamp()}
        self.board["events"] = [dict(kind="status", at="2026-12-06T10:00:00Z", ticket="FIX.2", branch="branch", status="done"),
                                dict(kind="stage", at="2026-12-06T11:00:00Z", ticket="FIX.1", branch="branch", stage="gate"),
                                dict(kind="gate", at="2026-12-06T11:05:00Z", branch="branch", seconds="120")]
        text = status_topic.details(self.board, self.now, False)
        self.assertIn('recorded · 2026-12-01 to 2026-12-06', text)
        self.assertIn('scheduled · 2026-12-17 to 2026-12-20', text)
        self.assertIn('Gate runtime on linked branches 2m 0s', text)
        self.assertIn('Spent</b> Unreported', text)
        self.assertNotIn('data-prio=', text)

    def test_short_registration_maps_only_to_an_unambiguous_track(self):
        self.board["goals"] = self.board["goals"].replace("Doors", "Doors track")
        self.board["machines"] = [dict(machine="one", at=status_store.stamp(self.now), sessions=[
            dict(id="worker", name="Worker", status="working", updated=self.now.timestamp(), topics=["doors"])])]
        self.board["events"] = [dict(kind="topic", topic="Doors", at=status_store.stamp(self.now), doing="Test")]
        rows = status_board.topic_reports(self.board, self.now)
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["sessions"][0]["id"], "worker")
        self.assertEqual(rows[0]["latest_report"]["doing"], "Test")
        self.board["goals"] += "| Doors | FIX.3 | Team |\n"
        track, separate = status_board.topic_reports(self.board, self.now)
        self.assertEqual(track["sessions"], [])
        self.assertEqual(separate["sessions"][0]["id"], "worker")

    def test_empty_topic(self):
        self.board["goals"] = self.board["goals"].replace("FIX.1, FIX.2", "")
        self.assertIn('No tickets linked', status_topic.details(self.board, self.now, False))
