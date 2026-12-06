"""bake/manifest.py STEP_CODE: a store step is woken by the code it runs, no step runs a bake tool, Dirty knows no step without a row.

    python3 -m unittest tests.test_step_code
"""
import inspect
import os
import sys
import tempfile
import time
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import manifest, store as store_mod  # noqa: E402
from bake.dirty import Dirty  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(text)
    stamp = time.time_ns() + 10 ** 9
    os.utime(path, ns=(stamp, stamp))


class Rows(unittest.TestCase):
    def test_a_step_without_a_row_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = store_mod.Store(os.path.join(tmp, "p.sqlite"))
            try:
                with self.assertRaises(manifest.UnknownStep):
                    Dirty("no_such_step", [], store=store)
            finally:
                store.close()

    def test_a_dotted_step_takes_its_prefix_row(self):
        self.assertIs(manifest.step_row("planes.world.join.banks"), manifest.STEP_CODE["planes"])
        self.assertIs(manifest.step_row("land.land.real"), manifest.STEP_CODE["land"])

    def test_dirty_takes_no_code_from_its_caller(self):
        self.assertNotIn("code", inspect.signature(Dirty).parameters)

    def test_no_step_runs_a_bake_tool(self):
        for step in manifest.STEP_CODE:
            files = manifest.step_files(step)
            self.assertEqual([f for f in files if manifest.module_name(f).startswith(manifest.BAKE_TOOLS)], [], step)


class Keys(unittest.TestCase):
    """A made-up tree: pkg/a.py imports pkg/b.py; pkg/c.py is outside a's graph; bake/tools/t.py is a bake tool."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        t = self.tmp.name
        write(os.path.join(t, "pkg", "__init__.py"), "")
        write(os.path.join(t, "pkg", "a.py"), "from pkg import b\n\n\ndef f():\n    return b.g()\n")
        write(os.path.join(t, "pkg", "b.py"), "def g():\n    return 1\n")
        write(os.path.join(t, "pkg", "c.py"), "def h():\n    return 2\n")
        rows = {"s": manifest.StepCode(("pkg.a",), stop=()), "uses_tool": manifest.StepCode(("pkg.d",), stop=())}
        patch = mock.patch.dict(manifest.STEP_CODE, rows)
        patch.start()
        self.addCleanup(patch.stop)

    def key(self):
        return manifest.step_code("s", root=(self.tmp.name,))

    def test_a_file_outside_the_graph_keeps_the_key(self):
        before = self.key()
        write(os.path.join(self.tmp.name, "pkg", "c.py"), "def h():\n    return 3\n")
        self.assertEqual(self.key(), before)

    def test_a_file_inside_the_graph_moves_the_key(self):
        before = self.key()
        write(os.path.join(self.tmp.name, "pkg", "b.py"), "def g():\n    return 2\n")
        self.assertNotEqual(self.key(), before)

    def test_a_comment_or_docstring_keeps_the_key(self):
        before = self.key()
        write(os.path.join(self.tmp.name, "pkg", "b.py"), '"""A docstring."""\n\n\ndef g():\n    """Another."""\n    return 1  # a comment\n')
        self.assertEqual(self.key(), before)

    def test_a_step_importing_a_bake_tool_is_refused(self):
        write(os.path.join(self.tmp.name, "bake", "__init__.py"), "")
        write(os.path.join(self.tmp.name, "bake", "tools", "__init__.py"), "")
        write(os.path.join(self.tmp.name, "bake", "tools", "t.py"), "X = 1\n")
        write(os.path.join(self.tmp.name, "pkg", "d.py"), "from bake.tools import t\n")
        with self.assertRaises(manifest.UnknownStep):
            manifest.step_code("uses_tool", root=(self.tmp.name,))


if __name__ == "__main__":
    unittest.main()
