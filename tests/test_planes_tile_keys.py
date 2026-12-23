"""BAKE.108: a planes tile is read back while its own inputs stand and the land its solve sees is the one it was solved on, and its block is pasted while its
window is the one it was laid on (bake/planes/planes_keep.py PieceKeep, bake/planes/tile_laying.py Land). On the made-up land of
tests/plane_tiles_sample.py, laid by the real code: every edit leaves the files a run from nothing leaves, and wakes the tiles it reaches and no other.

    python3 -m unittest tests.test_planes_tile_keys
"""
import json
import os
import signal
import sqlite3
import tempfile
import unittest
from unittest import mock

import numpy as np

from bake.planes import planes_faces as pf
from bake.planes import planes_faces_stage as pfs
from bake.planes import planes_keep, tile_laying
from bake.shared.fineio import decode_fine
from bake.shared.grid import FINE
from tests import plane_tiles_sample as sample

R = pf.READ_CELLS
FIRST, EAST, FAR_EAST = (0, 15, 16, 31), (16, 31, 16, 31), (48, 63, 16, 31)
CORNER, BY_THE_LINE, OVER_THE_LINE = "103", "111", "901"
CHAIN_FROM = 40.0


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
        self.assertEqual((got.dirty, got.solved, got.laid), (set(), set(), set()))
        self.same(got, self.base)
        self.assertEqual(got.pieces, self.base.pieces)

    def test_a_second_run_in_any_number_of_processes_solves_and_lays_nothing(self):
        for first, second in ((3, 3), (3, 1), (1, 3)):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms(), jobs=first)
            got = bakes.run(sample.rooms(), jobs=second)
            self.assertEqual((got.dirty, got.solved, got.laid), (set(), set(), set()), (first, second))
            self.same(got, self.base)
            self.assertEqual(got.pieces, self.base.pieces)

    def test_a_tile_solved_to_the_same_result_wakes_no_other(self):
        got = self.bakes().run(sample.edited(CORNER, note="another word"))
        self.assertEqual((got.dirty, got.solved, got.laid), ({FIRST}, {FIRST}, {FIRST}))
        self.same(got, self.base)
        self.assertEqual({k: v for k, v in got.pieces.items() if k[0] != "tile_in"}, {k: v for k, v in self.base.pieces.items() if k[0] != "tile_in"})

    def test_a_result_that_moved_out_of_sight_wakes_no_other(self):
        got = self.as_cold(sample.edited(CORNER, f=17.0))
        self.assertEqual((got.dirty, got.solved, got.laid), ({FIRST}, {FIRST}, {FIRST}))
        self.assertNotEqual(got.files["height_fine.bin"], self.base.files["height_fine.bin"])

    def test_a_result_that_moved_between_what_a_neighbour_sees_and_its_reach_wakes_no_other(self):
        got = self.as_cold(sample.edited(CORNER, wide=7.0))
        reach = planes_keep.window_of(EAST, sample.BOX, sample.SHAPE)
        moved = self.land(got) != self.land(self.base)
        self.assertTrue(moved[reach[0]:reach[1], reach[2]:reach[3]].any())
        self.assertEqual((got.dirty, got.solved, got.laid), ({FIRST}, {FIRST}, {FIRST}))

    def land(self, got):
        return decode_fine(got.files["height_fine.bin"], "zstd").reshape(sample.SHAPE)

    def test_a_result_that_moved_in_what_a_neighbour_sees_moves_its_result(self):
        got = self.as_cold(sample.edited(CORNER, wide=15.0))
        self.assertEqual(got.dirty, {FIRST})
        key = planes_keep.tile_key(EAST)
        self.assertNotEqual(got.pieces["tile", key], self.base.pieces["tile", key])

    def test_a_key_that_ignores_the_neighbours_leaves_stale_land(self):
        with mock.patch.object(tile_laying.Land, "seen", return_value="one for all"):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms())
            got = bakes.run(sample.edited(CORNER, wide=15.0))
        self.assertNotEqual(got.files["height_fine.bin"], self.bakes(kept=False).run(sample.edited(CORNER, wide=15.0)).files["height_fine.bin"])

    def chained(self, land, _label, _res, win, core, _shape):
        """A made-up chain of needles: where the point by CORNER stands high, each point of its row is let down after the one west of it, to the end of
        the tile's own cells."""
        row, column = point_of(2, 29)
        if not (core[0] <= row < core[1] and core[2] <= column < core[3]):
            return land
        out = land.copy()
        for i in range(column - win[2] + 1, core[3] - win[2]):
            west = out[row - win[0], i - 1]
            if west <= CHAIN_FROM and i == column - win[2] + 1:
                break
            out[row - win[0], i] = CHAIN_FROM + 1.0
        return out

    def test_a_chain_of_needles_from_beyond_the_reach_wakes_the_tile_that_sees_its_end(self):
        row, column = point_of(2, 29)
        reach, seen = (window(EAST, sample.BOX, sample.SHAPE) for window in (planes_keep.window_of, planes_keep.seen_window))
        self.assertLess(column, reach[2])
        self.assertLess(seen[2], point_of(FIRST[1], 29)[1])
        of = sample.edited(CORNER, f=60.0)
        with mock.patch.object(tile_laying, "beds", self.chained):
            bakes = self.bakes(kept=False)
            base = bakes.run(sample.rooms())
            got = bakes.run(of)
            cold = self.bakes(kept=False).run(of)
            with mock.patch.object(tile_laying.Land, "seen", return_value="the chain is not asked for"):
                blind = self.bakes(kept=False)
                blind.run(sample.rooms())
                stale = blind.run(of)
        self.assertTrue((self.land(got) != self.land(base))[row, seen[2]])
        self.assertEqual(got.dirty, {FIRST})
        self.assertIn(EAST, got.solved)
        self.same(got, cold)
        self.assertNotIn(EAST, stale.solved)
        self.assertNotEqual(stale.files["height_fine.bin"], cold.files["height_fine.bin"])

    def test_a_grid_no_solve_reads_lays_the_tile_again_without_solving_it(self):
        row, column = (v // 4 for v in point_of(8, 24))
        for moved in ({"blue": [(row, column, 255)]}, {"stony": [(row, column, 9)]}):
            got = self.as_cold(sample.rooms(), **moved)
            self.assertEqual((got.solved, got.laid), (set(), {FIRST}), moved)

    def test_a_block_key_that_ignores_its_window_leaves_a_stale_grid(self):
        row, column = (v // 4 for v in point_of(8, 24))
        with mock.patch.object(tile_laying.Land, "key", return_value="one for all"):
            bakes = self.bakes(kept=False)
            bakes.run(sample.rooms())
            got = bakes.run(sample.rooms(), blue=[(row, column, 255)])
        self.assertNotEqual(got.files["classes.bin"], self.bakes(kept=False).run(sample.rooms(), blue=[(row, column, 255)]).files["classes.bin"])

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
        of = sample.edited(OVER_THE_LINE, f=4.0)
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

    def test_a_neighbour_that_failed_leaves_the_land_it_had_and_its_neighbour_is_solved_on_it(self):
        noted = sample.edited(CORNER, note="another word")
        bakes = self.bakes()
        got = bakes.run(noted, fail={FIRST})
        self.same(got, self.bakes(kept=False).run(noted, fail={FIRST}))
        self.assertNotIn(FIRST, got.solved)
        self.assertIn(EAST, got.solved)
        self.assertNotIn(("tile", planes_keep.tile_key(FIRST)), got.pieces)
        self.assertNotIn(("block", planes_keep.tile_key(FIRST)), got.pieces)
        after = bakes.run(noted)
        self.assertEqual(after.dirty, {FIRST})
        self.assertIn(EAST, after.solved)
        self.same(after, self.base)

    def test_a_neighbour_that_failed_twice_wakes_no_other(self):
        noted = sample.edited(CORNER, note="another word")
        bakes = self.bakes()
        bakes.run(noted, fail={FIRST})
        got = bakes.run(noted, fail={FIRST})
        self.assertEqual((got.solved, got.laid), (set(), set()))

    def test_a_tile_the_documents_refuse_leaves_no_trace(self):
        failed = self.bakes(kept=False).run(sample.rooms(), fail={FIRST})
        for jobs in (1, 3):
            got = self.bakes(kept=False).run(sample.rooms(), refuse={FIRST}, jobs=jobs)
            self.assertEqual(set(got.failed), {FIRST})
            self.same(got, failed)
            self.assertEqual(got.pieces, failed.pieces)

    def test_a_killed_tile_stops_the_run_and_the_next_run_goes_on(self):
        bakes = self.bakes(kept=False)

        def killed(cells):
            if cells == FAR_EAST:
                os.kill(os.getpid(), signal.SIGKILL)
        with self.assertRaises(RuntimeError):
            bakes.run(sample.rooms(), jobs=2, solve_with=killed)
        got = bakes.run(sample.rooms(), jobs=2)
        self.assertIn(FAR_EAST, got.solved)
        self.same(got, self.base)
        self.assertEqual(got.pieces, self.base.pieces)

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
        self.assertEqual((got.solved, got.laid), (set(got.cells[3:]), set(got.cells[3:])))
        self.same(got, self.base)
        self.assertEqual(got.pieces, self.base.pieces)

    def test_a_kept_result_without_its_block_is_not_read_back(self):
        bakes = self.bakes()
        with sqlite3.connect(bakes.store) as db:
            db.execute("UPDATE piece SET hash=NULL, value=NULL WHERE kind='planes.land.block' AND key=?", (planes_keep.tile_key(FIRST),))
        db.close()
        got = bakes.run(sample.rooms())
        self.assertEqual(got.solved, {FIRST})
        self.assertEqual(got.pieces, self.base.pieces)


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


class LandSeen(unittest.TestCase):
    """What a later tile's key says of the land its earlier neighbours left (tile_laying.Land.seen())."""

    def seen(self, res, tile=EAST, first=FIRST):
        cells = [first, tile]
        with tempfile.TemporaryDirectory() as made:
            folder = os.path.join(made, "world")
            sample.write(folder, sample.rooms())
            land = sample.ground(folder, cells)
            with self.assertRaises(planes_keep.TileReadError):
                land.seen(1)
            if res is None:
                land.fail(0)
            else:
                block = land.lay(0, res, "key")
                land.paste(0, block)
                land.take(0, block)
            return land.seen(1)

    def pond(self, kind, x=14, column=40, y=24, first=FIRST):
        res = sample.blank(first)
        res["game"]["water"]["_label"][60:70, column:column + 8] = 1
        res["game"]["rooms"]["500"] = sample.record("500", {"x": x, "y": y})
        res["game"]["water"]["_reaches"].append({"level": 6.0, "kind": kind, "points": 0, "rooms": ["500"], "bbox": []})
        return res

    def test_a_river_counts_by_its_room_though_its_water_lies_out_of_sight(self):
        self.assertNotEqual(self.seen(self.pond("river")), self.seen(self.pond("lake")))
        self.assertEqual(self.seen(self.pond("river", x=4)), self.seen(self.pond("lake", x=4)))

    def test_a_room_counts_wherever_the_solve_takes_it_in_also_on_the_edge_of_its_window(self):
        south = (0, 15, 0, 15)
        for first, tile, x, y, taken in ((FIRST, EAST, 12.5, 24, True), (FIRST, EAST, 12.4, 24, False), (EAST, FIRST, 18.4, 24, True),
                                         (EAST, FIRST, 18.5, 24, False), (south, FIRST, 8, 12.5, True),
                                         (south, FIRST, 8, 12.4, False), (FIRST, south, 8, 18.4, True), (FIRST, south, 8, 18.5, False)):
            self.assertEqual(pf.room_in(x, y, tile, pf.MARGIN), taken, (tile, x, y))
            river, lake = (self.seen(self.pond(kind, x=x, y=y, first=first), tile, first) for kind in ("river", "lake"))
            self.assertEqual(river != lake, taken, (tile, x, y))

    def test_a_neighbour_that_failed_leaves_the_surfaces_land(self):
        self.assertNotEqual(self.seen(None), self.seen(sample.blank(FIRST)))
        far = sample.blank(FIRST)
        far["land"][:] = 90.0
        self.assertNotEqual(self.seen(far), self.seen(sample.blank(FIRST)))

    def test_what_happens_out_of_sight_leaves_it(self):
        moved = sample.blank(FIRST)
        moved["land"][60, 40] += 5.0
        self.assertEqual(self.seen(moved), self.seen(sample.blank(FIRST)))


if __name__ == "__main__":
    unittest.main()
