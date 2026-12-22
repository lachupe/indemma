"""BAKE.108: a planes tile is read back by a key that no laying is needed for: its own inputs, the surface's land and water in its reach, and what each
earlier tile near it does in that reach (bake/planes/tile_cut.py, bake/planes/planes_keep.py PieceKeep). On the made-up land of
tests/plane_tiles_sample.py, laid by the real planes_faces.write_world(): every edit leaves the files a run from nothing leaves, and wakes the tiles
it reaches and no other.

    python3 -m unittest tests.test_planes_tile_keys
"""
import copy
import json
import os
import sqlite3
import tempfile
import types
import unittest
from unittest import mock

import numpy as np

from bake.planes import planes_faces as pf, planes_faces_stage as pfs, planes_keep, tile_cut
from bake.shared.grid import FINE
from bake.shared.tile_pieces import digest_of
from tests import plane_tiles_sample as sample

R = pf.READ_CELLS
FIRST, EAST, FAR_EAST = (0, 15, 16, 31), (16, 31, 16, 31), (48, 63, 16, 31)
CORNER, BY_THE_LINE = "103", "111"


def within(rid):
    room = sample.rooms()[rid]
    return {c for c in sample.tiles(sample.rooms()) if c[0] - R <= room["x"] <= c[1] + R and c[2] - R <= room["y"] <= c[3] + R}


def point_of(x, y):
    return (sample.BOX["north"] - y) * FINE + 3, (x - sample.BOX["west"]) * FINE + 3


