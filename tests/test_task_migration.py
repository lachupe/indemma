"""Protect archived intent, ID collisions and canonical index integrity."""
import hashlib
import importlib.util
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tests.status_support import copy_status_tools

ROOT = Path(__file__).resolve().parent.parent


def module(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / f"tools/{name}.py")
    loaded = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(loaded)
    return loaded


migrate_tasks = module("migrate_tasks")
task_index = module("task_index")


class Migration(unittest.TestCase):
    def test_nested_suffixes_scope_and_duplicate_ids_are_preserved(self):
        source = """# TODO
## R. Architecture
- **R.3 Ground unification** initial scope.
  - **1.2a Fractional moves** child scope.
## P. Performance
- **R.3 Outdoor ledges** distinct request.
## FEAT items
- **FEAT.5 Dwarf kit** first source.
- **FEAT.5 Dwarf kit** second source.
## Other sessions
- **Old owner** is not current work.
## Z. Parked
- **7.12 Blender bodies** parked scope.
"""
        rows = migrate_tasks.migrate(source)
        ids = {r["id"] for r in rows}
        self.assertEqual(ids, {"R.3", "R.3-ledge", "1.2a", "FEAT.5", "7.12"})
        dwarf = next(r for r in rows if r["id"] == "FEAT.5")
        self.assertEqual(len(dwarf["sources"]), 2)
        text = migrate_tasks.record_markdown(dwarf, "hash")
        self.assertIn("first source", text)
        self.assertIn("second source", text)
        self.assertEqual(next(r for r in rows if r["id"] == "7.12")["status"], "parked")

    def test_completion_with_unverified_visuals_stays_visible(self):
        rows = migrate_tasks.migrate("## FIXME\n- **FIX.1** done 2026-10-11. Unverified in game.\n")
        self.assertEqual(rows[0]["status"], "needs-verification")
        self.assertNotIn(rows[0]["status"], task_index.FINAL)

    def test_full_snapshot_every_extracted_scope_survives(self):
        source = (ROOT / migrate_tasks.SOURCE).read_text()
        evidence = json.loads((ROOT / "docs/tasks/archive/project-setup/triage-evidence.json").read_text())
        rows = migrate_tasks.migrate(source, evidence)
        extracted = migrate_tasks.extract(source)
        self.assertEqual(sorted(r["line"] for r in extracted),
                         sorted(p["line"] for r in rows for p in r["sources"]))
        for record in rows:
            rendered = migrate_tasks.record_markdown(record, hashlib.sha256(source.encode()).hexdigest())
            for original in record["sources"]:
                self.assertIn(original["text"], rendered)
        self.assertIn("FEAT.22", {r["id"] for r in rows})

    def test_index_rejects_colliding_canonical_ids(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            directory = root / "docs/tasks/backlog/fixes"
            directory.mkdir(parents=True)
            text = '---\nid: "FIX.1"\nkind: "fix"\nstatus: "open"\npriority: "P1"\n---\n# A fix\n'
            (directory / "one.md").write_text(text)
            (directory / "two.md").write_text(text)
            with self.assertRaisesRegex(ValueError, "duplicate task ID"):
                task_index.load(root)

    def test_new_mapedit_allocates_stable_id_and_geometry_template(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tools").mkdir()
            for name in ("task_index.py", "status_store.py", "verification_routes.py"):
                shutil.copy2(ROOT / "tools" / name, root / "tools" / name)
            copy_status_tools(root / "tools")
            directory = root / "docs/tasks/backlog/mapedits"
            directory.mkdir(parents=True)
            (root / "docs/tasks/MAPEDIT-TEMPLATE.md").write_text((ROOT / "docs/tasks/MAPEDIT-TEMPLATE.md").read_text())
            row = migrate_tasks.migrate("## MAPEDIT\n- **MAPEDIT.28 Tower** old scope.\n")[0]
            (directory / "MAPEDIT.28.md").write_text(migrate_tasks.record_markdown(row, "hash"))
            before = (directory / "MAPEDIT.28.md").read_bytes()
            # `new` reserves its number on origin (AGT.1): a scratch bare origin, never the project's.
            git = ["git", "-c", "user.email=t@t", "-c", "user.name=t"]
            origin = Path(tmp, "origin.git")
            subprocess.run([*git, "init", "-q", "--bare", str(origin)], check=True)
            subprocess.run([*git, "init", "-q", "-b", "main"], cwd=root, check=True)
            subprocess.run([*git, "remote", "add", "origin", str(origin)], cwd=root, check=True)
            subprocess.run([*git, "add", "."], cwd=root, check=True)
            subprocess.run([*git, "commit", "-qm", "seed"], cwd=root, check=True)
            subprocess.run([*git, "push", "-q", "origin", "main"], cwd=root, check=True)
            done = subprocess.run([sys.executable, "tools/task_index.py", "new", "--kind=mapedit",
                                   "--title=Bridge over the river"], cwd=root, capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertEqual((directory / "MAPEDIT.28.md").read_bytes(), before)
            new = (directory / "MAPEDIT.29.md").read_text()
            self.assertIn('id: "MAPEDIT.29"', new)
            self.assertIn("Authoring frame / displayed frame", new)
            self.assertIn("Undo restores", new)
            self.assertIn("MAPEDIT.29", (root / "TODO.md").read_text())
