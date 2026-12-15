import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import session_brief
import status


class SessionBrief(unittest.TestCase):
    def test_uses_board_membership_and_follows_supersession(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "docs/plan").mkdir(parents=True)
            (root / "docs/plan/goals.md").write_text(
                "| Goal | Tickets | Owner |\n|---|---|---|\n| **First** | FIX.10-12 | team |\n"
                "| **Other** | FIX.110 | team |\n")
            adr = root / "docs/adr"
            adr.mkdir()
            (adr / "INDEX.md").write_text(
                "- [0011 — old](0011-old.md) · superseded by 0020 · process\n"
                "- [0020 — current](0020-current.md) · accepted · process\n"
                "- [0021 — related](0021-related.md) · accepted · process\n"
                "- [0022 — grouped](0022-grouped.md) · accepted · process\n")
            (adr / "0021-related.md").write_text("Tags: process   Tickets: FIX.11\n")
            path = root / "ticket.md"
            path.write_text("## Goal\nADRs 0011 and 0022\n" + "long context\n" * 100 + "## Answer\n")
            rows = [{"id": "FIX.11", "path": path.name, "title": "Issue", "stage": "gate"}]
            with patch.object(session_brief.task_index, "load", return_value=rows):
                lines = session_brief.brief(root, "FIX.11")
                with self.assertRaises(ValueError):
                    session_brief.brief(root, "FIX.1")
            self.assertIn("Tracks — First", lines)
            self.assertIn("stage=gate", lines)
            summary = "\n".join(lines)
            self.assertIn("0020-current.md", summary)
            self.assertIn("0021-related.md", summary)
            self.assertIn("0022-grouped.md", summary)
            self.assertIn("L103 Answer", summary)
            self.assertNotIn("long context", summary)

    def test_every_ticket_table_reaches_the_board(self):
        board = session_brief.status_board
        root = Path(__file__).resolve().parents[1]
        goals = (root / board.GOALS).read_text()
        tracks = board.tracks(goals, session_brief.task_index.load(root))
        self.assertTrue(tracks)
        self.assertEqual([t["id"] for group in tracks for t in group["tickets"] if t["column"] == "unknown"], [])
        for table in goals.split("\n\n"):
            if table.startswith("|") and "Tickets" in board.cells(table.splitlines()[0]):
                self.assertEqual(len(board.tracks(table, [])), len(table.splitlines()) - 2, table.splitlines()[0])

    def test_brief_inbox_keeps_direct_messages_and_folds_old_broadcasts(self):
        at = "2021-01-01T00:00:00Z"
        messages = [{"kind": "message", "at": at, "id": to, "to": to, "text": text, "machine": "sender", "session": "sender"}
                    for to, text in [("worker", "still relevant"), ("all", "old broadcast")]]
        output = io.StringIO()
        with patch.object(status, "unread_here", return_value=messages), contextlib.redirect_stdout(output):
            status.inbox(Path("."), brief=True)
        self.assertIn("still relevant", output.getvalue())
        self.assertNotIn("old broadcast", output.getvalue())
        self.assertIn("1 older broadcast", output.getvalue())