class Runs(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        held = tempfile.TemporaryDirectory()
        cls.addClassCleanup(held.cleanup)
        cls.store = os.path.join(held.name, "base.sqlite")
        cls.base = sample.Bakes(os.path.join(held.name, "base"), cls.store).run(sample.rooms())

    def bakes(self, kept=True):
        made = tempfile.TemporaryDirectory()
        self.addCleanup(made.cleanup)
        store = os.path.join(made.name, "p.sqlite")
        if kept:
            source, copied = sqlite3.connect(self.store), sqlite3.connect(store)
            source.backup(copied)
            source.close()
            copied.close()
        return sample.Bakes(os.path.join(made.name, "runs"), store)

    def same(self, got, want):
        self.assertEqual(sorted(got.files), sorted(want.files))
        self.assertEqual([name for name in sorted(got.files) if got.files[name] != want.files[name]], [])

    def as_cold(self, of, **land):
        got = self.bakes().run(of, **land)
        self.same(got, self.bakes(kept=False).run(of, **land))
        return got

    def test_the_sample_lays_land_and_water_across_tiles(self):
        self.assertEqual(self.base.solved, set(self.base.cells))
        self.assertGreater(len({pfs.colour_of(c, sample.BLOCK, sample.SIZE, 3) for c in self.base.cells}), 3)
        water = json.loads(self.base.files["water.json"])
        self.assertGreater(len(water["reaches"]), 5)
        self.assertTrue(any(step["drop"] >= 3.0 for step in water["steps"]))

    def test_nothing_changed_solves_nothing(self):
        got = self.bakes().run(sample.rooms())
        self.assertEqual((got.dirty, got.solved), (set(), set()))
        self.same(got, self.base)
        self.assertEqual(got.pieces, self.base.pieces)

    def test_a_tile_solved_to_the_same_result_wakes_no_other(self):
        got = self.bakes().run(sample.edited(CORNER, note="another word"))
        self.assertEqual((got.dirty, got.solved), ({FIRST}, {FIRST}))
        self.same(got, self.base)

    def test_a_result_that_moved_outside_the_reach_wakes_no_other(self):
        got = self.as_cold(sample.edited(CORNER, f=17.0))
        self.assertEqual((got.dirty, got.solved), ({FIRST}, {FIRST}))
        self.assertNotEqual(got.files["height_fine.bin"], self.base.files["height_fine.bin"])

    def test_without_the_cut_a_change_elsewhere_wakes_the_neighbours(self):
        with mock.patch.object(tile_cut.Laid, "cut", lambda laid, reach: digest_of(laid.land)):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms())
            got = bakes.run(sample.edited(CORNER, f=17.0))
        self.assertEqual(got.dirty, {FIRST})
        self.assertGreater(len(got.solved), 1)

    def test_a_result_that_moved_in_the_reach_wakes_the_neighbour_and_stops_where_nothing_moves(self):
        got = self.as_cold(sample.edited(CORNER, wide=7.0))
        self.assertEqual(got.dirty, {FIRST})
        self.assertIn(EAST, got.solved)
        self.assertNotIn(FAR_EAST, got.solved)
        key = planes_keep.tile_key(EAST)
        self.assertEqual(got.pieces["tile", key], self.base.pieces["tile", key])

    def test_a_result_that_moved_in_what_a_neighbour_sees_moves_its_result(self):
        got = self.as_cold(sample.edited(CORNER, wide=15.0))
        self.assertEqual(got.dirty, {FIRST})
        key = planes_keep.tile_key(EAST)
        self.assertNotEqual(got.pieces["tile", key], self.base.pieces["tile", key])

    def test_a_key_that_ignores_the_neighbours_leaves_stale_land(self):
        with mock.patch.object(tile_cut.Laid, "cut", lambda laid, reach: "one for all"):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms())
            got = bakes.run(sample.edited(CORNER, wide=15.0))
        self.assertNotEqual(got.files["height_fine.bin"], self.bakes(kept=False).run(sample.edited(CORNER, wide=15.0)).files["height_fine.bin"])

    def test_two_results_of_different_colours_moved_at_once(self):
        of = sample.edited(CORNER, wide=15.0)
        of["131"] = dict(of["131"], f=19.0)
        got = self.as_cold(of)
        self.assertEqual(got.dirty, within(CORNER) | within("131"))
        self.assertGreater(len({pfs.colour_of(c, sample.BLOCK, sample.SIZE, 3) for c in got.dirty}), 1)

    def test_an_edited_room_wakes_the_tiles_within_the_reach(self):
        for rid in (BY_THE_LINE, "902"):
            got = self.as_cold(sample.edited(rid, f=4.0))
            self.assertEqual(got.dirty, within(rid), rid)
            self.assertLess(len(got.solved), len(got.cells), rid)

    def test_a_reach_smaller_than_the_reads_is_caught(self):
        of = sample.edited(BY_THE_LINE, f=19.0)
        with mock.patch.object(planes_keep, "READ_CELLS", 0):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms())
            got = bakes.run(of)
        self.assertNotEqual(got.files["height_fine.bin"], self.bakes(kept=False).run(of).files["height_fine.bin"])

    def test_a_point_of_the_surface_wakes_the_tiles_whose_reach_holds_it(self):
        for x, inside in ((FIRST[1] + R, True), (FIRST[1] + R + 1, False)):
            row, column = point_of(x, 24)
            got = self.as_cold(sample.rooms(), points=[(row, column, 3.0)])
            want = {c for c in got.cells for j0, j1, i0, i1 in [planes_keep.window_of(c, sample.BOX, sample.SHAPE)] if j0 <= row < j1 and i0 <= column < i1}
            self.assertEqual(got.dirty, want)
            self.assertEqual(FIRST in want, inside)

    def test_the_surfaces_water_wakes_the_tiles_whose_reach_holds_its_room(self):
        for moved in ({"kind": "lake"}, {"level": 6.5}):
            got = self.as_cold(sample.rooms(), **moved)
            self.assertEqual(got.dirty, within(sample.LAKE_ROOM), moved)

    def test_a_neighbour_that_failed_has_a_key_of_its_own(self):
        noted = sample.edited(CORNER, note="another word")
        bakes = self.bakes()
        got = bakes.run(noted, fail={FIRST})
        self.same(got, self.bakes(kept=False).run(noted, fail={FIRST}))
        self.assertNotIn(FIRST, got.solved)
        self.assertIn(EAST, got.solved)
        self.assertNotIn(("tile", planes_keep.tile_key(FIRST)), got.pieces)
        self.assertNotIn(("cut", planes_keep.tile_key(FIRST)), got.pieces)
        after = bakes.run(noted)
        self.assertEqual(after.dirty, {FIRST})
        self.assertIn(EAST, after.solved)
        self.same(after, self.base)

    def test_a_neighbour_that_failed_twice_wakes_no_other(self):
        noted = sample.edited(CORNER, note="another word")
        bakes = self.bakes()
        bakes.run(noted, fail={FIRST})
        self.assertEqual(bakes.run(noted, fail={FIRST}).solved, set())

    def test_a_vanished_and_a_new_tile_and_another_order_solve_every_tile(self):
        fewer = {rid: room for rid, room in sample.rooms().items() if not (room["x"] >= FAR_EAST[0] and room["y"] >= FAR_EAST[2])}
        bakes = self.bakes()
        got = bakes.run(fewer)
        self.assertNotIn(FAR_EAST, got.cells)
        self.assertEqual(got.solved, set(got.cells))
        self.assertNotIn(("tile", planes_keep.tile_key(FAR_EAST)), got.pieces)
        back = bakes.run(sample.rooms())
        self.assertEqual(back.solved, set(back.cells))
        self.same(back, self.base)
        turned = list(reversed(back.cells))
        got = bakes.run(sample.rooms(), order=turned)
        self.assertEqual(got.solved, set(turned))
        self.same(got, self.bakes(kept=False).run(sample.rooms(), order=turned))

    def test_any_number_of_workers_leaves_the_same_files_and_pieces(self):
        for jobs in (2, 9):
            got = self.bakes(kept=False).run(sample.rooms(), jobs=jobs)
            self.same(got, self.base)
            self.assertEqual(got.pieces, self.base.pieces, jobs)

    def test_a_stopped_run_goes_on_where_it_stopped(self):
        bakes = self.bakes(kept=False)
        with self.assertRaises(sample.Stopped):
            bakes.run(sample.rooms(), stop=3)
        got = bakes.run(sample.rooms())
        self.assertEqual(got.solved, set(got.cells[3:]))
        self.same(got, self.base)
        self.assertEqual(got.pieces, self.base.pieces)

    def test_a_kept_result_without_its_cuts_is_not_read_back(self):
        bakes = self.bakes()
        with sqlite3.connect(bakes.store) as db:
            db.execute("UPDATE piece SET hash=NULL, value=NULL WHERE kind='planes.land.cut' AND key=?", (planes_keep.tile_key(FIRST),))
        db.close()
        got = bakes.run(sample.rooms())
        self.assertEqual(got.solved, {FIRST})
        self.assertEqual(got.pieces, self.base.pieces)


