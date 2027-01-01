"""tools/massifs.py's up/down steps (FEAT.74) and the neighbour step table (bake/planes/planes_faces.py).

A synthetic pair of rooms side by side, joined by an up/down exit only, floors 9 apart: the side between them is a cut face whose line
wanders off the cell line, the upper room's land runs on at its plane to the line and the lower room's from it, the stand areas keep
the solved land. The same pair walked by a compass exit, or with water across, is not cut; two rooms touching at a corner cut the
upper room's two sides toward the lower. The table: 5 by default, 8 for cliffs, 6 for ledges and rocks, 3 for a slope.

    python3 -m unittest tests/test_updown_steps.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.planes import massifs  # noqa: E402
from bake.shared import way_shape  # noqa: E402

BOX = {"west": 0, "north": 4}


def room(rid, x, y, f, exits=()):
    return rid, {"id": rid, "rect": (x - 0.5, y - 0.5, 1.0, 1.0), "cx": float(x), "cy": float(y), "exits": list(exits), "f": f}


def solved_land(st, info):
    """Each room's floor round its middle, eased between (a rounded bank, as the stage leaves it); the stand areas at the floors."""
    j0, j1, i0, i1 = st.win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = BOX["west"] - 0.5 + (ii + 0.5) / 8.0
    ny = BOX["north"] + 0.5 - (jj + 0.5) / 8.0
    h = np.zeros(ex.shape)
    wsum = np.zeros(ex.shape)
    for rid, r in info.items():
        w = np.exp(-((ex - r["cx"]) ** 2 + (ny - r["cy"]) ** 2) / 0.12)
        h += w * r["f"]
        wsum += w
    h = h / np.maximum(wsum, 1e-9)
    for rid, r in info.items():
        stand = (np.abs(ex - r["cx"]) < 0.2) & (np.abs(ny - r["cy"]) < 0.2)
        st.owner[stand] = rid
        h[stand] = r["f"]
    st.seen[:] = True
    return h.astype(np.float32), ex, ny


def prepared(rows, pairs, klass=None):
    info = dict(rows)
    planes = {k: (r["f"], 0.0, 0.0) for k, r in info.items()}
    klass = klass or {k: "natural" for k in info}
    return massifs.prepare_steps(pairs, info, klass, planes, BOX), info


class SidePair(unittest.TestCase):
    def setUp(self):
        # 1 (x 1, floor 12) up from 2 (x 2, floor 3): an up/down exit only, 1's east side toward 2
        rows = [room("1", 1, 1, 12.0, [("down", ["2"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], [])])]
        (states, self.rep), self.info = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        self.assertEqual(len(states), 1)
        self.st = states[0]
        self.h, self.ex, self.ny = solved_land(self.st, self.info)
        self.new, self.bits, self.r = massifs.lay_step(self.st, self.h)

    def test_a_cut_face_on_the_side(self):
        self.assertGreater(self.r["edges"], 8)
        self.assertGreaterEqual(self.st.sides[0]["covered"], 0.9)
        east = (self.bits & 1) > 0
        x = self.ex[east]
        self.assertTrue(np.all(np.abs(x - 1.5) < 0.25), "the cut stays by the side")
        cross = x + ((self.bits[east] >> 2) & 7) / 64.0      # where along the edge the line crosses (cuts.bin bits 2-4)
        self.assertGreater(len(np.unique(np.round(cross, 4))), 2, "the line wanders off the cell line")

    def test_the_top_and_the_foot(self):
        east = (self.bits & 1) > 0
        js, is_ = np.nonzero(east)
        drops = self.new[js, is_] - self.new[js, is_ + 1]
        self.assertGreater(float(np.median(drops)), 8.0, "the land jumps the rise in one point")
        self.assertTrue(np.all(drops >= massifs.STEP_TAIL), "the face's tails taper, never step back")
        self.assertAlmostEqual(float(np.median(self.new[js, is_])), 12.0, delta=0.2)
        self.assertAlmostEqual(float(np.median(self.new[js, is_ + 1])), 3.0, delta=0.2)

    def test_stand_areas_keep_the_solved_land(self):
        stand = self.st.owner != ""
        self.assertTrue(np.allclose(self.new[stand], self.h[stand]))


