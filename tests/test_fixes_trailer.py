"""FIX.791 contract: a `Fixes:` trailer in a landed commit is the ONLY source of "landed" (tools/land_stages.py).

A ticket named in a subject or a body (the commit that filed it, a verdict, a triage note) lands nothing; a trailer sets
`landed: "<sha> <day>"` and the stage `shots`, never backwards. Plain git in a scratch folder, no Godot.

    python3 -m unittest tests/test_fixes_trailer.py
"""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import land_stages  # noqa: E402
import task_index  # noqa: E402
from test_accept import write_record  # noqa: E402


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout



# FIX.791 step 10: a landing queues its tickets for pictures under <storage>/verify-queue; these tests land fixture commits,
# so storage is a scratch folder (subprocesses inherit it), never the machine's own.
_STORAGE = None


def setUpModule():
    global _STORAGE
    import os as _os
    import tempfile as _tempfile
    _STORAGE = _tempfile.TemporaryDirectory()
    _os.environ["MUME_STORAGE"] = _STORAGE.name


def tearDownModule():
    import os as _os
    _os.environ.pop("MUME_STORAGE", None)
    _STORAGE.cleanup()

class FixesTrailerTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        git(self.root, "init", "-q", "-b", "main")
        git(self.root, "config", "user.email", "test@example.invalid")
        git(self.root, "config", "user.name", "test")
        for ident in ("MAPEDIT.1119", "MAPEDIT.795", "MAPEDIT.1254", "MAPEDIT.1250"):
            write_record(self.root, ident, "mapedit")
        write_record(self.root, "FIX.7", "fix", status="needs-verification", stage="user")
        write_record(self.root, "FIX.8", "fix", status="done")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "records")
        self.base = git(self.root, "rev-parse", "HEAD").strip()

    def commit(self, message: str) -> str:
        git(self.root, "commit", "-q", "--allow-empty", "-m", message)
        return git(self.root, "rev-parse", "HEAD").strip()

    def front(self, ident: str) -> dict:
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def test_a_hand_statement_the_bake_did_not_hold_sends_its_ticket_back(self):
        # FIX.798 step 5: a statement with `request` blocks its ticket's stage until the bake holds it (heights.json's answer)
        import json
        world = self.root / "data" / "world"
        world.mkdir(parents=True)
        (world / "heights.json").write_text(json.dumps({
            "statements": [{"id": "HS.1", "request": "MAPEDIT.1119", "held": False, "why": "statement_vs_exit"},
                           {"id": "HS.2", "request": "MAPEDIT.795", "held": True}],
            "hand_floors": [{"id": "HS.3", "request": "FIX.9, MAPEDIT.1119", "held": False, "why": "no room round it"}]}))
        self.commit("Move 8469 one west of 8467\n\nFixes: MAPEDIT.1119, MAPEDIT.795")
        land_stages.move(self.root, self.base, day="2026-12-03")
        blocked, fine = self.front("MAPEDIT.1119"), self.front("MAPEDIT.795")
        self.assertNotIn("stage", blocked)
        self.assertEqual(blocked["status"], "open")
        evidence = (self.root / next(r["path"] for r in task_index.load(self.root) if r["id"] == "MAPEDIT.1119")).read_text()
        self.assertIn("HS.1: statement_vs_exit", evidence)
        self.assertIn("HS.3: no room round it", evidence)
        self.assertTrue(blocked["landed"].endswith("2026-12-03"), "it landed all the same")
        self.assertEqual(fine["stage"], "shots")

    def test_only_a_trailer_lands(self):
        # The 2026-12-01 page: the filing commit, a failed verdict and a date-named spec all "named" their tickets.
        self.commit("MAPEDIT.1254-1292 filed from the user requests\n\nMAPEDIT.1254: the room above on a proper rock")
        self.commit("Verdicts s1128f: MAPEDIT.1250 fail")
        self.commit("Hand spec mapedit_1119_place.json")
        sha = self.commit("Move 8469 one west of 8467\n\nChangelog: The spring room moved west (MAPEDIT.1119)\n"
                          "Fixes: MAPEDIT.1119, MAPEDIT.795")
        moved = land_stages.move(self.root, self.base, day="2026-12-02")
        self.assertEqual(sorted(r["id"] for r in moved), ["MAPEDIT.1119", "MAPEDIT.795"])
        for ident in ("MAPEDIT.1119", "MAPEDIT.795"):
            row = self.front(ident)
            self.assertEqual(row["landed"], f"{sha[:12]} 2026-12-02")
            self.assertEqual(row["stage"], "shots")
            self.assertEqual(row["status"], "needs-verification")
        for ident in ("MAPEDIT.1254", "MAPEDIT.1250"):
            self.assertNotIn("landed", self.front(ident))
            self.assertNotIn("stage", self.front(ident))

    def test_a_subject_naming_an_id_sets_nothing(self):
        self.commit("Fix MAPEDIT.1119 (named in the subject only)\n\nMAPEDIT.795 too, in the body")
        self.assertEqual(land_stages.move(self.root, self.base), [])

    def test_several_trailers_newest_wins_and_never_backwards(self):
        self.commit("first\n\nFixes: MAPEDIT.1119")
        newest = self.commit("second\n\nFixes: MAPEDIT.1119\nFixes: FIX.7 FIX.8")
        moved = land_stages.move(self.root, self.base, day="2026-12-02")
        self.assertEqual(sorted(r["id"] for r in moved), ["FIX.7", "MAPEDIT.1119"])
        self.assertTrue(self.front("MAPEDIT.1119")["landed"].startswith(newest[:12]))
        self.assertEqual(self.front("FIX.7")["stage"], "user")            # FIX.585: already on the user's page
        self.assertTrue(self.front("FIX.7")["landed"].startswith(newest[:12]))
        self.assertNotIn("landed", self.front("FIX.8"))                   # done: left alone

    def test_a_branch_field_lands_nothing(self):
        # The old route: a record's `branch` naming a merged branch counted as landed. It no longer does.
        write_record(self.root, "FIX.9", "fix", status="needs-verification", stage="package")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "record")
        self.assertEqual(land_stages.move(self.root, self.base), [])

    def test_root_trailer_marks_staged_root_landed_without_moving_backwards(self):
        write_record(self.root, "FIX.10", "fix", status="open", stage="package")
        write_record(self.root, "FIX.11", "fix", status="needs-verification", stage="user")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "roots")
        base = git(self.root, "rev-parse", "HEAD").strip()
        sha = self.commit("Partial slice\n\nRoot: FIX.10, FIX.11")
        marked = land_stages.mark(self.root, base, stage="baking", note="package p1")
        self.assertEqual([r["id"] for r in marked], ["FIX.10"])
        self.assertEqual(self.front("FIX.10")["stage"], "baking")
        self.assertEqual(self.front("FIX.11")["stage"], "user")
        moved = land_stages.move(self.root, base, day="2026-12-19")
        self.assertEqual([r["id"] for r in moved], ["FIX.10"])
        row10 = self.front("FIX.10")
        self.assertEqual(row10["landed"], f"{sha[:12]} 2026-12-19")
        self.assertEqual(row10["stage"], "shots")
        self.assertEqual(row10["status"], "open")
        self.assertEqual(self.front("FIX.11")["stage"], "user")
        self.assertEqual(self.front("FIX.11")["landed"], "abc1234 2026-12-01")


class NoTextSweepTest(unittest.TestCase):
    """No tool derives "landed" by reading ticket ids out of commit messages: land_stages.py reads `Fixes:` trailers only,
    verify_tickets.py reads the `landed:` field (FIX.791 step 3). A tool that runs `git log` and matches ticket ids in
    its output is a new text sweep."""
    ALLOWED = {"tools/land_stages.py"}   # reads the trailers (tools/trailers.py), never the subject or body

    def test_no_tool_greps_commit_messages_for_ticket_ids(self):
        import re
        ids = re.compile(r"MAPEDIT\|FIX")
        offenders = []
        for path in sorted((ROOT / "tools").rglob("*.py")):
            text = path.read_text(errors="replace")
            name = path.relative_to(ROOT).as_posix()
            if name not in self.ALLOWED and re.search(r"[\"']log[\"']", text) and ids.search(text):
                offenders.append(name)
        self.assertEqual(offenders, [], "these tools read ticket ids out of git log: use `landed:` (FIX.791)")

    def test_accept_has_no_unchecked_switch(self):
        import accept
        with self.assertRaises(SystemExit):
            accept.main(["--unchecked"])


if __name__ == "__main__":
    unittest.main()
