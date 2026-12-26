"""ARCH.11 ratchet: bake/planes/planes_faces.py keeps no module state beyond an allowlist that only shrinks (target: empty).

A module-level binding of a mutable empty value ({}, set(), [], [None, ...], None) or a `global` statement is state that one region or
tile can leave for the next. New state goes on the RegionContext (bake/planes/planes_region.py) or the stage (tools/planes_faces_stage.py).
Remove a name from the lists below when it is gone; never add one.

    python3 -m unittest tests/test_planes_state.py
"""
import ast
import json
import os
import signal
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

import numpy as np

from bake.edge_land import land_cells_step, side_banks
from bake.paint import paint_stage
from bake.planes import planes_faces
from bake.planes import planes_faces_stage as stage
from bake.shared import grid, land_samples, pool_size
from bake.verification import checks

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


class FineHeights(unittest.TestCase):
    def setUp(self):
        self.box = {"west": -6, "north": 15}
        self.fine = np.arange(48, dtype=np.float16).reshape(6, 8)
        self.inside = self.point(2.25, 1.5)
        self.outside = [self.point(i, j) for i, j in ((-3, 1), (2, -4), (-1, 0), (0, -1), (7, 0), (0, 5), (9, 1), (2, 8))]

    def point(self, x, y):
        return [self.box["west"] - 0.5 + (x + 0.5) / grid.FINE, self.box["north"] + 0.5 - (y + 0.5) / grid.FINE]

    def test_every_read_needs_four_samples(self):
        for shape in ((0, 0), (1, 4), (5, 1)):
            with self.subTest(shape=shape):
                self.assertIsNone(land_samples.sample_inside(np.zeros(shape), self.box, *self.point(0, 0)))
        self.assertEqual(land_samples.sample_inside(self.fine, self.box, *self.point(0, 0)), 0.0)
        self.assertEqual(land_samples.sample_inside(self.fine, self.box, *self.point(6.75, 4.5)), 42.75)
        self.assertIsNone(land_samples.sample_inside(self.fine, self.box, *self.point(-0.25, 0)))

    def test_corridor_keeps_unsampled_heights(self):
        world = Mock(box=self.box, fine=self.fine)
        world.json.return_value = {}
        line = [v for point in [*self.outside, self.inside] for v in [*point, -20.0]]
        row = ["a", "b", 0, 0, 9.0, 8.0, 0, 0, line]
        self.assertEqual(paint_stage.final_corridors(None, world, [row]), 0)
        self.assertEqual(line[2::3], [-20.0] * len(self.outside) + [14.25])

    def test_refloor_and_water_report_use_only_complete_cells(self):
        plates = {"inside": {"c": self.inside, "f": -1}, "wet": {"c": self.inside, "f": -1}}
        rooms = {"wet": 1}
        for index, point in enumerate(self.outside):
            plates[str(index)] = {"c": point, "f": -1}
            rooms["water%d" % index] = 1
            plates["water%d" % index] = {"c": point, "f": -1}
        world = Mock()
        world.exists.return_value = False
        world.load.side_effect = {"world.json": {"box": self.box, "surface": {}, "height_fine": {}, "classes": {}},
                                  "surface.json": {"plates": plates}, "heights.json": {"rooms": {}},
                                  "water.json": {"reaches": [{"id": 1, "level": 1.0}], "rooms": rooms}}.__getitem__
        with (patch.object(stage, "as_folder", return_value=world), patch.object(stage, "load_fine", return_value=self.fine),
              patch.object(stage.house_solve, "drop_plates"), patch.object(stage, "write_sea_mask"),
              patch.object(land_cells_step, "run"), patch.object(side_banks, "run")):
            result = stage.contract(planes_faces, world)
        self.assertEqual(result["plates_refloored"], 1)
        self.assertEqual(plates["inside"]["f"], 14.25)
        self.assertEqual(result["water_rooms_bed_over_their_water"], [["wet", 13.25]])

    def test_verifier_names_out_of_grid_plates_even_if_opposite_edge_matches(self):
        plates = {"west": {"c": self.outside[0], "f": 13}, "north": {"c": self.outside[1], "f": 18},
                  "east": {"c": self.outside[4], "f": 0}, "south": {"c": self.outside[5], "f": 0},
                  "inside": {"c": self.inside, "f": 14.25}}
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        (folder / "surface.json").write_text(json.dumps({"plates": plates}))
        spec = {"width": 0, "height": 0, "file": "empty", "owned_cells": 0}
        world = Mock()
        world.world.return_value = {"box": self.box, "surface": {"document": "surface.json", "mask": spec, "cuts": spec, "rock": spec}}
        world.heights.return_value = {"overlaps": []}
        world.fine.return_value = self.fine
        pieces = Mock(stage=checks.LAND)
        pieces.run.side_effect = lambda name, fn, *_: fn() if name == "surface_floors" else None
        with (patch.object(checks, "_World", return_value=world), patch.object(checks, "inflate", return_value=b""),
              patch.object(checks, "pieces_code", return_value=""), patch.object(checks, "say")):
            records = checks._verify_fine(folder, pieces)
        verdict, = [row for row in records if row["check"] == "plates"]
        self.assertFalse(verdict["ok"])
        self.assertEqual(verdict["count"], 4)
        for key in ("west", "north", "east", "south"):
            self.assertIn(key, verdict["line"])


if __name__ == "__main__":
    unittest.main()
