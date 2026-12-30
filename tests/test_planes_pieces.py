"""The planes tiles' order (PERF.76): tiles of planes_faces_stage.TILE_CELLS solved in the colours' order (tiles_of()), each reading its land and
rooms within planes_faces.READ_CELLS of its cells, on tiles_side_by_side() with a made-up solve; and the parts of the whole map their windows
share. What wakes a kept tile: tests/test_planes_tile_keys.py.

    python3 -m unittest tests.test_planes_pieces
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.planes import planes_faces_stage as pfs  # noqa: E402
from bake.planes import planes_keep, tile_laying  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402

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


FLOORS = {r: float(n % 7) for n, r in enumerate(sorted(ROOMS))}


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
        C = sb.build_constraints(planes_keep.TileInputs(made), 1, lambda m: None, planes_only=True)
        self.assertTrue(np.array_equal(C.up_land.coarse, whole["up_land"].coarse))
        self.assertTrue(np.array_equal(C.up_water.coarse, whole["up_water"].coarse))


class Chain(unittest.TestCase):
    """No tile reads a neighbour's half-written land: tiles_side_by_side() in the colours' order, each tile written into the shared land by its own
    process, gives the loop's land for any jobs."""

    def run_chain(self, jobs):
        inputs = inputs_of(FLOORS)
        land = tile_laying.shared(base_land())
        cells = tiles()

        def work(k):
            commit(land, solve(land, inputs, cells[k]))
        if jobs == 1:
            for k in range(len(cells)):
                work(k)
        else:
            pfs.tiles_side_by_side([(c, 1) for c in cells], jobs, lambda k: False, work, lambda *_: None, R)
        return land

    def test_the_same_land_for_any_jobs(self):
        loop = self.run_chain(1)
        self.assertFalse(np.array_equal(loop, base_land()))
        for jobs in (2, 4):
            self.assertTrue(np.array_equal(self.run_chain(jobs), loop), jobs)


if __name__ == "__main__":
    unittest.main()
