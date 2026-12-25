import argparse
import contextlib
import datetime
import io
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

CAMERA = '\n```json\n{"context": {"viewed_room": "123"}, "picture": {"camera": {"position": [1, 2, 3], "heading_degrees": 0, "looking_down_degrees": 30}}}\n```\n'
PLAN = {"verification": {"scenario": "The door opens"}, "topic_plan": "self", "fast_check": "one", "deep_check": "two",
        "implementers": ["builder"]}


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout.strip()


class Ground(unittest.TestCase):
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
                 "sha": git(self.root, "rev-parse", "HEAD")[:12], "check": "door_smoke", "source": "reviews/door.md",
                 "builder": "builder", **changes}
        return ticket_review.record(self.root, self.get(ident), **given)

    def work(self, ident="FIX.1", trailer=True):
        path = self.root / "src" / f"{ident}.gd"
        path.parent.mkdir(exist_ok=True)
        path.write_text(path.read_text() + "extends Node\n" if path.exists() else "extends Node\n")
        return self.commit("the work" + (f"\n\nFixes: {ident}" if trailer else ""))

    def move(self, ident="FIX.1", base=None):
        land_stages.move(self.root, base or git(self.root, "rev-parse", "HEAD~1"))
        return self.get(ident)

    def land(self, ident="FIX.1"):
        self.work(ident)
        return self.move(ident)

    def gaps(self, ident="FIX.1"):
        return routes.missing(self.root, self.get(ident))

    def refused(self, ident="FIX.1"):
        with self.assertRaises(task_index.StageRefused):
            task_index.set_status(self.root, self.get(ident), "done")
        self.assertNotEqual(self.get(ident)["status"], "done")


