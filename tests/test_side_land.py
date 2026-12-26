"""bake/side_pieces/side_land.py (borders design P1.8): every walked way across a side meets the walk rule, on synthetic land; rules any correct map satisfies.

    python3 -m unittest tests.test_side_land
"""
# reads: world
import hashlib
import itertools
import json
import math
import os
import unittest
import zlib
from collections import Counter
from typing import ClassVar
from unittest import mock

import numpy as np

from bake.side_pieces import side_land as sl

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def grid(fn, west=-2, north=2, wide=5, deep=5, per=8):
    """height_fine over fn(east_units, north_units) on the grid's points, as Fine reads it."""
    xs = (west - 0.5) * 16 + (np.arange(wide * per) + 0.5) * (16.0 / per)
    ys = (north + 0.5) * 16 - (np.arange(deep * per) + 0.5) * (16.0 / per)
    X, Y = np.meshgrid(xs, ys)
    return fn(X, Y).astype(np.float32), X, Y


def fine(fn, sheet=None, held=None, wet=None):
    f, X, Y = grid(fn)
    sh = None if sheet is None else sheet(X, Y, f).astype(np.float32)
    we = None
    if sh is not None:
        we = np.isfinite(sh) & (sh > f)
    if wet is not None:
        we = wet(X, Y)
    return sl.Fine(f, -2, 2, sheet=sh, held=None if held is None else held(X, Y), wet=we), X, Y


def way(water_end=0, made=False, climb="steps", built=None):
    """The way from room (0, 0) east to room (1, 0): its side at east 8; its rooms' words name a climb (`climb`), built work when made."""
    return {"key": "a:east|b:west", "a": "a", "b": "b", "cx": 8.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "water": bool(water_end), "water_end": water_end,
            "made": made, "climb": climb, "built": made if built is None else built}


def walkable(land, w):
    return not sl.steep(sl.profile(land, w, sl.HALF_LEN)[1])


class Profiles(unittest.TestCase):
    def test_a_crest_is_cut_through_and_the_ends_kept(self):
        h = np.array([5, 5, 5, 5, 6.5, 8, 6.5, 5, 5, 5, 5], float)
        p = sl.graded(h)
        self.assertLessEqual(np.abs(np.diff(p)).max(), sl.GRADE + 1e-9)
        self.assertEqual((p[0], p[-1]), (h[0], h[-1]))
        self.assertLess(p[5], 8)

    def test_fixed_samples_stay(self):
        h = np.array([8, 7.9, 7.8, 7.7, 7.5, 6, 6, 6, 6], float)
        fixed = np.array([0, 0, 0, 0, 0, 1, 1, 1, 1], bool)
        p = sl.graded(h, fixed=fixed)
        self.assertTrue(np.array_equal(p[fixed], h[fixed]))
        self.assertLessEqual(np.abs(np.diff(p)).max(), sl.GRADE + 1e-9)

    def test_no_profile_when_the_ends_are_too_far_apart(self):
        self.assertIsNone(sl.graded(np.array([0, 0, 0, 20], float)))

    def test_steps_down_a_high_bank(self):
        h = np.concatenate([np.full(10, 6.0), np.linspace(6.0, 0.5, 4), np.full(4, 0.0)])
        for made in (True, False):
            p = sl.stepped(h, 14, made, seed=7)
            self.assertIsNotNone(p)
            flight = np.diff(p[:14])
            self.assertLessEqual(np.abs(flight).max(), sl.GRADE + 1e-9)
            self.assertTrue((flight <= 1e-9).all())                     # always down toward the water
            self.assertAlmostEqual(p[13], 0.0 + sl.DRY)                   # the landing just over the water's edge

    def test_wild_steps_are_uneven_and_made_steps_even(self):
        h = np.concatenate([np.full(20, 6.0), np.full(4, 0.0)])
        even = np.diff(sl.stepped(h, 20, True, seed=3)[:20])
        rough = np.diff(sl.stepped(h, 20, False, seed=3)[:20])
        self.assertLess(np.ptp(even[even < 0]), 1e-6)
        self.assertGreater(np.ptp(rough[rough < 0]), 1e-3)

    def test_no_steps_on_a_bank_too_short(self):
        self.assertIsNone(sl.stepped(np.array([9.0, 9, 5, 0, 0]), 3, True, seed=1))


class Cores(unittest.TestCase):
    def test_a_notch_never_lets_a_floors_core_go(self):
        # 98046 Grassy Meadow (2026-12-03): a notch cut 1.9 into the core's east column, a ground seam; the core is where the floor stands
        rooms = {"1": {"core": [2, 5, 1, 3]}, "2": {"floor": 3.0}, "3": {"core": [0, 0, 0, 0]}}
        mask = sl.cores_mask((6, 8), rooms)
        self.assertTrue(mask[1:3, 2:5].all())
        self.assertEqual(int(mask.sum()), 6, "only the cores, a room with none adds nothing")