class PassingWalk(unittest.TestCase):
    def test_another_pairs_walk_through_the_rooms_rect_stays_as_solved(self):
        """14679 N (bake0101b): the walk between a crevice's two floors runs over a corner of the ledge's own cell; the step's plateau may
        not fill it, as it does the walks of the ledge itself."""
        rows = [room("1", 1, 1, 12.0, [("down", ["2"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], [])]), room("3", 1, 0, 3.0, [("north", ["2"], [])])]
        (states, _rep), info = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        st = states[0]
        h, ex, ny = solved_land(st, info)
        alone, _bits, _r = massifs.lay_step(st, h)
        j0, _j1, i0, _i1 = st.win
        for rid in info:
            rs, cs = np.nonzero(st.owner == rid)
            st.cores[rid] = (int(cs.min()) + i0, int(cs.max()) + 1 + i0, int(rs.min()) + j0, int(rs.max()) + 1 + j0)
        walk = massifs.passing_walks(st, "1")
        new, bits, r = massifs.lay_step(st, h)
        upper = walk & (ex <= 1.5) & (ny >= 0.5)
        self.assertTrue(upper.any())
        self.assertGreater(float((alone - h)[upper].max()), 1.0)
        self.assertLess(float((new - h)[upper].max()), 0.01, "no plateau over the walk")
        self.assertGreater(r["edges"], 8, "the face is still cut beside it")


class WalkedBeside(unittest.TestCase):
    """A step whose upper and lower room are both walked to a room north of them."""

    def laid(self, rise, slope=0.0):
        rows = [room("1", 1, 1, 3.0 + rise, [("down", ["2"], []), ("north", ["3"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], []), ("north", ["4"], [])]),
                room("3", 1, 2, 3.0 + rise, [("south", ["1"], [])]), room("4", 2, 2, 3.0, [("south", ["2"], [])])]
        (states, _), info = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        st = states[0]
        st.planes["1"] = (st.planes["1"][0], slope, 0.0)
        h, ex, ny = solved_land(st, info)
        st.keep = (np.abs(ny - 1.5) < 0.3) & ((np.abs(ex - 1.0) < 0.1) | (np.abs(ex - 2.0) < 0.1))
        new, _bits, _r = massifs.lay_step(st, h)
        return st, h, new, ex, ny

    def jumps(self, rise):
        st, _h, new, _ex, ny = self.laid(rise)
        rows = (ny[:, 0] > 0.5) & (ny[:, 0] < 1.5)
        return np.abs(np.diff(new[rows], axis=1)).max(axis=1), st.sides[0]["covered"]

    def test_a_face_taller_than_a_ladder_climbs_runs_whole_to_the_walked_sides(self):
        for rise in (way_shape.ladder_most() + 1.0, way_shape.ladder_most() * 3.0):
            jumps, covered = self.jumps(rise)
            self.assertEqual(covered, 1.0)
            self.assertGreater(float(jumps.min()), rise * 0.9, "one clean face along the whole side")

    def test_a_lower_face_leaves_the_walked_sides_as_solved(self):
        st, h, new, ex, ny = self.laid(way_shape.ladder_most() - 1.0)
        bands = massifs.walked_bands(st, ex, ny, massifs.STEP_WALKED_KEEP)
        self.assertTrue(np.allclose(new[bands], h[bands]))

    def test_rooms_far_apart_whose_planes_meet_in_a_lower_face_leave_the_walked_sides_as_solved(self):
        st, h, new, ex, ny = self.laid(way_shape.ladder_most() + 1.0, slope=-0.3)
        bands = massifs.walked_bands(st, ex, ny, massifs.STEP_WALKED_KEEP)
        self.assertTrue(np.allclose(new[bands], h[bands]))

    def test_the_walk_over_a_walked_side_stays_as_solved_beside_a_tall_face(self):
        st, h, new, ex, ny = self.laid(way_shape.ladder_most() * 3.0)
        walk = st.keep & massifs.walked_bands(st, ex, ny, massifs.STEP_WALKED_KEEP)
        self.assertTrue(walk.any())
        self.assertTrue(np.allclose(new[walk], h[walk]))


