"""ARCH.11 ratchet: bake/planes/planes_faces.py keeps no module state beyond an allowlist that only shrinks (target: empty).

A module-level binding of a mutable empty value ({}, set(), [], [None, ...], None) or a `global` statement is state that one region or
tile can leave for the next. New state goes on the RegionContext (bake/planes/planes_region.py) or the stage (tools/planes_faces_stage.py).
Remove a name from the lists below when it is gone; never add one.

    python3 -m unittest tests/test_planes_state.py
"""
import ast
import os
import signal
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from bake.planes import planes_faces_stage as stage
from bake.shared import pool_size

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(HERE, "..", "bake", "planes", "planes_faces.py")
# the planes stage's callers of planes_faces' functions (as names inside it, as pf.NAME outside)
CALLERS = [SOURCE, os.path.join(HERE, "..", "bake/planes/planes_faces_stage.py"), os.path.join(HERE, "..", "bake", "planes", "planes_region.py")]

# module-level mutable bindings still allowed (the stage's facts: S3)
STATE_ALLOWED = set()
# names a `global` statement may rebind
GLOBAL_ALLOWED = set()


def is_mutable(value):
    if isinstance(value, ast.Constant):
        return value.value is None
    if isinstance(value, ast.Dict):
        return not value.keys
    if isinstance(value, (ast.List, ast.Set)):
        return all(isinstance(e, ast.Constant) and e.value is None for e in value.elts)
    if isinstance(value, ast.Call) and isinstance(value.func, ast.Name):
        return value.func.id in ("set", "dict", "list", "defaultdict", "OrderedDict", "Counter") and not value.args
    return False


def scan():
    tree = ast.parse(open(SOURCE, encoding="utf-8").read())
    state, globals_ = set(), set()
    for node in tree.body:
        if isinstance(node, (ast.Assign, ast.AnnAssign)) and node.value is not None and is_mutable(node.value):
            targets = node.targets if isinstance(node, ast.Assign) else [node.target]
            state.update(t.id for t in targets if isinstance(t, ast.Name))
    for node in ast.walk(tree):
        if isinstance(node, ast.Global):
            globals_.update(node.names)
    return state, globals_


def required_args(tree):
    """{function name: the positional arguments it needs} for planes_faces.py's top-level functions without *args."""
    out = {}
    for node in tree.body:
        if isinstance(node, ast.FunctionDef) and node.args.vararg is None:
            out[node.name] = len(node.args.posonlyargs) + len(node.args.args) - len(node.args.defaults)
    return out


def short_calls():
    """Calls of planes_faces' functions with fewer positional arguments than they need: the state that moved into an argument
    (S2's keep, S3's context) and a caller left reading the old way, which only a bake's tiles found (proof bake 2026-11-02)."""
    with open(SOURCE) as handle:
        need = required_args(ast.parse(handle.read()))
    short = []
    for path in CALLERS:
        with open(path) as handle:
            tree = ast.parse(handle.read())
        inside = os.path.abspath(path) == os.path.abspath(SOURCE)
        for node in ast.walk(tree):
            if not isinstance(node, ast.Call) or any(isinstance(a, ast.Starred) for a in node.args) or node.keywords:
                continue
            f = node.func
            name = f.id if inside and isinstance(f, ast.Name) else (f.attr if isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name) and f.value.id == "pf" else None)
            if name in need and len(node.args) < need[name]:
                short.append("%s:%d %s(%d of %d)" % (os.path.basename(path), node.lineno, name, len(node.args), need[name]))
    return short


class PlanesState(unittest.TestCase):
    def test_no_new_module_state(self):
        state, globals_ = scan()
        self.assertEqual(sorted(state - STATE_ALLOWED), [], "new module state in planes_faces.py: put it on the RegionContext or the stage")
        self.assertEqual(sorted(globals_ - GLOBAL_ALLOWED), [], "new `global` in planes_faces.py")

    def test_the_allowlist_only_shrinks(self):
        state, globals_ = scan()
        self.assertEqual(sorted(STATE_ALLOWED - state), [], "gone from planes_faces.py: remove it from STATE_ALLOWED")
        self.assertEqual(sorted(GLOBAL_ALLOWED - globals_), [], "gone from planes_faces.py: remove it from GLOBAL_ALLOWED")

    def test_every_call_passes_what_the_function_needs(self):
        self.assertEqual(short_calls(), [], "planes_faces functions called without their arguments (the keep, the context)")


class WindowsAhead(unittest.TestCase):
    def launch(self, build, jobs=1):
        self.folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        tiles = [((k, k + 1, 0, 1), 1) for k in range(2)]
        with patch.object(stage, "build_window", build), patch.object(stage.sb, "window_state", lambda value: value):
            ahead = stage.WindowsAhead(None, tiles, jobs, str(self.folder), None, skip={0} if jobs == 1 else ())
        self.addCleanup(self.stop, ahead)
        ahead.launcher.join(10)
        self.assertFalse(ahead.launcher.is_alive())
        return ahead

    @staticmethod
    def stop(ahead):
        if ahead.launcher.is_alive():
            ahead.close(False)

    def test_worker_trace_and_tile_reach_the_caller(self):
        def fail(*args):
            raise ValueError("invalid constraints")

        ahead = self.launch(fail)
        with self.assertRaisesRegex(RuntimeError, "(?s)window 1.*ValueError: invalid constraints"):
            ahead.close(True)

    def test_abrupt_exit_is_not_a_cache_miss(self):
        ahead = self.launch(lambda *args: os._exit(17))
        with self.assertRaisesRegex(RuntimeError, "window 1.*exit 17"):
            ahead.close(True)

    def test_first_error_stops_a_blocked_sibling(self):
        def build(inputs, cells, whole):
            if cells[0] == 0:
                signal.pause()
            raise ValueError("other window")

        ahead = self.launch(build, jobs=2)
        with self.assertRaisesRegex(RuntimeError, "(?s)window 1.*other window"):
            ahead.close(True)

    def test_launcher_failure_is_reported(self):
        with patch.object(pool_size, "note_swapped", side_effect=OSError("bad launcher")):
            ahead = self.launch(lambda *args: 1)
        with self.assertRaisesRegex(RuntimeError, "(?s)launcher.*bad launcher"):
            ahead.close(True)

    def test_cancel_does_not_replace_a_tile_error(self):
        ahead = self.launch(lambda *args: os._exit(17))
        self.assertEqual(ahead.close(False), 0)

    def test_success_and_an_unprepared_window(self):
        with patch.object(pool_size, "worker_peak_mb", return_value=33):
            ahead = self.launch(lambda *args: 42)
        self.assertFalse(ahead.take(0))
        self.assertTrue((self.folder / "window-001.pkl").is_file())
        self.assertEqual(ahead.close(True), 33)


if __name__ == "__main__":
    unittest.main()