class Ways(unittest.TestCase):
    def test_a_levee_across_a_ford_is_cut_and_nothing_else_moves(self):
        levee = lambda X, Y: 5.0 + np.maximum(0.0, 6.0 - 2.0 * np.abs(X - 8.0))
        land, X, Y = fine(levee)
        before = land.fine.copy()
        w = way()
        self.assertFalse(walkable(land, w))
        outcome, moved = sl.grade_way(land, w)
        self.assertIn(outcome, ("graded", "lengthened"))
        self.assertTrue(walkable(land, w))
        far = np.abs(Y) > sl.HALF_W + sl.SHOULDER + 2.0
        self.assertTrue(np.array_equal(land.fine[far], before[far]))   # the levee stands beside the way

    def test_held_points_never_move(self):
        land, X, Y = fine(lambda X, Y: 5.0 + np.maximum(0.0, 6.0 - 2.0 * np.abs(X - 8.0)), held=lambda X, Y: np.abs(X) < 4.0)
        before = land.fine.copy()
        sl.grade_way(land, way())
        self.assertTrue(np.array_equal(land.fine[land.held], before[land.held]))

    def test_a_steep_wild_slope_is_spread_along_the_way(self):
        land, X, Y = fine(lambda X, Y: np.where(X < 6, 10.0, np.where(X > 10, 16.0, 10.0 + 1.5 * (X - 6))))
        w = way()
        self.assertFalse(walkable(land, w))
        outcome, _ = sl.grade_way(land, w)
        self.assertIn(outcome, ("graded", "lengthened"))
        self.assertTrue(walkable(land, w))

    def test_a_cliff_is_left_as_it_came(self):
        land, X, Y = fine(lambda X, Y: np.where(X < 8, 0.0, 30.0))
        before = land.fine.copy()
        outcome, moved = sl.grade_way(land, way())
        self.assertTrue(outcome.startswith("steep"))
        self.assertEqual(moved, 0)
        self.assertTrue(np.array_equal(land.fine, before))

    def test_a_gentle_way_is_untouched(self):
        land, X, Y = fine(lambda X, Y: 10.0 + 0.1 * X)
        before = land.fine.copy()
        self.assertEqual(sl.grade_way(land, way()), ("ok", 0))
        self.assertTrue(np.array_equal(land.fine, before))

    def test_a_high_bank_gets_steps_and_stays_dry(self):
        bank = lambda X, Y: np.where(X < 12, 3.8, np.where(X < 13, 3.8 - 4.8 * (X - 12), -1.0))
        sheet = lambda X, Y, f: np.where(X >= 12.8, 0.0, np.nan)
        land, X, Y = fine(bank, sheet=sheet)
        wet_before = land.fine[land.wet].copy()
        w = way(water_end=1)
        self.assertFalse(walkable(land, w))
        outcome, _ = sl.grade_way(land, w, seed=11)
        self.assertEqual(outcome, "steps")
        self.assertTrue(walkable(land, w))
        self.assertTrue(np.array_equal(land.fine[land.wet], wet_before))          # the bed is the water rules'
        dry = ~land.wet & (np.abs(Y) < 4) & (X > 4) & (X < 12.8)
        self.assertGreaterEqual(float(land.fine[dry].min()), 0.0 + sl.DRY - 1e-4)  # no dry point under the water beside it

    def test_a_shore_reads_the_level_and_the_land_grades_down_to_it(self):
        shore = lambda X, Y: np.where(X < 9, 2.6 - 0.1 * (X - 9).clip(None, 0), np.where(X < 10, 2.6 - 3.1 * (X - 9), -0.5))
        land, X, Y = fine(shore, sheet=lambda X, Y, f: np.where(X >= 9.9, 1.1, np.nan))
        w = way(water_end=1)
        self.assertFalse(walkable(land, w))
        outcome, _ = sl.grade_way(land, w, seed=5)
        self.assertIn(outcome, ("graded", "lengthened"))
        self.assertTrue(walkable(land, w))
        dry = ~land.wet & (np.abs(Y) < 3)
        self.assertGreaterEqual(float(land.fine[dry].min()), 1.1 + sl.DRY - 1e-4)

    def test_a_stand_blocking_the_way_is_notched_and_its_middle_kept(self):
        rise = lambda X, Y: np.where(X < 6, 10.0, np.where(X > 10, 16.0, 10.0 + 1.5 * (X - 6)))
        land, X, Y = fine(rise, held=lambda X, Y: np.hypot(X - 16, Y) < 11.0)
        middle = np.hypot(X - 16, Y) < sl.MIDDLE + 0.5
        land.loose = land.held & ~middle
        before = land.fine.copy()
        w = way()
        self.assertTrue(sl._grade(land, w, 0)[0].startswith("steep"))       # the stand alone holds the slope
        self.assertEqual(sl.grade_way(land, w)[0], "notched")
        self.assertTrue(walkable(land, w))
        self.assertTrue(np.array_equal(land.fine[middle], before[middle]))
        n = w["notch"]                                                      # the lip model's place: on the way, facing down, as deep as the cut
        self.assertTrue(n["notch"])
        self.assertAlmostEqual(n["y"], 0.0, places=3)
        self.assertEqual((n["dx"], n["dy"]), (-1.0, 0.0))
        self.assertGreaterEqual(n["depth"], sl.CUT_LEAST)

    def test_a_notch_never_cuts_a_third_rooms_stand(self):
        rise = lambda X, Y: np.where(X < 6, 10.0, np.where(X > 10, 16.0, 10.0 + 1.5 * (X - 6)))
        land, X, Y = fine(rise, held=lambda X, Y: np.hypot(X - 16, Y) < 11.0)
        land.loose = land.held & ~(np.hypot(X - 16, Y) < sl.MIDDLE + 0.5)
        third = (X > 4) & (X < 30)                                          # room c's plate over the stand the way's strip crosses
        rows, cols = np.nonzero(third)
        land.owners = {"c": (int(rows.min()), int(rows.max()) + 1, int(cols.min()), int(cols.max()) + 1)}
        before = land.fine.copy()
        w = way()
        self.assertTrue(sl.grade_way(land, w)[0].startswith("steep"))       # left steep, as a held stand leaves it
        self.assertNotIn("notch", w)
        self.assertTrue(np.array_equal(land.fine[third], before[third]))
        land.owners = {"a": land.owners["c"], "b": land.owners["c"]}        # the way's own rooms' stands: notched as before
        self.assertEqual(sl.grade_way(land, way())[0], "notched")

    def test_no_notch_without_loose_points(self):
        rise = lambda X, Y: np.where(X < 6, 10.0, np.where(X > 10, 16.0, 10.0 + 1.5 * (X - 6)))
        land, X, Y = fine(rise, held=lambda X, Y: np.hypot(X - 16, Y) < 11.0)
        before = land.fine.copy()
        outcome, moved = sl.grade_way(land, way())
        self.assertEqual((outcome[:5], moved), ("steep", 0))
        self.assertTrue(np.array_equal(land.fine, before))

    def test_a_made_way_down_a_high_drop_gets_built_steps_and_a_wild_one_a_slope(self):
        drop = lambda X, Y: np.where(X < 6, 12.0, np.where(X > 10, 7.0, 12.0 - 1.25 * (X - 6)))
        for made, want in ((True, "steps"), (False, ("graded", "lengthened"))):
            land, X, Y = fine(drop)
            w = way(made=made)
            outcome, _ = sl.grade_way(land, w, seed=2)
            self.assertIn(outcome, (want,) if isinstance(want, str) else want)
            self.assertTrue(walkable(land, w))
            self.assertEqual("steps" in w, made)
        land, X, Y = fine(drop)
        w = way(made=True)
        sl.grade_way(land, w, seed=2)
        self.assertEqual((w["steps"]["dx"], w["steps"]["dy"]), (1.0, 0.0))                     # down from the high end
        self.assertEqual(len(w["steps"]["rises"]), len(w["steps"]["treads"]))
        self.assertTrue(all(0.0 < r <= sl.GRADE + 1e-6 for r in w["steps"]["rises"]))

    def test_a_closed_sides_bank_keeps_its_height_beside_the_way(self):
        bank = lambda X, Y: np.where(X < 12, 3.8, np.where(X < 13, 3.8 - 4.8 * (X - 12), -1.0))
        land, X, Y = fine(bank, sheet=lambda X, Y, f: np.where(X >= 12.8, 0.0, np.nan))
        strip = np.abs(X - 9.0) < 0.6                                        # the R6 strip across the way, three units back from the water
        land.bank = np.where(strip, 2.4, np.nan).astype(np.float32)
        w = way(water_end=1)
        self.assertEqual(sl.grade_way(land, w, seed=11)[0], "steps")
        self.assertTrue(walkable(land, w))
        self.assertGreaterEqual(float(land.fine[strip].min()), 2.4 - 1e-6)    # the whole strip keeps its bank, the way's own width too


