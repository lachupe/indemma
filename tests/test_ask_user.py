"""ADR 0294 (FEAT.557): the ask-user route into stage `user`. `task_index.py stage ID ask-user --why=...` moves a landed
ticket waiting for pictures to the user's acceptance page on the user's word and writes `asked_user:` (only this verb
writes it, sealed); `check` rejects a hand-written or hand-edited one; the verb is refused without a why naming the user
and the day; the page lists such a ticket with its why and question and no pictures. Made-up records on a scratch records branch.

    python3 -m unittest tests/test_ask_user.py
"""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from unittest import mock

from tests.records_support import AUTHOR, ledger_checkout
from tests.status_support import copy_status_tools

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import accept  # noqa: E402
import records  # noqa: E402
import task_index  # noqa: E402
from test_accept import write_record  # noqa: E402

accept.map_names = dict
WHY = "the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"


class AskUser(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        patch = mock.patch.dict("os.environ", AUTHOR)
        patch.start()
        self.addCleanup(patch.stop)
        self.root = ledger_checkout(Path(tmp.name))
        (self.root / "tools").mkdir()
        for name in ("task_index.py", "status_store.py", "verification_routes.py", "request_cameras.py", "indemma_libs.py", "records.py"):
            shutil.copy(ROOT / "tools" / name, self.root / "tools" / name)
        copy_status_tools(self.root / "tools")
        write_record(self.root, "FEAT.1", "feature", status="needs-verification", stage="shots")
        write_record(self.root, "MAPEDIT.2", "mapedit", status="needs-verification", stage="shots")
        write_record(self.root, "FIX.3", "fix", stage="fixing")
        write_record(self.root, "FIX.4", "fix", status="needs-verification", stage="shots")
        head = subprocess.run(["git", "-C", str(self.root), "rev-parse", "--short=12", "HEAD"], capture_output=True,
                              text=True, check=True).stdout.strip()
        for path in (self.root / "docs/tasks/backlog").glob("*/*.md"):
            path.write_text(path.read_text().replace('landed: "abc1234 ', f'landed: "{head} '))
        records.commit(self.root, [p.relative_to(self.root).as_posix()
                                   for p in (self.root / "docs/tasks/backlog").glob("*/*.md")], "fixture records")

    def tool(self, *args):
        return subprocess.run([sys.executable, str(self.root / "tools/task_index.py"), *args], cwd=self.root,
                              capture_output=True, text=True)

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def path(self, ident):
        return self.root / self.record(ident)["path"]

    def test_the_verb_moves_to_user_and_writes_the_sealed_field(self):
        ran = self.tool("stage", "FEAT.1", "MAPEDIT.2", "ask-user", f"--why={WHY}", "--question=Does the forge sound from where it stands?")
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        for ident in ("FEAT.1", "MAPEDIT.2"):
            row = self.record(ident)
            self.assertEqual(row["stage"], "user")
            self.assertTrue(task_index.asked_user(row))
            self.assertTrue(row["asked_user"].endswith(WHY))
            self.assertEqual(row["stage_note"], "Does the forge sound from where it stands?")
        self.assertEqual(self.tool("check").returncode, 0, self.tool("check").stderr)

    def test_without_a_why_naming_the_user_and_day_it_is_refused(self):
        for why in (None, "", "   ", "no picture can judge sound", "the user said so"):
            ran = self.tool("stage", "FEAT.1", "ask-user", *([f"--why={why}"] if why is not None else []))
            self.assertEqual(ran.returncode, 1, why)
            self.assertIn("--why", ran.stderr)
            self.assertEqual(self.record("FEAT.1")["stage"], "shots")
            self.assertNotIn("asked_user", self.record("FEAT.1"))

    def test_only_a_landed_ticket_waiting_for_pictures(self):
        ran = self.tool("stage", "FIX.3", "ask-user", f"--why={WHY}")
        self.assertEqual(ran.returncode, 1)
        self.assertIn("stage shots or live", ran.stderr)
        self.assertEqual(self.record("FIX.3")["stage"], "fixing")

    def test_the_guard_still_refuses_user_without_evidence(self):
        ran = self.tool("stage", "FIX.4", "user")
        self.assertEqual(ran.returncode, 1)
        self.assertIn("ask-user", ran.stderr)
        self.assertEqual(self.record("FIX.4")["stage"], "shots")

    def test_a_hand_written_or_hand_edited_field_fails_check(self):
        text = self.path("FIX.4").read_text()
        self.path("FIX.4").write_text(text.replace('owner: "unassigned"\n', 'owner: "unassigned"\n'
                                                   f'asked_user: "2026-12-08 abc1234 0123456789abcdef {WHY}"\n', 1))
        ran = self.tool("check")
        self.assertEqual(ran.returncode, 1)
        self.assertIn("FIX.4: `asked_user", ran.stderr)
        self.assertRaises(task_index.StageRefused, task_index.set_stage, self.root, self.record("FIX.4"), "user")
        self.tool("stage", "FEAT.1", "ask-user", f"--why={WHY}")
        self.assertEqual(self.tool("check").stderr.count("asked_user"), 1)
        text = self.path("FEAT.1").read_text()
        self.path("FEAT.1").write_text(text.replace("skip pictures", "skip pictures and tests"))
        ran = self.tool("check")
        self.assertIn("FEAT.1: `asked_user", ran.stderr)

    def test_a_new_landing_needs_a_new_ask(self):
        self.tool("stage", "FEAT.1", "ask-user", f"--why={WHY}")
        task_index.set_stage(self.root, self.record("FEAT.1"), "fixing")
        subprocess.run(["git", "-C", str(self.root), "commit", "-q", "--allow-empty", "-m", "a new landing"], check=True)
        later = subprocess.run(["git", "-C", str(self.root), "rev-parse", "--short=12", "HEAD"], capture_output=True,
                               text=True, check=True).stdout.strip()
        task_index.set_landed(self.root, self.record("FEAT.1"), f"{later} 2026-12-09")
        task_index.set_stage(self.root, self.record("FEAT.1"), "shots")
        self.assertFalse(task_index.asked_user(self.record("FEAT.1")))
        self.assertRaises(task_index.StageRefused, task_index.set_stage, self.root, self.record("FEAT.1"), "user")

    def test_the_page_lists_it_with_its_why_and_no_pictures(self):
        self.tool("stage", "FEAT.1", "ask-user", f"--why={WHY}", "--question=Does it fade slowly?")
        rows = accept.build_rows([], "user", self.root)
        self.assertEqual([r["id"] for r in rows], ["FEAT.1"])
        row = rows[0]
        self.assertEqual(row["asked"]["why"], WHY)
        self.assertEqual(row["asked"]["question"], "Does it fade slowly?")
        self.assertEqual(row["asked"]["no_picture"], "no picture, decided by the user's word 2026-12-08")
        self.assertEqual((row["request_picture"], row["after_pictures"]), ("", []))
        self.assertEqual(accept.row_pictures(rows), {})

    def test_a_question_section_stays_for_the_page(self):
        text = self.path("FEAT.1").read_text()
        self.path("FEAT.1").write_text(text + "\n## Question for the user\n\n- Is the bed too loud at night?\n")
        self.tool("stage", "FEAT.1", "ask-user", f"--why={WHY}")
        questions = accept.build_questions([], self.root)
        self.assertEqual([q["items"][0]["text"] for q in questions], ["Is the bed too loud at night?"])
        self.assertEqual([r["id"] for r in accept.build_rows([], "user", self.root)], ["FEAT.1"])


if __name__ == "__main__":
    unittest.main()