class Closing(Ground):
    def test_a_review_recorded_before_the_hand_over_closes_the_ticket_at_landing(self):
        for ident, plan in (("FIX.1", False), ("FIX.2", True)):
            with self.subTest(plan=plan):
                self.ticket(ident, plan=plan)
                task_index.set_stage(self.root, self.get(ident), "in-progress", branch="b", worktree="w")
                self.work(ident)
                self.review(ident)
                self.refused(ident)
                task_index.set_stage(self.root, self.get(ident), "handed-over", branch="b", worktree="w")
                row = self.move(ident)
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
        self.work()
        self.review()
        self.assertEqual(self.move()["status"], "done")

    def test_a_stored_request_camera_waits_for_its_pictures(self):
        self.ticket("MAPEDIT.1", "mapedit", extra=CAMERA)
        self.work("MAPEDIT.1")
        self.review("MAPEDIT.1")
        row = self.move("MAPEDIT.1")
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
        self.work("PERF.2")
        self.review("PERF.2", check="", measured="12.5 ms to 0.4 ms")
        self.assertEqual(self.move("PERF.2")["status"], "done")

    def test_an_open_question_keeps_it_open(self):
        for number, heading in enumerate(("## Question for the user", "## Question", "## Open questions (the user's)"), 1):
            with self.subTest(heading):
                ident = f"FIX.{number}"
                self.ticket(ident, extra=f"\n{heading}\n\n- Left or right?\n")
                self.work(ident)
                self.review(ident)
                self.assertNotEqual(self.move(ident)["status"], "done")
                self.refused(ident)
        self.ticket("FIX.8", extra="\n## Question (answered above)\n\n- Left or right?\n")
        self.work("FIX.8")
        self.review("FIX.8")
        self.assertEqual(self.move("FIX.8")["status"], "done")
        self.ticket("FIX.9")
        self.land("FIX.9")
        self.review("FIX.9", check="")
        task_index.set_field(self.root, self.get("FIX.9"), "review", {**self.get("FIX.9")["review"], "check": ["door_smoke"]})
        task_index.set_field(self.root, self.get("FIX.9"), "blocked_on", "user")
        self.refused("FIX.9")

    def test_a_failed_check_or_the_users_later_words_after_the_review_keep_it_open(self):
        today = datetime.date.today().isoformat()
        for number, heading in enumerate((f"## Verification {today}: failed", f"## Acceptance {today}: broken",
                                          "## Verification abcdef1 failed", f"## Answer {today}", "## Answer",
                                          f"## Acceptance {today}: cases", f"## Reopened {today} (branch cleanup)"), 1):
            with self.subTest(heading):
                ident = f"FIX.{number}"
                self.ticket(ident, extra=f"\n{heading}\n\nIt does not open.\n")
                self.work(ident)
                self.review(ident)
                row = {**self.get(ident), "status": "needs-verification", "landed": git(self.root, "rev-parse", "HEAD")[:12] + f" {today}"}
                row["review"] = {**row["review"], "landed": row["landed"]}
                self.assertEqual(routes.missing(self.root, row), [], "the review is newer than the finding")
                path = self.root / row["path"]
                path.write_text(path.read_text() + f"\n{heading}\n\nStill not.\n")
                self.assertNotEqual(self.move(ident)["status"], "done")
                self.refused(ident)

    def test_work_that_goes_on_keeps_it_open(self):
        self.ticket()
        self.land()
        self.review(check="")
        for status in ("open", "parked", "needs-decision"):
            task_index.set_status(self.root, self.get(), status)
            self.assertEqual(len(self.gaps()), 2)
        for stage in ("in-progress", "handed-over", "package", "baking"):
            row = {**self.get(), "status": "needs-verification", "review": {**self.get()["review"], "check": ["door_smoke"]}}
            self.assertEqual(routes.missing(self.root, row), [])
            self.assertEqual(len(routes.missing(self.root, {**row, "stage": stage})), 1)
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

    def test_reopening_a_closed_ticket_to_needs_verification_settles_its_stage(self):
        self.ticket("MAPEDIT.1", "mapedit", extra=CAMERA)
        self.land("MAPEDIT.1")
        task_index.close_by_user(self.root, self.get("MAPEDIT.1"), "close it", "2026-12-21", "chat")
        row = self.get("MAPEDIT.1")
        self.assertEqual((row["status"], row.get("stage")), ("done", None))
        task_index.set_status(self.root, row, "needs-verification")
        row = self.get("MAPEDIT.1")
        self.assertEqual((row["status"], row.get("stage")), ("needs-verification", "shots"))

    def test_a_closed_ticket_with_nothing_missing_is_not_reopened_to_wait_for_nothing(self):
        self.ticket()
        self.work()
        self.review()
        row = self.move()
        self.assertEqual(row["status"], "done")
        before = (self.root / row["path"]).read_text()
        with self.assertRaises(task_index.StageRefused):
            task_index.set_status(self.root, row, "needs-verification")
        self.assertEqual((self.root / row["path"]).read_text(), before)
        task_index.set_status(self.root, row, "open")
        self.assertEqual(self.get()["status"], "open")

    def test_a_closed_ticket_that_never_landed_reopens_without_a_stage(self):
        self.ticket()
        task_index.close_by_user(self.root, self.get(), "close it", "2026-12-21", "chat")
        task_index.set_status(self.root, self.get(), "needs-verification")
        row = self.get()
        self.assertEqual((row["status"], row.get("stage")), ("needs-verification", None))

    def test_the_users_word_is_no_standing_permission(self):
        self.ticket()
        task_index.close_by_user(self.root, self.get(), "close it", "2026-12-21", "chat")
        word = self.get()["user_word"]
        task_index.set_status(self.root, self.get(), "open")
        self.assertNotIn("user_word", self.get())
        for status in ("open", "needs-verification"):
            task_index.set_status(self.root, self.get(), status)
            task_index.set_field(self.root, self.get(), "user_word", word)
            self.assertTrue(self.gaps())
            self.refused()
        self.review(verdict="hold")
        self.assertNotEqual(self.get()["status"], "done")

    def test_the_review_must_have_judged_the_work_that_landed(self):
        base = git(self.root, "rev-parse", "HEAD")
        self.ticket()
        judged = self.work(trailer=False)
        self.review(sha=base[:12])
        self.work()
        self.assertIn("2 commit", self.move(base=base)["stage_note"])
        self.review(sha=judged)
        self.refused()
        self.review(sha=git(self.root, "rev-parse", "HEAD")[:12])
        self.assertEqual(self.get()["status"], "done")

    def test_text_and_merges_of_main_after_the_review_need_no_new_one(self):
        start = git(self.root, "rev-parse", "HEAD")
        self.ticket()
        (self.root / ".git/info/exclude").write_text("docs/tasks/\n")
        git(self.root, "checkout", "-q", "-b", "fix")
        judged = self.work(trailer=False)
        git(self.root, "checkout", "-q", "main")
        self.work("FIX.7", trailer=False)
        git(self.root, "checkout", "-q", "fix")
        git(self.root, "merge", "-q", "--no-edit", "main")
        self.review(sha=judged)
        (self.root / "GUIDE.md").write_text("The door opens.\n")
        self.commit("Say how it opens\n\nFixes: FIX.1")
        git(self.root, "checkout", "-q", "main")
        git(self.root, "merge", "-q", "--no-edit", "fix")
        self.assertEqual(self.move(base=start)["status"], "done")

    def test_a_review_of_another_branch_or_of_an_earlier_landing_does_not_count(self):
        self.ticket()
        (self.root / ".git/info/exclude").write_text("docs/tasks/\n")
        base = git(self.root, "rev-parse", "HEAD")
        git(self.root, "checkout", "-q", "-b", "other")
        other = self.work("FIX.7", trailer=False)
        git(self.root, "checkout", "-q", "main")
        fixed = self.work()
        git(self.root, "merge", "-q", "--no-edit", "other")
        self.move(base=base)
        self.review(sha=other)
        self.refused()
        self.review(sha=fixed, check="")
        good = {**self.get()["review"], "check": ["door_smoke"]}
        task_index.set_field(self.root, self.get(), "review", {**good, "landed": "0000000 2026-01-01"})
        self.refused()
        task_index.set_field(self.root, self.get(), "review", good)
        task_index.set_status(self.root, self.get(), "done")

    def test_a_hold_stands_until_its_reviewer_or_an_answer_lifts_it(self):
        self.ticket()
        self.work()
        self.review(reviewer="Ann", verdict="hold")
        self.review(reviewer="Ben", verdict="hold")
        task_index.set_stage(self.root, self.get(), "in-progress", branch="b", worktree="w")
        task_index.set_stage(self.root, self.get(), "handed-over", branch="b", worktree="w")
        self.assertNotEqual(self.move()["status"], "done")
        for reviewer in ("Ben", "Cid"):
            with self.subTest(reviewer), self.assertRaises(ValueError):
                self.review(reviewer=reviewer)
        self.refused()
        task_index.return_to_backlog(self.root, self.get())
        self.assertEqual(routes.holders(self.get()), ["Ann", "Ben"])
        self.work()
        self.move()
        self.review(reviewer="Cid", answers="both findings fixed, see the new smoke")
        row = self.get()
        self.assertEqual((row["status"], row["review"]["held_by"]), ("done", ["Ann", "Ben"]))
        self.assertIn("both findings fixed", (self.root / row["path"]).read_text())
        self.ticket("FIX.2")
        self.land("FIX.2")
        self.review("FIX.2", reviewer="Ann", verdict="hold")
        self.review("FIX.2", reviewer="ann")
        self.assertEqual(self.get("FIX.2")["status"], "done")

    def test_code_after_the_fixes_commit_needs_the_review_too(self):
        for number, late in enumerate(("code", "text"), 1):
            for where in ("remote", "record"):
                ident = f"FIX.{number}{'1' if where == 'remote' else '2'}"
                with self.subTest(late=late, where=where):
                    self.ticket(ident)
                    base = git(self.root, "rev-parse", "HEAD")
                    fixed = self.work(ident)
                    self.review(ident, sha=fixed)
                    (self.root / ("late.gd" if late == "code" else "LATE.md")).write_text(ident)
                    tip = self.commit("one more")
                    if where == "remote":
                        git(self.root, "update-ref", f"refs/remotes/origin/fix/{ident}", tip)
                    task_index.set_stage(self.root, self.get(ident), "handed-over", worktree="w",
                                         branch=f"fix/{ident}" + (f"@{tip}" if where == "record" else ""))
                    self.commit("CHANGELOG")
                    row = self.move(ident, base)
                    self.assertEqual((row["status"], row["landed_work"]), ("needs-verification" if late == "code" else "done", tip))

    def test_a_ticket_that_never_landed_does_not_close_on_a_review(self):
        self.ticket()
        task_index.set_status(self.root, self.get(), "needs-verification")
        self.review()
        self.assertEqual(len(self.gaps()), 1)
        self.refused()

    def test_the_builder_is_known_and_never_the_reviewer(self):
        for number, (fields, reviewer) in enumerate((
                ({"assignment": {"session": "s1", "name": "Tree Worker"}}, "Tree Worker (opus)"),
                ({"assignment": {"session": "de1f7735-7aa1-43a8", "name": "Trees"}}, "session de1f7735"),
                ({"owner": "Tree Worker"}, "tree worker"),
                ({"implementers": ["agy-ca702afd"]}, "session (ca702afd)"),
                ({"implementers": ["Tree Worker"]}, "a fresh context of Tree Worker")), 1):
            with self.subTest(reviewer):
                ident = f"FIX.{number}"
                self.ticket(ident)
                for field, value in fields.items():
                    task_index.set_field(self.root, self.get(ident), field, value)
                with self.assertRaises(ValueError):
                    self.review(ident, reviewer=reviewer, builder="")
        self.ticket("FIX.8")
        self.land("FIX.8")
        self.review("FIX.8", builder="")
        self.assertEqual(len(self.gaps("FIX.8")), 1)
        self.refused("FIX.8")
        self.assertEqual(self.get("FIX.8")["review"]["recorded_by"], "coordinator")
        ticket_review.record(self.root, self.get("FIX.8"), reviewer="fresh reviewer", builder="Tree Worker", check="door_smoke",
                             day=datetime.date.today().isoformat(), verdict="land", source="a", sha=git(self.root, "rev-parse", "HEAD")[:12])
        self.assertEqual(self.get("FIX.8")["status"], "done")

    def test_pickup_records_the_builder_of_every_ticket(self):
        self.ticket()
        task_index.set_stage(self.root, self.get(), "in-progress", branch="b", worktree="w",
                             assignment={"session": "s1", "name": "Tree Worker"})
        self.assertEqual(self.get()["implementers"], ["Tree Worker", "coordinator", "s1"])

    def test_a_ticket_the_user_was_asked_to_judge_waits_for_him(self):
        for ident, plan in (("FIX.1", False), ("FIX.2", True)):
            with self.subTest(plan=plan):
                self.ticket(ident, plan=plan)
                if plan:
                    task_index.set_field(self.root, self.get(ident), "verification", {"judgement": "It feels right"})
                self.land(ident)
                self.review(ident, check="")
                task_index.ask_user(self.root, self.get(ident), "the user 2026-12-21: I will look", "Right?", "2026-12-21")
                self.review(ident)
                self.assertEqual(self.get(ident)["stage"], "user")
                self.refused(ident)
                self.assertEqual(len(routes.missing(self.root, {**self.get(ident), "stage": "live"})), 1)
                self.work(ident)
                self.review(ident)
                self.assertNotEqual(self.move(ident)["status"], "done", "a new landing answers nothing for him")
                task_index.close_by_user(self.root, self.get(ident), "Done", "2026-12-21", "acceptance page")
                self.assertEqual(self.get(ident)["status"], "done")

    def test_a_landing_told_twice_keeps_its_review(self):
        self.ticket()
        self.land()
        self.review(check="")
        with mock.patch.object(land_stages.datetime, "date") as date:
            date.today.return_value = datetime.date.today() + datetime.timedelta(1)
            land_stages.move(self.root, git(self.root, "rev-parse", "HEAD~1"))
        self.assertIn("review", self.get())

    def test_a_recorded_review_can_be_read_by_the_older_tools(self):
        self.ticket()
        self.land()
        self.review()
        self.assertEqual(self.get()["review"]["topic"], {})

    def test_a_closed_record_without_evidence_is_reported(self):
        self.ticket(plan=True)
        path = self.root / self.get()["path"]
        path.write_text(path.read_text().replace('status: "open"', 'status: "done"'))
        self.assertEqual(len(task_index.problems(task_index.load(self.root), self.root)), 1)

    def test_an_old_review_note_counts_only_when_it_is_plain_and_names_its_commit(self):
        self.ticket(extra="\n## Validation\n\ndoor_smoke, gone_smoke\n")
        landed = self.land()["landed"].split()[0]
        task_index.set_field(self.root, self.get(), "implementers", ["builder"])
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


