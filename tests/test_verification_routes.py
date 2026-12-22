import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import finds
import land_stages
import request_cameras
import task_index
import ticket_review
import verification_routes as routes
import verify_tickets
from tests.test_accept import write_record


CAMERA = '\n```json\n{"context": {"viewed_room": "123"}, "picture": {"camera": {"position": [1, 2, 3], "heading_degrees": 0, "looking_down_degrees": 30}}}\n```\n'


class Verification(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.enterContext(mock.patch.dict(os.environ, {"MUME_STORAGE": folder.name, "INDEMMA_SESSION_ID": "worker"}))
        self.enterContext(mock.patch("status_store.session", side_effect=lambda: {"session": os.environ["INDEMMA_SESSION_ID"]}))
        (self.root / "tests").mkdir()
        for name in ("test_step.py", "test_new.py", "door_smoke.gd"):
            (self.root / "tests" / name).write_text("")
        self.topic = self.root / "docs" / "plan" / "test.md"
        self.topic.parent.mkdir(parents=True)
        self.topic.write_text("## Topic acceptance\n\n- Steps exchange pieces through the store.\n- Unchanged runs write nothing.\n")

    def get(self, ident="FIX.1"):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def plan(self, checks, ident="FIX.1", extra=""):
        path = write_record(self.root, ident, "fix", body=f"## Goal and scope\n\n{extra}\n\n## Acceptance\n\n"
                           "- The edited step runs once.\n- Neighbours stay unchanged.\n\n## Validation\n\ntest_step.py\n")
        row = self.get(ident)
        for k, v in {"verification": checks, "topic_plan": self.topic.relative_to(self.root).as_posix(), "fast_check": "edit one piece",
                     "deep_check": "cold bake, interrupt then resume"}.items():
            task_index.set_field(self.root, row, k, v)
        return path

    def land(self, ident="FIX.1"):
        task_index.set_stage(self.root, self.get(ident), "gate")
        land_stages.stage_one(self.root, self.get(ident), "abcdef123456", "2026-12-15", "shots", "legacy")
        return self.get(ident)

    def result(self, ident="FIX.1"):
        prepared = ticket_review.prepare(self.root, self.get(ident))
        for key, check in prepared["checks"].items():
            check.update(verdict="pass", evidence=f"checked {key} in run R")
        return prepared

    def apply(self, results, who="reviewer"):
        with mock.patch.dict(os.environ, {"INDEMMA_SESSION_ID": who}):
            return ticket_review.apply(self.root, {i: self.get(i) for i in results}, results, "Codex")

    def test_a_shared_plan_behind_a_linked_docs_folder_is_accepted(self):
        records = self.root / ".records" / "docs" / "plan"
        records.mkdir(parents=True)
        self.topic.rename(records / "test.md")
        self.topic.parent.rmdir()
        self.topic.parent.symlink_to(Path("..") / ".records" / "docs" / "plan")
        self.plan({"test": "the step runs once"})
        self.assertIn("topic-1", routes.requirements(self.root, self.get(), (self.root / self.get()["path"]).read_text()))

    def test_a_plan_outside_docs_is_refused(self):
        outside = self.root / "plan.md"
        outside.write_text(self.topic.read_text())
        self.plan({"test": "the step runs once"})
        task_index.set_field(self.root, self.get(), "topic_plan", str(Path("docs") / ".." / "plan.md"))
        with self.assertRaises(ValueError):
            routes.requirements(self.root, self.get(), (self.root / self.get()["path"]).read_text())

    def test_refinement_without_a_real_check_cannot_enter_work(self):
        path = self.plan({})
        with self.assertRaisesRegex(ValueError, "method"):
            task_index.set_stage(self.root, self.get(), "fixing")
        task_index.set_field(self.root, self.get(), "verification", {"visual": "door fits"})
        with self.assertRaisesRegex(ValueError, "Capture rooms"):
            task_index.set_stage(self.root, self.get(), "gate")
        task_index.set_field(self.root, self.get(), "verification", {"test": "test the step"})
        path.write_text(path.read_text().replace("## Acceptance", "## Draft"))
        with self.assertRaisesRegex(ValueError, "Acceptance"):
            task_index.set_stage(self.root, self.get(), "gate")

    def test_planned_observations_are_recorded_in_order_while_only_a_camera_asks_for_pictures(self):
        self.plan({"measurement": "latency", "scenario": "open", "visual": "no crack"}, extra="Capture rooms: 123")
        row = self.land()
        self.assertEqual(row["stage"], "live")
        self.assertIn("open", row["stage_note"])
        with self.assertRaises(ValueError):
            ticket_review.observe(self.root, row, "scenario", "old", "unrelated", False)
        with self.assertRaises(ValueError):
            task_index.ask_user(self.root, row, "user 2026-12-15", None, "2026-12-15")
        ticket_review.observe(self.root, row, "scenario", "abcdef123456", "walked through", False)
        self.assertEqual(self.get()["stage"], "live")
        ticket_review.observe(self.root, self.get(), "measurement", "abcdef123456", "8ms", False)
        self.assertEqual(self.get()["stage"], "live")
        self.assertIsNone(verify_tickets.next_landing(self.root))
        self.apply({"FIX.1": self.result()})
        self.assertEqual(self.get()["status"], "done")

    def test_gated_tool_still_requires_fresh_complete_review(self):
        self.plan({"test": "check step"})
        row = self.land()
        task_index.close_proven(self.root, row, "abcdef123456 2026-12-15 test_step.py")
        self.assertEqual(self.get()["status"], "needs-verification")
        batch = {"FIX.1": self.result()}
        with self.assertRaisesRegex(ValueError, "implementer"):
            self.apply(batch, "worker")
        with self.assertRaises(ValueError):
            task_index.set_status(self.root, self.get(), "done")
        del batch["FIX.1"]["checks"]["topic-2"]
        with self.assertRaisesRegex(ValueError, "every criterion"):
            self.apply(batch)
        self.apply({"FIX.1": self.result()})
        self.assertEqual(self.get()["status"], "done")
        self.topic.write_text(self.topic.read_text() + "- Future scope.\n")
        self.assertFalse(task_index.problems(task_index.load(self.root), self.root))

    def test_changed_validation_requires_new_proof(self):
        path = self.plan({"test": "test the step"})
        task_index.close_proven(self.root, self.land(), "abcdef123456 2026-12-15 test_step.py")
        path.write_text(path.read_text().replace("Validation\n\ntest_step.py", "Validation\n\ntest_new.py"))
        with self.assertRaisesRegex(ValueError, "missing proof"):
            self.result()

    def test_a_failed_second_review_revokes_prior_approval(self):
        self.plan({"judgement": "feel"})
        self.land()
        self.apply({"FIX.1": {**self.result(), "named_check": []}})
        changed = self.result()
        changed["checks"]["regression"]["verdict"] = "fail"
        self.apply({"FIX.1": changed})
        self.assertEqual(self.get()["review"]["verdict"], "hold")
        self.assertEqual(self.get()["status"], "open")
        self.land()
        self.assertEqual(self.get()["review"]["verdict"], "hold")
        batch = {"FIX.1": self.result()}
        with self.assertRaises(ValueError):
            self.apply(batch, "another")
        self.apply(batch)
        self.assertEqual(self.get()["status"], "done")

    def test_batch_checks_scope_before_mutation_and_verdicts_are_per_ticket(self):
        for ident in ("FIX.1", "FIX.2"):
            self.plan({"judgement": "feel"}, ident)
            self.land(ident)
        batch = {i: self.result(i) for i in ("FIX.1", "FIX.2")}
        batch["FIX.2"]["checks"]["regression"]["verdict"] = "fail"
        batch["FIX.2"]["checks"]["regression"]["evidence"] = ""
        with self.assertRaisesRegex(ValueError, "regression"):
            self.apply(batch)
        self.assertNotIn("review", self.get())
        batch["FIX.2"]["checks"]["regression"]["evidence"] = "breaks previous install"
        batch["FIX.1"]["named_check"] = []
        self.apply(batch)
        self.assertNotIn("stage", self.get("FIX.2"))
        self.assertEqual(self.get()["stage"], "live")
        task_index.ask_user(self.root, self.get(), "user 2026-12-15 chose playback", None, "2026-12-15")
        self.assertEqual(self.get()["stage"], "user")

    def test_topic_change_invalidates_review_and_observations_do_not_survive_relanding(self):
        self.plan({"live": "hear one alert"})
        ticket_review.observe(self.root, self.land(), "live", "abcdef123456", "one", False)
        form = self.result()
        self.topic.write_text(self.topic.read_text() + "- Keep old saves.\n")
        with self.assertRaisesRegex(ValueError, "stale"):
            self.apply({"FIX.1": form})
        land_stages.stage_one(self.root, self.get(), "aaaaaaa", "2026-12-16", "shots", "")
        self.assertEqual(routes.pending(self.get()), ["live"])

    def test_saved_camera_belongs_only_to_reported_room_and_keeps_overview(self):
        request = {"context": {"viewed_room": "123"}, "picture": {"camera":
                   {"position": [1.5, 2, 3], "heading_degrees": 45, "looking_down_degrees": 32}}}
        path = self.plan({"visual": "door fits"}, extra="\x60\x60\x60json\n" + json.dumps(request) +
                         "\n\x60\x60\x60\nCapture rooms: 456 123")
        self.land()
        out = self.root / "out"
        first = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        files = first["tickets"][0]["pictures"]
        self.assertIn("FIX.1/123-player.png", files)
        self.assertIn("FIX.1/123-overview.png", files)
        self.assertNotIn("FIX.1/456-player.png", files)
        self.assertIn(":123:pose:1.5:2:3:45:32", (out / "views.txt").read_text())
        self.assertEqual(request_cameras.player_pose({**request["picture"]["camera"], "position": ["nan", 2, 3]}), "")
        queued = land_stages.queue_landing(["FIX.1"], "abcdef123456", "2026-12-15")
        verify_tickets.mark_captured(queued, out)
        first["head"] = "abcdef123456"
        (out / "index.json").write_text(json.dumps(first))
        verdict = out / "verdicts.json"
        verdict.write_text(json.dumps({"FIX.1": {"verdict": "retake", "reason": "unclear", "look_at": "east"}}))
        with mock.patch.object(task_index, "is_ancestor", return_value=True):
            verify_tickets.apply_verdicts(verdict, self.root, day="2026-12-15")
        self.assertEqual(verify_tickets.next_landing(self.root)[1], ["FIX.1"])
        retry = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        self.assertGreater(retry["views"], first["views"])
        self.assertIn("FIX.1/123-side-east.png", retry["tickets"][0]["pictures"])

    def test_dated_answers_invalidate_a_prepared_tool_review(self):
        path = self.plan({"test": "API behaviour"})
        task_index.close_proven(self.root, self.land(), "abcdef123456 2026-12-15 test_step.py")
        for answer in ("Must work offline.", "Keep both transports."):
            previous = self.result()
            path.write_text(path.read_text() + f"\n## Answer 2026-12-15\n\n{answer}\n")
            with self.assertRaisesRegex(ValueError, "stale"):
                self.apply({"FIX.1": previous})
        self.apply({"FIX.1": self.result()})
        self.assertEqual(self.get()["status"], "done")

    def test_feedback_does_not_assign_the_reviewer_but_rework_records_each_builder(self):
        self.plan({"test": "API behaviour"})
        task_index.close_proven(self.root, self.land(), "abcdef123456 2026-12-15 test_step.py")
        rejected = self.result()
        rejected["checks"]["regression"]["verdict"] = "fail"
        self.apply({"FIX.1": rejected})
        self.assertEqual(self.get()["implementers"], ["worker"])
        self.assertNotIn("proven", self.get())
        self.assertNotIn("proof_landing", self.get())
        with mock.patch.dict(os.environ, {"INDEMMA_SESSION_ID": "second-builder"}):
            task_index.set_stage(self.root, self.get(), "fixing")
        with mock.patch.dict(os.environ, {"INDEMMA_SESSION_ID": "gate-owner"}):
            task_index.set_stage(self.root, self.get(), "gate")
        self.assertEqual(set(self.get()["implementers"]), {"worker", "second-builder", "gate-owner"})
        land_stages.stage_one(self.root, self.get(), "222222222222", "2026-12-15", "shots", "")
        task_index.close_proven(self.root, self.get(), "222222222222 2026-12-15 test_step.py")
        with self.assertRaisesRegex(ValueError, "implementer"):
            self.apply({"FIX.1": self.result()}, "second-builder")

    def test_far_retake_without_saved_pose_is_wider_and_cannot_be_silently_truncated(self):
        self.plan({"visual": "door fits"}, extra="Capture rooms: 123")
        self.land()
        task_index.set_field(self.root, self.get(), "stage", "shots")
        out = self.root / "out"
        first = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        first["head"] = "abcdef123456"
        (out / "index.json").write_text(json.dumps(first))
        verdict = out / "verdicts.json"
        verdict.write_text(json.dumps({"FIX.1": {"verdict": "retake", "reason": "out of frame", "look_at": "123 FAR"}}))
        with mock.patch.object(task_index, "is_ancestor", return_value=True):
            verify_tickets.apply_verdicts(verdict, self.root, day="2026-12-15")
        retry = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        self.assertNotIn("FIX.1/123-far.png", first["tickets"][0]["pictures"])
        self.assertIn("FIX.1/123-far.png", retry["tickets"][0]["pictures"])
        with mock.patch.object(verify_tickets, "MAX_VIEWS", 2), self.assertRaisesRegex(ValueError, "far"):
            verify_tickets.plan_capture(["FIX.1"], None, out, self.root)

    def test_same_day_visual_pass_keeps_current_bytes_and_historical_proof(self):
        path = self.plan({"visual": "door fits"}, extra="Capture rooms: 123\n" + CAMERA)
        self.land()
        keep = self.root / "keep"
        kept = keep / finds.AFTER_DIR
        snapshots = []
        with mock.patch.object(task_index, "is_ancestor", return_value=True), mock.patch.object(finds, "after_dir", return_value=kept):
            for value, sha in ((1, "abcdef123456"), (2, "222222222222")):
                if snapshots:
                    task_index.set_stage(self.root, self.get(), "fixing")
                    land_stages.stage_one(self.root, self.get(), sha, "2026-12-15", "shots", "")
                out = self.root / sha
                index = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
                index["head"] = sha
                (out / "index.json").write_text(json.dumps(index))
                for name in index["tickets"][0]["pictures"]:
                    (out / name).write_bytes(bytes([value]) * verify_tickets.BLANK_BYTES)
                file = out / "verdicts.json"
                file.write_text(json.dumps({"FIX.1": {"verdict": "pass", "reason": "yes"}}))
                verify_tickets.apply_verdicts(file, self.root, day="2026-12-15")
                pictures = finds.kept_pictures(path.read_text(), keep)["after"]
                self.assertEqual({p.read_bytes()[0] for p in pictures}, {value})
                self.assertEqual(self.get()["visual_proof"]["pictures"],
                                 ["<keep>/" + p.relative_to(keep).as_posix() for p in pictures])
                self.assertEqual(self.result()["landed"].split()[0], sha)
                snapshots.append(pictures)
            self.assertEqual({p.read_bytes()[0] for p in snapshots[0]}, {1})
            self.assertTrue(set(snapshots[0]).isdisjoint(snapshots[1]))
            text = path.read_text()
            before, after = text.rsplit("## Verification", 1)
            path.write_text(before + "## Verification" + after.replace(snapshots[1][0].name, snapshots[0][0].name))
            with self.assertRaisesRegex(ValueError, "missing proof"):
                self.result()
            path.write_text(text)
            snapshots[1][0].write_bytes(snapshots[0][0].read_bytes())
            with self.assertRaisesRegex(ValueError, "changed proof picture"):
                self.result()

    def test_failure_evidence_cannot_break_metadata(self):
        self.plan({"live": "door opens"})
        ticket_review.observe(self.root, self.land(), "live", "abcdef123456", "Expected --- Actual", True)
        self.assertNotIn("stage", self.get())
        self.assertNotIn("branch", self.get())
        self.assertIn("Expected --- Actual", (self.root / self.get()["path"]).read_text())

    def test_visual_pass_needs_actual_capture_and_review_before_closing(self):
        for number, plan in enumerate(({"visual": "door fits"}, {"scenario": "door opens"}), 1):
            with self.subTest(plan):
                self.pictures_then_review(plan, f"FIX.{number}")

    def pictures_then_review(self, plan, ident):
        self.plan(plan, ident, extra="Capture rooms: 123\n" + CAMERA)
        self.land(ident)
        out = self.root / f"out-{ident}"
        index = verify_tickets.plan_capture([ident], None, out, self.root)
        file = out / "verdicts.json"
        file.write_text(json.dumps({ident: {"verdict": "pass", "reason": "yes, frame fits"}}))
        self.assertIn("REFUSED", verify_tickets.apply_verdicts(file, self.root)[0])
        index["head"] = "abcdef123456"
        (out / "index.json").write_text(json.dumps(index))
        with mock.patch.object(task_index, "is_ancestor", return_value=True), mock.patch("finds.after_dir", return_value=self.root / "kept"):
            self.assertIn("REFUSED", verify_tickets.apply_verdicts(file, self.root)[0])
            for pic in index["tickets"][0]["pictures"]:
                (out / pic).write_bytes(b"x" * verify_tickets.BLANK_BYTES)
            path = self.root / self.get(ident)["path"]
            original = path.read_text()
            path.write_text(original.replace("rooms: 123", "rooms: 999"))
            self.assertIn("REFUSED", verify_tickets.apply_verdicts(file, self.root)[0])
            path.write_text(original)
            verify_tickets.apply_verdicts(file, self.root)
            self.assertEqual(self.get(ident)["stage"], "live")
            self.apply({ident: self.result(ident)})
            self.assertEqual(self.get(ident)["status"], "done")

    def test_landing_routes_new_tickets_and_preserves_legacy(self):
        self.plan({"measurement": "time"})
        write_record(self.root, "FIX.2", "fix", body=CAMERA)
        with mock.patch.object(land_stages, "fixes", return_value={"FIX.1": "abcdef1", "FIX.2": "abcdef2"}), \
             mock.patch.object(land_stages, "git", return_value="abc1234"):
            land_stages.move(self.root, "base")
        self.assertEqual(self.get()["stage"], "live")
        self.assertEqual(self.get("FIX.2")["stage"], "shots")
        self.assertEqual(verify_tickets.next_landing(self.root)[1], ["FIX.2"])

    def test_external_reviewer_prefix_enforced(self):
        self.plan({"test": "check step"})
        row = self.land()
        task_index.close_proven(self.root, row, "abcdef123456 2026-12-15 test_step.py")
        batch = {"FIX.1": self.result()}
        with self.assertRaisesRegex(ValueError, "external:"):
            ticket_review.apply(self.root, {"FIX.1": self.get()}, batch, "chatgpt-instant", reviewer="other-session")
        for session, harness, error in (("worker", "other", "implementer"), ("other", "worker", "implementer"), ("", "", "session")):
            with self.subTest(session=session), mock.patch("status_store.session", return_value={"session": session, "harness_session": harness}):
                with self.assertRaisesRegex(ValueError, error):
                    ticket_review.apply(self.root, {"FIX.1": self.get()}, batch, "chatgpt-instant", reviewer="external:chatgpt-instant")
        os.environ["INDEMMA_SESSION_ID"] = "independent"
        ticket_review.apply(self.root, {"FIX.1": self.get()}, batch, "chatgpt-instant", reviewer="external:chatgpt-instant")
        self.assertEqual(self.get()["review"]["reviewer"], "external:chatgpt-instant")
        self.assertEqual(self.get()["status"], "done")