class Near(unittest.TestCase):
    def ask(self, laid):
        return planes_keep.PieceKeep.near(types.SimpleNamespace(before=[[], [], [0, 1]], laid=laid, keys=["a", "b", "c"]), 2)

    def test_a_key_is_not_asked_before_the_neighbours_are_done(self):
        with self.assertRaises(planes_keep.TileReadError):
            self.ask({0: {"c": "x"}})

    def test_the_neighbours_stand_in_the_order_they_are_laid(self):
        self.assertEqual(self.ask({1: {"c": "y"}, 0: {"c": "x"}}), [["a", "x"], ["b", "y"]])
        self.assertEqual(self.ask({0: None, 1: {"c": "y"}}), [["a", planes_keep.FAILED], ["b", "y"]])


class Seen(unittest.TestCase):
    def test_land_outside_the_window_a_solve_may_read_raises(self):
        fine = sample.surface()
        seen = planes_keep.SeenLand(fine, EAST, sample.BOX)
        j0, j1, i0, i1 = seen.win
        self.assertTrue(np.array_equal(seen[j0:j1, i0:i1], fine[j0:j1, i0:i1]))
        self.assertEqual(seen[j0, i1 - 1], fine[j0, i1 - 1])
        for at in ((slice(j0, j1), slice(i0 - 1, i1)), (slice(j0, j1 + 1), slice(i0, i1)), (j0, i1), (j0 - 1, i0)):
            with self.assertRaises(planes_keep.TileReadError):
                seen[at]

    def test_what_a_solve_may_read_lies_inside_what_its_key_covers(self):
        for cells in sample.tiles(sample.rooms()):
            a, b = planes_keep.seen_window(cells, sample.BOX, sample.SHAPE), planes_keep.window_of(cells, sample.BOX, sample.SHAPE)
            self.assertTrue(a[0] >= b[0] and a[1] <= b[1] and a[2] >= b[2] and a[3] <= b[3], cells)

    def test_the_water_is_keyed_by_its_points_and_levels(self):
        levels = np.array([0.0, 5.0, 5.0, 6.0], np.float32)
        win = (0, 10, 0, 20)
        whole = planes_keep.runs_digest(np.array([[3, 2, 8, 1], [4, 2, 8, 1]], np.int32), levels, win)
        self.assertEqual(planes_keep.runs_digest(np.array([[4, 2, 8, 2], [3, 6, 4, 2], [3, 2, 4, 1], [30, 2, 4, 3]], np.int32), levels, win), whole)
        for other in ([[3, 2, 8, 1], [4, 2, 7, 1]], [[3, 2, 8, 1], [4, 2, 8, 3]], [[3, 2, 8, 1]], []):
            self.assertNotEqual(planes_keep.runs_digest(np.array(other, np.int32).reshape(-1, 4), levels, win), whole)


