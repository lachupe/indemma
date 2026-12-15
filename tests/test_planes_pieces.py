"""The planes tiles as pieces (PERF.76): tiles of planes_faces_stage.TILE_CELLS solved in the colours' order (tiles_of()), each reading
its land, water and rooms within planes_faces.READ_CELLS of its cells, so a changed room wakes the tiles within that reach only, and a
re-solved tile moves only tiles of later colours near it. A made-up stage on the real PieceKeep and tiles_side_by_side(): each tile's
solve reads the rooms and the land within the reach, as the tiles before it left it, and writes its cells eased into a ring of
planes_faces.MARGIN cells round them.

    python3 -m unittest tests.test_planes_pieces
"""
import hashlib
import json
import os
import sys
import tempfile
import types
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.planes import planes_faces_stage as pfs  # noqa: E402
from bake.planes import planes_keep  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes.planes_context import PlanesContext, WorldKeep  # noqa: E402
from bake.shared import store as store_mod  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402

R = pf.READ_CELLS
SIZE = pfs.TILE_CELLS
BLOCK = (0, 6 * SIZE - 1, 0, 5 * SIZE - 1)
BOX = {"west": 0, "north": BLOCK[3], "east": BLOCK[1], "south": 0}
ROOMS = {"%d_%d" % (x, y): (x, y) for x in range(3, BLOCK[1], 7) for y in range(2, BLOCK[3], 6)}


def specs_of(floors):
    return [{"id": r, "rect": (x - 0.5, y - 0.5, 1.0, 1.0), "f": floors[r]} for r, (x, y) in sorted(ROOMS.items())]


def inputs_of(floors):
    specs = specs_of(floors)
    return {"map": {s["id"]: {"rect": s["rect"], "f": s["f"]} for s in specs}, "specs": specs, "box": BOX}


def tiles():
    return [c for c, _n in pfs.tiles_of({"specs": specs_of(FLOORS)}, BLOCK, SIZE, R)]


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
    return {"win": (w0, w1, v0, v1), "h": np.float32(0.5 * seen + 0.01 * near) + world[w0:w1, v0:v1] * np.float32(0.25), "w": weight}


def commit(world, res):
    w0, w1, v0, v1 = res["win"]
    world[w0:w1, v0:v1] = world[w0:w1, v0:v1] * (1 - res["w"]) + res["h"] * res["w"]


class Stage:
    """The made-up stage over a world folder and a store: run() solves or reads back every tile in order and returns the land, the
    tiles dirty by their records and the tiles solved."""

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

    def run(self, inputs, order=None):
        cells = order or tiles()
        self.n += 1
        pc = PlanesContext(world=self.world, world_out=None, out=self.folder, mapxml="", keep=WorldKeep(self.world))
        pc.global_planes.update({r: (1.0, 0.0, 0.0) for r in ROOMS})
        whole = {"up_land": types.SimpleNamespace(coarse=np.zeros(((BOX["north"] + 1) * 2, (BOX["east"] + 1) * 2), np.float32))}
        kept = planes_keep.PieceKeep("planes.land", None, os.path.join(self.folder, "s%d" % self.n), cells, BOX, lambda m: None, pc,
                                     inputs, {}, self.world, whole, store=self.store)
        land, solved = base_land(), []
        for k, c in enumerate(cells):
            key = land_key(land, c)
            got = kept.replay(k, key)
            if got is None:
                solved.append(k)
                res = solve(land, inputs, c)
                kept.save(k, ("solved", {"k": k}, res), key)
            else:
                res = got[2]
            commit(land, res)
        kept.finish({})
        return land, {k for k in range(len(cells)) if k not in kept.reuse}, set(solved)


FLOORS = {r: float(n % 7) for n, r in enumerate(sorted(ROOMS))}
EDITED = ["3_2", "24_14", "52_44", "87_74", "45_50"]


def colour(cells):
    return pfs.colour_of(cells, BLOCK, SIZE, pfs.colours(SIZE, R))


def ripple(cells, start):
    """The tiles a re-solved tile `start` can move: those near it of a later colour, and theirs."""
    seen, front = {start}, [start]
    while front:
        a = front.pop()
        for b in range(len(cells)):
            if b not in seen and colour(cells[b]) > colour(cells[a]) and pfs.near(cells[a], cells[b], R):
                seen.add(b)
                front.append(b)
    return seen


class Colours(unittest.TestCase):
    def test_no_two_tiles_of_one_colour_are_near(self):
        for size in (8, 12, 16, 20, 35):
            block = (0, 10 * size + 3, -7 * size - 5, 0)
            centres = [{"rect": (x - 0.5, y - 0.5, 1.0, 1.0)} for x in range(block[0], block[1] + 1, 3) for y in range(block[2], block[3] + 1, 3)]
            cells = [c for c, _n in pfs.tiles_of({"specs": centres}, block, size, R)]
            k = pfs.colours(size, R)
            of = [pfs.colour_of(c, block, size, k) for c in cells]
            self.assertEqual(of, sorted(of), size)
            for a in range(len(cells)):
                for b in range(a):
                    if of[a] == of[b]:
                        self.assertFalse(pfs.near(cells[a], cells[b], R), (size, cells[a], cells[b]))
            fewer = [pfs.colour_of(c, block, size, k - 1) for c in cells] if k > 1 else []
            self.assertTrue(any(fewer[a] == fewer[b] and pfs.near(cells[a], cells[b], R) for a in range(len(fewer)) for b in range(a)),
                            "%d colours a side are not the least for %d cells" % (k, size))

    def test_the_order_is_the_places_alone(self):
        some = {r: v for r, v in list(ROOMS.items())[::3]}
        with mock.patch.dict(ROOMS, some, clear=True):
            fewer = tiles()
        every = tiles()
        self.assertEqual([c for c in every if c in set(fewer)], fewer)


class Pieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.stage = Stage(self.tmp.name, self.store)

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def cold(self, floors, order=None):
        with tempfile.TemporaryDirectory() as other:
            store = store_mod.Store(os.path.join(other, "p.sqlite"))
            try:
                return Stage(other, store).run(inputs_of(floors), order)[0]
            finally:
                store.close()

    def test_an_unchanged_piece_is_read_back(self):
        first, _dirty, solved = self.stage.run(inputs_of(FLOORS))
        self.assertEqual(solved, set(range(len(tiles()))))
        again, dirty, solved = self.stage.run(inputs_of(FLOORS))
        self.assertEqual((dirty, solved), (set(), set()))
        self.assertTrue(np.array_equal(again, first))

    def test_a_one_room_edit_wakes_the_tiles_within_the_reach_only(self):
        cells = tiles()
        self.stage.run(inputs_of(FLOORS))
        for room in EDITED:
            x, y = ROOMS[room]
            _land, dirty, _solved = self.stage.run(inputs_of(dict(FLOORS, **{room: FLOORS[room] + 1.0})))
            within = {k for k, (x0, x1, y0, y1) in enumerate(cells) if x0 - R <= x <= x1 + R and y0 - R <= y <= y1 + R}
            self.assertEqual(dirty, within, room)
            self.assertLessEqual(len(dirty), 9, room)
            self.stage.run(inputs_of(FLOORS))

    def test_the_pieced_stage_equals_a_cold_one_after_an_edit(self):
        self.stage.run(inputs_of(FLOORS))
        for room in EDITED:
            moved = dict(FLOORS, **{room: FLOORS[room] + 0.75})
            land, _dirty, _solved = self.stage.run(inputs_of(moved))
            self.assertTrue(np.array_equal(land, self.cold(moved)), room)

    def test_a_reach_smaller_than_the_reads_is_caught(self):
        self.stage.run(inputs_of(FLOORS))
        moved = dict(FLOORS, **{"24_14": FLOORS["24_14"] + 0.75})
        with mock.patch.object(planes_keep, "READ_CELLS", 0):
            land, _dirty, _solved = self.stage.run(inputs_of(moved))
        self.assertFalse(np.array_equal(land, self.cold(moved)))

    def test_a_ripple_stays_within_the_later_colours_near_it(self):
        cells = tiles()
        self.stage.run(inputs_of(FLOORS))
        for room in EDITED:
            _land, dirty, solved = self.stage.run(inputs_of(dict(FLOORS, **{room: FLOORS[room] + 1.0})))
            bound = set().union(*(ripple(cells, k) for k in dirty))
            self.assertLessEqual(solved, bound, room)
            self.assertLess(len(solved), len(cells), room)
            self.stage.run(inputs_of(FLOORS))


class WholeMap(unittest.TestCase):
    """The window's whole-map parts (surface_bake.WHOLE_MAP) are made once of every room and inherited, never kept in a window's pickle."""

    def made_up(self):
        from bake.surface import surface_bake as sb
        box = {"west": 0, "east": 59, "south": 0, "north": 29}
        rooms = [{"id": str(n), "x": 4 + (n % 9) * 6, "y": 4 + (n // 9) * 7, "terrain": "FIELD", "f": 10.0 + n % 3, "exits": [], "sides": "FFFF",
                  "name": "A Field"} for n in range(27)]
        made = sb.synthetic(box, rooms, land=10.0)
        made["coarse"] = (made["coarse"] + np.arange(made["coarse"].shape[1], dtype=np.float32)[None, :] * 0.01).astype(np.float32)
        return sb, made

    def test_a_window_takes_the_whole_maps_parts(self):
        import pickle
        sb, made = self.made_up()
        whole = sb.whole_map_of(planes_keep.TileInputs(made))
        C = pfs.build_window(planes_keep.TileInputs(made), (20, 35, 5, 20), whole)
        for name in sb.WHOLE_MAP:
            self.assertIs(getattr(C, name), whole[name], name)
        state = sb.window_state(C)
        self.assertFalse(set(sb.WHOLE_MAP) & set(state))
        kept = pickle.loads(pickle.dumps(state))
        sb.install_window(C, kept, whole)
        for name in sb.WHOLE_MAP:
            self.assertIs(getattr(C, name), whole[name], name)

    def test_the_whole_maps_parts_are_the_whole_builds(self):
        sb, made = self.made_up()
        whole = sb.whole_map_of(planes_keep.TileInputs(made))
        C = sb.build_constraints(planes_keep.TileInputs(made), 1, lambda m: None)
        self.assertTrue(np.array_equal(C.up_land.coarse, whole["up_land"].coarse))
        self.assertTrue(np.array_equal(C.up_water.coarse, whole["up_water"].coarse))


class Chain(unittest.TestCase):
    """No tile reads a neighbour's half-written land: tiles_side_by_side() in the colours' order gives the loop's land for any jobs."""

    def run_chain(self, jobs):
        inputs = inputs_of(FLOORS)
        land = base_land()
        cells = tiles()

        def solve_k(k):
            return ("solved", None, solve(land, inputs, cells[k]), None)

        def commit_k(k, outcome, _t, solved=None):
            commit(land, outcome[2])
        if jobs == 1:
            for k in range(len(cells)):
                commit_k(k, solve_k(k), 0)
        else:
            pfs.tiles_side_by_side([(c, 1) for c in cells], jobs, solve_k, commit_k, R)
        return land

    def test_the_same_land_for_any_jobs(self):
        loop = self.run_chain(1)
        for jobs in (2, 4):
            self.assertTrue(np.array_equal(self.run_chain(jobs), loop), jobs)


if __name__ == "__main__":
    unittest.main()
