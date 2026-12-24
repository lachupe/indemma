"""The timeline of a ticket (tools/status_timeline.py, FEAT.771): each step from made-up events, rounds, waiting and gaps."""
import datetime
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_timeline as T
import status_timeline_view

UTC = datetime.timezone.utc
NOW = datetime.datetime(2026, 12, 24, 12, 0, tzinfo=UTC)
BRANCH = "fix/1-door-1224"


def at(hour, day=24, minute=0):
    return f"2026-12-{day:02d}T{hour:02d}:{minute:02d}:00Z"


def stamp(hour, day=24, minute=0):
    return datetime.datetime(2026, 12, day, hour, minute, tzinfo=UTC).timestamp()


def stage(when, name="in-progress", **more):
    return dict(kind="stage", at=when, ticket="FIX.1", branch=BRANCH, stage=name, **more)


def gate(when, result="passed", seconds="600"):
    return dict(kind="gate", at=when, branch=BRANCH, result=result, seconds=seconds)


def handover(when, result="ok"):
    return dict(kind="handover", at=when, branch=BRANCH, result=result)


def review(when, phase, verdict=""):
    return dict(kind="review", at=when, ticket="FIX.1", phase=phase, verdict=verdict)


def made(events, record=None, created=True):
    record = {"id": "FIX.1", "title": "FIX.1 — A door", "status": "open", "kind": "fix", "stage": "in-progress", **(record or {})}
    return T.rows([record], events, {"FIX.1": stamp(8)} if created else {}, NOW)[0]


def steps(row):
    return [(seg["step"], seg["start"].hour, seg["end"].hour if seg["end"] else None) for seg in row["segments"]]


class Steps(unittest.TestCase):
    def test_plan_then_build_open(self):
        row = made([stage(at(9))])
        self.assertEqual(steps(row), [("Plan", 8, 9), ("Build", 9, 12)])
        self.assertTrue(row["segments"][-1]["open"])
        self.assertEqual(row["step"], "Build")
        self.assertEqual(row["title"], "A door")

    def test_gate_starts_with_its_seconds_and_ends_at_the_last_run(self):
        row = made([stage(at(9)), gate(at(10, minute=30), "failed"), gate(at(11), "passed")])
        self.assertEqual(steps(row)[:3], [("Plan", 8, 9), ("Build", 9, 10), ("Gate", 10, 11)])
        self.assertEqual(row["segments"][2]["start"].minute, 20)
        self.assertIn("2 gate runs, last passed", row["segments"][2]["evidence"][0])

    def test_handover_then_landing_then_done(self):
        events = [stage(at(9)), gate(at(10)), handover(at(10, minute=5)),
                  dict(kind="package", at=at(11), package="p1", branches=[BRANCH]),
                  dict(kind="landed", at=at(12), branch="land/p1"), dict(kind="status", at=at(13, 24), ticket="FIX.1", status="done")]
        row = T.rows([{"id": "FIX.1", "title": "FIX.1 — A door", "status": "done", "closed": "2026-12-24"}], events, {"FIX.1": stamp(8)},
                     datetime.datetime(2026, 12, 25, tzinfo=UTC))[0]
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Plan", "Build", "Gate", "Bake and landing", "Check"])
        self.assertEqual(row["segments"][3]["end"].hour, 12)
        self.assertEqual(row["segments"][4]["end"].hour, 13)
        self.assertTrue(row["final"])
        self.assertIsNone(row["waiting"])

    def test_review_round_with_hold_goes_back_to_build(self):
        events = [stage(at(9)), review(at(10), "asked"), review(at(10, minute=40), "verdict", "hold"), review(at(11, minute=10), "asked"),
                  review(at(11, minute=30), "verdict", "land"), handover(at(11, minute=45))]
        row = made(events)
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Plan", "Build", "Review", "Build", "Review", "Bake and landing"])
        self.assertIn("HOLD: back to Build", row["segments"][3]["evidence"])
        self.assertEqual(row["rounds"], 2)

    def test_refused_handover_returns_to_build_and_a_second_round_follows(self):
        events = [stage(at(9)), gate(at(10), "failed"), handover(at(10, minute=1), "refused"), gate(at(11), "passed"), handover(at(11, minute=2))]
        row = made(events)
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Plan", "Build", "Gate", "Build", "Gate", "Bake and landing"])
        self.assertEqual(row["rounds"], 2)

    def test_pickup_after_handover_starts_a_round(self):
        row = made([stage(at(9)), handover(at(10)), stage(at(11))])
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Plan", "Build", "Bake and landing", "Build"])


