"""The land the planes tiles share and the laying of one tile (bake/planes/tile_laying.py, BAKE.108): a laying reads and writes its window and nothing else,
so tiles that are not near each other never meet; the grids are written last; the memory goes with the processes. On tests/plane_tiles_sample.py.

    python3 -m unittest tests.test_tile_laying
"""
import json
import os
import signal
import tempfile
import time
import unittest
import zlib

import numpy as np

from bake.planes import planes_faces as pf
from bake.planes import planes_faces_stage as pfs
from bake.planes import planes_keep, tile_laying
from tests import plane_tiles_sample as sample

GRIDS = ("fine", "cuts", "classes", "rock", "paint")
POINTS = {"fine": 1, "cuts": 1, "classes": tile_laying.TEXEL, "rock": tile_laying.TEXEL, "paint": tile_laying.TEXEL}


class Laying(unittest.TestCase):
    def setUp(self):
        held = tempfile.TemporaryDirectory()
        self.addCleanup(held.cleanup)
        self.folder = os.path.join(held.name, "world")
        self.of = sample.rooms()
        sample.write(self.folder, self.of)
        self.cells = sample.tiles(self.of)
        self.land = sample.ground(self.folder, self.cells)

    def under(self, name, win):
        step = POINTS[name]
        return tuple(slice(low // step, high // step) for low, high in (win[:2], win[2:]))

    def result(self, k):
        res = sample.solve(self.land.today(k), self.cells[k], self.of)
        game = res["game"]
        foot = np.zeros(game["owner"].shape, bool)
        foot[60:66, 70:76] = True
        game["rock_foot"] = {"1": foot}
        game["water"]["_bars"] = np.roll(foot, 20, axis=0)
        return res

    def before(self, k):
        for j in range(k):
            block = self.land.lay(j, self.result(j), "key")
            self.land.paste(j, block)
            self.land.take(j, block)

    def test_a_laying_reads_and_writes_only_its_window(self):
        k = len(self.cells) - 1
        self.before(k)
        res = self.result(k)
        want = planes_keep.block_bytes(self.land.lay(k, res, self.land.key(k, b"result")))
        win = self.land.wins[k]
        for name in GRIDS:
            grid = getattr(self.land, name)
            inside = grid[self.under(name, win)].copy()
            grid[...] = np.nan if name == "fine" else 77
            grid[self.under(name, win)] = inside
        block = self.land.lay(k, res, self.land.key(k, b"result"))
        self.assertEqual(planes_keep.block_bytes(block), want)
        stood = {name: getattr(self.land, name).copy() for name in GRIDS}
        self.land.paste(k, block)
        for name in GRIDS:
            grid = getattr(self.land, name)
            if name in ("fine", "rock", "paint"):
                self.assertFalse(np.array_equal(grid[self.under(name, win)], stood[name][self.under(name, win)]), name)
            grid[self.under(name, win)] = stood[name][self.under(name, win)]
            self.assertTrue(np.array_equal(grid, stood[name], equal_nan=name == "fine"), name)

    def test_windows_and_reads_of_tiles_that_are_not_near_never_meet(self):
        for a in range(len(self.cells)):
            for b in range(len(self.cells)):
                if a == b or pfs.near(self.cells[a], self.cells[b], pf.READ_CELLS):
                    continue
                wins, seen = self.land.wins[a], planes_keep.seen_window(self.cells[b], self.land.box, self.land.shape)
                self.assertFalse(wins[0] < seen[1] and seen[0] < wins[1] and wins[2] < seen[3] and seen[2] < wins[3], (self.cells[a], self.cells[b]))

    def test_laying_writes_nothing(self):
        stood = {name: getattr(self.land, name).tobytes() for name in GRIDS}
        self.land.lay(0, self.result(0), "key")
        self.assertEqual({name: getattr(self.land, name).tobytes() for name in GRIDS}, stood)

    def test_the_key_moves_with_every_grid_the_laying_reads(self):
        stood = self.land.key(0, b"result")
        j0, _j1, i0, _i1 = self.land.wins[0]
        self.assertNotEqual(self.land.key(0, b"another"), stood)
        for name, at in (("fine", (j0 + 5, i0 + 5)), ("paint", (j0 // 4 + 1, i0 // 4 + 1, 2)), ("classes", (j0 // 4 + 10, i0 // 4 + 10, 2))):
            grid = getattr(self.land, name)
            value = grid[at]
            grid[at] = value + 1
            self.assertNotEqual(self.land.key(0, b"result"), stood, name)
            grid[at] = value
        self.assertEqual(self.land.key(0, b"result"), stood)
        self.land.far = self.land.far.copy()
        self.land.far[j0 // 4 + 10, i0 // 4 + 10] = 9
        self.assertNotEqual(self.land.key(0, b"result"), stood)
        self.land.far[:] = 0
        for part in ({"sea": np.ones(self.land.classes.shape[:2], bool)}, {"aprons": [(j0, j0 + 4, i0, i0 + 4, np.ones((4, 4), bool))]}):
            for name, value in part.items():
                held = getattr(self.land, name)
                setattr(self.land, name, value)
                self.assertNotEqual(self.land.key(0, b"result"), stood, name)
                setattr(self.land, name, held)

    def test_a_result_of_another_tile_is_refused(self):
        with self.assertRaises(ValueError):
            self.land.lay(1, self.result(0), "key")

    def test_what_a_solve_is_given_cannot_be_written(self):
        fine, _water, _levels, runs = self.land.today(0)
        for given in (fine, runs):
            with self.assertRaises(ValueError):
                given[0] = 0
        self.assertTrue(np.shares_memory(fine, self.land.fine))


class Water(unittest.TestCase):
    def test_runs_are_cut_at_the_sides_of_the_cells_and_taken_out_of_them(self):
        runs = np.array([[0, 0, 40, 1], [8, 0, 40, 1], [9, 12, 4, 2], [9, 30, 5, 2], [16, 3, 4, 3]], "<i4")
        cores = [(8, 16, 8, 16), (8, 16, 16, 24), (8, 16, 32, 40)]
        got = tile_laying.outside(runs, cores).tolist()
        self.assertEqual(sorted(got), [[0, 0, 40, 1], [8, 0, 8, 1], [8, 24, 8, 1], [9, 30, 2, 2], [16, 3, 4, 3]])
        self.assertEqual(tile_laying.outside(runs, []).tolist(), runs.tolist())
        self.assertEqual(tile_laying.outside(runs[:0], cores).tolist(), [])

    def test_the_files_water_is_a_point_for_point_fold(self):
        with tempfile.TemporaryDirectory() as made:
            got = sample.Bakes(made, os.path.join(made, "p.sqlite")).run(sample.rooms())
        runs = np.frombuffer(zlib.decompress(got.files["water.bin"]), "<i4").reshape(-1, 4)
        water = json.loads(got.files["water.json"])
        points = np.zeros(sample.SHAPE, np.int32)
        for row, column, length, reach in runs:
            self.assertFalse(points[row, column:column + length].any())
            points[row, column:column + length] = reach
        for reach in water["reaches"][1:]:
            self.assertEqual(int((points == reach["id"]).sum()), reach["points"])
        self.assertEqual([reach["id"] for reach in water["reaches"]], list(range(1, len(water["reaches"]) + 1)))
        self.assertEqual(json.loads(got.files["world.json"])["surface"]["water"], {"runs_count": len(runs), "reaches": len(water["reaches"]), "steps": len(water["steps"])})

    def test_the_surfaces_water_stays_under_the_sea(self):
        with tempfile.TemporaryDirectory() as made:
            folder = os.path.join(made, "world")
            of = sample.rooms()
            sample.write(folder, of)
            cells = sample.tiles(of)
            land = sample.ground(folder, cells)
            row, column = (int(v) for v in land.runs[0, :2])
            k = next(n for n, c in enumerate(land.cores) if c[0] <= row < c[1] and c[2] <= column < c[3])
            sea = np.zeros(land.classes.shape[:2], bool)
            sea[row // 4, column // 4] = True
            land.sea = sea
            self.assertEqual(land._sea_runs(k).tolist(), [[row + n, column, 4, 1] for n in range(4)])


class Shared(unittest.TestCase):
    def test_a_forked_process_writes_into_the_grid_its_parent_reads(self):
        grid = tile_laying.shared(np.arange(12, dtype="<f2").reshape(3, 4))
        self.assertEqual(grid.tolist(), np.arange(12).reshape(3, 4).tolist())
        pid = os.fork()
        if pid == 0:
            grid[1, 2] = 99
            os._exit(0)
        os.waitpid(pid, 0)
        self.assertEqual(float(grid[1, 2]), 99.0)

    def test_the_tiles_end_with_the_stage_however_it_ends(self):
        with tempfile.TemporaryDirectory() as made:
            named = os.path.join(made, "pid")

            def work(_k):
                with open(named + ".part", "w") as handle:
                    handle.write(str(os.getpid()))
                os.replace(named + ".part", named)
                time.sleep(120)
            stage = os.fork()
            if stage == 0:
                try:
                    pfs.tiles_side_by_side([((0, 15, 0, 15), 1)], 2, lambda k: False, work, lambda *a: None, pf.READ_CELLS)
                finally:
                    os._exit(0)
            until = time.monotonic() + 30
            while not os.path.exists(named) and time.monotonic() < until:
                time.sleep(0.05)
            with open(named) as handle:
                tile = int(handle.read())
            os.kill(stage, signal.SIGKILL)
            os.waitpid(stage, 0)

            def alive():
                try:
                    with open("/proc/%d/stat" % tile) as handle:
                        return handle.read().rpartition(")")[2].split()[0] not in ("Z", "X")
                except FileNotFoundError:
                    return False
            while alive() and time.monotonic() < until:
                time.sleep(0.05)
            self.assertFalse(alive())


if __name__ == "__main__":
    unittest.main()
