import datetime
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import land_stages
import task_index
import ticket_review
import verification_routes as routes

from tests.test_accept import approve, write_record

CAMERA = '\n```json\n{"picture": {"camera": {"position": [1, 2, 3], "fov_degrees": 40}}}\n```\n'
PLAN = {"verification": {"scenario": "The door opens"}, "topic_plan": "self", "fast_check": "one", "deep_check": "two",
        "implementers": ["builder"]}


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout.strip()


class Closing(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.enterContext(mock.patch.dict(os.environ, {"MUME_STORAGE": folder.name + "/storage"}))
        self.enterContext(mock.patch("status_store.session", return_value={"session": "coordinator"}))
        self.root = Path(folder.name) / "repo"
        self.root.mkdir()
        git(self.root, "init", "-q", "-b", "main")
        git(self.root, "config", "user.email", "t@example.invalid")
        git(self.root, "config", "user.name", "t")
        (self.root / "tests").mkdir()
        (self.root / "tests/door_smoke.gd").write_text("")
        (self.root / "tests/test_door.py").write_text("")
        self.commit("start")

    def commit(self, message):
        git(self.root, "add", "-A")
        git(self.root, "commit", "-q", "--allow-empty", "-m", message)
        return git(self.root, "rev-parse", "HEAD")[:12]

    def get(self, ident="FIX.1"):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def ticket(self, ident="FIX.1", kind="fix", plan=False, extra=""):
        write_record(self.root, ident, "fix" if kind == "perf" else kind, body=f"## Acceptance\n\n- The door opens.\n{extra}")
        if kind == "perf":
            path = self.root / self.get(ident)["path"]
            path.write_text(path.read_text().replace('kind: "fix"', 'kind: "perf"'))
        for field, value in PLAN.items() if plan else ():
            task_index.set_field(self.root, self.get(ident), field, value)
        return self.get(ident)

    def review(self, ident="FIX.1", **changes):
        given = {"reviewer": "fresh reviewer", "day": datetime.date.today().isoformat(), "verdict": "land",
                 "sha": git(self.root, "rev-parse", "HEAD")[:12], "check": "door_smoke", "source": "reviews/door.md", **changes}
        return ticket_review.record(self.root, self.get(ident), **given)

    def land(self, ident="FIX.1"):
        base = git(self.root, "rev-parse", "HEAD")
        self.commit(f"the work\n\nFixes: {ident}")
        land_stages.move(self.root, base)
        return self.get(ident)

    def gaps(self, ident="FIX.1"):
        return routes.missing(self.root, self.get(ident))

    def refused(self, ident="FIX.1"):
        with self.assertRaises(task_index.StageRefused):
            task_index.set_status(self.root, self.get(ident), "done")
        self.assertNotEqual(self.get(ident)["status"], "done")

    def test_a_review_recorded_before_the_hand_over_closes_the_ticket_at_landing(self):
        for ident, plan in (("FIX.1", False), ("FIX.2", True)):
            with self.subTest(plan=plan):
                self.ticket(ident, plan=plan)
                task_index.set_stage(self.root, self.get(ident), "in-progress", branch="b", worktree="w")
                self.review(ident)
                self.refused(ident)
                task_index.set_stage(self.root, self.get(ident), "handed-over", branch="b", worktree="w")
                row = self.land(ident)
                self.assertEqual((row["status"], row.get("stage")), ("done", None))
                self.assertEqual(row["review"]["landed"], row["landed"])

    def test_without_a_review_or_a_check_the_landed_ticket_stays_open_and_says_so(self):
        for ident, plan in (("FIX.1", False), ("FIX.2", True)):
            with self.subTest(plan=plan):
                self.ticket(ident, plan=plan)
                row = self.land(ident)
                self.assertEqual((row["status"], row["stage"]), ("needs-verification", "live"))
                self.assertEqual(len(self.gaps(ident)), 2)
                for gap in self.gaps(ident):
                    self.assertIn(gap, row["stage_note"])
                self.refused(ident)
                self.review(ident, check="")
                self.assertEqual(len(self.gaps(ident)), 1)
                self.refused(ident)
                self.review(ident)
                self.assertEqual(self.get(ident)["status"], "done")

    def test_a_check_that_is_not_on_main_is_no_check(self):
        self.ticket()
        self.land()
        self.review(check="window_smoke")
        self.refused()
        (self.root / "tests/window_smoke.gd").write_text("")
        self.refused()
        self.commit("the smoke")
        task_index.set_status(self.root, self.get(), "done")

    def test_main_is_origins_main_and_not_this_branch(self):
        self.ticket()
        self.land()
        self.review(check="")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        (self.root / "tests/window_smoke.gd").write_text("")
        self.commit("only on this branch")
        self.review(check="window_smoke", sha=self.get()["landed"].split()[0])
        self.refused()

    def test_an_implementer_a_hold_and_another_commit_are_no_review(self):
        self.ticket(plan=True)
        with self.assertRaises(ValueError):
            self.review(reviewer="builder")
        self.land()
        for changes in ({"verdict": "hold"}, {"remaining": "the second door"}):
            with self.subTest(changes):
                self.review(**changes)
                self.refused()
        side = git(self.root, "commit-tree", "HEAD^{tree}", "-p", "HEAD", "-m", "never landed")[:12]
        self.review(sha=side)
        self.refused()
        approve(self.root, "FIX.1", ["door_smoke"], reviewer="builder", landed=self.get()["landed"])
        self.refused()
        for broken in ({"sha": "abc"}, {"sha": "0" * 12}, {"source": ""}, {"reviewer": ""}, {"check": "looks fine"},
                       {"day": (datetime.date.today() + datetime.timedelta(1)).isoformat()}):
            with self.subTest(broken), self.assertRaises(ValueError):
                self.review(**broken)

    def test_new_work_and_a_second_landing_need_a_new_review(self):
        self.ticket()
        self.land()
        self.review(check="")
        self.assertEqual(self.land()["status"], "needs-verification")
        self.assertNotIn("review", self.get())
        self.review(check="")
        task_index.set_stage(self.root, self.get(), "in-progress", branch="b", worktree="w")
        self.assertNotIn("review", self.get())
        self.review()
        self.assertEqual(self.land()["status"], "done")

    def test_a_stored_request_camera_waits_for_its_pictures(self):
        self.ticket("MAPEDIT.1", "mapedit", extra=CAMERA)
        self.review("MAPEDIT.1")
        row = self.land("MAPEDIT.1")
        self.assertEqual(row["stage"], "shots")
        self.assertEqual(self.gaps("MAPEDIT.1"), [routes.PICTURES])
        self.refused("MAPEDIT.1")
        task_index.set_field(self.root, row, "visual_proof", {"landed": "0000000 2026-01-01", "pictures": ["a.png"]})
        self.refused("MAPEDIT.1")
        task_index.set_field(self.root, row, "visual_proof", {"landed": row["landed"], "pictures": ["a.png"]})
        task_index.set_status(self.root, self.get("MAPEDIT.1"), "done")

    def test_a_speed_ticket_closes_on_its_number_and_not_on_a_test(self):
        self.ticket("PERF.1", "perf")
        self.land("PERF.1")
        self.review("PERF.1")
        self.refused("PERF.1")
        with self.assertRaises(ValueError):
            self.review("PERF.1", measured="faster since 2026-12-01")
        landed = self.get("PERF.1")["landed"].split()[0]
        ticket_review.observe(self.root, self.get("PERF.1"), "measurement", landed, "it runs smoothly", False)
        self.refused("PERF.1")
        ticket_review.observe(self.root, self.get("PERF.1"), "measurement", landed, "12.5 ms before, 0.4 ms after", False)
        self.assertEqual(self.get("PERF.1")["status"], "done")
        self.ticket("PERF.2", "perf")
        self.review("PERF.2", check="", measured="12.5 ms to 0.4 ms")
        self.assertEqual(self.land("PERF.2")["status"], "done")

    def test_an_open_question_keeps_it_open(self):
        self.ticket(extra="\n## Question for the user\n\n- Left or right?\n")
        self.review()
        self.assertNotEqual(self.land()["status"], "done")
        self.refused()

    def test_a_failed_check_or_a_new_answer_after_the_review_keeps_it_open(self):
        today = datetime.date.today().isoformat()
        for number, heading in enumerate((f"## Verification {today}: failed", f"## Acceptance {today}: broken",
                                          "## Verification abcdef1 failed", f"## Answer {today}"), 1):
            with self.subTest(heading):
                ident = f"FIX.{number}"
                self.ticket(ident, extra=f"\n{heading}\n\nIt does not open.\n")
                self.review(ident)
                self.assertEqual(self.gaps(ident)[1:], [], "the review is newer than the finding")
                path = self.root / self.get(ident)["path"]
                path.write_text(path.read_text() + f"\n{heading}\n\nStill not.\n")
                self.assertNotEqual(self.land(ident)["status"], "done")
                self.refused(ident)

    def test_work_that_goes_on_keeps_it_open(self):
        self.ticket()
        self.land()
        self.review(check="")
        for status in ("open", "parked", "needs-decision"):
            task_index.set_status(self.root, self.get(), status)
            self.assertEqual(len(self.gaps()), 2)
        task_index.set_status(self.root, self.get(), "needs-verification")
        task_index.set_field(self.root, self.get(), "hold", "waits for the bake")
        self.review()
        self.refused()

    def test_the_users_word_closes_whatever_else_is_missing(self):
        self.ticket("MAPEDIT.1", "mapedit", extra=CAMERA)
        self.ticket("FIX.2", plan=True)
        task_index.block(self.root, self.get("FIX.2"), "Left or right?")
        for ident in ("MAPEDIT.1", "FIX.2"):
            task_index.close_by_user(self.root, self.get(ident), "This was the review, close them", "2026-12-21", "chat with Orga")
            row = self.get(ident)
            self.assertEqual((row["status"], row.get("blocked_on")), ("done", None))
            self.assertEqual({k: row["user_word"][k] for k in ("quote", "day", "source", "recorded_by")},
                             {"quote": "This was the review, close them", "day": "2026-12-21", "source": "chat with Orga",
                              "recorded_by": "coordinator"})
            self.assertIn("> This was the review, close them", (self.root / row["path"]).read_text())
        self.assertEqual(task_index.problems(task_index.load(self.root), self.root), [])

    def test_the_users_word_needs_a_quote_a_day_and_a_source(self):
        self.ticket()
        before = (self.root / self.get()["path"]).read_text()
        tomorrow = (datetime.date.today() + datetime.timedelta(1)).isoformat()
        for quote, day, source in ((None, "2026-12-21", "chat"), (" ", "2026-12-21", "chat"), ("...", "2026-12-21", "chat"),
                                   ("<quote>", "2026-12-21", "chat"), ("close it", "2026-12-21", None), ("close it", "2026-12-21", " "),
                                   ("close it", None, "chat"), ("close it", "yesterday", "chat"), ("close it", tomorrow, "chat")):
            with self.subTest(quote=quote, day=day, source=source), self.assertRaises(task_index.StageRefused):
                task_index.close_by_user(self.root, self.get(), quote, day, source)
        self.assertEqual((self.root / self.get()["path"]).read_text(), before)

    def test_a_reopened_ticket_does_not_close_again_on_the_old_word(self):
        self.ticket()
        task_index.close_by_user(self.root, self.get(), "close it", "2026-12-21", "chat")
        task_index.set_status(self.root, self.get(), "open")
        self.refused()

    def test_a_closed_record_without_evidence_is_reported(self):
        self.ticket(plan=True)
        path = self.root / self.get()["path"]
        path.write_text(path.read_text().replace('status: "open"', 'status: "done"'))
        self.assertEqual(len(task_index.problems(task_index.load(self.root), self.root)), 1)

    def test_an_old_review_note_counts_only_when_it_is_plain_and_names_its_commit(self):
        self.ticket(extra="\n## Validation\n\ndoor_smoke, gone_smoke\n")
        landed = self.land()["landed"].split()[0]
        path = self.root / self.get()["path"]
        text = path.read_text()
        note = "\n## Independent review\n\nReviewer: a fresh reviewer, 2026-12-17. {sha} Verdict: {said}. Original: a/b.md.\n"
        for sha, said in (("The source names no SHA.", "LAND"), (f"Judged SHA: {landed}.", "PASS, listening still open"),
                          (f"Judged SHA: {landed}.", "HOLD")):
            path.write_text(text + note.format(sha=sha, said=said))
            with self.subTest(sha=sha, said=said), self.assertRaises(ValueError):
                ticket_review.noted_review(self.root, self.get())
        path.write_text(text + note.format(sha=f"Judged SHA: {landed}. That is the landed commit.", said="LAND, second round"))
        rows = {"FIX.1": self.get()}
        self.assertTrue(ticket_review.closing(self.root, rows, [], False)[0][1])
        before = path.read_text()
        self.assertEqual(ticket_review.closing(self.root, rows, [], True), [("FIX.1", [])])
        self.assertEqual(path.read_text(), before)
        self.assertEqual(ticket_review.record(self.root, self.get(), **ticket_review.noted_review(self.root, self.get()), note=False), "done")

    def test_the_failed_check_after_an_old_note_still_counts(self):
        self.ticket()
        landed = self.land()["landed"].split()[0]
        path = self.root / self.get()["path"]
        path.write_text(path.read_text() + "\n## Verification 2026-12-19: failed\n\nNo.\n\n## Independent review\n\nReviewer: x, 2026-12-17. "
                        f"Judged SHA: {landed}. Verdict: LAND. Original: a.md.\n")
        gaps = ticket_review.closing(self.root, {"FIX.1": self.get()}, [], True)[0][1]
        self.assertTrue(any("2026-12-19" in g for g in gaps))


if __name__ == "__main__":
    unittest.main()
