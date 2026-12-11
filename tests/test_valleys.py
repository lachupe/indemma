"""bake/land/valleys.py and water_model.join_level() (FIX.372): the rules, on made-up grids, no bake.

- a river where no room is lies in a gentle valley: the land beside its water is never left more than valleys.SLOPE a unit over it inside
  the reach, never raised, and the cut fades out at the reach (no wall where it stops);
- the bank rule's raise beside a hand course falls back at valleys.SLOPE (banks.settle(gentle=...)), not at 45 degrees;
- an open course end narrows to TAPER_LEAST of its width; an end held by a room or fed by water beyond keeps its width;
- an open end runs on into the far river beside it (bake/land/course_joins.py);
- reaches side by side at one level are joined by a step of no drop (one sheet), each keeping its own look.

    python3 -m unittest tests.test_valleys"""
import math
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.water import water_model
from bake.water import banks
from bake.land import valleys  # noqa: E402
from bake.water import water_verdict as V  # noqa: E402
from bake.shared.grid import UNIT  # noqa: E402


def channel(rows=40, columns=80, wide=6, land=2.5, level=0.0):
    """A straight course down the middle columns at `level`, in land `land` over it: (land float32, labels int32, sheet float32)."""
    h = np.full((rows, columns), land, np.float32)
    final = np.zeros((rows, columns), np.int32)
    c0 = columns // 2 - wide // 2
    final[:, c0:c0 + wide] = 1
    h[final > 0] = level - 0.5
    sheet = np.where(final > 0, np.float32(level), np.nan).astype(np.float32)
    return h, final, sheet, c0


class GentleBank(unittest.TestCase):
    def test_never_raised_and_within_the_slope(self):
        d = np.linspace(0.0, 80.0, 81)
        land = np.full_like(d, 2.5)            # (low banks: within CUT_MOST of the slope everywhere)
        out = valleys.gentle(land, 0.0, d)
        self.assertTrue(np.all(out <= land + 1e-9), "the gentle bank never raises the land")
        inside = d <= valleys.REACH
        self.assertTrue(np.all(out[inside] <= valleys.NEAR_RISE + valleys.SLOPE * d[inside] + 1e-9), "inside the reach the land keeps the slope")
        self.assertTrue(np.all(out[d > valleys.LIMIT] == land[d > valleys.LIMIT]), "past the limit the land is its own")
        low = np.full_like(d, 0.01)
        self.assertTrue(np.array_equal(valleys.gentle(low, 0.0, d), low), "land under the bank is left as it is")

    def test_a_cliff_keeps_its_shape(self):
        d = np.linspace(0.0, 60.0, 61)
        out = valleys.gentle(np.full_like(d, 40.0), 0.0, d)
        self.assertTrue(np.all(out >= 40.0 - valleys.CUT_MOST - 1e-9), "the gentle bank lets the land down by CUT_MOST at the most")

    def test_no_wall_where_the_cut_stops(self):
        d = np.arange(0.0, valleys.LIMIT, UNIT)
        out = valleys.gentle(np.full_like(d, valleys.CUT_MOST + 2.0), 0.0, d)
        steps = np.diff(out) / UNIT
        self.assertLessEqual(float(steps.max()), 1.0 + 1e-9, "the cut meets the land: no step steeper than 45 degrees, got %.2f a unit" % steps.max())

    def test_cut_leaves_a_valley_beside_a_course(self):
        h, final, sheet, c0 = channel()
        held = np.zeros(h.shape, bool)
        held[:, :4] = True
        kept = h[:, :4].copy()
        n = valleys.cut(h, final, sheet, held, [1], [[c0, 0, c0 + 5, h.shape[0] - 1]])
        self.assertGreater(n, 0)
        self.assertTrue(np.array_equal(h[:, :4], kept), "a held point is never cut")
        row = h[20].astype(np.float64)
        for j in range(c0 - 1, 4, -1):
            d = (c0 - j) * UNIT
            if d <= valleys.REACH:
                self.assertLessEqual(row[j], valleys.NEAR_RISE + valleys.SLOPE * d + 0.01, "point %d stands over the gentle bank" % j)
        self.assertTrue(np.all(np.diff(row[4:c0]) <= 1e-3), "the bank falls toward the water, never a pit")

    def test_the_raise_beside_a_course_falls_gently(self):
        def raised(gentle):
            h, final, sheet, _c0 = channel(land=-2.0)
            banks.settle(h, final, sheet, np.zeros(h.shape, bool), gentle=gentle)
            return h[20].astype(np.float64)
        steep, soft = raised(()), raised([1])
        self.assertGreaterEqual(float(soft.sum()), float(steep.sum()), "the gentle raise reaches farther out")
        outside = soft[:20]
        falls = -np.diff(outside[::-1]) / UNIT
        self.assertLessEqual(float(np.nanmax(falls)), valleys.SLOPE + 0.07, "a course's raise falls at the gentle slope")