def crowded_ways(cells=7, seed=116):
    """(land, ways, Fine's masks) of cells*cells rooms on rough land with a river, a dyke between two columns and a pillar's plate over other rooms'
    stands. A way east and a way south leave every room so near its corner that one's strip crosses the other's line; some ways have a twin on their
    line, a few are a hand's walk, a few leave a house."""
    rng, per = np.random.default_rng(seed), sl.PER
    j, i = np.mgrid[0:cells * per, 0:cells * per]
    wet = (i >= 3 * per) & (i < 4 * per)
    dyke = np.maximum(0.0, 10.0 - 5.0 * np.abs(i - 6 * per + 0.5))
    ledges = 3.0 * (np.sin(i / 7.0 + j / 11.0) > 0.6) + 1.5 * (np.sin(i / 5.0 - j / 6.0) > 0.7)
    f = 4.0 + 2.0 * np.sin(i / 9.0) * np.cos(j / 8.0) + ledges + rng.normal(0.0, 0.05, i.shape) + dyke
    held = ~wet & (np.minimum(i % per, j % per) >= 1) & (np.maximum(i % per, j % per) <= 6)
    middle = (np.minimum(i % per, j % per) >= 3) & (np.maximum(i % per, j % per) <= 4)
    owners = {"%d.%d" % at: (at[0] * per, (at[0] + 1) * per, at[1] * per, (at[1] + 1) * per) for at in itertools.product(range(cells), range(cells))}
    owners["pillar"] = (2 * per, 5 * per, 4 * per, 7 * per)
    ways = []
    for row, column, down in itertools.product(range(cells), range(cells), (0, 1)):
        right = 1 - down
        if row + down == cells or column + right == cells or (down and column == 3):
            continue
        aside = 8.0 if down and column == 5 else float(rng.uniform(4.0, 7.0))
        water_end = right * ((column == 2) - (column == 3))
        w = {"a": "%d.%d" % (row, column), "b": "%d.%d" % (row + down, column + right), "ax": float(right), "ay": -float(down),
             "cx": column * sl.CELL + (aside if down else sl.CELL / 2.0), "cy": -row * sl.CELL - (sl.CELL / 2.0 if down else aside),
             "water": bool(water_end), "water_end": water_end, "made": bool(rng.random() < 0.4), "climb": "steps" if rng.random() < 0.6 else "",
             "built": bool(rng.random() < 0.5), **({"grade": 0.6} if rng.random() < 0.2 else {})}
        if (row + 2 * column + down) % 4 == 0 and "grade" not in w:
            w["grades"] = sl.DOOR_GRADES
        ways.append(dict(w, key="%(a)s|%(b)s" % w))
        if rng.random() < 0.2:
            ways.append(dict(w, key="%(a)s|%(b)s|twin" % w))
    return np.where(wet, -1.0, f).astype(np.float32), ways, {
        "sheet": np.where(wet, 0.0, np.nan).astype(np.float32), "wet": wet, "held": held, "loose": held & ~middle, "owners": owners,
        "bank": np.where((i == 3 * per - 1) & (j % 16 < 8), 1.0, np.nan).astype(np.float32)}


