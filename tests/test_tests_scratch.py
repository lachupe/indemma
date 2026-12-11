"""Tests write no files into the project's source folders (bake/, tools/, tests/, src/ or the project's root): a fixture that must lie inside the
project is made by tests/scratch_tree.py, in the git-ignored .test-scratch/. A temp file made with `dir=` the project, a source folder or a
path built from either is refused; temp files anywhere outside the project are free."""
import ast
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

MAKERS = ("mkdtemp", "mkstemp", "TemporaryDirectory", "NamedTemporaryFile", "SpooledTemporaryFile")
SOURCE_WORDS = ("'tests'", "'bake'", "'tools'", "'src'", '"tests"', '"bake"', '"tools"', '"src"')
PROJECT_NAMES = ("ROOT", "TESTS", "HERE", "PROJECT", "REPO", "os.path.dirname(__file__)", "os.path.dirname(os.path.abspath(__file__))")


def inside_the_project(node):
    text = ast.unparse(node)
    return text in PROJECT_NAMES or any(word in text for word in SOURCE_WORDS) or any(
        text.startswith(name + ",") or ("(" + name + ",") in text or ("(" + name + ")") in text for name in PROJECT_NAMES)


def offenders(source, name):
    found = []
    for node in ast.walk(ast.parse(source)):
        if isinstance(node, ast.Call):
            called = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
            if called in MAKERS:
                for keyword in node.keywords:
                    if keyword.arg == "dir" and inside_the_project(keyword.value):
                        found.append("%s:%d" % (name, node.lineno))
    return found


class TestsWriteNoSource(unittest.TestCase):
    def test_no_test_makes_temp_files_inside_the_project(self):
        found = []
        for name in sorted(os.listdir(os.path.join(ROOT, "tests"))):
            if name.endswith(".py") and name != "scratch_tree.py":
                with open(os.path.join(ROOT, "tests", name), encoding="utf-8") as handle:
                    found += offenders(handle.read(), name)
        self.assertEqual(found, [], "make the fixture with tests/scratch_tree.py folder(): never a temp file in a source folder")

    def test_the_rule_sees_the_shapes_it_forbids(self):
        for line in ('tempfile.mkdtemp(prefix="x", dir=os.path.join(ROOT, "tests"))', "tempfile.TemporaryDirectory(dir=ROOT)",
                     "tempfile.mkstemp(dir=TESTS)", 'tempfile.mkdtemp(dir=os.path.join(HERE, "bake"))'):
            self.assertEqual(len(offenders(line, "x")), 1, line)
        for line in ("tempfile.mkdtemp(dir=store_paths.scratch())", "tempfile.TemporaryDirectory()", "tempfile.mkdtemp(dir=folder)",
                     'scratch_tree.folder("fixture_")'):
            self.assertEqual(offenders(line, "x"), [], line)


if __name__ == "__main__":
    unittest.main()
