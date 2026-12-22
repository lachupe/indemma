"""The verification feed, slice 1 (the review of 2026-12-03, 3.A, 3.C, 3.F, 3.G): tied tickets feed themselves from the
package's room prints, verdicts are pass or fail (a weak one is a retake that never reaches the user), a test-only ticket
is proven from its gate and closes without a room on the page, and the package reports per root ticket. Made-up records
and prints, plain git in a scratch folder, no Godot.

    python3 -m unittest tests/test_tied_feed.py
"""
import contextlib
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import accept  # noqa: E402
import land_stages  # noqa: E402
import room_changes  # noqa: E402
import task_index  # noqa: E402
import verify_tickets  # noqa: E402
from test_accept import approve, write_record  # noqa: E402

accept.map_names = dict
def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout.strip()


COVERED = "Covered by {root} (the user's root-cause run). Fix it there, not per room.\n"
CAMERA = '\n```json\n{"picture": {"camera": {"position": [1, 2, 3], "fov_degrees": 40}}}\n```\n'


class Scratch(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        from unittest.mock import patch
        storage = patch.dict(os.environ, MUME_STORAGE=folder.name)
        storage.start()
        self.addCleanup(storage.stop)
        self.root = Path(folder.name) / "repo"
        self.root.mkdir()
        self.changes = Path(folder.name) / "room-changes"
        git(self.root, "init", "-q", "-b", "main")
        git(self.root, "config", "user.email", "t@example.invalid")
        git(self.root, "config", "user.name", "t")

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def commit(self, message, **files):
        for name, text in files.items():
            path = self.root / name.replace("__", "/").replace("_gd", ".gd")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        git(self.root, "add", "-A")
        git(self.root, "commit", "-q", "--allow-empty", "-m", message)
        return git(self.root, "rev-parse", "HEAD")


class TiedFeed(Scratch):
    def setUp(self):
        super().setUp()
        write_record(self.root, "FIX.795", "fix", stage="gate", body="The ways up and down, placed once.\n")
        path = self.root / "docs/tasks/backlog/fixes/FIX.795.md"
        path.write_text(path.read_text().replace('"b@abc1234"', '"fix/way-records-795@abc1234"'))
        write_record(self.root, "MAPEDIT.1", "mapedit",
                     body="Room 1001 has a way down.\n" + CAMERA + "\n" + COVERED.format(root="FIX.795"))
        write_record(self.root, "MAPEDIT.2", "mapedit", body="Room 1002.\n\n" + COVERED.format(root="FIX.795"))
        write_record(self.root, "MAPEDIT.3", "mapedit", body=COVERED.format(root="FIX.798"))
        write_record(self.root, "MAPEDIT.4", "mapedit", status="done", body=COVERED.format(root="FIX.795"))
        for ident, room in (("MAPEDIT.1", "1001"), ("MAPEDIT.2", "1002")):
            p = self.root / f"docs/tasks/backlog/mapedits/{ident}.md"
            p.write_text(p.read_text().replace(f"Title of {ident}", f"room {room} way down"))
        self.base = self.commit("records")

    def test_the_root_rule_a_trailer_else_the_branch_record_and_the_fixes(self):
        rows = task_index.load(self.root)
        git(self.root, "checkout", "-q", "-b", "fix/way-records-795")
        self.commit("ways\n\nFixes: MAPEDIT.9")
        self.assertEqual(land_stages.roots(self.root, self.base, "HEAD", "fix/way-records-795", rows),
                         ["FIX.795", "MAPEDIT.9"], "no Root: trailer: the record whose branch: names it, then the Fixes:")
        self.commit("ways 2\n\nRoot: FIX.798")
        self.assertEqual(land_stages.roots(self.root, self.base, "HEAD", "fix/way-records-795", rows),
                         ["FIX.798", "MAPEDIT.9"], "a Root: trailer wins over the branch record")
        self.assertEqual(land_stages.tied(self.root, rows, ["FIX.795"]), {"MAPEDIT.1": "FIX.795", "MAPEDIT.2": "FIX.795"},
                         "done records and other roots' edits are not tied")

    def test_a_changed_print_stages_shots_by_the_tool_an_unchanged_one_stays(self):
        tied = {"MAPEDIT.1": {"root": "FIX.795", "rooms": ["1001"], "tip": "t1"},
                "MAPEDIT.2": {"root": "FIX.795", "rooms": ["1002"], "tip": "t1"}}
        before = {"1001": ["room 1001", "way down a"], "1002": ["room 1002"]}
        after = {"1001": ["room 1001", "way down b"], "1002": ["room 1002"]}
        judged = room_changes.judge_tied(tied, before, after, "abc123def456", self.changes, "w9", landed_tips={"t1"})
        self.assertEqual({i: d["changed"] for i, d in judged.items()}, {"MAPEDIT.1": True, "MAPEDIT.2": False})
        sha = self.commit("landed")
        result = land_stages.feed(self.root, judged, sha, day="2026-12-03")
        self.assertEqual((result["staged"], result["unchanged"]), (["MAPEDIT.1"], ["MAPEDIT.2"]))
        one, two = self.record("MAPEDIT.1"), self.record("MAPEDIT.2")
        self.assertEqual((one["stage"], one["status"], one["landed"]), ("shots", "needs-verification", f"{sha[:12]} 2026-12-03"))
        self.assertIn("tied feed", one["stage_note"])
        self.assertNotIn("stage", two)
        self.assertNotIn("landed", two)
        queued = json.loads(next((Path(os.environ["MUME_STORAGE"]) / "verify-queue").glob(f"*{sha[:12]}.json")).read_text())
        self.assertEqual(queued["ids"], ["MAPEDIT.1"], "the changed one waits for pictures")
        self.assertEqual(land_stages.feed(self.root, judged, sha, day="2026-12-03")["already"], ["MAPEDIT.1"],
                         "a second feed never moves it again")

    def test_a_changed_tied_ticket_closes_on_the_review_of_its_root_work(self):
        work = self.commit("the root's work", tests__props_smoke_gd="extends SceneTree\n")
        head = self.commit("Release bake for the landing", data__layout="rows\n")
        tied = {"MAPEDIT.2": {"root": "FIX.795", "rooms": ["1002"], "tip": work}}
        judged = room_changes.judge_tied(tied, {"1002": ["room 1002"]}, {"1002": ["room 1002", "way down"]},
                                         head, self.changes, "w9", landed_tips={work})
        for sha, status in ((self.base, "needs-verification"), (work, "done")):
            with self.subTest(status):
                approve(self.root, "MAPEDIT.2", sha=sha[:12])
                task_index.set_stage(self.root, self.record("MAPEDIT.2"), "none")
                land_stages.feed(self.root, judged, head, day="2026-12-03")
                row = self.record("MAPEDIT.2")
                self.assertEqual((row["status"], row["landed"]), (status, f"{head[:12]} 2026-12-03"))
        queued = Path(os.environ["MUME_STORAGE"]) / "verify-queue"
        self.assertEqual(list(queued.glob("*.json")) if queued.exists() else [], [])

    def test_a_refused_tied_ticket_keeps_its_landed_sha_and_others_proceed(self):
        task_index.block(self.root, self.record("MAPEDIT.2"), "Which way?")
        judged = {"MAPEDIT.1": {"root": "FIX.795", "changed": True, "prints": {"1001": "d1"}},
                  "MAPEDIT.2": {"root": "FIX.795", "changed": True, "prints": {"1002": "d2"}}}
        sha = self.commit("landed")
        with contextlib.redirect_stderr(io.StringIO()) as said:
            land_stages.feed(self.root, judged, sha, day="2026-12-03")
        blocked = self.record("MAPEDIT.2")
        self.assertEqual(blocked["landed"], f"{sha[:12]} 2026-12-03")
        self.assertEqual(blocked.get("blocked_on"), "user")
        self.assertNotIn("stage", blocked)
        self.assertIn("blocked_on: user", said.getvalue())
        other = self.record("MAPEDIT.1")
        self.assertEqual((other["status"], other["stage"], other["landed"]),
                         ("needs-verification", "shots", f"{sha[:12]} 2026-12-03"))
        queued = [json.loads(p.read_text())["ids"] for p in (Path(os.environ["MUME_STORAGE"]) / "verify-queue").glob("*.json")]
        self.assertEqual(queued, [["MAPEDIT.1"]])

    def test_a_root_whose_branch_did_not_land_judges_nothing(self):
        tied = {"MAPEDIT.1": {"root": "FIX.795", "rooms": ["1001"], "tip": "dropped"}}
        self.assertEqual(room_changes.judge_tied(tied, {"1001": ["a"]}, {"1001": ["b"]}, "x", self.changes,
                                                 landed_tips={"other"}), {})

    def test_the_report_counts_per_root(self):
        tied = {f"MAPEDIT.{n}": {"root": root, "rooms": [str(n)], "tip": None}
                for n, root in ((1, "FIX.795"), (2, "FIX.795"), (3, "FIX.795"), (5, "FIX.798"))}
        before = {"1": ["a"], "2": ["a"], "3": ["a"], "5": ["a"]}
        after = {"1": ["b"], "2": ["b"], "3": ["a"], "5": ["b"]}
        judged = room_changes.judge_tied(tied, before, after, "abc123def456", self.changes, "w9")
        room_changes.note_verdict("MAPEDIT.1", "pass", "2026-12-03", self.changes)
        room_changes.note_verdict("MAPEDIT.2", "fail", "2026-12-03", self.changes)
        lines = room_changes.report({"head": "abc123def456ffff", "tied": judged}, self.changes)
        self.assertEqual(lines, ["FIX.795: tied 3: changed 2 / pictured 2 / passed 1 / failed 1 / unchanged 1",
                                 "FIX.798: tied 1: changed 1 / pictured 0 / passed 0 / failed 0 / unchanged 0"])


class UnchangedFixes(Scratch):
    """FIX.791: a landing's own `Fixes:` ticket whose rooms the package printed unchanged goes back to the pool at the
    feed; it never waits in the picture queue for a pass apply must refuse."""

    def setUp(self):
        super().setUp()
        write_record(self.root, "MAPEDIT.5", "mapedit", body="Room 1005 one west.\n" + CAMERA)
        write_record(self.root, "MAPEDIT.6", "mapedit", body="Room 1006 one north.\n" + CAMERA)
        write_record(self.root, "MAPEDIT.7", "mapedit", stage="user", body="Room 1007.\n" + CAMERA)
        write_record(self.root, "FIX.8", "fix", body="props_smoke reads the cave field. Room 1008.\n")
        self.base = self.commit("records")
        self.commit("check\n\nFixes: FIX.8", tests__props_smoke_gd="extends SceneTree\n")
        moves = self.commit("moves\n\nFixes: MAPEDIT.5, MAPEDIT.6, MAPEDIT.7", data__layout="rows\n")
        self.head = self.commit("CHANGELOG")
        task_index.set_field(self.root, self.record("MAPEDIT.7"), "landed", f"{moves[:12]} 2026-12-03")
        land_stages.move(self.root, self.base, day="2026-12-03")

    def judged(self):
        return {"MAPEDIT.5": {"changed": False, "prints": {"1005": "d1"}},
                "MAPEDIT.6": {"changed": True, "prints": {"1006": "d2"}},
                "MAPEDIT.7": {"changed": False, "prints": {"1007": "d3"}},
                "FIX.8": {"changed": False, "prints": {"1008": "d4"}}}

    def test_an_unchanged_fixes_ticket_is_open_again_with_the_reason(self):
        self.assertEqual(self.record("MAPEDIT.5")["stage"], "shots", "move() staged it before the prints were judged")
        held = land_stages.hold_unchanged(self.root, self.judged(), self.head, day="2026-12-03")
        self.assertEqual(held, ["MAPEDIT.5"])
        row = self.record("MAPEDIT.5")
        self.assertEqual(row["status"], "open")
        self.assertNotIn("stage", row)
        text = (self.root / row["path"]).read_text()
        self.assertIn("## Verification 2026-12-03: failed", text)
        self.assertIn("1005", text.split("## Verification 2026-12-03: failed", 1)[1])
        self.assertEqual(self.record("MAPEDIT.6")["stage"], "shots", "a changed room waits for its pictures")
        self.assertEqual(self.record("MAPEDIT.7")["stage"], "user", "an earlier verified pass is not undone")
        self.assertEqual(self.record("FIX.8")[land_stages.PROVE_FIELD], "props_smoke",
                         "a test-only fix names a room only in passing; its proof is the test")
        found = verify_tickets.next_landing(self.root)
        self.assertEqual(found[1] if found else [], ["MAPEDIT.6"], "the picture queue holds only the changed one")
        self.assertEqual(land_stages.hold_unchanged(self.root, self.judged(), self.head, day="2026-12-03"), [],
                         "a second feed holds nothing again")

    def test_a_replayed_feed_never_reopens_a_ticket_a_newer_landing_staged(self):
        later_base = self.head
        self.commit("move again\n\nFixes: MAPEDIT.5", data__layout="rows 2\n")
        newer = self.commit("CHANGELOG 2")
        land_stages.move(self.root, later_base, day="2026-12-04")
        self.assertEqual(self.record("MAPEDIT.5")["landed"].split()[1], "2026-12-04")
        self.assertEqual(land_stages.hold_unchanged(self.root, self.judged(), self.head, day="2026-12-04"), [],
                         "the old package's feed, replayed, is older than the record's landing")
        row = self.record("MAPEDIT.5")
        self.assertEqual((row["stage"], row["status"]), ("shots", "needs-verification"))
        self.assertEqual(land_stages.hold_unchanged(self.root, {"MAPEDIT.5": self.judged()["MAPEDIT.5"]}, newer,
                                                    day="2026-12-04"), ["MAPEDIT.5"],
                         "the newer package's own unchanged print still holds it")

    def test_the_feed_command_holds_them(self):
        feed = self.root.parent / "feed.json"
        feed.write_text(json.dumps({"head": self.head, "package": "p1", "fixes": self.judged(), "tied": {}}))
        from unittest.mock import patch
        out = []
        with patch.object(land_stages.records, "write") as write, patch("builtins.print", side_effect=out.append):
            write.return_value.__enter__ = lambda s: None
            write.return_value.__exit__ = lambda s, *a: False
            land_stages.main_feed([f"--judged={feed}", f"--root={self.root}"])
        self.assertIn("held: 1 MAPEDIT.5", out)
        self.assertEqual(self.record("MAPEDIT.5")["status"], "open")


class VerificationPolicy(Scratch):
    """A landed verification ticket keeps its landing, routes without queueing non-camera pictures, and refuses closure without review."""

    def ticket(self, ident, kind="feature", verification=None, camera=False):
        write_record(self.root, ident, kind,
                     body="## Goal and scope\n\nLanding fixture.\n\n## Acceptance\n\n- The fixture result is visible.\n\n"
                          "## Validation\n\ntest_fixture.py\n\nCapture rooms: 2226\n" + (CAMERA if camera else ""))
        row = self.record(ident)
        for key, value in {"verification": verification or {"visual": "the meadow fills"},
                           "topic_plan": "self", "fast_check": "unit check", "deep_check": "landing gate",
                           "implementers": ["worker"]}.items():
            task_index.set_field(self.root, row, key, value)
        return row

    def test_a_non_camera_verification_ticket_keeps_its_landing_and_is_not_queued_for_pictures(self):
        self.ticket("FEAT.9", "feature", {"visual": "Fuller meadow"})
        self.ticket("FIX.10", "fix", {"measurement": "Load stays below 16ms"})
        self.base = self.commit("records")
        fixed = self.commit("landed\n\nFixes: FEAT.9, FIX.10", src__meadow_gd="extends Node\n")
        with contextlib.redirect_stderr(io.StringIO()) as said:
            land_stages.move(self.root, self.base, day="2026-12-21")
        feat = self.record("FEAT.9")
        self.assertEqual(feat["landed"], f"{fixed[:12]} 2026-12-21")
        self.assertNotEqual(feat["status"], "done")
        self.assertNotIn("review", feat)
        self.assertEqual(feat["stage"], "live")
        with self.assertRaisesRegex(task_index.StageRefused, "independent review"):
            task_index.set_status(self.root, feat, "done")
        fix = self.record("FIX.10")
        self.assertEqual((fix["status"], fix["stage"], fix["landed"]),
                         ("needs-verification", "live", f"{fixed[:12]} 2026-12-21"))
        self.assertIn("measurement", fix["stage_note"])
        queued = [json.loads(p.read_text())["ids"] for p in (Path(os.environ["MUME_STORAGE"]) / "verify-queue").glob("*.json")]
        self.assertEqual(queued, [])

    def test_a_camera_bearing_visual_ticket_stages_shots(self):
        self.ticket("FIX.13", "fix", {"visual": "The path is clear"}, camera=True)
        self.base = self.commit("records")
        fixed = self.commit("landed\n\nFixes: FIX.13", src__meadow_gd="extends Node\n")
        land_stages.move(self.root, self.base, day="2026-12-21")
        row = self.record("FIX.13")
        self.assertEqual((row["status"], row["stage"], row["landed"]),
                         ("needs-verification", "shots", f"{fixed[:12]} 2026-12-21"))
        queued = [json.loads(p.read_text())["ids"] for p in (Path(os.environ["MUME_STORAGE"]) / "verify-queue").glob("*.json")]
        self.assertEqual(queued, [["FIX.13"]])

    def test_a_policy_refusal_keeps_the_landed_sha_and_other_tickets_proceed(self):
        self.ticket("FIX.11", "fix", {"visual": "A clear view"}, camera=True)
        task_index.block(self.root, self.record("FIX.11"), "Which view?")
        self.ticket("FIX.12", "fix", {"visual": "The path is clear"}, camera=True)
        self.base = self.commit("records")
        fixed = self.commit("landed\n\nFixes: FIX.11, FIX.12", src__meadow_gd="extends Node\n")
        with contextlib.redirect_stderr(io.StringIO()) as said:
            land_stages.move(self.root, self.base, day="2026-12-21")
        blocked = self.record("FIX.11")
        self.assertEqual(blocked["landed"], f"{fixed[:12]} 2026-12-21")
        self.assertEqual(blocked.get("blocked_on"), "user")
        self.assertNotIn("stage", blocked)
        self.assertNotIn("review", blocked)
        self.assertIn("blocked_on: user", said.getvalue())
        other = self.record("FIX.12")
        self.assertEqual((other["status"], other["stage"], other["landed"]),
                         ("needs-verification", "shots", f"{fixed[:12]} 2026-12-21"))


class Verdicts(Scratch):
    """3.C: pass or fail only. "PASS (weak)" went to the user on 2026-12-02 and came back "Nothing change" (MAPEDIT.1322)."""

    def setUp(self):
        super().setUp()
        for n in (1, 2, 3):
            write_record(self.root, f"MAPEDIT.{n}", "mapedit", status="needs-verification", stage="shots")
        self.commit("records")
        self.shots = self.root.parent / "shots"
        (self.shots / "MAPEDIT.1").mkdir(parents=True)
        (self.shots / "MAPEDIT.1" / "1-close.png").write_bytes(b"png")
        (self.shots / "index.json").write_text(json.dumps({"tickets": [
            {"id": f"MAPEDIT.{n}", "pictures": [f"MAPEDIT.{n}/1-close.png"]} for n in (1, 2, 3)]}))

    def apply(self, verdicts):
        path = self.shots / "verdicts.json"
        path.write_text(json.dumps(verdicts))
        return verify_tickets.apply_verdicts(path, self.root, day="2026-12-03", changes_folder=self.changes)

    def test_a_weak_verdict_never_reaches_the_user(self):
        changes = self.apply({
            "MAPEDIT.1": {"verdict": "pass", "reason": "PASS (weak): ruin walls; the course does not stand out from this eye",
                          "look_at": "116659 north, eye height from inside"},
            "MAPEDIT.2": {"verdict": "not judged", "reason": "no picture of the north side", "look_at": "1 north side"},
            "MAPEDIT.3": {"verdict": "fail", "reason": "no: the north side is open", "look_at": "1 north"}})
        self.assertEqual((self.record("MAPEDIT.1")["stage"], self.record("MAPEDIT.2")["stage"]), ("shots", "shots"))
        self.assertNotIn("stage", self.record("MAPEDIT.3"))
        text = (self.root / self.record("MAPEDIT.1")["path"]).read_text()
        self.assertIn("## Retake 2026-12-03", text)
        self.assertIn("Missing view: 116659 north, eye height from inside", text)
        self.assertTrue(any("retake" in line for line in changes))
        self.assertEqual(verify_tickets.last_retake(text), "116659 north, eye height from inside",
                         "the next capture's verifier is shown the view asked for")

    def test_a_retake_must_name_the_missing_view(self):
        with self.assertRaisesRegex(ValueError, "names the missing view"):
            self.apply({"MAPEDIT.1": {"verdict": "weak", "reason": "hard to tell"}})
        self.assertEqual(self.record("MAPEDIT.1")["stage"], "shots", "nothing applied")

    def test_the_judge_brief_asks_the_one_question_with_the_users_words(self):
        self.assertIn(verify_tickets.JUDGE_QUESTION, verify_tickets.JUDGE_RULE)
        self.assertEqual(verify_tickets.kind_of({"verdict": "PASS", "reason": "yes: the north wall stands, 1-play-north"}),
                         "pass")
        self.assertEqual(verify_tickets.kind_of({"verdict": "pass", "reason": "unsure from this view"}), "retake")


class TrialVerdicts(Scratch):
    """3.A: a trial verdict stands after the landing when the landed print equals the trial's."""

    def test_stands_only_on_an_equal_print(self):
        trial = self.changes / "trial"
        tied = {"MAPEDIT.1": {"root": "FIX.795", "rooms": ["1"], "tip": None},
                "MAPEDIT.2": {"root": "FIX.795", "rooms": ["2"], "tip": None}}
        judged = room_changes.judge_tied(tied, {"1": ["a"], "2": ["a"]}, {"1": ["b"], "2": ["b"]}, "trial:t1",
                                         self.changes / "t1")
        room_changes.keep_trial("t1", judged, trial)
        verdicts = self.root / "verdicts.json"
        for ident in ("MAPEDIT.1", "MAPEDIT.2"):
            room_changes.note_trial_verdict(ident, {"verdict": "pass", "reason": "yes"}, verdicts, trial)
        landed = room_changes.judge_tied(tied, {"1": ["a"], "2": ["a"]}, {"1": ["b"], "2": ["c"]}, "abc", self.changes)
        self.assertEqual(list(room_changes.standing_trials(landed, trial)), ["MAPEDIT.1"],
                         "MAPEDIT.2's room was printed differently after the landing: its pictures are taken again")


class TestOnly(Scratch):
    """3.F, ADR 0222: a ticket whose fix changed only tests is proven from the landing's gate, closes, never a room on the page."""

    def setUp(self):
        super().setUp()
        write_record(self.root, "FIX.786", "fix",
                     body="props_smoke red on main: the check reads the cave field. Room 116785.\n")
        write_record(self.root, "FIX.787", "fix", body="The lamp in props_smoke: the drawer changed.\n" + CAMERA)
        self.base = self.commit("records")

    def gate(self, sha, passed=(), reds=()):
        folder = self.root / ".git" / "gate-results"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / f"{sha}.json").write_text(json.dumps({"head": sha, "status": 0, "dirty": False, "reds": list(reds),
                                                        "passed": list(passed)}))

    def test_only_exact_generated_codex_forms_with_their_test_are_tool_changes(self):
        import agent_types
        path, content = next((p, text) for p, text in agent_types.outputs(self.root).items() if p.suffix == ".toml")
        path.parent.mkdir(parents=True)
        path.write_text(content)
        tip = self.commit("worker generator", tools__worker="new")
        row = dict(self.record("FIX.786"), verification={"test": "forms match"}, topic_plan="self",
                   fast_check="generator", deep_check="gate")
        ticket = self.root / row["path"]
        ticket.write_text("## Acceptance\n\n- Worker forms match.\n\n## Validation\n\ntests/test_agent_types.py\n")
        path.write_text("local edits")
        self.assertEqual(land_stages.test_only(self.root, row, self.base, tip), ["test_agent_types.py"])
        edited = self.commit("edited form")
        path.write_text(content)
        self.assertEqual(land_stages.test_only(self.root, row, self.base, edited), [])
        extra = self.commit("other config", **{".codex__agents__other.toml": content})
        self.assertEqual(land_stages.test_only(self.root, row, self.base, extra), [])
        ticket.write_text(ticket.read_text().replace("test_agent_types", "test_other"))
        self.assertEqual(land_stages.test_only(self.root, row, self.base, tip), [])

    def test_a_reviewed_test_only_ticket_is_proven_by_its_gate_and_closes_without_pictures(self):
        fixed = self.commit("the check reads the field\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        approve(self.root, "FIX.786", sha=fixed[:12])
        self.commit("the drawer\n\nFixes: FIX.787", src__lamp_gd="extends Node\n")
        gated = git(self.root, "rev-parse", "HEAD")
        self.gate(gated, passed=["props_smoke"])
        self.commit("CHANGELOG: lamps")
        land_stages.move(self.root, self.base, day="2026-12-03")
        proven = self.record("FIX.786")
        self.assertEqual(proven["status"], "done")
        self.assertNotIn("stage", proven, "never a row (or a room) on the acceptance page")
        self.assertEqual(proven["proven"], f"{gated[:12]} 2026-12-03 props_smoke")
        self.assertEqual(self.record("FIX.787")["stage"], "shots", "a code change goes to pictures, in doubt too")
        queued = [json.loads(p.read_text())["ids"] for p in (Path(os.environ["MUME_STORAGE"]) / "verify-queue").glob("*.json")]
        self.assertIn(["FIX.787"], queued)
        self.assertFalse(any("FIX.786" in ids for ids in queued))

    def test_gate_records_python_results_for_tool_changes_with_search_settings(self):
        import gate_results

        row = self.record("FIX.786")
        path = self.root / row["path"]
        path.write_text(path.read_text() + "\n## Validation\nRun test_tool.py and test_cached.py.\n")
        (self.root / ".ignore").write_text("docs/history/\n")
        fixed = self.commit("workflow\n\nFixes: FIX.786", tools__workflow="tool")
        out = self.root.parent / "gate"
        folder = out / "python"
        folder.mkdir(parents=True)
        (out / "python-modules.txt").write_text("tests.test_tool\ntests.test_red\ntests.test_cached\n")
        (folder / "times.txt").write_text("9 test_other.py\n2 test_tool.py\n3 test_red.py\n")
        (folder / "failed.txt").write_text("test_red.py\n")
        (folder / "reused.txt").write_text("test_cached.py\n")
        passed = gate_results.python_passes(out / "record.json")
        self.assertEqual(passed, {"test_cached.py", "test_tool.py"})
        self.gate(fixed, passed=passed)
        land_stages.move(self.root, self.base, day="2026-12-03")
        self.assertEqual(self.record("FIX.786")["proven"], f"{fixed[:12]} 2026-12-03 test_cached.py,test_tool.py")

    def test_only_validation_names_are_proof_when_the_ticket_has_a_validation_section(self):
        text = "Other issue: unrelated_smoke\n## Validation\nRun test_actual.py\n## Handoff\nold_smoke"
        self.assertEqual(land_stages.tests_of(text), ["test_actual.py"])

    def test_recording_an_earlier_fix_does_not_make_it_test_only(self):
        path = self.root / self.record("FIX.786")["path"]
        path.write_text(path.read_text() + "Previously landed.\n" + CAMERA)
        self.commit("record earlier client work\n\nFixes: FIX.786")
        land_stages.move(self.root, self.base, day="2026-12-03")
        row = self.record("FIX.786")
        self.assertEqual(row["stage"], "shots")
        self.assertNotIn(land_stages.PROVE_FIELD, row)

    def test_a_reviewed_fix_without_a_camera_closes_on_landing(self):
        self.commit("the smoke", tests__props_smoke_gd="extends SceneTree\n")
        path = self.root / self.record("FIX.787")["path"]
        path.write_text(path.read_text().replace(CAMERA, ""))
        fixed = self.commit("the drawer\n\nFixes: FIX.787", src__lamp_gd="extends Node\n")
        approve(self.root, "FIX.787", sha=fixed[:12])
        land_stages.move(self.root, self.base, day="2026-12-03")
        row = self.record("FIX.787")
        self.assertEqual((row["status"], row.get("stage")), ("done", None))
        self.assertEqual(row["landed"], f"{git(self.root, 'rev-parse', 'HEAD')[:12]} 2026-12-03")
        queued = Path(os.environ["MUME_STORAGE"]) / "verify-queue"
        self.assertEqual(list(queued.glob("*.json")) if queued.exists() else [], [])

    def test_a_changed_file_alone_is_no_proof_that_its_test_passed(self):
        fixed = self.commit("changed check\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        self.gate(fixed)
        land_stages.move(self.root, self.base, day="2026-12-03")
        self.assertEqual(self.record("FIX.786")[land_stages.PROVE_FIELD], "props_smoke")

    def test_an_earlier_green_gate_does_not_prove_a_later_fix(self):
        self.gate(self.base, passed=["props_smoke"])
        self.commit("changed check\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        land_stages.move(self.root, self.base, day="2026-12-03")
        self.assertEqual(self.record("FIX.786")[land_stages.PROVE_FIELD], "props_smoke")

    def test_a_new_visible_landing_replaces_the_old_test_only_route(self):
        self.commit("check\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        land_stages.move(self.root, self.base, day="2026-12-03")
        self.commit("visible change\n\nFixes: FIX.786", src__lamp_gd="extends Node\n")
        land_stages.move(self.root, self.base, day="2026-12-04")
        self.assertNotIn(land_stages.PROVE_FIELD, self.record("FIX.786"))

    def test_without_its_gate_it_waits_for_prove_and_capture_skips_it(self):
        self.commit("the check reads the field\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        land_stages.move(self.root, self.base, day="2026-12-03")
        row = self.record("FIX.786")
        self.assertEqual((row["stage"], row[land_stages.PROVE_FIELD]), ("shots", "props_smoke"))
        index = verify_tickets.plan_capture(["FIX.786"], None, self.root.parent / "shots", root=self.root)
        self.assertEqual(index["tickets"], [], "no picture and no room for a test-only ticket")

    def test_a_test_only_fix_without_camera_closes_without_stale_prove_by(self):
        fixed = self.commit("the check reads the field\n\nFixes: FIX.786", tests__props_smoke_gd="extends SceneTree\n")
        approve(self.root, "FIX.786", sha=fixed[:12])
        land_stages.move(self.root, self.base, day="2026-12-03")
        row = self.record("FIX.786")
        self.assertEqual((row["status"], row.get("stage")), ("done", None))
        self.assertEqual(row["landed"], f"{git(self.root, 'rev-parse', 'HEAD')[:12]} 2026-12-03")
        self.assertNotIn(land_stages.PROVE_FIELD, row)


if __name__ == "__main__":
    unittest.main()