class OnlyTheSteep(unittest.TestCase):
    """grade_all() tests all ways at once and grades the steep ones: the land, the outcomes and what a way gets are those of a pass that takes every
    way at its turn. Only a house's way that meets its gentlest grade as it came is not told that grade: nothing is laid at it."""

    def every_way(self, land, ways):
        out = {"by": Counter(), "points": 0, "steep": [], "steps": []}
        graded = set()
        for w in sorted(ways, key=lambda w: w["key"]):
            outcome, moved = sl.grade_way(land, w, zlib.crc32(w["key"].encode("utf-8")))
            out["by"]["%s:%s" % ("water" if w["water"] else "made" if w["made"] else "wild", outcome)] += 1
            out["points"] += moved
            out["steep"] += [w["key"]] * outcome.startswith("steep")
            out["steps"] += [w.pop(name) for name in ("steps", "notch") if name in w]
            graded |= {w["key"]} if outcome != "ok" else set()
            if outcome == "ok" and "grades" in w and w.get("grade") == w["grades"][0]:
                del w["grade"]
        return out, graded

    def test_the_bytes_and_the_outcomes_of_every_way_at_its_turn(self):
        outcomes, woken, spared = Counter(), set(), set()
        for seed in (11, 116):
            fine, ways, masks = crowded_ways(seed=seed)
            plain, land, alone = (sl.Fine(fine.copy(), 0, 0, **{name: mask.copy() for name, mask in masks.items()}) for _ in range(3))
            one_by_one, at_once = [dict(w) for w in ways], [dict(w) for w in ways]
            first = {w["key"] for w in ways if sl.steep(sl.profile(land, w, sl.HALF_LEN)[1], sl.first_limit(w))}
            want, turn = self.every_way(plain, one_by_one)
            self.assertEqual(sl.grade_all(land, at_once), want)
            self.assertEqual(at_once, one_by_one)
            self.assertTrue(land.fine.tobytes() == plain.fine.tobytes())
            for name in ("held", "wet", "loose"):
                self.assertTrue(np.array_equal(getattr(land, name), masks[name]), name)
            self.assertEqual(sl.faults(land, ways), [w["key"] for w in ways if sl.steep(sl.profile(land, w, sl.HALF_LEN)[1])])
            alone.owners = None
            sl.grade_all(alone, [dict(w) for w in ways])
            self.assertFalse(np.array_equal(alone.fine, land.fine), "the pillar's plate keeps its points")
            outcomes, woken, spared = outcomes + want["by"], woken | turn - first, spared | first - turn
        self.assertTrue(woken, "ways made steep by an earlier one")
        self.assertTrue(spared, "ways an earlier one laid")
        for outcome in ("water:steps", "made:steps", "water:notched", "wild:graded", "wild:lengthened", "wild:steep:held", "wild:steep:face", "wild:ok"):
            self.assertIn(outcome, outcomes)

    def test_a_way_in_the_table_is_read_as_alone_and_only_in_its_box(self):
        fine, ways, masks = crowded_ways()
        ways += [dict(w, water=not w["water"]) for w in ways]
        land, table = sl.Fine(fine, 0, 0, **masks), sl.table_of(ways)
        for w, row, top, bottom, left, right in zip(ways, sl.profile(land, table, sl.HALF_LEN)[1], *sl.read_boxes(land, table), strict=True):
            box = np.s_[int(top):int(bottom) + 1, int(left):int(right) + 1]
            only = sl.Fine(np.full_like(fine, 99.0), 0, 0, **masks)
            only.fine[box] = fine[box]
            self.assertEqual(row.tobytes(), sl.profile(only, w, sl.HALF_LEN)[1].tobytes(), w["key"])

    def test_a_notch_lets_go_the_loose_points_of_its_strip_but_a_third_rooms(self):
        fine, ways, masks = crowded_ways()
        land, kept = sl.Fine(fine, 0, 0, **masks), 0
        for w in ways:
            top, bottom, left, right = window = sl.way_window(land, w)
            rows, columns = sl.patch(land, w, sl.LONG_LEN)[:2]
            third = np.zeros(fine.shape, bool)
            for room, (j0, j1, i0, i1) in masks["owners"].items():
                third[j0:j1, i0:i1] |= room not in (w["a"], w["b"])
            want = (masks["loose"] & ~third)[rows, columns]
            kept += int((masks["loose"][rows, columns] & ~want).sum())
            self.assertTrue(np.array_equal(sl.own_loose(land, w, window)[rows - top, columns - left], want), w["key"])
        self.assertGreater(kept, 0)

    def test_a_way_made_steep_by_an_earlier_one_is_graded_and_an_earlier_one_stays(self):
        land, X, Y = fine(lambda X, Y: 5.0 + np.maximum(0.0, 10.0 - 2.0 * np.abs(X - 8.0)))
        along = dict(way(), ax=0.0, ay=1.0)
        ways = [dict(along, key="1 along"), dict(way(), key="2 across"), dict(along, key="3 along")]
        self.assertEqual(sl.faults(land, ways), ["2 across"])
        with mock.patch.object(sl, "grade_way", wraps=sl.grade_way) as grade:
            rep = sl.grade_all(land, ways)
        self.assertEqual([call.args[1]["key"] for call in grade.call_args_list], ["2 across", "3 along"])
        self.assertEqual(rep["by"]["wild:ok"], 1)

    def test_a_way_is_graded_at_its_turn_if_a_point_an_earlier_one_moved_made_it_steep(self):
        cliff = dict(way(), key="1", cx=-16.0)
        point = [0, 0]

        def moves_one_point(land, w):
            if w["key"] == "2":
                return "steep:far", 0, None
            land.fine[tuple(point)] = 9.0
            return "graded", 1, (point[0], point[0], point[1], point[1])
        for later in (dict(way(), key="2", cx=20.6, cy=-9.7), dict(way(), key="2", cx=21.7, cy=-8.6, ax=0.0, ay=-1.0)):
            woken = []
            top, bottom, left, right = (int(edge[0]) for edge in sl.read_boxes(fine(lambda X, Y: 0.0 * X)[0], sl.table_of([later])))
            for point[:] in itertools.product(range(top - 1, bottom + 2), range(left - 1, right + 2)):
                land = fine(lambda X, Y: np.where(X < -16.0, 9.0, 0.0))[0]
                with mock.patch.object(sl, "grade_patch", moves_one_point):
                    taken = sl.grade_all(land, [cliff, later])["steep"]
                self.assertEqual(taken, ["2"] if "2" in sl.faults(land, [cliff, later]) else [], point)
                woken += [tuple(point)] * len(taken)
            self.assertEqual([edge(at[axis] for at in woken) for axis in (0, 1) for edge in (min, max)], [top, bottom, left, right], "every edge of its box counts")


