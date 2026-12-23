"""BAKE.9: the bake's environment has one reader (bake/shared/common.py env()) and the surface context one way in (SurfaceContext.install())."""
import ast
import atexit
import functools
import gc
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
sys.path.insert(0, os.path.dirname(TOOLS))

PREFIXES = ("PF_", "BAKE_", "MUME_BAKE_")
READER = os.path.join(ROOT, "bake", "shared", "common.py")


READS = (ast.Call, ast.Subscript, ast.Compare, ast.Attribute, ast.Assign, ast.AugAssign)


@functools.cache
def sources():
    """[(path, its nodes that can read a knob or name the context)] of tools/ and bake/, parsed once."""
    gc.disable()
    atexit.register(gc.freeze)
    out = []
    for folder, _dirs, names in (w for top in (TOOLS, os.path.join(ROOT, "bake")) for w in os.walk(top)):
        for name in sorted(names):
            if name.endswith(".py"):
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    out.append((path, [node for node in ast.walk(ast.parse(handle.read(), path)) if isinstance(node, READS)]))
    return out


def is_environ(node):
    return isinstance(node, ast.Attribute) and node.attr == "environ" and isinstance(node.value, ast.Name) and node.value.id == "os"


def knob_name(node):
    return node.value if isinstance(node, ast.Constant) and isinstance(node.value, str) and node.value.startswith(PREFIXES) else None


def environment_reads(nodes):
    """(line, name) of every read of a knob from os.environ: .get(), [name] as a value, `name in os.environ`, os.getenv()."""
    found = []
    for node in nodes:
        if isinstance(node, ast.Call) and node.args and knob_name(node.args[0]):
            f = node.func
            if (isinstance(f, ast.Attribute) and f.attr == "get" and is_environ(f.value)) or (
                    isinstance(f, ast.Attribute) and f.attr == "getenv" and isinstance(f.value, ast.Name) and f.value.id == "os"):
                found.append((node.lineno, knob_name(node.args[0])))
        elif isinstance(node, ast.Subscript) and is_environ(node.value) and isinstance(node.ctx, ast.Load) and knob_name(node.slice):
            found.append((node.lineno, knob_name(node.slice)))
        elif isinstance(node, ast.Compare) and any(is_environ(c) for c in node.comparators) and knob_name(node.left):
            found.append((node.lineno, knob_name(node.left)))
    return found


class OneReader(unittest.TestCase):
    def test_no_read_of_a_knob_outside_common(self):
        stray = []
        for path, nodes in sources():
            if path == READER:
                continue
            stray += ["%s:%d %s" % (os.path.relpath(path, ROOT), line, name) for line, name in environment_reads(nodes)]
        self.assertEqual(stray, [], "read these through bake.shared.common.env()")

    def test_every_name_env_is_asked_is_a_recorded_knob(self):
        from bake.shared import manifest
        asked = set()
        for _path, nodes in sources():
            for node in nodes:
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "env" and node.args and knob_name(node.args[0]):
                    asked.add(knob_name(node.args[0]))
        self.assertTrue(asked)
        self.assertEqual(sorted(asked - set(manifest.KNOBS)), [], "manifest.KNOBS must list it, or the bake does not record it")

    def test_env_refuses_a_name_that_is_no_knob_and_knobs_lists_the_set_ones(self):
        from bake.shared import common
        with self.assertRaises(ValueError):
            common.env("HOME")
        self.assertEqual(common.knobs(("PF_A", "PF_B", "BAKE_C"), {"PF_A": "1", "BAKE_C": "x", "OTHER": "y"}), {"PF_A": "1", "BAKE_C": "x"})


class OneContext(unittest.TestCase):
    def test_no_surgery_on_the_context(self):
        stray = []
        for path, nodes in sources():
            for node in nodes:
                if isinstance(node, ast.Attribute) and node.attr == "__dict__" and isinstance(node.value, ast.Attribute) and node.value.attr == "_C":
                    stray.append("%s:%d ._C.__dict__" % (os.path.relpath(path, ROOT), node.lineno))
                if isinstance(node, (ast.Assign, ast.AugAssign)):
                    for target in (node.targets if isinstance(node, ast.Assign) else [node.target]):
                        if isinstance(target, ast.Attribute) and target.attr == "_C" and target.value.id == "ctx" if isinstance(target, ast.Attribute) and isinstance(target.value, ast.Name) else False:
                            stray.append("%s:%d ctx._C = ..." % (os.path.relpath(path, ROOT), node.lineno))
        self.assertEqual(stray, [])

    def test_the_global_context_is_named_only_in_ctx_and_pool_jobs(self):
        """A module is handed its SurfaceContext (`C`); only bake/shared/ctx.py names the process-wide one `_C` (BAKE.9)."""
        stray = []
        for path, nodes in sources():
            if path == os.path.join(ROOT, "bake", "shared", "ctx.py"):
                continue
            stray += ["%s:%d ._C" % (os.path.relpath(path, ROOT), node.lineno) for node in nodes if isinstance(node, ast.Attribute) and node.attr == "_C"]
        self.assertEqual(stray, [])

    def test_snapshot_and_install_round_trip(self):
        from bake.shared import ctx
        held = ctx.fork_context().snapshot()
        try:
            ctx.fork_context().install({"a": 1, "b": [2]})
            self.assertEqual(ctx.fork_context().snapshot(), {"a": 1, "b": [2]})
            ctx.fork_context().install({"c": 3})
            self.assertEqual(ctx.fork_context().snapshot(), {"c": 3})
        finally:
            ctx.fork_context().install(held)


if __name__ == "__main__":
    unittest.main()
