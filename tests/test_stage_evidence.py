"""FIX.791 contract: a ticket stands at a stage past landing only on evidence a tool wrote.

Every active record at `shots`, `live` or `user` carries `landed:` (a landed `Fixes:` trailer, tools/land_stages.py) or
`proven:` (its named tests passed on main, tools/verify_tickets.py prove; never a map edit) naming an ancestor of HEAD, or
at `user` the one-time `verified_before` of the 2026-12-02 page; no stage note is a sweep's word. Ratchet 0. Then the
tools that write that evidence, on scratch records: prove and tools/unstage_sweeps.py.

    python3 -m unittest tests/test_stage_evidence.py
"""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import task_index  # noqa: E402
import unstage_sweeps  # noqa: E402
import verify_tickets  # noqa: E402
from test_accept import write_record  # noqa: E402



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

class TheRepositorysRecords(unittest.TestCase):
    def test_no_record_past_landing_without_evidence(self):
        found = task_index.evidence_problems(task_index.load(ROOT), ROOT)
        self.assertEqual(found, [], "\n".join(f"{p}: {w}" for p, w in found[:20]))


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout.strip()


class Scratch(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        sweep = "likely-fixed sweep 2026-11-27 (low): main commit db44e483c"
        records = [
            ("FIX.1", "fix", "shots", "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots", ""),
            ("FIX.2", "fix", "live", "live: after rent, the top line and the start card agree", ""),
            ("FIX.3", "fix", "user", "verified by shots 2026-11-22: Code on main", ""),
            ("FIX.4", "fix", "user", "no room to photograph; tests/code on main", "Proof: badges_smoke and test_x.py.\n"),
            ("MAPEDIT.5", "mapedit", "user", "", "Checked by layout_hand_smoke.\n"),
        ]
        for ident, kind, stage, note, body in records:
            path = write_record(self.root, ident, kind, status="needs-verification", body=body)
            text = path.read_text().replace('owner: "unassigned"\n', f'owner: "unassigned"\nstage: "{stage}"\n'
                                            + (f'stage_note: "{note}"\n' if note else ""))
            path.write_text(text)
        write_record(self.root, "FIX.6", "fix", status="needs-verification")
        path = self.root / "docs/tasks/backlog/fixes/FIX.6.md"
        path.write_text(path.read_text().replace('owner: "unassigned"\n',
                                                 f'owner: "unassigned"\nstage: "shots"\nstage_note: "{sweep}"\n'))
        git(self.root, "init", "-q", "-b", "main")
        git(self.root, "config", "user.email", "t@example.invalid")
        git(self.root, "config", "user.name", "t")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "records")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)


class ProveTest(Scratch):
    def test_named_tests_green_on_main_prove_it_and_close_it(self):
        # ADR 0222: a test- or tool-only ticket closes on its evidence and never reaches the user's page
        ran = []
        said = verify_tickets.prove("FIX.4", self.root, runner=lambda t, root: ran.append(t) or True, day="2026-12-02")
        self.assertEqual(ran, ["badges_smoke", "test_x.py"])
        head = git(self.root, "rev-parse", "HEAD")[:12]
        self.assertEqual(self.record("FIX.4")["proven"], f"{head} 2026-12-02 badges_smoke,test_x.py")
        self.assertEqual(self.record("FIX.4")["status"], "done")
        self.assertNotIn("stage", self.record("FIX.4"), "no stage: never a row on the acceptance page")
        self.assertIn("proven by", said)
        self.assertNotIn("FIX.4", "".join(w for _, w in task_index.evidence_problems(task_index.load(self.root), self.root)))

    def test_several_in_one_checkout(self):
        # 2026-12-02: the first proof's own record write made the checkout "dirty" for the next nine.
        path = self.root / self.record("FIX.1")["path"]
        path.write_text(path.read_text() + "Proof: test_y.py\n")
        other = self.root / self.record("FIX.6")["path"]
        other.write_text(other.read_text() + "Proof: test_z.py\n")
        git(self.root, "commit", "-qam", "names a test")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        verify_tickets.prove("FIX.4", self.root, runner=lambda t, root: True)
        verify_tickets.prove("FIX.1", self.root, runner=lambda t, root: True)
        self.assertEqual((self.record("FIX.4")["status"], self.record("FIX.1")["status"]), ("done", "done"))
        (self.root / "code.py").write_text("x = 1\n")
        git(self.root, "add", "code.py")
        with self.assertRaisesRegex(ValueError, "dirty"):
            verify_tickets.prove("FIX.6", self.root, runner=lambda t, root: True)

    def test_a_red_test_writes_nothing(self):
        with self.assertRaisesRegex(ValueError, "red on origin/main"):
            verify_tickets.prove("FIX.4", self.root, runner=lambda t, root: t != "test_x.py")
        self.assertNotIn("proven", self.record("FIX.4"))

    def test_a_map_edit_is_never_proven_by_tests(self):
        with self.assertRaisesRegex(ValueError, "map edit"):
            verify_tickets.prove("MAPEDIT.5", self.root, runner=lambda t, root: True)

    def test_a_record_naming_no_test_and_a_checkout_off_main_are_refused(self):
        with self.assertRaisesRegex(ValueError, "names no test"):
            verify_tickets.prove("FIX.1", self.root, runner=lambda t, root: True)
        git(self.root, "commit", "-q", "--allow-empty", "-m", "a branch commit")
        with self.assertRaisesRegex(ValueError, "clean checkout at origin/main"):   # a branch commit, off main's line
            verify_tickets.prove("FIX.4", self.root, runner=lambda t, root: True)


class UnstageTest(Scratch):
    def test_the_sweeps_go_back_the_pictured_keep_user_once(self):
        changes = unstage_sweeps.unstage(self.root)
        self.assertEqual(sorted(changes), ["FIX.1: unstaged from shots", "FIX.2: unstaged from live",
                                           "FIX.3: keeps user, verified_before 2026-12-02", "FIX.4: unstaged from user",
                                           "FIX.6: unstaged from shots", "MAPEDIT.5: unstaged from user"])
        for ident in ("FIX.1", "FIX.2", "FIX.4", "FIX.6", "MAPEDIT.5"):
            row = self.record(ident)
            self.assertNotIn("stage", row)
            self.assertEqual(row["status"], "open")
        self.assertEqual((self.record("FIX.3")["stage"], self.record("FIX.3")["verified_before"]), ("user", "2026-12-02"))
        text = (self.root / self.record("FIX.2")["path"]).read_text()
        self.assertIn("## Unstaged 2026-12-02 (FIX.791)", text)
        self.assertIn("its live check is still to do: live: after rent, the top line and the start card agree", text)
        self.assertIn("first candidate for the fingerprint check", (self.root / self.record("FIX.1")["path"]).read_text())
        self.assertEqual(task_index.evidence_problems(task_index.load(self.root), self.root), [])
        self.assertEqual(unstage_sweeps.unstage(self.root), [], "a second run changes nothing")

    def test_a_proven_record_stays(self):
        verify_tickets.prove("FIX.4", self.root, runner=lambda t, root: True, day="2026-12-02")
        git(self.root, "commit", "-qam", "proof")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        self.assertNotIn("FIX.4: unstaged from user", unstage_sweeps.unstage(self.root))
        self.assertEqual(self.record("FIX.4")["status"], "done")

    def test_verified_before_is_accepted_at_user_only(self):
        unstage_sweeps.unstage(self.root)
        row = self.record("FIX.3")
        with self.assertRaises(task_index.StageRefused):
            task_index.set_stage(self.root, row, "shots")


if __name__ == "__main__":
    unittest.main()