class Waiting(unittest.TestCase):
    def test_handed_over_waits_for_landing_then_for_a_bake(self):
        events = [stage(at(9)), handover(at(10))]
        row = made(events)
        self.assertEqual((row["waiting"]["kind"], row["waiting"]["since"].hour), ("landing", 10))
        plan = dict(kind="plan", at=at(10, minute=5), package="bake1", bake=True, entries=[dict(branch=BRANCH)])
        self.assertEqual(made(events + [plan])["waiting"]["kind"], "bake")

    def test_question_dependency_and_queue_in_that_order(self):
        events = [stage(at(9)), dict(kind="message", type="question", about="FIX.1", at=at(9, minute=30))]
        row = made(events, {"questions": ["why"], "depends": ["FIX.2"]})
        self.assertEqual((row["waiting"]["kind"], row["waiting"]["since"].minute), ("you", 30))
        record = {"depends": ["FIX.2"]}
        index = T.build_index(events)
        both = T.rows([{"id": "FIX.1", "title": "x", "status": "open", "depends": ["FIX.2"]}, {"id": "FIX.2", "title": "y", "status": "open"}],
                      events, {}, NOW, index=index)
        self.assertEqual({row["id"]: (row["waiting"] or {}).get("kind") for row in both}, {"FIX.1": "ticket", "FIX.2": None})
        queued = made([stage(at(9)), dict(kind="queue", at=at(10), branches=[BRANCH], package="q1")])
        self.assertEqual(queued["waiting"]["kind"], "machine")
        self.assertEqual(record["depends"], ["FIX.2"])

    def test_finished_ticket_waits_for_nothing(self):
        self.assertIsNone(made([stage(at(9))], {"status": "done"})["waiting"])

    def test_user_stage_waits_for_you_with_unknown_start(self):
        row = made([stage(at(9))], {"stage": "user"})
        self.assertEqual(row["waiting"]["kind"], "you")
        self.assertTrue(any("when it began is unknown" in note for note in row["unknown"]))


def run_event(start, end, kind="tests", asked=None):
    def moment_(pair):
        return at(pair[0], minute=pair[1])
    return dict(kind="run", at=moment_(end), run=kind, branches=[BRANCH], started=moment_(start), asked=moment_(asked or start))


class Looking(unittest.TestCase):
    def test_test_and_picture_runs_draw_look_between_build_and_review(self):
        events = [stage(at(9)), run_event((9, 30), (10, 0)), run_event((10, 20), (10, 40), "screenshots"), review(at(11), "asked")]
        row = made(events)
        self.assertEqual(steps(row)[:4], [("Plan", 8, 9), ("Build", 9, 9), ("Look", 9, 10), ("Review", 11, 12)])
        self.assertIn("2 test or picture runs", row["segments"][2]["evidence"][0])

    def test_a_gate_run_is_not_a_look_and_a_queue_wait_is_kept(self):
        events = [stage(at(9)), run_event((10, 0), (10, 5), "gate", asked=(9, 40))]
        row = made(events)
        self.assertNotIn("Look", [seg["step"] for seg in row["segments"]])
        self.assertEqual(len(row["waits_past"]), 1)
        self.assertEqual(row["waits_past"][0]["until"].hour, 10)

    def test_a_hold_event_gives_the_start_of_waiting_for_you(self):
        events = [stage(at(9)), dict(kind="hold", at=at(10), ticket="FIX.1", state="asked", on="user")]
        row = made(events, {"questions": 1})
        self.assertEqual((row["waiting"]["kind"], row["waiting"]["since"].hour), ("you", 10))
        cleared = made(events + [dict(kind="hold", at=at(11), ticket="FIX.1", state="cleared", on="user")])
        self.assertIsNone(cleared["waiting"])

    def test_the_stage_event_gives_the_start_of_waiting_for_your_check(self):
        events = [stage(at(9)), stage(at(10), "user")]
        self.assertEqual(made(events, {"stage": "user"})["waiting"]["since"].hour, 10)

    def test_a_gate_needing_a_bake_names_the_bake(self):
        events = [stage(at(9)), dict(gate(at(10)), needs_bake="yes"), handover(at(10, minute=5))]
        self.assertEqual(made(events)["waiting"]["reason"], "the next bake")

    def test_a_hold_verdict_without_a_review_request_closes_the_open_step(self):
        events = [stage(at(9)), gate(at(10)), review(at(11), "verdict", "hold")]
        row = made(events)
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Plan", "Build", "Gate", "Build"])
        self.assertEqual(row["segments"][2]["end"].hour, 10)

    def test_the_unclaimed_branches_are_said_in_text_and_page(self):
        extra = {"gated_branches": 974, "unclaimed_branches": 168}
        row = made([stage(at(9))])
        self.assertIn("no ticket claims: 168 of 974", T.text([row], NOW, 3, extra=extra))
        self.assertIn("no ticket claims: 168 of 974", status_timeline_view.section("topic", [row], NOW, extra))

    def test_review_events_after_the_record_day_replace_the_day_bar(self):
        events = [stage(at(9)), review(at(10), "asked"), review(at(10, minute=30), "verdict", "land")]
        row = made(events, {"review": {"day": "2026-12-24", "verdict": "land"}})
        self.assertEqual([seg["precision"] for seg in row["segments"] if seg["step"] == "Review"], ["time"])