class NoCut(unittest.TestCase):
    def test_a_walked_side_is_not_cut(self):
        rows = [room("1", 1, 1, 12.0, [("down", ["2"], []), ("east", ["2"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], [])])]
        (states, rep), _ = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        self.assertEqual(states, [])
        self.assertEqual(rep.get("side walked"), 1)

    def test_a_climb_is_no_walk(self):
        rows = [room("1", 1, 1, 12.0, [("down", ["2"], []), ("east", ["2"], ["CLIMB"])]), room("2", 2, 1, 3.0, [("up", ["1"], [])])]
        (states, _), _ = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        self.assertEqual(len(states), 1)

    def test_water_is_not_cut(self):
        rows = [room("1", 1, 1, 12.0, [("down", ["2"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], [])])]
        (states, rep), _ = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}},
                                    {"1": "natural", "2": "water"})
        self.assertEqual(states, [])

    def test_held_floors_without_a_rise(self):
        rows = [room("1", 1, 1, 3.5, [("down", ["2"], [])]), room("2", 2, 1, 3.0, [("up", ["1"], [])])]
        (states, rep), _ = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": "e"}})
        self.assertEqual(states, [])


class CornerPair(unittest.TestCase):
    def test_the_upper_rooms_two_sides(self):
        # 1 (1, 2, floor 11) and 2 (2, 1, floor 2) touch at 1's south-east corner; 3 (2, 2) east of 1, 4 (1, 1) south of 1, both low
        rows = [room("1", 1, 2, 11.0, [("down", ["2"], [])]), room("2", 2, 1, 2.0, [("up", ["1"], [])]), room("3", 2, 2, 2.5),
                room("4", 1, 1, 2.5)]
        (states, _), info = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": None}})
        self.assertEqual(len(states), 1)
        st = states[0]
        self.assertEqual(sorted(sd["letter"] for sd in st.sides), ["e", "s"])
        h, _, _ = solved_land(st, info)
        new, bits, r = massifs.lay_step(st, h)
        self.assertGreater(int(((bits & 1) > 0).sum()), 4, "the east side cut")
        self.assertGreater(int(((bits & 2) > 0).sum()), 4, "the south side cut")


    def test_walked_upper_sides_cut_the_lower_rooms_side(self):
        # 7040 over 7038 (2026-10-21): 1 (2, 2, floor 9) touches 2 (1, 1, floor 3) at its south-west corner, both of 1's sides
        # toward 2 walked (to 3 south of it, to 4 west of it); 4 stands over 2 (floor 8.5), not walked to it: 4's south side is cut
        rows = [room("1", 2, 2, 9.0, [("down", ["2"], []), ("south", ["3"], []), ("west", ["4"], [])]),
                room("2", 1, 1, 3.0, [("up", ["1"], []), ("east", ["3"], [])]), room("3", 2, 1, 3.5, [("north", ["1"], []), ("west", ["2"], [])]),
                room("4", 1, 2, 8.5, [("east", ["1"], [])])]
        (states, rep), info = prepared(rows, {("1", "2"): {"hi": "1", "lo": "2", "step": 5.0, "letter": None}})
        self.assertEqual(len(states), 1)
        st = states[0]
        self.assertEqual([(sd["upper"], sd["letter"]) for sd in st.sides], [("4", "s")])
        h, _, _ = solved_land(st, info)
        new, bits, r = massifs.lay_step(st, h)
        self.assertGreater(int(((bits & 2) > 0).sum()), 3, "4's south side cut")


class Table(unittest.TestCase):
    def test_neighbour_steps(self):
        from bake.planes import planes_faces as pf
        self.assertEqual(pf.step_of("", "", neighbour=True), 5.0)
        self.assertEqual(pf.step_of("a sheer cliff", "", neighbour=True), 8.0)
        self.assertEqual(pf.step_of("rocks lie here", "", neighbour=True), 6.0)
        self.assertEqual(pf.step_of("a gentle slope", "", neighbour=True), 3.0)
        self.assertEqual(pf.step_of("", ""), 2.0, "farther pairs keep the old table")


if __name__ == "__main__":
    unittest.main()
