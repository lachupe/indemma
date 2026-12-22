"""FIX.791 contract: a ticket stands at a stage past landing only on evidence a tool wrote.

Every active record at `shots`, `live` or `user` carries `landed:` (a landed `Fixes:` trailer, tools/land_stages.py) or
`proven:` (its named tests passed on main, tools/verify_tickets.py prove; never a map edit) naming an ancestor of HEAD, or
at `user` the one-time `verified_before` of the 2026-12-02 page; no stage note is a sweep's word. Ratchet 0. Then the
tools that write that evidence, on scratch records: landed test proofs.

    python3 -m unittest tests/test_stage_evidence.py
"""
import contextlib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import task_index  # noqa: E402
import land_stages
import verify_tickets  # noqa: E402
from test_accept import approve, write_record  # noqa: E402


WRITES = []


@contextlib.contextmanager
def held(message, root):
    WRITES.append(message)
    yield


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


    def landed_for_proof(self, ident):
        row = self.record(ident)
        tests = land_stages.tests_of((self.root / row["path"]).read_text())
        task_index.set_landed(self.root, row, git(self.root, "rev-parse", "HEAD")[:12] + " 2026-12-02")
        task_index.set_field(self.root, self.record(ident), "stage", "shots")
        task_index.set_field(self.root, self.record(ident), land_stages.PROVE_FIELD, ",".join(tests))
        git(self.root, "commit", "-qam", "landing evidence")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")


class ProveTest(Scratch):
    def setUp(self):
        super().setUp()
        self.landed_for_proof("FIX.4")

    def test_a_named_test_cannot_close_a_player_ticket(self):
        path = self.root / self.record("FIX.1")["path"]
        path.write_text(path.read_text() + "Validation: test_y.py\n")
        task_index.set_landed(self.root, self.record("FIX.1"), git(self.root, "rev-parse", "HEAD")[:12] + " 2026-12-02")
        git(self.root, "commit", "-qam", "visible fix")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        with self.assertRaisesRegex(ValueError, "prove_by"):
            verify_tickets.prove("FIX.1", self.root, published="HEAD", write=held, runner=lambda *_: True)
        self.assertEqual(self.record("FIX.1")["stage"], "shots")

    def test_local_changes_cannot_shorten_the_required_checks(self):
        path = self.root / self.record("FIX.4")["path"]
        path.write_text(path.read_text().replace("badges_smoke and ", "").replace("badges_smoke,", ""))
        with self.assertRaisesRegex(ValueError, "published ticket"):
            verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=lambda *_: True)

    def test_a_record_changed_while_the_tests_ran_is_not_closed(self):
        path = self.root / self.record("FIX.4")["path"]
        original = path.read_text()
        front = original.split("---", 2)[1]
        changes = {"superseded": lambda t: t.replace(next(l for l in front.splitlines() if l.startswith("status:")),
                                                       'status: "superseded"', 1),
                   "blocked": lambda t: t.replace("\n---\n", '\nblocked_on: "user"\n---\n', 1),
                   "other tests": lambda t: t.replace("test_x.py", "test_y.py")}
        for name, change in changes.items():
            with self.subTest(name):
                path.write_text(original)

                def runner(test, root):
                    path.write_text(change(path.read_text()))
                    return True
                with self.assertRaises(ValueError):
                    verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=runner)
                self.assertNotIn("proven", self.record("FIX.4"))
        path.write_text(original)

    def test_the_records_are_written_only_after_the_tests_ran(self):
        order = []

        @contextlib.contextmanager
        def write(message, root):
            order.append("write")
            yield

        verify_tickets.prove("FIX.4", self.root, published="HEAD", write=write,
                             runner=lambda t, root: order.append("test") or True)
        self.assertEqual(order, ["test", "test", "write"])

    def approved(self, *idents):
        folder = self.root / "tests"
        folder.mkdir(exist_ok=True)
        for name in ("badges_smoke.gd", "test_x.py", "test_y.py"):
            (folder / name).write_text("")
        for ident in idents:
            approve(self.root, ident, (), landed=self.record(ident)["landed"])
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "reviews")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")

    def test_named_tests_green_on_main_prove_a_reviewed_ticket_and_close_it(self):
        self.approved("FIX.4")
        ran = []
        said = verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=lambda t, root: ran.append(t) or True, day="2026-12-02")
        self.assertEqual(ran, ["badges_smoke", "test_x.py"])
        head = git(self.root, "rev-parse", "HEAD")[:12]
        self.assertEqual(self.record("FIX.4")["proven"], f"{head} 2026-12-02 badges_smoke,test_x.py")
        self.assertEqual(self.record("FIX.4")["status"], "done")
        self.assertNotIn("stage", self.record("FIX.4"), "no stage: never a row on the acceptance page")
        self.assertIn("proven by", said)
        self.assertNotIn("FIX.4", "".join(w for _, w in task_index.evidence_problems(task_index.load(self.root), self.root)))

    def test_several_in_one_checkout(self):
        path = self.root / self.record("FIX.1")["path"]
        path.write_text(path.read_text() + "Proof: test_y.py\n")
        other = self.root / self.record("FIX.6")["path"]
        other.write_text(other.read_text() + "Proof: test_z.py\n")
        self.landed_for_proof("FIX.1")
        self.landed_for_proof("FIX.6")
        self.approved("FIX.4", "FIX.1")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=lambda t, root: True)
        verify_tickets.prove("FIX.1", self.root, published="HEAD", write=held, runner=lambda t, root: True)
        self.assertEqual((self.record("FIX.4")["status"], self.record("FIX.1")["status"]), ("done", "done"))
        (self.root / "code.py").write_text("x = 1\n")
        git(self.root, "add", "code.py")
        with self.assertRaisesRegex(ValueError, "dirty"):
            verify_tickets.prove("FIX.6", self.root, published="HEAD", write=held, runner=lambda t, root: True)

    def test_a_red_test_writes_nothing(self):
        with self.assertRaisesRegex(ValueError, "red on origin/main"):
            verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=lambda t, root: t != "test_x.py")
        self.assertNotIn("proven", self.record("FIX.4"))

    def test_a_map_edit_is_never_proven_by_tests(self):
        with self.assertRaisesRegex(ValueError, "map edit"):
            verify_tickets.prove("MAPEDIT.5", self.root, published="HEAD", write=held, runner=lambda t, root: True)

    def test_a_record_naming_no_test_and_a_checkout_off_main_are_refused(self):
        with self.assertRaisesRegex(ValueError, "names no test"):
            verify_tickets.prove("FIX.1", self.root, published="HEAD", write=held, runner=lambda t, root: True)
        git(self.root, "commit", "-q", "--allow-empty", "-m", "a branch commit")
        with self.assertRaisesRegex(ValueError, "clean checkout at origin/main"):
            verify_tickets.prove("FIX.4", self.root, published="HEAD", write=held, runner=lambda t, root: True)


class HistoricEvidenceTest(Scratch):
    def test_verified_before_is_accepted_at_user_only(self):
        task_index.set_field(self.root, self.record("FIX.3"), "verified_before", task_index.VERIFIED_BEFORE)
        row = self.record("FIX.3")
        self.assertNotIn(row["path"], [path for path, _ in task_index.evidence_problems([row], self.root)])
        with self.assertRaises(task_index.StageRefused):
            task_index.set_stage(self.root, row, "shots")


if __name__ == "__main__":
    unittest.main()