class MachinePaths(Ground):
    def setUp(self):
        super().setUp()
        self.home = "/ho" + "me/someone"
        self.storage = os.environ["MUME_STORAGE"]

    def text(self):
        return (self.root / self.get()["path"]).read_text()

    def command(self, **given):
        base = dict(action="record", id="FIX.1", from_note=False, reviewer="fresh reviewer",
                    day=datetime.date.today().isoformat(), sha=git(self.root, "rev-parse", "HEAD")[:12],
                    verdict="land", check="door_smoke", model="", builder="builder", measured="",
                    remaining="", answers="", source="reviews/door.md")
        args = argparse.Namespace(**{**base, **given})
        with contextlib.redirect_stdout(io.StringIO()):
            ticket_review.act(args, self.root)

    def test_a_storage_path_is_written_as_storage_in_the_field_and_the_note(self):
        self.ticket()
        self.command(source=f"{self.storage}/reviews/door.md")
        self.assertEqual(self.get()["review"]["source"], "<storage>/reviews/door.md")
        self.assertIn("- source: <storage>/reviews/door.md", self.text())
        self.assertNotIn(self.storage, self.text())

    def test_a_path_in_the_checkout_is_written_as_a_repo_path(self):
        self.ticket()
        self.command(source=f"{self.root}/docs/adr/INDEX.md", remaining=f"see {self.root}/docs/adr/INDEX.md.")
        self.assertEqual(self.get()["review"]["source"], "docs/adr/INDEX.md")
        self.assertEqual(self.get()["review"]["remaining"], "see docs/adr/INDEX.md.")

    def test_a_foreign_path_is_refused_and_nothing_is_written(self):
        self.ticket()
        before = self.text()
        for source in (f"{self.home}/notes/door.md", "/tm" + "p/door.md", "~/door.md"):
            with self.assertRaisesRegex(ValueError, "<storage>"):
                self.command(source=source)
            self.assertEqual(self.text(), before)

    def test_prose_naming_no_file_passes(self):
        self.ticket()
        self.command(source="board message about ~/ and /tm" + "p in general")
        self.assertIn("/tm" + "p in general", self.get()["review"]["source"])

    def test_an_old_review_with_a_machine_path_can_still_be_rewritten(self):
        self.ticket()
        review = {"reviewer": "x", "day": "2026-12-01", "sha": "abc1234", "verdict": "land", "source": f"{self.home}/old.md"}
        task_index.set_field(self.root, self.get(), "review", review)
        task_index.set_field(self.root, self.get(), "review", {**self.get()["review"], "landed": "abc1234 2026-12-02"})
        self.assertEqual(self.get()["review"]["source"], f"{self.home}/old.md")
        self.assertEqual(self.get()["review"]["landed"], "abc1234 2026-12-02")


if __name__ == "__main__":
    unittest.main()
