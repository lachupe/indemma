"""The records branch (FEAT.648, ADR 0400): read and write records apart from main, in scratch repositories.

    python3 -m unittest tests.test_records
"""
import fcntl
import os
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import land_stages  # noqa: E402
import records  # noqa: E402
import task_index  # noqa: E402

ENV = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.invalid", "GIT_COMMITTER_NAME": "t",
       "GIT_COMMITTER_EMAIL": "t@example.invalid"}


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True,
                          env={**os.environ, **ENV}).stdout.strip()


def record(ident: str, kind: str = "fix", status: str = "open", body: str = "") -> str:
    return (f'---\nid: "{ident}"\nkind: "{kind}"\nstatus: "{status}"\npriority: "P2"\narea: "x"\nrenamed_from: []\n'
            f'owner: "unassigned"\n---\n\n# {ident} — a title\n\n## Handoff / resume\n\nStart\n{body}')


class RecordsBranchTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        os.environ.update(ENV)
        self.addCleanup(lambda: [os.environ.pop(k, None) for k in ENV])
        self.origin = self.base / "origin.git"
        git(self.base, "init", "-q", "--bare", "-b", "main", str(self.origin))
        seed = self.base / "seed"
        git(self.base, "clone", "-q", str(self.origin), str(seed))
        for ident in ("FIX.1", "FIX.2"):
            path = seed / f"docs/tasks/backlog/fixes/{ident}.md"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(record(ident))
        (seed / "docs/adr").mkdir(parents=True)
        (seed / "docs/adr/0001-x.md").write_text("# 0001\n")
        (seed / "code.txt").write_text("code\n")
        git(seed, "add", "-A")
        git(seed, "commit", "-qm", "main with records")
        git(seed, "push", "-q", "origin", "main")
        records.seed(seed, "HEAD")
        self.main_sha = git(seed, "rev-parse", "HEAD")
        git(seed, "rm", "-rq", "docs")
        (seed / ".gitignore").write_text("".join(f"/{name}\n" for name in (*records.LINKS, ".records*")))
        git(seed, "add", ".gitignore")
        git(seed, "commit", "-qm", "records leave main")
        git(seed, "push", "-q", "origin", "main")
        self.a = self.clone("a")
        self.b = self.clone("b")

    def clone(self, name: str) -> Path:
        path = self.base / name
        git(self.base, "clone", "-q", str(self.origin), str(path))
        records.ensure(path)
        return path

    def on_branch(self, path: str) -> str:
        git(self.a, "fetch", "-q", "origin")
        return git(self.a, "show", f"{records.REF}:{path}")

    def test_a_checkout_reads_records_through_its_links(self):
        self.assertTrue((self.a / "docs/tasks").is_symlink())
        self.assertEqual([r["id"] for r in task_index.load(self.a)], ["FIX.1", "FIX.2"])
        self.assertEqual(git(self.a, "status", "--porcelain"), "")
        self.assertTrue((self.a / "TODO.md").is_file())
        self.assertNotIn("docs/tasks", git(self.a, "ls-tree", "-r", "--name-only", "origin/main"))

    def test_a_write_is_pushed_at_once_and_another_checkout_reads_it(self):
        with records.write("FIX.1 stage", self.a):
            row = next(r for r in task_index.load(self.a) if r["id"] == "FIX.1")
            task_index.set_stage(self.a, row, "gate", note="waits")
        self.assertIn('stage: "gate"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertEqual(git(self.a / ".records", "status", "--porcelain"), "")
        records.sync(self.b)
        self.assertEqual(next(r for r in task_index.load(self.b) if r["id"] == "FIX.1")["stage"], "gate")
        self.assertEqual(git(self.a, "rev-parse", "origin/main"), git(self.b, "rev-parse", "origin/main"))

    def test_two_writers_of_different_tickets_both_land(self):
        with records.write("a", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="blocked"))
        with records.write("b", self.b):
            self.assertIn('"blocked"', (self.b / "docs/tasks/backlog/fixes/FIX.1.md").read_text())
            (self.b / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))

    def test_a_writer_behind_the_branch_merges_its_change_into_the_newer_record(self):
        stale = self.a / ".records"
        with records.write("b appends", self.b):
            (self.b / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", body="b's block\n"))
        path = stale / "docs/tasks/backlog/fixes/FIX.1.md"
        path.write_text(record("FIX.1", status="needs-verification", body="a's block\n"))
        records.commit(self.a, ["docs/tasks/backlog/fixes/FIX.1.md"], "a appends")
        text = self.on_branch("docs/tasks/backlog/fixes/FIX.1.md")
        self.assertIn("b's block", text)
        self.assertIn("a's block", text)
        self.assertIn('status: "needs-verification"', text)

    def test_the_same_lines_changed_twice_are_refused_never_lost(self):
        with records.write("b", self.b):
            (self.b / "docs/adr/0001-x.md").write_text("# 0001 b\n")
        (self.a / ".records/docs/adr/0001-x.md").write_text("# 0001 a\n")
        with self.assertRaises(records.Conflict):
            records.commit(self.a, ["docs/adr/0001-x.md"], "a")
        self.assertEqual(self.on_branch("docs/adr/0001-x.md"), "# 0001 b")
        self.assertEqual((self.a / ".records/docs/adr/0001-x.md").read_text(), "# 0001 a\n")

    def test_parallel_writers_in_threads_all_land(self):
        done = []

        def stamp(where: Path, ident: str):
            with records.write(ident, where):
                path = where / f"docs/tasks/backlog/fixes/{ident}.md"
                path.write_text(path.read_text().replace('"open"', '"parked"'))
            done.append(ident)
        threads = [threading.Thread(target=stamp, args=(self.a, "FIX.1")),
                   threading.Thread(target=stamp, args=(self.b, "FIX.2"))]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()
        self.assertEqual(sorted(done), ["FIX.1", "FIX.2"])
        for ident in ("FIX.1", "FIX.2"):
            self.assertIn('"parked"', self.on_branch(f"docs/tasks/backlog/fixes/{ident}.md"))

    def test_a_failed_write_publishes_nothing_and_puts_the_record_back(self):
        path = self.a / "docs/tasks/backlog/fixes/FIX.1.md"
        before = path.read_text()
        with self.assertRaises(RuntimeError):
            with records.write("broken", self.a):
                path.write_text("half")
                raise RuntimeError("tool failed")
        self.assertEqual(path.read_text(), before)
        self.assertEqual(self.on_branch("docs/tasks/backlog/fixes/FIX.1.md") + "\n", before)

    def test_a_records_write_never_touches_the_landing_lock(self):
        common = Path(git(self.a, "rev-parse", "--path-format=absolute", "--git-common-dir"))
        (common / "landing-lock").mkdir()
        (common / "landing-lock/owner").write_text("a bake package\n")
        with open(common / "landing-queue.lock", "w") as queue:
            fcntl.flock(queue, fcntl.LOCK_EX)
            with records.write("while a bake holds the landing", self.a):
                (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="blocked"))
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))
        self.assertEqual((common / "landing-lock/owner").read_text(), "a bake package\n")
        source = (ROOT / "tools/records.py").read_text()
        self.assertNotIn("landing-lock", source)
        self.assertNotIn("landing-queue", source)

    def test_a_landed_fixes_trailer_moves_its_ticket_on_the_records_branch(self):
        base = git(self.a, "rev-parse", "HEAD")
        (self.a / "code.txt").write_text("fixed\n")
        git(self.a, "commit", "-qam", "the fix\n\nFixes: FIX.2")
        git(self.a, "push", "-q", "origin", "HEAD:main")
        self.assertEqual(land_stages.main([f"--base={base}", f"--root={self.a}"]), 0)
        text = self.on_branch("docs/tasks/backlog/fixes/FIX.2.md")
        self.assertIn('status: "needs-verification"', text)
        self.assertIn(f'landed: "{git(self.a, "rev-parse", "HEAD")[:12]}', text)
        self.assertNotIn("docs/tasks", git(self.a, "ls-tree", "-r", "--name-only", "origin/main"))

    def test_a_trailer_naming_an_unknown_ticket_is_named(self):
        base = git(self.a, "rev-parse", "HEAD")
        git(self.a, "commit", "-q", "--allow-empty", "-m", "x\n\nFixes: FIX.2, FIX.99")
        self.assertEqual(land_stages.unknown(self.a, base), ["FIX.99"])

    def test_seed_catches_up_main_and_keeps_the_branch_own_changes(self):
        with records.write("branch side", self.a):
            (self.a / "docs/tasks/backlog/fixes/FIX.2.md").write_text(record("FIX.2", status="parked"))
        old = self.base / "old"
        git(self.base, "clone", "-q", str(self.origin), str(old))
        git(old, "checkout", "-q", self.main_sha)
        (old / "docs/tasks/backlog/fixes/FIX.1.md").write_text(record("FIX.1", status="blocked"))
        git(old, "commit", "-qam", "a records-only landing on main before the cutover")
        records.seed(old, "HEAD")
        git(self.a, "fetch", "-q", "origin")
        self.assertIn('"blocked"', self.on_branch("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn('"parked"', self.on_branch("docs/tasks/backlog/fixes/FIX.2.md"))

    def test_seed_refuses_a_main_without_records(self):
        with self.assertRaises(records.RecordsError):
            records.seed(self.a, "origin/main")

    def test_hand_edits_outside_the_record_paths_are_refused(self):
        with self.assertRaises(records.RecordsError):
            records.commit(self.a, ["code.txt"], "no")


if __name__ == "__main__":
    unittest.main()