class Flights(unittest.TestCase):
    def test_no_flight_without_words_for_it(self):
        bank = lambda X, Y: np.where(X < 12, 3.8, np.where(X < 13, 3.8 - 4.8 * (X - 12), -1.0))
        drop = lambda X, Y: np.where(X < 6, 12.0, np.where(X > 10, 7.0, 12.0 - 1.25 * (X - 6)))
        for shape, w in ((bank, way(water_end=1, climb="")), (drop, way(made=True, climb=""))):
            land, X, Y = fine(shape, sheet=(lambda X, Y, f: np.where(X >= 12.8, 0.0, np.nan)) if w["water"] else None)
            outcome, _ = sl.grade_way(land, w, seed=11)
            self.assertNotEqual(outcome, "steps")
            self.assertNotIn("steps", w)                                   # River 8196: no treads the words do not give a reason for

    def test_a_flight_keeps_its_words_and_is_dressed_only_for_built_work(self):
        drop = lambda X, Y: np.where(X < 6, 12.0, np.where(X > 10, 7.0, 12.0 - 1.25 * (X - 6)))
        for built in (True, False):
            land, X, Y = fine(drop)
            w = way(made=True, climb="climb", built=built)
            sl.grade_way(land, w, seed=2)
            self.assertEqual((w["steps"]["words"], w["steps"]["made"]), ("climb", built))

    def test_a_high_bank_is_opened_wide_and_its_treads_recorded(self):
        bank = lambda X, Y: np.where(X < 12, 3.8, np.where(X < 13, 3.8 - 4.8 * (X - 12), -1.0))
        land, X, Y = fine(bank, sheet=lambda X, Y, f: np.where(X >= 12.8, 0.0, np.nan))
        before = land.fine.copy()
        w = way(water_end=1)
        self.assertEqual(sl.grade_way(land, w, seed=11)[0], "steps")
        moved = np.abs(land.fine - before) > 0.05
        self.assertGreaterEqual(float(np.abs(Y[moved]).max()), sl.HALF_W + sl.SHOULDER)     # wider than a plain way: the walls flare back
        f = w["steps"]
        self.assertGreater(len(f["treads"]), 2)
        self.assertEqual((f["dx"], f["dy"]), (1.0, 0.0))                                     # down toward the water
        self.assertTrue(all(b > a for a, b in zip(f["treads"], f["treads"][1:])))

    def test_the_treads_are_low_stones_on_the_land(self):
        from bake.side_pieces import side_bodies as sb
        from bake.side_pieces import side_pieces as sp
        g = sp.Ground(np.full((40, 40), 5.0, np.float32), -2, 2, 5, 5)
        flight = {"key": "a:east|b:west", "x": 4.0, "y": 0.0, "dx": 1.0, "dy": 0.0, "treads": [1.0, 2.5, 4.0], "width": 3.4, "rises": [0.2, 0.3, 0.45]}
        for made in (True, False):
            pieces, geos, counts = {}, {}, __import__("collections").Counter()
            sb.lay_steps(sp, [dict(flight, made=made)], g, counts, pieces, geos, counts, counts)
            ps = pieces["steps:a:east|b:west"]
            self.assertTrue(ps)
            self.assertTrue(all(p.h <= sb.STEP_TOP and abs(p.z - 5.0) < 0.5 for p in ps))
            if made:                                                     # each tread's modules as high as its rise, never over STEP_TOP, about a run deep
                self.assertEqual([sorted({round(p.h, 2) for p in ps if p.u == u}) for u in flight["treads"]], [[0.2], [0.3], [sb.STEP_TOP]])
                self.assertTrue(all(2 * p.wr * sb.STEP_DEPTH <= 0.6 for p in ps))
            for u in flight["treads"]:                                   # broad enough to read: each tread's stones span most of the flight
                row = [p for p in ps if abs(p.u - u) < 0.3]
                self.assertGreater(sum(2 * p.wr for p in row), 0.6 * flight["width"])


    def test_a_made_flight_on_a_slope_is_a_tread_every_riser_on_the_surface(self):
        from bake.side_pieces import side_bodies as sb
        from bake.side_pieces import side_pieces as sp
        ramp = np.fromfunction(lambda j, i: 10.0 - 0.95 * ((i + 0.5) * 2.0 - 8.0), (40, 40)).astype(np.float32)   # 0.95 down a unit along x, as at 14977
        g = sp.Ground(ramp, 0, 4, 9, 9)
        treads = [0.75 + 0.5 * k for k in range(8)]
        flight = {"key": "a:east|b:west", "x": 1.0, "y": 0.0, "dx": 1.0, "dy": 0.0, "treads": treads, "width": 3.4, "rises": [0.476] * 8, "made": True}
        pieces, geos, counts = {}, {}, __import__("collections").Counter()
        sb.lay_steps(sp, [flight], g, counts, pieces, geos, counts, counts)
        ps = pieces["steps:a:east|b:west"]
        self.assertEqual(sorted({p.u for p in ps}), treads)                                  # a tread at every riser, none skipped
        for p in ps:
            ground = float(g.at(np.array([p.x]), np.array([p.y]))[0])
            self.assertGreater(p.z + p.h, ground + 0.1)                                          # its top over the slope: seen, not sunk
            self.assertLess(p.z, ground)                                                          # its foot in it: no floating slab

    def test_a_notch_lays_no_piece(self):
        from bake.side_pieces import side_bodies as sb
        from bake.side_pieces import side_pieces as sp
        g = sp.Ground(np.full((40, 40), 5.0, np.float32), -2, 2, 5, 5)
        pieces, geos, counts = {}, {}, __import__("collections").Counter()
        notch = {"key": "a:east|b:west", "notch": True, "x": 6.0, "y": 0.0, "dx": 1.0, "dy": 0.0, "width": 6.6, "depth": 1.4}
        sb.lay_steps(sp, [notch], g, counts, pieces, geos, counts, counts)
        self.assertEqual(pieces, {})                                        # the cut is the notch (a lip model floated over the way, trial 8)

    def test_no_tread_or_lip_in_a_bridge_way(self):
        from bake.side_pieces import way_clear
        from bake.side_pieces import side_bodies as sb
        from bake.side_pieces import side_pieces as sp
        g = sp.Ground(np.full((40, 40), 5.0, np.float32), -2, 2, 5, 5)
        bridge = {"key": "bridge:9", "cx": 6.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "hw": way_clear.BRIDGE_HALF_W, "hl": way_clear.BRIDGE_HALF_LEN, "h": way_clear.BRIDGE_CLEAR_H,
                  "bridge": True}
        flight = {"key": "a:east|b:west", "x": 4.0, "y": 0.0, "dx": 1.0, "dy": 0.0, "treads": [1.0, 2.5, 4.0], "width": 2.2, "made": True, "rises": [0.3] * 3}
        notch = {"key": "c:east|d:west", "notch": True, "x": 6.0, "y": 0.0, "dx": 1.0, "dy": 0.0, "width": 6.6, "depth": 1.4}
        pieces, geos, counts = {}, {}, __import__("collections").Counter()
        sb.lay_steps(sp, [flight, notch], g, counts, pieces, geos, counts, counts, {(0, 0): [bridge]})
        self.assertEqual(pieces, {})                                                           # T9: nothing over 0.2 in a bridge's way
        self.assertEqual(counts["steps_cleared_for_bridges"], 3 * 2)                          # three treads of two modules


