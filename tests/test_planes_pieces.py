"""The planes tiles as pieces (PERF.76): a tile reads its land, water and rooms within planes_faces.READ_CELLS of its cells, so a changed
room wakes the tiles within that reach only; every other tile is read back where its land is the kept one, and solved again where an
earlier tile moved it. A made-up stage: each tile's solve reads the rooms and the land within the reach, as the tiles before it left it,
and writes its cells eased into a ring of planes_faces.MARGIN cells round them.

    python3 -m unittest tests.test_planes_pieces
"""
import hashlib
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.planes import planes_keep  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes.planes_context import PlanesContext, WorldKeep  # noqa: E402
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402

R = pf.READ_CELLS
SIZE = 3 * R + 5
COLUMNS, ROWS = 3, 2
BOX = {"west": 0, "north": ROWS * SIZE - 1, "east": COLUMNS * SIZE - 1, "south": 0}
TILES = [(c * SIZE, c * SIZE + SIZE - 1, r * SIZE, r * SIZE + SIZE - 1) for r in reversed(range(ROWS)) for c in range(COLUMNS)]
ROOMS = {"1": (5, 5), "2": (SIZE + 15, 8), "3": (2 * SIZE + 4, SIZE + 20), "4": (SIZE + 2, SIZE + 2), "5": (40, SIZE + 30)}


def room_map(floors):
    return {r: {"rect": (x - 0.5, y - 0.5, 1.0, 1.0), "f": floors[r]} for r, (x, y) in ROOMS.items()}


def inputs_of(floors):
    m = room_map(floors)
    return {"map": m, "specs": [{"id": r, "rect": v["rect"]} for r, v in m.items()], "box": BOX}


def base_land():
    rng = np.random.default_rng(7)
    return rng.random((BOX["north"] + 1, BOX["east"] + 1)).astype(np.float32)


def rows_cols(cells, grow):
    x0, x1, y0, y1 = cells
    return (max(BOX["north"] - y1 - grow, 0), min(BOX["north"] - y0 + grow + 1, BOX["north"] + 1), max(x0 - grow, 0),
            min(x1 + grow + 1, BOX["east"] + 1))


def land_key(world, cells):
    j0, j1, i0, i1 = rows_cols(cells, R)
    return hashlib.sha256(np.ascontiguousarray(world[j0:j1, i0:i1]).tobytes()).hexdigest()


def solve(world, inputs, cells):
    x0, x1, y0, y1 = cells
    near = sum(v["f"] for v in inputs["map"].values()
               if x0 - R <= v["rect"][0] + 0.5 <= x1 + R and y0 - R <= v["rect"][1] + 0.5 <= y1 + R)
    j0, j1, i0, i1 = rows_cols(cells, R)
    seen = float(world[j0:j1, i0:i1].mean())
    w0, w1, v0, v1 = rows_cols(cells, pf.MARGIN)
    own = np.zeros((w1 - w0, v1 - v0), np.float32)
    c0, c1, d0, d1 = rows_cols(cells, 0)
    own[c0 - w0:c1 - w0, d0 - v0:d1 - v0] = 1.0
    weight = np.where(own > 0, 1.0, 0.5).astype(np.float32)
    return {"win": (w0, w1, v0, v1), "h": np.float32(0.5 * seen + near) + world[w0:w1, v0:v1] * np.float32(0.25), "w": weight}


def commit(world, res):
    w0, w1, v0, v1 = res["win"]
    world[w0:w1, v0:v1] = world[w0:w1, v0:v1] * (1 - res["w"]) + res["h"] * res["w"]


