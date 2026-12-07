"""bake/manifest.py STEP_CODE and TOOL_CODE: a store step is woken by the code it runs, no step runs a bake tool, a check's verdict
cache is keyed by its own table and by no step's row, Dirty knows no name without a row.
bake/tools/ holds the checks, censuses and reports: an edit there is no bake, and a moved tool has one home.

    python3 -m unittest tests.test_step_code
"""
import ast
import inspect
import json
import os
import re
import subprocess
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

    def test_a_name_has_a_row_in_one_table(self):
        self.assertEqual(sorted(set(manifest.STEP_CODE) & set(manifest.TOOL_CODE)), [])
        with mock.patch.dict(manifest.TOOL_CODE, {"planes": manifest.StepCode(("bake.tools.verify",))}):
            with self.assertRaises(manifest.UnknownStep):
                manifest.code_row("planes.world")

    def test_a_check_is_no_step_and_a_step_no_check(self):
        for name in manifest.TOOL_CODE:
            with self.assertRaises(manifest.UnknownStep):
                manifest.step_row(name)
            self.assertIs(manifest.tool_row(name + ".part"), manifest.TOOL_CODE[name])
        for name in manifest.STEP_CODE:
            with self.assertRaises(manifest.UnknownStep):
                manifest.tool_row(name)

    def test_dirty_keys_a_check_by_its_tool_row(self):
        with tempfile.TemporaryDirectory() as tmp:
            store = store_mod.Store(os.path.join(tmp, "p.sqlite"))
            try:
                for name in manifest.TOOL_CODE:
                    self.assertEqual(Dirty(name, [], store=store).code, manifest.tool_code(name))
            finally:
                store.close()

    def test_dirty_takes_no_code_from_its_caller(self):
        self.assertNotIn("code", inspect.signature(Dirty).parameters)

    def test_no_step_runs_a_bake_tool(self):
        for step in manifest.STEP_CODE:
            files = manifest.step_files(step)
            self.assertEqual([f for f in files if manifest.module_name(f).startswith(manifest.BAKE_TOOLS)], [], step)


class Reach(unittest.TestCase):
    def test_a_tile_s_region_steps_are_the_planes_step_s_code_only(self):
        region = manifest.module_file("bake.planes_region")
        self.assertIn(region, manifest.step_files("planes"))
        self.assertEqual([step for step in manifest.STEP_CODE if step != "planes" and region in manifest.step_files(step)], [])

    def test_the_planes_rules_do_not_import_the_region_s_steps(self):
        self.assertNotIn(manifest.module_file("bake.planes_region"), manifest.code_files("bake.planes_faces", stop=manifest.STOP))


def tracked(*patterns):
    out = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", "--"] + list(patterns), check=True, capture_output=True).stdout
    return [p for p in out.decode().split("\0") if p]


def moved_tools():
    """{old path: new path} of every file that moved into bake/tools/ (tools/moved_paths.json)."""
    with open(os.path.join(ROOT, "tools", "moved_paths.json")) as handle:
        return {old: new for old, new in json.load(handle).items() if new.startswith(manifest.BAKE_TOOLS) and old.endswith(".py")}


def old_names(old):
    """The module names a file was imported by at its old path: tools/x.py is `x` and `tools.x`, bake/x.py is `bake.x`."""
    dotted = old[:-3].replace("/", ".")
    return {dotted, dotted.split(".", 1)[1]} if dotted.startswith("tools.") else {dotted}


