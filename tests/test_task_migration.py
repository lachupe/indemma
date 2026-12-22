"""Protect ID collisions and canonical index integrity."""
import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from tests.records_support import AUTHOR, ledger_checkout
from tests.status_support import copy_status_tools

ROOT = Path(__file__).resolve().parent.parent


def module(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / f"tools/{name}.py")
    loaded = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(loaded)
    return loaded


task_index = module("task_index")
records = module("records")


class CanonicalIndex(unittest.TestCase):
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
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, AUTHOR):
            root = ledger_checkout(Path(tmp))
            (root / "tools").mkdir()
            for name in ("task_index.py", "status_store.py", "verification_routes.py", "request_cameras.py", "indemma_libs.py", "records.py"):
                shutil.copy2(ROOT / "tools" / name, root / "tools" / name)
            copy_status_tools(root / "tools")
            directory = root / "docs/tasks/backlog/mapedits"
            directory.mkdir(parents=True, exist_ok=True)
            shutil.copytree(ROOT / "tools/ticket_templates", root / "tools/ticket_templates")
            (directory / "MAPEDIT.28.md").write_text(
                '---\nid: "MAPEDIT.28"\nkind: "mapedit"\nstatus: "open"\npriority: "P1"\n---\n# MAPEDIT.28 — Tower\n\nOld scope.\n')
            before = (directory / "MAPEDIT.28.md").read_bytes()
            records.commit(root, ["docs/tasks/backlog/mapedits/MAPEDIT.28.md"], "seed")
            done = subprocess.run([sys.executable, "tools/task_index.py", "new", "--kind=mapedit",
                                   "--title=Bridge over the river"], cwd=root, capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertEqual((directory / "MAPEDIT.28.md").read_bytes(), before)
            new = (directory / "MAPEDIT.29.md").read_text()
            self.assertIn('id: "MAPEDIT.29"', new)
            self.assertIn("Authoring frame / displayed frame", new)
            self.assertIn("Undo restores", new)
            self.assertIn("MAPEDIT.29", (root / "TODO.md").read_text())
