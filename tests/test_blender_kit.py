"""The Blender scripts' shared kit and the rules that keep it shared (no Blender needed: the files are only parsed)."""
from pathlib import Path
import ast
import collections
import importlib.util
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
BLENDER = ROOT / "tools" / "blender"
# By path: this folder has an inspect.py, which must not shadow the standard one on sys.path.
_spec = importlib.util.spec_from_file_location("clip_kit", BLENDER / "clip_kit.py")
clip_kit = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(clip_kit)

# Functions two or more scripts still define identically, by name: only ever fewer (a new copy is a failure).
DUPLICATES_ALLOWED: set = set()


def scripts():
    return sorted(BLENDER.glob("*.py"))


class ClipKitTest(unittest.TestCase):
    def test_ease_curves(self):
        self.assertEqual(clip_kit.ease(-1.0), 0.0)
        self.assertEqual(clip_kit.ease(2.0), 1.0)
        self.assertEqual(clip_kit.ease(0.5), 0.5)
        self.assertEqual(clip_kit.ease(0.5, "lin"), 0.5)
        self.assertAlmostEqual(clip_kit.ease(0.5, "in"), 0.125)
        self.assertAlmostEqual(clip_kit.ease(0.5, "out"), 0.875)

    def test_env_follows_the_keys(self):
        keys = [(0.0, 0.0), (1.0, 10.0, "lin"), (2.0, 20.0, "lin")]
        self.assertEqual(clip_kit.env(-1.0, keys), 0.0)
        self.assertAlmostEqual(clip_kit.env(0.5, keys), 5.0)
        self.assertAlmostEqual(clip_kit.env(1.5, keys), 15.0)
        self.assertEqual(clip_kit.env(9.0, keys), 20.0)
        self.assertAlmostEqual(clip_kit.env(0.5, [(0.0, 0.0), (1.0, 10.0)]), 5.0)


class ScriptRulesTest(unittest.TestCase):
    def test_no_script_runs_main_on_import(self):
        for path in scripts():
            tree = ast.parse(path.read_text(encoding="utf-8"))
            for node in tree.body:
                bare = isinstance(node, ast.Expr) and isinstance(node.value, ast.Call) and \
                    isinstance(node.value.func, ast.Name) and node.value.func.id == "main"
                self.assertFalse(bare, "%s calls main() on import: put it under if __name__ == '__main__'" % path.name)

    def test_no_script_execs_another(self):
        for path in scripts():
            tree = ast.parse(path.read_text(encoding="utf-8"))
            for node in ast.walk(tree):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in ("exec", "eval"):
                    self.fail("%s uses %s(): import the other script instead" % (path.name, node.func.id))

    def test_no_function_is_copied_between_scripts(self):
        seen = collections.defaultdict(set)
        for path in scripts():
            for node in ast.parse(path.read_text(encoding="utf-8")).body:
                if isinstance(node, ast.FunctionDef) and len(node.body) > 1:
                    copy = ast.parse(ast.unparse(node)).body[0]
                    seen[ast.dump(copy)].add((node.name, path.name))
        copied = {sorted(group)[0][0] for group in seen.values() if len({file for _, file in group}) > 1}
        self.assertEqual(copied - DUPLICATES_ALLOWED, set(), "move these into clip_kit.py: %s" % sorted(copied))


if __name__ == "__main__":
    unittest.main()