def imported(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        tree = ast.parse(handle.read(), path)
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.update(alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom) and node.module and not node.level:
            names.add(node.module)
            names.update(node.module + "." + alias.name for alias in node.names)
    return names


class BakeTools(unittest.TestCase):
    def test_an_edit_of_a_bake_tool_is_no_bake(self):
        tools = tracked(manifest.BAKE_TOOLS)
        self.assertTrue(tools)
        triggers, reach = manifest.trigger_paths(), manifest.godot_reach()
        self.assertEqual([p for p in tools if manifest.kind_of_path(p, triggers, reach) != "not"], [])

    def test_a_moved_tool_left_nothing_at_its_old_path(self):
        self.assertEqual([old for old in moved_tools() if os.path.exists(os.path.join(ROOT, old))], [])

    def test_no_code_imports_a_moved_tool_by_its_old_name(self):
        old = {name: path for path in moved_tools() for name in old_names(path)}
        found = []
        for path in tracked("*.py"):
            names = imported(path) & set(old)
            found += ["%s imports %s (%s moved)" % (path, name, old[name]) for name in sorted(names)]
        self.assertEqual(found, [])

    def test_no_script_runs_a_moved_tool_at_its_old_path(self):
        moved = moved_tools()
        run = re.compile(r"(?<![\w./-])(%s)(?![\w-])" % "|".join(re.escape(p) for p in sorted(moved, key=len, reverse=True)))
        modules = re.compile(r"-m (%s)(?![\w.])" % "|".join(re.escape(p[:-3].replace("/", ".")) for p in moved if p.startswith("bake/")))
        found = []
        for path in tracked("*.sh"):
            with open(os.path.join(ROOT, path), encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            found += ["%s runs %s" % (path, hit) for hit in sorted(set(run.findall(text)) | set(modules.findall(text)))]
        self.assertEqual(found, [])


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
        write(os.path.join(t, "bake", "__init__.py"), "")
        write(os.path.join(t, "bake", "tools", "__init__.py"), "")
        write(os.path.join(t, "bake", "tools", "t.py"), "from pkg import b\n\nX = 1\n")
        rows = {"s": manifest.StepCode(("pkg.a",), stop=()), "uses_tool": manifest.StepCode(("pkg.d",), stop=()),
                "godot_step": manifest.StepCode(godot=("pkg/b.py",), stop=())}
        for table, held in ((manifest.STEP_CODE, rows), (manifest.TOOL_CODE, {"check": manifest.StepCode(("bake.tools.t",), stop=())})):
            patch = mock.patch.dict(table, held)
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

    def godot_key(self):
        with mock.patch.object(manifest, "godot_engine", return_value="engine"):
            return manifest.step_code("godot_step", root=(self.tmp.name,), project=self.tmp.name)

    def test_a_python_file_of_a_godot_row_is_summed_as_code(self):
        before = self.godot_key()
        write(os.path.join(self.tmp.name, "pkg", "b.py"), '"""A docstring."""\n\n\ndef g():\n    """Another."""\n    return 1  # a comment\n')
        self.assertEqual(self.godot_key(), before)
        write(os.path.join(self.tmp.name, "pkg", "b.py"), "def g():\n    return 2\n")
        self.assertNotEqual(self.godot_key(), before)

    def tool_key(self):
        return manifest.tool_code("check", root=(self.tmp.name,))

    def test_a_tool_s_own_file_moves_its_key_and_no_step_s(self):
        step, tool = self.key(), self.tool_key()
        write(os.path.join(self.tmp.name, "bake", "tools", "t.py"), "from pkg import b\n\nX = 2\n")
        self.assertNotEqual(self.tool_key(), tool)
        self.assertEqual(self.key(), step)

    def test_a_bake_module_a_tool_reads_moves_the_tool_s_key(self):
        tool = self.tool_key()
        write(os.path.join(self.tmp.name, "pkg", "b.py"), "def g():\n    return 2\n")
        self.assertNotEqual(self.tool_key(), tool)

    def test_a_step_importing_a_bake_tool_is_refused(self):
        write(os.path.join(self.tmp.name, "pkg", "d.py"), "from bake.tools import t\n")
        with self.assertRaises(manifest.UnknownStep):
            manifest.step_code("uses_tool", root=(self.tmp.name,))


if __name__ == "__main__":
    unittest.main()
