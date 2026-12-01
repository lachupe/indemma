"""tools/code_map.py (AGT.10): one line per source file with its description, entry points and users; --check fails when a class_name or a
preload target is added without regenerating; the generator runs on the current tree (the map itself is not committed)."""
import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import code_map  # noqa: E402


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


class CodeMap(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        write(self.root, "src/runtime/world/a.gd", "class_name Alpha\nextends RefCounted\n\n# Alpha places things.\n# More words.\n\nfunc place(x):\n\tpass\nfunc _hidden():\n\tpass\n")
        write(self.root, "src/runtime/world/b.gd", "extends Node\nconst T := preload(\"res://src/runtime/world/c.gd\")\nfunc go():\n\tAlpha.new()\n")
        write(self.root, "src/runtime/world/c.gd", "extends Node\n")
        write(self.root, "tools/stage.py", '"""Bakes the stage. It does more.\n\nLong text."""\nimport helper\n\ndef main():\n    pass\n')
        write(self.root, "tools/helper.py", "def _private():\n    pass\n\ndef public_one():\n    pass\n")

    def rows(self):
        return {r["path"]: r for r in code_map.scan(str(self.root), code_map.tracked(str(self.root)))}

    def test_lines_describe_entry_and_users(self):
        rows = self.rows()
        alpha = rows["src/runtime/world/a.gd"]
        self.assertEqual(alpha["class"], "Alpha")
        self.assertEqual(alpha["desc"], "Alpha places things.")
        self.assertEqual(alpha["entry"], ["place"])                      # _hidden is not public
        self.assertEqual(alpha["users"], ["src/runtime/world/b.gd"])             # by its class_name
        self.assertEqual(rows["src/runtime/world/c.gd"]["users"], ["src/runtime/world/b.gd"])   # by preload
        self.assertEqual(rows["tools/stage.py"]["desc"], "Bakes the stage.")
        self.assertEqual(rows["tools/stage.py"]["entry"], ["main"])
        self.assertEqual(rows["tools/helper.py"]["users"], ["tools/stage.py"])   # by import
        text = code_map.render(list(rows.values()))
        self.assertIn("## src/runtime/world", text)
        self.assertIn("- `src/runtime/world/a.gd` (10) `Alpha` — Alpha places things. | entry: place | used by: b.gd", text)

    def test_check_fails_when_stale(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(code_map.main(["--root", str(self.root)]), 0)
            self.assertEqual(code_map.main(["--root", str(self.root), "--check"]), 0)
            write(self.root, "src/runtime/world/d.gd", "class_name Delta\nextends Node\n")
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(code_map.main(["--root", str(self.root), "--check"]), 1)
            code_map.main(["--root", str(self.root)])
            self.assertEqual(code_map.main(["--root", str(self.root), "--check"]), 0)
            write(self.root, "src/runtime/world/b.gd", "extends Node\nconst T := preload(\"res://src/runtime/world/c.gd\")\nconst D := preload(\"res://src/runtime/world/d.gd\")\n")
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(code_map.main(["--root", str(self.root), "--check"]), 1)     # a new preload target

    def test_generator_runs_on_the_current_tree(self):
        text = code_map.build(str(ROOT))
        self.assertIn("# Code map", text)
        self.assertIn("## src/runtime/world", text)
        self.assertIn("## bake", text)
        self.assertIn("`tools/code_map.py`", text)


if __name__ == "__main__":
    unittest.main()