class Branches(unittest.TestCase):
    def test_a_branch_found_by_commit_messages_belongs_to_the_ticket(self):
        events = [dict(kind="gate", at=at(10), branch="odd-name", result="passed", seconds="60")]
        extra = {"loose": {"odd-name": ["FIX.1"]}}
        row = T.rows([{"id": "FIX.1", "title": "x", "status": "open"}], events, {}, NOW, extra=extra)[0]
        self.assertEqual((row["branches"], [seg["step"] for seg in row["segments"]]), (["odd-name"], ["Gate"]))

    def test_a_branch_name_with_the_id_belongs_to_the_ticket(self):
        events = [dict(kind="gate", at=at(10), branch="fix/1-odd-1224", result="passed", seconds="60")]
        row = T.rows([{"id": "FIX.1", "title": "x", "status": "open"}], events, {}, NOW)[0]
        self.assertEqual(row["branches"], ["fix/1-odd-1224"])

    def test_a_landing_from_git_closes_bake_and_landing(self):
        events = [stage(at(9)), handover(at(10))]
        extra = {"landings": [{"at": stamp(11), "branches": [BRANCH]}]}
        row = T.rows([{"id": "FIX.1", "title": "x", "status": "open", "branch": BRANCH}], events, {}, NOW, extra=extra)[0]
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Build", "Bake and landing", "Check"])


class Movement(unittest.TestCase):
    def test_days_without_a_commit_are_quiet_and_the_text_marks_them(self):
        events = [stage(at(9, 21))]
        extra = {"commits": {BRANCH: [datetime.datetime(2026, 12, 22, 10, tzinfo=UTC), datetime.datetime(2026, 12, 24, 9, tzinfo=UTC)]}}
        row = T.rows([{"id": "FIX.1", "title": "x", "status": "open", "branch": BRANCH}], events, {}, NOW, extra=extra)[0]
        self.assertTrue(T.quiet(row, datetime.date(2026, 12, 23)))
        self.assertFalse(T.quiet(row, datetime.date(2026, 12, 22)))
        out = T.text([row], NOW, 3)
        self.assertIn("b", out.splitlines()[3].split()[2])
        html = status_timeline_view.section("topic", [row], NOW)
        self.assertIn("tl-quiet", html)
        self.assertIn("no commit or event on 23 Dec", html)

    def test_a_row_without_commit_data_has_no_quiet_days(self):
        row = made([stage(at(9, 21))])
        self.assertFalse(T.quiet(row, datetime.date(2026, 12, 23)))

    def test_rows_that_did_not_move_fold_and_the_latest_mover_comes_first_within_a_step(self):
        old = {"id": "FIX.2", "title": "old", "status": "open", "stage": "in-progress"}
        new = {"id": "FIX.3", "title": "new", "status": "open", "stage": "in-progress"}
        events = [dict(stage(at(9, 10)), ticket="FIX.2", branch="a/b"), dict(stage(at(9, 24)), ticket="FIX.3", branch="c/d"),
                  dict(stage(at(9, 23)), ticket="FIX.1", branch=BRANCH)]
        found = T.rows([old, new, {"id": "FIX.1", "title": "mid", "status": "open"}], events, {}, NOW)
        self.assertEqual([row["id"] for row in found], ["FIX.3", "FIX.1", "FIX.2"])
        moving, still, _ = T.shown(found, NOW, 3)
        self.assertEqual(([r["id"] for r in moving], [r["id"] for r in still]), (["FIX.3", "FIX.1"], ["FIX.2"]))
        self.assertIn("No movement in this window", status_timeline_view.section("topic", found, NOW))
        self.assertIn("without movement", T.text(found, NOW, 3))