class Stage:
    """The made-up stage over a world folder and a store: run() solves or reads back every tile in order and returns the land."""

    def __init__(self, folder, store):
        self.folder, self.store, self.n = folder, store, 0
        self.world = os.path.join(folder, "world")
        os.makedirs(self.world, exist_ok=True)
        with open(os.path.join(self.world, "world.json"), "w") as handle:
            json.dump({"height_fine": {"height": (BOX["north"] + 1) * FINE, "width": (BOX["east"] + 1) * FINE}, "box": BOX}, handle)
        with open(os.path.join(self.world, "heights.json"), "w") as handle:
            json.dump({"rooms": {}}, handle)
        with open(os.path.join(self.world, "water.json"), "w") as handle:
            json.dump({"reaches": [], "rooms": {}}, handle)

    def keep(self, inputs):
        self.n += 1
        pc = PlanesContext(world=self.world, world_out=None, out=self.folder, mapxml="", keep=WorldKeep(self.world))
        pc.global_planes.update({r: (1.0, 0.0, 0.0) for r in ROOMS})
        return planes_keep.PieceKeep("planes.land", None, os.path.join(self.folder, "s%d" % self.n), TILES, BOX, lambda m: None, pc,
                                     inputs, {}, self.world, store=self.store)

    def run(self, inputs):
        kept = self.keep(inputs)
        land, solved = base_land(), []
        for k, cells in enumerate(TILES):
            key = land_key(land, cells)
            got = kept.replay(k, key)
            if got is None:
                solved.append(k)
                res = solve(land, inputs, cells)
                kept.save(k, ("solved", {"k": k}, res), key)
            else:
                res = got[2]
            commit(land, res)
        kept.finish({})
        return land, set(TILES[k] for k in range(len(TILES)) if k not in kept.reuse), solved


def within_reach(cells, room):
    x0, x1, y0, y1 = cells
    x, y = ROOMS[room]
    return x0 - R <= x <= x1 + R and y0 - R <= y <= y1 + R


FLOORS = {r: float(n) for n, r in enumerate(sorted(ROOMS))}


class Pieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.stage = Stage(self.tmp.name, self.store)

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def cold(self, floors):
        with tempfile.TemporaryDirectory() as other:
            store = store_mod.Store(os.path.join(other, "p.sqlite"))
            try:
                return Stage(other, store).run(inputs_of(floors))[0]
            finally:
                store.close()

    def test_an_unchanged_piece_is_read_back(self):
        first, _dirty, solved = self.stage.run(inputs_of(FLOORS))
        self.assertEqual(solved, list(range(len(TILES))))
        again, dirty, solved = self.stage.run(inputs_of(FLOORS))
        self.assertEqual((dirty, solved), (set(), []))
        self.assertTrue(np.array_equal(again, first))

    def test_a_one_room_edit_wakes_the_tiles_within_the_reach_only(self):
        self.stage.run(inputs_of(FLOORS))
        for room in sorted(ROOMS):
            _land, dirty, _solved = self.stage.run(inputs_of(dict(FLOORS, **{room: FLOORS[room] + 1.0})))
            self.assertEqual(dirty, {c for c in TILES if within_reach(c, room)}, room)
            self.assertLessEqual(len(dirty), 4, room)
            self.stage.run(inputs_of(FLOORS))

    def test_the_pieced_stage_equals_the_whole_stage_after_an_edit(self):
        self.stage.run(inputs_of(FLOORS))
        for room in sorted(ROOMS):
            moved = dict(FLOORS, **{room: FLOORS[room] + 0.75})
            land, _dirty, _solved = self.stage.run(inputs_of(moved))
            self.assertTrue(np.array_equal(land, self.cold(moved)), room)

    def test_a_reach_smaller_than_the_reads_is_caught(self):
        self.stage.run(inputs_of(FLOORS))
        moved = dict(FLOORS, **{"4": FLOORS["4"] + 0.75})
        with mock.patch.object(planes_keep, "READ_CELLS", 0):
            land, _dirty, _solved = self.stage.run(inputs_of(moved))
        self.assertFalse(np.array_equal(land, self.cold(moved)))


class Chain(unittest.TestCase):
    """No tile reads a neighbour's half-written land: tiles_side_by_side() with the stated reach gives the loop's land for any jobs."""

    def run_chain(self, jobs):
        import planes_faces_stage as pfs
        floors = FLOORS
        inputs = inputs_of(floors)
        land = base_land()
        tiles = [(c, 1) for c in TILES]

        def solve_k(k):
            return ("solved", None, solve(land, inputs, TILES[k]), None)

        def commit_k(k, outcome, _t, solved=None):
            commit(land, outcome[2])
        if jobs == 1:
            for k in range(len(TILES)):
                commit_k(k, solve_k(k), 0)
        else:
            pfs.tiles_side_by_side(tiles, jobs, solve_k, commit_k, pf.READ_CELLS)
        return land

    def test_the_same_land_as_the_loop(self):
        loop = self.run_chain(1)
        for jobs in (2, 4):
            self.assertTrue(np.array_equal(self.run_chain(jobs), loop), jobs)


if __name__ == "__main__":
    unittest.main()
