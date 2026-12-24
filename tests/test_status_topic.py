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
import status_work
import status_dispatch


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

    def test_timeline_stops_at_last_record(self):
        self.ticket["schedule"] = ("2026-12-17", "2026-12-20")
        self.board["created"] = {"FIX.2": status_store.moment("2026-12-01T10:00:00Z").timestamp()}
        self.board["events"] = [dict(kind="status", at="2026-12-06T10:00:00Z", ticket="FIX.2", branch="branch", status="done"),
                                dict(kind="stage", at="2026-12-06T11:00:00Z", ticket="FIX.1", branch="branch", stage="gate"),
                                dict(kind="gate", at="2026-12-06T11:05:00Z", branch="branch", seconds="120")]
        text = status_topic.details(self.board, self.now, False)
        self.assertIn('Plan · 01 Dec 10:00 to 06 Dec 10:00 UTC', text)
        self.assertIn('Plan 2026-12-17 – 2026-12-20', text)
        self.assertIn('Landed in this window · 1', text)
        self.assertIn('Gate runtime on linked branches 2m 0s', text)
        self.assertIn('Spent</b> Unreported', text)
        self.assertNotIn('data-prio=', text)

    def test_a_topic_also_holds_open_tickets_assigned_to_it_or_made_by_its_session(self):
        def record(ident, **more):
            return dict(id=ident, title=f"Door {ident}", status=more.pop("status", "open"), kind="fix", priority="P2", **more)
        self.board["records"] += [record("FIX.7", assigned_track="Doors"), record("FIX.8"), record("FIX.9"), record("FIX.10", assigned_track="Other"),
                                  record("FIX.11", status="done", assigned_track="Doors")]
        self.board["events"] = [dict(kind="ticket", at="2026-12-15T10:00:00Z", ticket="FIX.8", name="Doors"),
                                dict(kind="ticket", at="2026-12-15T10:00:00Z", ticket="FIX.9", name="Elsewhere"),
                                dict(kind="ticket", at="2026-12-15T10:00:00Z", ticket="FIX.10", name="Doors")]
        (row,) = status_board.topic_reports(self.board, self.now, assigned=True)
        self.assertEqual([t["id"] for t in row["tickets"]], ["FIX.1", "FIX.2", "FIX.7", "FIX.8"])
        (plain,) = status_board.topic_reports(self.board, self.now)
        self.assertEqual([t["id"] for t in plain["tickets"]], ["FIX.1", "FIX.2"])
        self.board["goals"] += "| Doors again | FIX.20 | Doors |\n"
        rows = status_board.topic_reports(self.board, self.now, assigned=True)
        self.assertNotIn("FIX.8", [t["id"] for row in rows for t in row["tickets"]])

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

    def test_history_does_not_drive_current_activity(self):
        self.board["events"] = [dict(kind="topic", topic="Doors", at=status_store.stamp(self.now),
                                     state="blocked", blocked="Old <package>", doing="Stale job")]
        page = status_page.page(self.board, self.now, token="live")
        topics = page.split('id="topics-reports"')[1].split('</section>')[0]
        self.assertIn("Inactive · 1", topics)
        self.assertIn("P2 × 1", topics)
        self.assertNotIn("P3 ×", topics)
        self.assertIn("Old &lt;package&gt;", topics.split("Report history")[1])
        self.assertNotIn("Old &lt;package&gt;", topics.split("Report history")[0])
        self.assertNotIn('class="state state-blocked"', topics)
        self.assertIn('href="#' + status_overview.key("focus", "Doors") + '-FIX.1"', topics)
        self.assertNotIn(".worker-settings", page)

    def test_decision_overrides_live_work_and_queue_without_hiding_them(self):
        self.board["machines"] = [dict(machine="one", at=status_store.stamp(self.now), sessions=[
            dict(id="worker", name="Worker", status="working", updated=self.now.timestamp(), topics=["Doors"])])]
        self.board["workers"] = dict(settings=dict(status_page.status_workers.DEFAULT), revision=1,
                                     checked=self.now.timestamp(), reason="Reserve",
                                     jobs=[dict(id="abc", ticket="FIX.1", state="queued", topic="Doors",
                                                queued=self.now.timestamp(), hold="Check <hold>")])
        def topics():
            page = status_page.page(self.board, self.now, token="live")
            return page.split('id="topics-reports"')[1].split('</section>')[0]
        self.ticket["stage"] = "user"
        text = topics()
        self.assertIn("Needs your decision · 1", text)
        self.assertIn('href="#accept"', text)
        self.assertIn("FIX.1 · worker queued", text)
        self.assertNotIn("Check &lt;hold&gt;", text)
        self.assertIn("Worker</b> · working", text)
        self.assertEqual(text.count('class="topic-card"'), 1)
        self.ticket["stage"] = "fixing"
        self.assertIn("Working now · 1", topics())
        self.board["machines"].clear()
        self.assertIn("Queued · 1", topics())
        self.board["workers"]["jobs"].clear()
        self.assertIn("Inactive · 1", topics())

    def test_only_open_questions_and_requests_need_action(self):
        question = dict(kind="message", type="question", id="q", to="user", topic="Doors", text="Which <door>?",
                        at=status_store.stamp(self.now), machine="one", session="s")
        self.board["events"] = [question]
        text = status_page.page(self.board, self.now)
        self.assertIn("Needs your decision · 1", text)
        self.assertIn('href="#waits-on-you">Answer on For you', text)
        self.board["events"].append(dict(kind="message", type="answer", parent="q", id="a", to="s", at=status_store.stamp(self.now),
                                         machine="one", actor="user", text="First"))
        self.board["events"].append(dict(kind="message", at=status_store.stamp(self.now), id="m",
                                         actor="user", to="coordinator", topic="Doors", work_action="next",
                                         request=True, about="FIX.1", text="Please advance"))
        text = status_page.page(self.board, self.now)
        self.assertIn("Waiting on agents · 1", text)
        self.assertIn("Do next · FIX.1", text)
        self.board["events"].append(dict(kind="message_state", at=status_store.stamp(self.now),
                                         of="m", state="done", text="Done"))
        self.assertIn("Inactive · 1", status_page.page(self.board, self.now))

    def test_dependency_readiness_is_separate_from_request_and_capacity(self):
        self.ticket.pop("stage")
        self.ticket["depends"] = ["FIX.2"]
        self.board["records"][1].update(status="blocked")
        self.board["events"] = [dict(kind="message", id="p", topic="Doors", at=status_store.stamp(self.now),
                                     to="coordinator", actor="user", request=True, work_action="topic", text="Prioritize"),
                                dict(kind="message_state", of="p", at=status_store.stamp(self.now),
                                     state="blocked", text="Quota low")]
        def topics():
            return status_page.page(self.board, self.now, token="live").split('id="topics-reports"')[1].split('</section>')[0]
        text = topics()
        self.assertIn("Track blocked · 2", text)
        self.assertIn("Waiting for FIX.2", text)
        self.assertIn("Pickup delayed", text)
        self.board["records"].append(dict(id="FIX.3", title="Independent", status="open", kind="fix", priority="P0"))
        self.board["goals"] = self.board["goals"].replace("FIX.1, FIX.2", "FIX.1, FIX.2, FIX.3")
        text = topics()
        self.assertNotIn("Track blocked", text)
        self.assertIn("Ready for pickup · 1", text)
        self.assertIn("P0 FIX.3", text)
        self.board["records"][1]["status"] = "done"
        text = topics()
        self.assertIn("Ready for pickup · 2", text)
        self.assertNotIn("Tickets on hold", text)

    def test_empty_topic(self):
        self.board["goals"] = self.board["goals"].replace("FIX.1, FIX.2", "")
        self.assertIn('No tickets linked', status_topic.details(self.board, self.now, False))