class Cuts(unittest.TestCase):
    """The first tile's result, changed in one thing at a time: wherever what the tile east of it may read of the laid land moves, the cut moves."""

    @classmethod
    def setUpClass(cls):
        cls.held = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.held.cleanup)
        cls.reach = planes_keep.window_of(EAST, sample.BOX, sample.SHAPE)
        cls.seen = planes_keep.seen_window(EAST, sample.BOX, sample.SHAPE)
        cls.n = 0

    def ponds(self, levels, columns, look="river"):
        """The first tile with water in upright strips: strip n over `columns`[n] (from, to: points of the whole grid), at `levels`[n]."""
        res = sample.blank(FIRST)
        j0, _j1, i0, _i1 = res["win"]
        game = res["game"]
        label = game["water"]["_label"]
        for n, (level, (left, right)) in enumerate(zip(levels, columns, strict=True)):
            rid = str(500 + n)
            label[60:90, left - i0:right - i0] = n + 1
            game["rooms"][rid] = sample.record(rid, {"x": 14, "y": 20 + n})
            game["water"]["_reaches"].append({"level": level, "kind": look, "points": 0, "rooms": [rid], "bbox": []})
        game["water"]["_steps"] = sample.steps_of(label, game["water"]["_reaches"], (j0, i0))
        res["land"] += 11.0
        return res

    def view(self, res):
        """What the tile east may read once `res` is laid: the land, the water by level, which rooms a river holds."""
        type(self).n += 1
        world = os.path.join(self.held.name, "world-%d" % self.n)
        sample.write(world, sample.rooms())
        pc = sample.context(world)
        pc.start_keep()
        sample.lay(pc, "T000", copy.deepcopy(res))
        fine, water, levels, runs = pf.load_today(pc.keep)
        j0, j1, i0, i1 = self.seen
        wet, level = pf.water_window(runs, levels, j0, j1, i0, i1)
        rivers = sorted(rid for rid, n in water["rooms"].items() if rid in res["game"]["rooms"] and water["reaches"][n - 1]["kind"] == "river"
                        and EAST[0] - pf.MARGIN <= res["game"]["rooms"][rid]["cx"] <= EAST[1] + pf.MARGIN)
        return digest_of([fine[j0:j1, i0:i1], wet, level, rivers])

    def cut(self, res):
        return tile_cut.Laid(copy.deepcopy(res), sample.SHAPE, sample.BOX).cut(self.reach)

    def moved(self, res, change):
        """(whether what may be read moved, whether the cut moved) by `change` of the result."""
        other = copy.deepcopy(res)
        change(other)
        return self.view(other) != self.view(res), self.cut(other) != self.cut(res)

    def base(self):
        i = self.seen[2]
        return self.ponds([6.0, 5.8, 1.0], [(i - 4, i + 6), (i + 6, i + 14), (i + 14, i + 22)])

    def test_the_cut_moves_with_everything_a_later_tile_may_read(self):
        i = self.seen[2] - sample.blank(FIRST)["win"][2]

        def level(res):
            res["game"]["water"]["_reaches"][1]["level"] = 5.7

        def kind(res):
            res["game"]["water"]["_reaches"][0]["kind"] = "lake"

        def land(res):
            res["land"][20, i + 20] += 1.0

        def dry(res):
            res["game"]["water"]["_label"][60, i + 3] = 0

        def fall(res):
            for step in res["game"]["water"]["_steps"]:
                step["drop"] = 0.5

        def another_stand(res):
            edge = res["core"][3] + 3
            res["game"]["oid"][7] = "700"
            res["game"]["owner"][20:24, edge:edge + 3] = 7

        for change in (level, kind, land, dry, fall, another_stand):
            self.assertEqual(self.moved(self.base(), change), (True, True), change.__name__)

    def test_a_reach_counts_by_its_room_though_its_water_lies_outside(self):
        left = self.reach[2] - 20
        res = self.ponds([6.0], [(left, left + 8)])

        def kind(other):
            other["game"]["water"]["_reaches"][0]["kind"] = "lake"
        self.assertEqual(self.moved(res, kind), (True, True))

    def test_a_sheet_that_slopes_to_water_outside_the_reach_counts(self):
        left = self.reach[2]
        res = self.ponds([5.0, 4.2], [(left, left + 6), (left - 6, left)])
        res["land"][:] = 4.6

        def lower(other):
            other["game"]["water"]["_reaches"][1]["level"] = 3.4
        self.assertNotEqual(self.cut(res), self.cut(self.lowered(res, lower)))
        far = self.ponds([5.0, 4.2], [(left, left + 6), (left - 14, left - 6)])
        far["land"][:] = 4.6
        self.assertEqual(self.cut(far), self.cut(self.lowered(far, lower)))

    def lowered(self, res, change):
        other = copy.deepcopy(res)
        change(other)
        return other

    def test_what_a_result_does_outside_the_reach_leaves_the_cut(self):
        res = self.base()

        def land(other):
            other["land"][60, 40] += 5.0

        def a_reach_before_the_others(other):
            water = other["game"]["water"]
            water["_label"][water["_label"] > 0] += 1
            water["_label"][120:126, 30:40] = 1
            for step in water["_steps"]:
                step["upper"], step["lower"] = step["upper"] + 1, step["lower"] + 1
            water["_reaches"].insert(0, {"level": 3.0, "kind": "lake", "points": 0, "rooms": [], "bbox": []})

        for change in (land, a_reach_before_the_others):
            self.assertEqual(self.moved(res, change), (False, False), change.__name__)


if __name__ == "__main__":
    unittest.main()
