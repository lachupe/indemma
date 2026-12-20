"""FIX.791 step 7: "needs the user" is a state (`blocked_on: user` with a `## Question for the user`), not a sentence a sweep
reads as an outcome: while it stands no stage is set and the record is never done; `supersede()` closes a record a newer
ticket carries as superseded, never as done."""
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import task_index  # noqa: E402
from test_task_index import write_record  # noqa: E402


class Blocked(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        write_record(self.root, "FIX.1", body="body\n")
        write_record(self.root, "FIX.2", body="body\n")

    def row(self, ident="FIX.1"):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def test_block_writes_the_field_and_the_question(self):
        task_index.block(self.root, self.row(), "Which rooms?")
        row = self.row()
        self.assertEqual(row["blocked_on"], "user")
        text = (self.root / row["path"]).read_text()
        self.assertIn("## Question for the user\n\n- Which rooms?\n", text)
        task_index.block(self.root, self.row(), "And which side?")
        text = (self.root / self.row()["path"]).read_text()
        self.assertEqual(text.count("## Question for the user"), 1)
        self.assertIn("- Which rooms?\n- And which side?\n", text)

    def test_no_stage_and_never_done_while_it_waits(self):
        task_index.block(self.root, self.row(), "Which rooms?")
        for stage in ("fixing", "gate", "shots", "user"):
            with self.assertRaises(task_index.StageRefused):
                task_index.set_stage(self.root, self.row(), stage)
        with self.assertRaises(task_index.StageRefused):
            task_index.set_status(self.root, self.row(), "done")
        self.assertEqual(self.row()["status"], "open")
        task_index.set_status(self.root, self.row(), "parked")  # other statuses stay free

    def test_unblock_frees_it(self):
        task_index.block(self.root, self.row(), "Which rooms?")
        task_index.unblock(self.root, self.row())
        self.assertNotIn("blocked_on", self.row())
        task_index.set_stage(self.root, self.row(), "fixing")
        self.assertEqual(self.row()["stage"], "in-progress")

    def test_supersede_closes_as_superseded_never_done(self):
        task_index.set_stage(self.root, self.row(), "fixing")
        task_index.supersede(self.root, self.row(), "FIX.2", "the same ask", "2026-12-02")
        row = self.row()
        self.assertEqual((row["status"], row["superseded_by"]), ("superseded", "FIX.2"))
        self.assertNotIn("stage", row)
        self.assertIn("## Superseded 2026-12-02 by FIX.2", (self.root / row["path"]).read_text())


if __name__ == "__main__":
    unittest.main()