class WorkRequests(unittest.TestCase):
    def setUp(self):
        self.events = []
        self.board = dict(machines=[], branches=[], events=self.events,
                          records=[dict(id="FIX." + str(n), title="Door", status="done" if n == 3 else "open") for n in range(1, 4)],
                          goals="| Topic | Tickets | Owner |\n|---|---|---|\n| Doors | FIX.1, FIX.2, FIX.3 | Team |\n")
        self.request = dict(action="next", topic="Doors", ticket="FIX.1", revision=status_work.revision({}))

    def append(self, kind, fields):
        self.events.append(dict(kind=kind, machine="one", at=status_store.stamp(), **fields(self.events)))
        return self.events[-1]

    def submit(self, **args):
        return status_work.apply(self.board, {**self.request, **args}, self.append)[0]

    def test_one_next_and_stale_withdrawal(self):
        self.assertEqual(self.submit(), 200)
        ident = self.events[0]["id"]
        self.assertIn(ident, status_dispatch.signals(self.events, []))
        self.assertEqual(self.submit(), 409)
        self.assertEqual(self.submit(ticket="FIX.2"), 409)
        self.assertEqual(self.submit(withdraw=True), 409)
        self.assertEqual(len(self.events), 1)
        revision = status_work.revision(self.events[0])
        self.assertEqual(self.submit(withdraw=True, revision=revision), 200)
        self.assertNotIn(ident, status_dispatch.signals(self.events, []))
        self.assertEqual(self.submit(ticket="FIX.2"), 200)
        self.assertEqual(self.submit(withdraw=True, revision=revision), 409)

    def test_topic_and_blocker_render_without_executing_markup(self):
        self.assertEqual(self.submit(action="topic", ticket=""), 200)
        self.assertEqual(self.submit(), 200)
        first = self.events[0]
        self.events.append(dict(at=status_store.stamp(), kind="message_state", of=first["id"], state="blocked", text="<wait>"))
        work = status_work.requests(self.events)
        html = status_work.overview({"work": work}, True, status_overview.key)
        self.assertIn("Pickup delayed", html)
        self.assertIn("&lt;wait&gt;", html)
        self.assertNotIn("<wait>", html)
        self.assertEqual(self.submit(action="topic", ticket="", withdraw=True, revision=status_work.revision(first)), 409)
        self.assertNotIn("data-work", status_work.control({"work": work}, "Doors", False))

    def test_no_unknown_or_finished_ticket(self):
        for ticket in ("FIX.3", "FIX.4", "malformed"):
            self.assertEqual(self.submit(ticket=ticket), 409)
        self.assertEqual(self.submit(topic="Other"), 409)
        self.assertEqual(self.submit(action="x"), 400)
        self.assertEqual(self.submit(withdraw="no"), 400)
        self.assertEqual(self.events, [])
