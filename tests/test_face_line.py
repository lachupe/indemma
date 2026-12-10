"""The natural face line (bake/land/face_line.py) and the check that keeps natural faces off the cell lines (bake/straight_faces.py; the
user's rule: nothing natural on a cell line, the land itself is the cliff), on made-up lines and grids:

  - the line: one field over the world (both rooms of a side read one line, the opposite letter the opposite sign), WANDER at the
    most, off the cell line's two points over most of a side and never along it for a cell's length, where the old wobbles (value
    noise of 2.5 units round the line) stayed on it over half their length;
  - bounded(): the offset stays in the room a maker leaves, none where there is none;
  - straight_faces: a cliff along a cell line between natural rooms fails, the same cliff on the face line passes, a built room's
    straight wall is not counted, nor a steep slope with no crease.

    python3 -m unittest tests.test_face_line
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake import straight_faces
from bake.land import face_line  # noqa: E402
from bake.shared.noise import value_noise  # noqa: E402


def runs_on_line(offsets):
    """Runs (points) of consecutive points whose line stays within a unit of the cell line (between the line's two points)."""
    on = np.abs(offsets) < 1.0
    d = np.diff(np.concatenate([[0], on.astype(int), [0]]))
    return np.flatnonzero(d == -1) - np.flatnonzero(d == 1)


class FaceLine(unittest.TestCase):
    def sides(self):
        rng = np.random.default_rng(7)
        return [(float(x), np.arange(0.0, 1600.0, 2.0)) for x in rng.uniform(-6000.0, 6000.0, 200)]

    def test_one_line_both_sides(self):
        xs, zs = np.array([10.0, 333.3, -87.5]), np.array([5.0, -12.0, 400.25])
        for a, b in (("e", "w"), ("n", "s")):
            np.testing.assert_array_equal(face_line.toward(xs, zs, a), -face_line.toward(xs, zs, b))
        np.testing.assert_array_equal(face_line.warp(xs, zs)[0], face_line.warp(xs.copy(), zs.copy())[0])

    def test_bounded_by_wander(self):
        xs, zs = np.meshgrid(np.arange(-500.0, 500.0, 3.7), np.arange(-500.0, 500.0, 2.9))
        we, wn = face_line.warp(xs, zs)
        self.assertLessEqual(float(np.abs(we).max()), face_line.WANDER)
        self.assertLessEqual(float(np.abs(wn).max()), face_line.WANDER)
        self.assertGreater(float(np.abs(we).mean()), 1.5)          # most of a point off on average: it leaves the line

    def test_off_the_cell_line(self):
        new_on, new_runs, old_on, old_runs, total = 0, 0, 0, 0, 0
        for x, z in self.sides():
            w = face_line.toward(np.full_like(z, x), z, "e")
            old = 2.5 * 2.0 * (value_noise(z / 18.0 + x * 0.37, np.full_like(z, 1.91)) - 0.5)    # massifs' STEP_WOBBLE as it was
            new_on += int((np.abs(w) < 1.0).sum())
            old_on += int((np.abs(old) < 1.0).sum())
            new_runs += int((runs_on_line(w) >= straight_faces.RUN_FAIL).sum())
            old_runs += int((runs_on_line(old) >= straight_faces.RUN_FAIL).sum())
            total += len(z)
        self.assertLess(new_on / total, 0.25)
        self.assertGreater(old_on / total, 0.4)
        self.assertEqual(new_runs, 0)                              # the meander crosses the line, never follows it
        self.assertGreater(old_runs, 100)

    def test_bounded(self):
        got = face_line.bounded(np.array([3.0, -3.0, 3.0, 1.0]), np.array([-1.0, -1.0, 2.0, 1.0]), np.array([2.0, 2.0, 1.0, 4.0]))
        np.testing.assert_array_equal(got, [2.0, -1.0, 0.0, 1.0])


class StraightFaces(unittest.TestCase):
    BOX = {"west": 0, "east": 5, "south": 0, "north": 5}

    def world(self, wander, built=False, crease=True):
        n = 6 * 8
        jj, ii = np.mgrid[0:n, 0:n]
        xs = (ii + 0.5) / 8.0 * 16.0 - 8.0                       # units east of cell 0's middle
        zs = (5.5 - (jj + 0.5) / 8.0) * 16.0                       # units north
        line = 3.0 * 16.0 - 8.0                                    # the cell line between cells 2 and 3 (x = 40 units)
        if wander:
            line = line + face_line.warp(xs, zs)[0]
        fine = np.where(xs < line, 20.0, 10.0) if crease else 20.0 - 0.6 * xs
        plates = {"1": {"c": [2.0, 2.0], "class": "city" if built else "hills"}, "2": {"c": [3.0, 2.0], "class": "hills"}}
        owned = np.ones((6, 6), bool)
        return fine.astype(np.float16), plates, owned

    def failing(self, *args, **kw):
        fine, plates, owned = self.world(*args, **kw)
        return straight_faces.summary(straight_faces.faces(fine, self.BOX, plates, owned))["failing"]

    def test_cliff_on_the_cell_line_fails(self):
        bad = self.failing(False)
        self.assertTrue(bad)
        self.assertEqual(bad[0]["cells"], [[2, 2], [3, 2]])

    def test_cliff_on_the_face_line_passes(self):
        self.assertEqual(self.failing(True), [])

    def test_built_wall_and_slopes_not_counted(self):
        self.assertEqual([r for r in self.failing(False, built=True) if r["cells"] == [[2, 2], [3, 2]]], [])
        self.assertEqual(self.failing(False, crease=False), [])


if __name__ == "__main__":
    unittest.main()
