"""ADR 0260 (FEAT.518): the heights' grid, the per-part stop, the local re-solve and the tolerance compare (bake/solver.py), on made-up
rooms: rules any correct solve keeps, never a bake's numbers."""
import os
import random
import re
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)

from bake import solver  # noqa: E402


def lattice(side=40, seed=3, prior_weight=0.12):
    """A side x side land of rooms, each joined to its four neighbours with a small rise, and a prior of its own."""
    rng = random.Random(seed)
    ids = ["%d" % (x * side + y) for x in range(side) for y in range(side)]
    around = {i: [] for i in ids}
    for x in range(side):
        for y in range(side):
            a = "%d" % (x * side + y)
            for bx, by in ((x + 1, y), (x, y + 1)):
                if bx < side and by < side:
                    b = "%d" % (bx * side + by)
                    rise = rng.uniform(-0.5, 0.5)
                    around[a].append((b, rise, 0.25))
                    around[b].append((a, -rise, 0.25))
    anchors = {i: (prior_weight, rng.uniform(0, 30)) for i in ids}
    return ids, around, anchors


def cold(ids, around, anchors):
    height = {i: anchors[i][1] for i in ids}
    solver.gauss_seidel(ids, height, around, anchors, sweeps=400)
    return solver.on_grid(height)


class Grid(unittest.TestCase):
    def test_on_grid_is_idempotent_and_the_same_for_a_dict_and_an_array(self):
        rng = random.Random(1)
        values = [rng.uniform(-50, 200) for _ in range(2000)] + [0.5 / 1024, -0.5 / 1024, 1.5 / 1024]
        once = solver.on_grid({k: v for k, v in enumerate(values)})
        self.assertEqual(once, solver.on_grid(dict(once)))
        array = solver.on_grid(np.array(values, np.float64))
        self.assertEqual([once[k] for k in range(len(values))], array.tolist())
        self.assertTrue(all(abs(once[k] - v) <= solver.THRESHOLD / 2 for k, v in enumerate(values)))

    def test_a_float16_height_of_one_or_more_is_on_the_grid(self):
        """The game's floor (float16) of one unit or more is a fixed point of the grid: its step there is 1/1024 or coarser."""
        for value in np.linspace(1.0, 600.0, 20001).astype(np.float16).astype(np.float64).tolist():
            self.assertEqual(solver.grid_value(value), value)
            self.assertEqual(solver.grid_value(-value), -value)

    def test_same_heights_is_a_compare_under_the_threshold(self):
        old = {"1": 10.0, "2": (3.0, 0.1, 0.0)}
        self.assertTrue(solver.same_heights(old, {"1": 10.0 + 0.4 * solver.THRESHOLD, "2": (3.0, 0.1 + 1e-6, 0.0)}))
        self.assertFalse(solver.same_heights(old, {"1": 10.0 + solver.THRESHOLD, "2": (3.0, 0.1, 0.0)}))
        self.assertFalse(solver.same_heights(old, {"1": 10.0}))


class Parts(unittest.TestCase):
    def test_a_parts_sweeps_do_not_depend_on_another_part(self):
        ids, around, anchors = lattice(side=12)
        other = {("b" + i): [("b" + j, t, w) for j, t, w in around[i]] for i in ids}
        both = dict(around, **other)
        anchors_b = dict(anchors, **{("b" + i): a for i, a in anchors.items()})
        order = ids + sorted(other)
        first = {i: 0.0 for i in order}
        solver.gauss_seidel_parts(order, first, both, anchors_b, sweeps=500, tolerance=1e-6)
        moved = dict(anchors_b, b0=(0.12, 1000.0))        # the second part's prior far off: it needs more sweeps
        second = {i: 0.0 for i in order}
        solver.gauss_seidel_parts(order, second, both, moved, sweeps=500, tolerance=1e-6)
        self.assertEqual([first[i] for i in ids], [second[i] for i in ids])
        self.assertEqual(len(solver.parts(order, both)), 2)


class LocalSolve(unittest.TestCase):
    def edit(self, anchors, room, by):
        anchors = dict(anchors)
        weight, target = anchors[room]
        anchors[room] = (weight, target + by)
        return anchors

    def test_an_edit_is_solved_in_a_small_window_and_holds_as_the_cold_solve(self):
        ids, around, anchors = lattice()
        stored = cold(ids, around, anchors)
        edited = self.edit(anchors, "820", 6.0)                 # the middle of the land
        value = {}
        report = solver.local_solve(ids, value, around, edited, stored)
        solver.on_grid(value)
        holds, drift = solver.same_holding(value, cold(ids, around, edited))
        self.assertTrue(holds, drift)
        self.assertLess(report["window"], len(ids) // 2)
        self.assertGreater(report["window"], 0)

    def test_no_change_no_window(self):
        ids, around, anchors = lattice(side=20)
        stored = cold(ids, around, anchors)
        value = {}
        report = solver.local_solve(ids, value, around, anchors, stored)
        self.assertEqual((report["seeds"], report["window"]), (0, 0))
        self.assertEqual(value, stored)

    def test_ten_edits_in_a_row_hold_as_one_cold_solve(self):
        ids, around, anchors = lattice()
        stored = cold(ids, around, anchors)
        rng = random.Random(9)
        for _ in range(10):
            anchors = self.edit(anchors, rng.choice(ids), rng.uniform(-4, 4))
            value = {}
            solver.local_solve(ids, value, around, anchors, stored)
            stored = solver.on_grid(value)
        holds, drift = solver.same_holding(stored, cold(ids, around, anchors))
        self.assertTrue(holds, drift)

    def test_a_new_room_is_a_seed(self):
        ids, around, anchors = lattice(side=10)
        stored = cold(ids, around, anchors)
        del stored["55"]
        value = {}
        report = solver.local_solve(ids, value, around, anchors, stored)
        self.assertGreaterEqual(report["seeds"], 1)
        self.assertIn("55", value)


class OneOwner(unittest.TestCase):
    def test_no_other_file_rounds_a_height_to_the_grid(self):
        """on_grid() / grid_value() are the one owner: no other bake or tool file rounds to 1024ths of its own."""
        pattern = re.compile(r"(round|floor|rint)\([^)\n]*\*\s*(1024|GRID)\b")
        found = []
        for folder in ("bake", "tools", os.path.join("src", "shared")):
            for base, _, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    path = os.path.join(base, name)
                    if name.endswith(".py") and os.path.relpath(path, ROOT) != os.path.join("bake", "solver.py"):
                        with open(path, encoding="utf-8") as handle:
                            if pattern.search(handle.read()):
                                found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