class AwayFromRooms(unittest.TestCase):
    def test_the_land_near_a_room_is_the_rooms(self):
        box = {"west": 0, "north": 20}
        keep = valleys.near_rooms((160, 160), box, {(10, 10)})
        cell = lambda x, y: keep[(box["north"] - y) * 8 + 3, (x - box["west"]) * 8 + 3]
        self.assertTrue(cell(10, 10) and cell(10 + valleys.ROOM_KEEP, 10) and cell(10, 10 - valleys.ROOM_KEEP))
        self.assertFalse(cell(10 + valleys.ROOM_KEEP + 1, 10) or cell(10, 10 + valleys.ROOM_KEEP + 1))


    def test_a_room_of_a_space_beside_a_course_is_kept(self):
        """A space's room has no plate in the surface (RV.5 between 8555 and 8556): the bank sees it by the bake's own room cells."""
        from types import SimpleNamespace
        plated = {"8000": {"cx": 2.0, "cy": 18.0}}
        C = SimpleNamespace(room_cells=[(10, 10), (2, 18)], rooms=plated)
        self.assertIn((10, 10), valleys.room_cells_of(C), "the space's room, which has no plate, is seen")
        h, final, sheet, c0 = channel(rows=160, columns=160, wide=4)
        box = {"west": 0, "north": 20}
        keep = valleys.near_rooms(h.shape, box, valleys.room_cells_of(C))
        before = h.copy()
        valleys.cut(h, final, sheet, keep, [1], [[c0, 0, c0 + 3, h.shape[0] - 1]])
        self.assertTrue(np.array_equal(h[keep], before[keep]), "no land near the space's room is cut")
        self.assertFalse(np.array_equal(h[~keep], before[~keep]), "the bank is gentle away from it")
        old = SimpleNamespace(rooms=plated)
        self.assertEqual(valleys.room_cells_of(old), {(2, 18)}, "an older dump: the plated rooms")


class OpenEnds(unittest.TestCase):
    def test_taper(self):
        path = np.stack([np.linspace(0.0, 40.0, 121), np.zeros(121)], 1)
        share = valleys.taper(path, True, False)
        self.assertAlmostEqual(float(share[0]), valleys.TAPER_LEAST)
        self.assertTrue(np.all(np.diff(share) >= -1e-9), "it widens away from the open end")
        along = np.arange(len(path)) * (40.0 / 120.0) * UNIT
        self.assertTrue(np.all(share[along >= valleys.TAPER_RUN] == 1.0), "past the run the course keeps its width")
        self.assertTrue(np.all(valleys.taper(path, False, False) == 1.0), "an end held by a room or fed keeps its width")

    def test_fed_by_water_beyond(self):
        class Up:
            rows, columns = 200, 200

            def __init__(self, water):
                self.water = water

            def at(self, js, is_):
                return self.water[js, is_]
        path = np.stack([np.linspace(100.0, 160.0, 61), np.full(61, 100.0)], 1)      # runs east from x 100
        dry = np.zeros((200, 200), np.float32)
        dry[96:105, 100:161] = 200 / 255.0        # (its own paint)
        self.assertFalse(valleys.fed(Up(dry), path, 0, 4.0), "its own paint is no water beyond")
        wet = dry.copy()
        wet[60:140, 84:92] = 200 / 255.0         # a far river across the west end, a cell and more out
        self.assertTrue(valleys.fed(Up(wet), path, 0, 4.0))
        self.assertFalse(valleys.fed(Up(wet), path, -1, 4.0), "the east end has nothing beyond")
        share = valleys.course_share({"width": 0.5}, path, 4.0, None, None, Up(wet))
        self.assertEqual(float(share[0]), 1.0)
        self.assertAlmostEqual(float(share[-1]), valleys.TAPER_LEAST)
        self.assertTrue(np.all(valleys.course_share({}, path, 4.0, None, None, Up(dry)) == 1.0), "a course of no width (a gorge's) is not tapered")
        box = {"west": 0, "north": 25}      # (the east end's cell: x = (160 + 0.5) / 8 - 0.5 = 19.6, y = 25.5 - 100.5 / 8 = 12.9)
        beside = valleys.course_share({"width": 0.5}, path, 4.0, None, None, Up(dry), [(20, 13)], box)
        self.assertEqual(float(beside[-1]), 1.0, "an end beside a room of any kind is that room's, not open")
        self.assertAlmostEqual(float(beside[0]), valleys.TAPER_LEAST, msg="the other end, in open land, narrows")