def pads(*rows):
    return {"house_pads": {"list": [{"rooms": rooms, "laid": laid, "centre": centre, "half": [5.0, 5.0]} for rooms, laid, centre in rows]}}


class HouseDoors(unittest.TestCase):
    PLATES: ClassVar[dict] = {"1": {"c": [0, 0], "class": "field"}, "2": {"c": [1, 0], "class": "field"}}

    def edge(self, pair):
        return {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "key": "1:east|2:west", "kind": "opening", "class_pair": pair}

    def ways(self, pair, surface, plates=None, sides=None):
        return sl.walked_ways([self.edge(pair)], sides or {}, plates or self.PLATES, pads=sl.pads_of(surface))

    def test_a_way_out_of_a_house_on_its_pad_is_walked_whatever_its_street_or_secret(self):
        house = pads((["1"], True, [0, 0]))
        city = dict(self.PLATES, **{"2": {"c": [1, 0], "class": "city"}})
        secret = {"1:east|2:west": {"secret": True, "entrance": {"at": [16.0, 8.0], "state": "secret"}}}
        for pair, plates, sides in (("indoors>land/level", None, None), ("indoors>city/level", city, None), ("indoors>land/level", None, secret)):
            self.assertEqual(len(self.ways(pair, house, plates, sides)[0]), 1, (pair, bool(sides)))
            self.assertEqual(self.ways(pair, pads((["1"], False, [0, 0])), plates, sides)[0], [], "no pad on the land")
        self.assertEqual(self.ways("indoors>indoors/level", house)[0], [], "the far room has no land")
        self.assertEqual(self.ways("indoors>indoors/level", pads((["1", "2"], True, [0, 0])))[0], [], "both rooms are one house's")
        self.assertEqual(len(self.ways("indoors>indoors/level", pads((["1"], True, [0, 0]), (["2"], True, [1, 0])))[0]), 1, "from house to house")

    def test_the_ground_before_a_door_is_walked_and_the_pad_stays_level(self):
        for out, slope in ((-3.0, 0.85), (-1.5, 0.4), (2.3, 0.55), (2.6, 0.55)):
            with self.subTest(out=out):
                f = grid(lambda X, Y, rim=4.0 + out: np.where((np.abs(X) <= 5.0) & (np.abs(Y) <= 5.0), 4.0, rim))[0]
                mask = sl.pads_mask(f.shape, {"west": -2, "north": 2}, pads((["1"], True, [0, 0])))
                self.assertEqual(int(mask.sum()), int((f == 4.0).sum()))
                (w,), _ = self.ways("indoors>land/level", pads((["1"], True, [0, 0])))
                land = sl.Fine(f, -2, 2, held=mask)
                outcome, _ = sl.grade_way(land, w)
                self.assertIn(outcome, ("graded", "lengthened"))
                self.assertEqual(w["grade"], slope)
                self.assertFalse(sl.steep(sl.profile(land, w, sl.HALF_LEN)[1], slope * sl.STEP))
                self.assertTrue((land.fine[mask] == 4.0).all())