class NowLine(unittest.TestCase):
    def test_no_past_bar_crosses_the_now_line(self):
        for events in ([stage(NOW.strftime("%Y-%m-%dT%H:%M:%SZ"))], [stage(at(11, minute=59)), gate(at(12))], [stage(at(9)), gate(at(10))]):
            html = status_timeline_view.section("topic", [made(events)], NOW)
            tracks = html.split('class="tl-track"')[1:]
            self.assertTrue(tracks)
            for track in tracks:
                now_pct = float(re.search(r"--now:([\d.]+)%", track).group(1))
                bars = re.findall(r'class="tl-seg[^"]*"[^>]*style="left:([\d.]+)%;width:([\d.]+)%', track)
                self.assertTrue(bars)
                for left, width in bars:
                    self.assertLessEqual(float(left) + float(width), now_pct + 0.001)


class Gaps(unittest.TestCase):
    def test_no_created_time_leaves_no_plan_segment(self):
        row = made([stage(at(9))], created=False)
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Build"])
        self.assertTrue(any(note.startswith("created time") for note in row["unknown"]))

    def test_record_dated_after_its_first_event_draws_no_plan(self):
        row = T.rows([{"id": "FIX.1", "title": "x", "status": "open"}], [stage(at(9))], {"FIX.1": stamp(11)}, NOW)[0]
        self.assertEqual([seg["step"] for seg in row["segments"]], ["Build"])
        self.assertTrue(any("dated after" in note for note in row["unknown"]))

    def test_gate_without_pickup_is_named(self):
        row = made([gate(at(10))], {"branch": BRANCH})
        self.assertTrue(any("pick-up" in note for note in row["unknown"]))

    def test_nothing_at_all(self):
        row = made([], created=False)
        self.assertEqual(row["segments"], [])
        self.assertEqual(row["step"], "")
        self.assertTrue(len(row["unknown"]) >= 2)

    def test_review_known_by_day_only_is_a_day_segment_and_a_gap(self):
        row = made([stage(at(9))], {"review": {"day": "2026-12-23", "verdict": "land"}})
        day = next(seg for seg in row["segments"] if seg["step"] == "Review")
        self.assertEqual(day["precision"], "day")
        self.assertTrue(any(note.startswith("review") for note in row["unknown"]))

    def test_closed_without_done_event_has_an_unknown_end(self):
        row = made([stage(at(9))], {"status": "done", "closed": "2026-12-24"})
        self.assertIsNone(row["segments"][-1]["end"])
        self.assertTrue(any(note.startswith("end:") for note in row["unknown"]))

    def test_foreign_branches_name_no_ticket(self):
        events = [dict(kind="stage", at=at(9), ticket="FIX.1", branch="HEAD", stage="in-progress")]
        self.assertEqual(made(events)["branches"], [])


class Drawing(unittest.TestCase):
    def test_text_fits_a_chat_and_marks_now(self):
        row = made([stage(at(9)), handover(at(10))], {"title": "FIX.1 — " + "long " * 30})
        out = T.text([row], NOW, 3, "Doors")
        self.assertTrue(all(len(line) <= 100 for line in out.splitlines()))
        self.assertIn("|", out)
        self.assertIn("K", out)
        self.assertIn("waits: landing", out)

    def test_page_section_has_every_step_and_hover_times(self):
        row = made([stage(at(9)), gate(at(10)), handover(at(11))])
        html = status_timeline_view.section("topic", [row], NOW)
        for step in ("Plan", "Build", "Gate", "Bake and landing"):
            self.assertIn(f'tl-seg tl-{T.KEYS[step]}', html)
        self.assertIn("24 Dec 09:50 to 24 Dec 10:00", html)
        self.assertIn("topic-window-14", html)
        self.assertNotIn("<script", html)

    def test_many_tickets_fold_and_landed_are_counted(self):
        open_rows = [made([stage(at(9))]) for _ in range(15)]
        done = made([stage(at(9)), dict(kind="status", at=at(11), ticket="FIX.1", status="done")], {"status": "done"})
        html = status_timeline_view.section("topic", [*open_rows, done], NOW)
        self.assertIn("3 more that moved", html)
        self.assertIn("Landed in this window · 1", html)


if __name__ == "__main__":
    unittest.main()