class CourseCurve(unittest.TestCase):
    def test_a_course_is_a_curve_through_its_points(self):
        from bake.inputs.hand_readers import smooth_line
        hand = [(0.0, 0.0), (2.0, 0.0), (2.0, 2.0), (4.0, 2.5), (4.5, 5.0)]       # a router's cell-by-cell zigzag
        curve = np.array(smooth_line(hand))
        for x, y in hand:
            self.assertLess(float(np.min(np.hypot(curve[:, 0] - x, curve[:, 1] - y))), 1e-9, "it passes through (%g, %g)" % (x, y))
        way = np.diff(curve, axis=0)
        turn = np.degrees(np.abs(np.angle(np.exp(1j * np.diff(np.arctan2(way[:, 1], way[:, 0]))))))
        self.assertLess(float(turn.max()), 45.0, "no corner on the curve: its 90 degree turns are spread along it, never taken at once")


class OpenEndsMeetTheirRiver(unittest.TestCase):
    """bake/land/course_joins.py: an open end runs on into the far river beside it; an end a room holds, a join across a room and a river out
    of reach are left as they are."""
    box = {"west": 0, "north": 40}

    def far(self):
        blue = np.zeros((80, 80), np.uint8)       # (2 texels a cell: 40 x 40 cells)
        blue[:, 40:44] = 200                     # a far river running north-south at x 20..21.5
        return blue

    def course(self, **kw):
        return {"id": "RV.T", "points": [(5.0, 20.0), (10.0, 20.0), (17.0, 20.0)], "width": 0.5, **kw}

    def test_an_open_end_runs_on_into_its_river(self):
        from bake.land import course_joins
        c = self.course()
        joins = course_joins.join_ends([c], self.far(), set(), self.box, 2)
        self.assertEqual([(j["id"], j["end"]) for j in joins], [("RV.T", "last")])
        x, y = c["points"][-1]
        self.assertTrue(20.0 <= x <= 22.0 and abs(y - 20.0) <= 0.5, "the end lies in the river: %s" % ((x, y),))
        self.assertEqual(tuple(c["hand_points"][-1]), (x, y))

    def test_ends_it_leaves(self):
        from bake.land import course_joins
        far = self.far()
        held = self.course()
        self.assertEqual(course_joins.join_ends([held], far, {(17, 20)}, self.box, 2), [], "the end is drawn into a room")
        across = self.course()
        self.assertEqual(course_joins.join_ends([across], far, {(19, 20)}, self.box, 2), [], "a room lies on the join")
        short = self.course(points=[(5.0, 20.0), (10.0, 20.0), (14.0, 20.0)])
        self.assertEqual(course_joins.join_ends([short], far, set(), self.box, 2), [], "the river is out of reach")
        gorge = self.course(canyon={"depth": 2.0, "half": 1.0, "wall": 1.0})
        self.assertEqual(course_joins.join_ends([gorge], far, set(), self.box, 2), [], "a canyon keeps its line")
        self.assertEqual(held["points"][-1], (17.0, 20.0))
        beside = self.course()
        self.assertEqual(len(course_joins.join_ends([beside], far, {(17, 21)}, self.box, 2)), 1, "a room a cell beside the end, off the join")


class OneLevelOneWater(unittest.TestCase):
    def test_join_level(self):
        final = np.zeros((8, 12), np.int32)
        final[1:6, 1:5] = 1
        final[1:6, 5:9] = 2
        final[6:8, 1:5] = 3
        doc = {"reaches": [{"id": 1, "level": 0.0}, {"id": 2, "level": 0.0, "sea": True}, {"id": 3, "level": 0.8}], "steps": []}
        self.assertEqual(water_model.join_level(final, doc), 1)
        step = doc["steps"][0]
        self.assertEqual((step["upper"], step["lower"], step["drop"]), (1, 2, 0.0))
        self.assertFalse(water_model.is_fall(step))
        self.assertEqual(step["kind"], water_model.step_kind(0.0))
        self.assertTrue(all(final[q[1], q[0]] == 2 for q in step["foot"]) and all(final[p[1], p[0]] == 1 for p in step["lip"]))
        self.assertFalse(doc["reaches"][0].get("sea"), "each keeps its own look: a course out of the sea's water stays a river")
        self.assertFalse(doc["reaches"][2].get("sea"), "a reach at another level is not joined")
        self.assertEqual(water_model.join_level(final, doc), 0, "a joined pair is joined once")
        model = V.SheetModel(doc)
        self.assertEqual(model.group[1], model.group[2], "one sheet")


if __name__ == "__main__":
    unittest.main()