class Walked(unittest.TestCase):
    def plates(self, **classes):
        out = {"1": {"c": [0, 0], "class": "field"}, "2": {"c": [1, 0], "class": "field"}}
        for rid, cls in classes.items():
            out[rid.lstrip("r")]["class"] = cls
        return out

    def edge(self, pair="land>land/level", kind="open", key="1:east|2:west"):
        return {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "key": key, "kind": kind, "class_pair": pair}

    def test_a_walk_between_two_land_rooms_is_a_way(self):
        ways, exempt = sl.walked_ways([self.edge()], {}, self.plates(), {"1": ("Trail", "FIELD"), "2": ("Meadow", "FIELD")})
        self.assertEqual(len(ways), 1)
        self.assertEqual((ways[0]["cx"], ways[0]["cy"], ways[0]["ax"]), (8.0, 0.0, 1.0))
        self.assertTrue(ways[0]["made"])

    def test_the_words_give_a_way_its_climb_or_close_it(self):
        river = ("River", "WATER", "Sheer walls of stone block any attempt to get out of the river, forcing you to follow the water.")
        e = self.edge("land>water/water")
        ways, exempt = sl.walked_ways([e], {}, self.plates(), {"1": ("Bank", "FIELD", ""), "2": river})
        self.assertEqual((ways, dict(exempt)), ([], {"blocked by words": 1}))
        ways, _ = sl.walked_ways([self.edge()], {}, self.plates(), {"1": ("Hillside", "HILLS", "Rough steps climb the slope."), "2": ("Top", "HILLS", "")})
        self.assertEqual((ways[0]["climb"], ways[0]["built"]), ("steps", True))
        ways, _ = sl.walked_ways([self.edge()], {}, self.plates(), {"1": ("Meadow", "FIELD", "Grass."), "2": ("Field", "FIELD", "")})
        self.assertEqual((ways[0]["climb"], ways[0]["built"]), ("", False))

    def test_every_baked_flight_has_its_words(self):
        path = os.path.join(ROOT, "data", "world", "side_land.json")
        if not os.path.exists(path):
            manifest_path = os.path.join(ROOT, "data", "world", "manifest.json")
            if os.path.exists(manifest_path):
                from tools import preflight
                with open(manifest_path, encoding="utf-8") as handle:
                    record = json.load(handle)
                key = record.get("key")
                want = ((record.get("outputs") or {}).get("side_land.json") or {}).get("sha256")
                kept = os.path.join(preflight.sides_store(), key, "side_land.json") if key else ""
                if kept and os.path.exists(kept) and want:
                    with open(kept, "rb") as handle:
                        if hashlib.sha256(handle.read()).hexdigest() == want:
                            path = kept
        if not os.path.exists(path):
            self.skipTest("no side_land.json in data/world or preflight-sides")
        with open(path, encoding="utf-8") as handle:
            flights = [f for f in json.load(handle).get("flights") or [] if not f.get("notch")]
        self.assertEqual([f["key"] for f in flights if not f.get("words")], [])

    def test_exempt_ways(self):
        cases = [(self.edge("water>water/water"), self.plates(), "swum"), (self.edge("city>land/level"), self.plates(), "city"),
                 (self.edge("land>indoors/into-space"), self.plates(), "plate"),
                 (self.edge(), dict(self.plates(), **{"2": {"c": [1, 0], "class": "field", "kind": "bridge"}}), "bridge")]
        for e, plates, reason in cases:
            ways, exempt = sl.walked_ways([e], {}, plates)
            self.assertEqual((len(ways), dict(exempt)), (0, {reason: 1}), reason)

    def test_a_secret_is_closed_until_found(self):
        sides = {"1:east|2:west": {"secret": True, "entrance": {"at": [16.0, 8.0], "state": "secret"}}}
        ways, exempt = sl.walked_ways([self.edge(kind="opening")], sides, self.plates())
        self.assertEqual((len(ways), dict(exempt)), (0, {"closed until found": 1}))

    def test_closed_and_vertical_sides_are_no_ways(self):
        for kind in ("closed", "void", "vertical"):
            self.assertEqual(sl.walked_ways([self.edge(kind=kind)], {}, self.plates()), ([], {}))


if __name__ == "__main__":
    unittest.main()
