"""A made-up land of eight planes tiles, solved by a stand-in and laid by the real code: planes_keep.PieceKeep says what is read back, planes_faces
.write_world() lays, tile_cut.Laid says what a tile did in a later one's reach. The stand-in reads what a real solve reads (planes_region.py): the
heights and the water in planes_keep.seen_window(), the rooms of its window, and whether a room's water is a river; what it makes of a room stays
within the cells the room lifts, so an edit moves the land where it is made and nowhere else.

A room: {"x", "y" (its cell), "f" (floor), "wide" (cells its floor lifts the land), "look" (a room of water: its reach's kind), "note"}."""
import json
import os
import types
import zlib

import numpy as np

from bake.planes import planes_faces as pf, planes_faces_stage as pfs, planes_keep
from bake.planes.planes_context import PlanesContext, WorldKeep
from bake.shared import store as store_mod
from bake.shared.fineio import compress_fine
from bake.shared.grid import FINE, UNIT
from bake.shared.tile_order import CommitOrder

SIZE = pfs.TILE_CELLS
BLOCK = (0, 4 * SIZE - 1, 0, 2 * SIZE - 1)
BOX = {"west": -6, "east": BLOCK[1] + 6, "south": -6, "north": BLOCK[3] + 6}
SHAPE = ((BOX["north"] - BOX["south"] + 1) * FINE, (BOX["east"] - BOX["west"] + 1) * FINE)
STAND, POND = 0.3, 1.2
LAKE_ROOM = "900"
FILES = {"cuts": ("cuts.bin", 1, 0), "rock": ("rock.bin", 4, 2), "paint": ("paint_classes.bin", 4, 4), "classes": ("classes.bin", 4, 4)}


class Stopped(Exception):
    pass


def rooms():
    out = {str(100 + n): {"x": x, "y": y, "f": 10.0 + n % 5, "wide": 1.0}
           for n, (x, y) in enumerate((x, y) for x in range(2, BLOCK[1], 6) for y in range(2, BLOCK[3], 9))}
    for n, (x, y, floor, look) in enumerate(((14, 6, 9.0, "river"), (16, 6, 5.0, "river"), (26, 24, 8.0, "river"), (28, 24, 7.4, "lake"), (44, 14, 6.0, "river"))):
        out[str(900 + n)] = {"x": x, "y": y, "f": floor, "wide": 1.0, "look": look}
    return out


def edited(room, **fields):
    made = rooms()
    made[room] = dict(made[room], **fields)
    return made


def tiles(of):
    return [cells for cells, _n in pfs.tiles_of({"specs": specs(of)}, BLOCK, SIZE, pf.READ_CELLS)]


def record(rid, room):
    x, y = room["x"], room["y"]
    return dict(room, id=rid, rect=(x - 0.5, y - 0.5, 1.0, 1.0), cx=float(x), cy=float(y), exits=[], kind="blob")


def specs(of):
    return [record(rid, room) for rid, room in sorted(of.items())]


def core(room):
    i, j = (room["x"] - BOX["west"]) * FINE, (BOX["north"] - room["y"]) * FINE
    return [i + 2, i + 6, j + 2, j + 6]


def surface(points=()):
    """The land before the tiles, some of its points moved: [(row, column, by)]."""
    j, i = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    land = (12.0 + 2.0 * np.sin(i / 37.0) + 2.0 * np.cos(j / 29.0)).astype(np.float32)
    for row, column, by in points:
        land[row, column] += by
    return land


def write(folder, of, points=(), kind="river", level=7.0):
    """The world folder as the surface leaves it: one reach of `kind` at `level`, a pond at LAKE_ROOM."""
    os.makedirs(folder)
    row, column = (BOX["north"] - of[LAKE_ROOM]["y"]) * FINE, (of[LAKE_ROOM]["x"] - BOX["west"]) * FINE
    runs = np.array([(row + n, column, 8, 1) for n in range(8)], "<i4")
    meta = {"box": BOX, "height": {"texels_per_room": 2},
            "height_fine": {"file": "height_fine.bin", "height": SHAPE[0], "width": SHAPE[1], "codec": "zstd"}, "surface": {"water": {}}}
    for name, (file, step, depth) in FILES.items():
        shape = (SHAPE[0] // step, SHAPE[1] // step)
        spec = {"file": file, "height": shape[0], "width": shape[1]}
        if name == "classes":
            meta["classes"] = spec
        elif name == "paint":
            meta["surface"]["paint"] = {"classes": spec, "cells": [BOX["west"], BOX["south"], BOX["east"], BOX["north"]]}
        else:
            meta["surface"][name] = spec
        with open(os.path.join(folder, file), "wb") as handle:
            handle.write(zlib.compress(bytes(shape[0] * shape[1] * max(depth, 1)), 1))
    with open(os.path.join(folder, "height_fine.bin"), "wb") as handle:
        handle.write(compress_fine(surface(points).astype("<f2").tobytes()))
    with open(os.path.join(folder, "water.bin"), "wb") as handle:
        handle.write(zlib.compress(runs.tobytes(), 1))
    documents = {
        "world.json": meta, "surface.json": {"plates": {}},
        "water.json": {"reaches": [{"id": 1, "level": level, "kind": kind, "rooms": [LAKE_ROOM], "points": 64}], "rooms": {LAKE_ROOM: 1}, "steps": []},
        "heights.json": {"fixed": {}, "rooms": {rid: {"floor": room["f"], "sides": "FFFF", "core": core(room), "inset": [0, 0, 0, 0]} for rid, room in of.items()}}}
    for name, document in documents.items():
        with open(os.path.join(folder, name), "w") as handle:
            json.dump(document, handle)


def blank(cells, box=BOX):
    """A result that lays its window's land at 0 and nothing else."""
    j0, j1, i0, i1 = pf.window_points(cells, box, pf.MARGIN)
    shape, edge = (j1 - j0, i1 - i0), pf.MARGIN * FINE
    none = np.zeros(shape, bool)
    water = {"_reaches": [], "_steps": [], "_label": np.zeros(shape, np.int64), "_bars": none, "_cut_banks": none}
    game = {"planes": {}, "held": [], "klass": {}, "side_kinds": [], "owner": np.full(shape, -1, np.int64), "oid": {}, "reg_ids": [], "win_ids": [],
            "water": water, "rooms": {}, "ledge_sides": {}, "core_box": {}, "rock_foot": {}}
    return {"held_faces": None, "win": (j0, j1, i0, i1), "core": (edge, shape[0] - edge, edge, shape[1] - edge), "land": np.zeros(shape, np.float32),
            "wet": none, "door": none, "kept": none, "game": game}


def steps_of(label, reaches, origin):
    """A step for each two reaches whose points touch, as planes_faces.carve_and_fill() makes them."""
    j0, i0 = origin
    found = {}
    for dj, di in ((0, 1), (1, 0)):
        a, b = label[:label.shape[0] - dj, :label.shape[1] - di], label[dj:, di:]
        for j, i in zip(*np.nonzero((a > 0) & (b > 0) & (a != b)), strict=True):
            ends = sorted(((reaches[int(k) - 1]["level"], int(k), [int(x) + i0, int(y) + j0]) for k, x, y in ((a[j, i], i, j), (b[j, i], i + di, j + dj))), reverse=True)
            lip, foot = found.setdefault((ends[0][1], ends[1][1]), (set(), set()))
            lip.add(tuple(ends[0][2]))
            foot.add(tuple(ends[1][2]))
    out = []
    for (upper, lower), (lip, foot) in sorted(found.items()):
        drop = round(reaches[upper - 1]["level"] - reaches[lower - 1]["level"], 3)
        out.append({"upper": upper, "lower": lower, "drop": drop, "kind": "foam", "lip": [list(p) for p in sorted(lip)], "foot": [list(p) for p in sorted(foot)],
                    "width": round(len(lip) * UNIT, 1), "way": [0.0, 0.0], "across": True, "named": False})
    return out


def solve(today, cells, of):
    """The stand-in's result for one tile on the land `today` (planes_faces.load_today())."""
    fine, water, levels, runs = today
    seen = planes_keep.SeenLand(fine, cells, BOX)
    runs = pf.runs_in(runs, *seen.win)
    res = blank(cells)
    j0, j1, i0, i1 = res["win"]
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex, ny = (ii + 0.5) / FINE - 0.5 + BOX["west"], BOX["north"] + 0.5 - (jj + 0.5) / FINE
    x0, x1, y0, y1 = cells
    near = [rid for rid, room in sorted(of.items()) if x0 - pf.MARGIN <= room["x"] <= x1 + pf.MARGIN and y0 - pf.MARGIN <= room["y"] <= y1 + pf.MARGIN]
    land = 0.5 * seen[j0:j1, i0:i1].astype(np.float64) + 6.0
    _wet, level = pf.water_window(runs, levels, j0, j1, i0, i1)
    land -= 0.05 * np.nan_to_num(level)
    r = pf.COURSE_READ
    wet_round, _level = pf.water_window(runs, levels, j0 - r, j1 + r, i0 - r, i1 + r)
    land[pf.MARGIN * FINE:, :][:2] += 0.001 * np.count_nonzero(wet_round[:r, :])
    game = res["game"]
    label, best = game["water"]["_label"], np.full(land.shape, np.inf)
    for n, rid in enumerate(near):
        room = of[rid]
        away = np.hypot(ex - room["x"], ny - room["y"])
        land += room["f"] * np.clip(1.0 - away / room["wide"], 0.0, 1.0)
        game["owner"][away <= STAND] = n
        game["oid"][n] = rid
        game["planes"][rid] = (room["f"], 0.0, 0.0)
        game["klass"][rid] = "water" if "look" in room else "natural"
        game["rooms"][rid] = {name: value for name, value in record(rid, room).items() if name in ("rect", "cx", "cy", "exits", "kind")}
        game["win_ids"].append(rid)
        if x0 <= room["x"] <= x1 and y0 <= room["y"] <= y1:
            game["reg_ids"].append(rid)
        if "look" not in room:
            continue
        reach = water["rooms"].get(rid)
        if reach and water["reaches"][reach - 1]["kind"] == "river":
            land[away <= 1.0] -= 0.125
        game["water"]["_reaches"].append({"level": room["f"], "kind": room["look"], "points": 0, "rooms": [rid], "bbox": []})
        take = (away <= POND) & (away < best)
        label[take], best[take] = len(game["water"]["_reaches"]), away[take]
    game["water"]["_steps"] = steps_of(label, game["water"]["_reaches"], (j0, i0))
    res["land"], res["wet"], res["kept"] = land.astype(np.float32), label > 0, label > 0
    return res


def context(folder, of=None):
    pc = PlanesContext(world=folder, world_out=folder, out=folder, mapxml="", keep=WorldKeep(folder))
    pc.global_planes.update({rid: (room["f"], 0.0, 0.0) for rid, room in (of or {}).items()})
    pc.sea = pf.load_sea(pc.keep)
    return pc


def lay(pc, key, res):
    today = pf.load_today(pc.keep)
    pf.write_world(pc, "newstyle", today[0], today[1], today[3], {key: res})


def files_of(folder):
    out = {}
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), "rb") as handle:
            out[name] = handle.read()
    return out


class Bakes:
    """Runs of the made-up stage in `folder` on one store file."""

    def __init__(self, folder, store):
        self.folder, self.store, self.runs = folder, store, 0
        os.makedirs(folder, exist_ok=True)

    def run(self, of, fail=(), order=None, jobs=1, stop=None, **land):
        """One run: the files it leaves, `dirty` and `solved` as sets of tiles (their cells), the store's pieces."""
        self.runs += 1
        world = os.path.join(self.folder, "world-%d" % self.runs)
        write(world, of, **land)
        cells = order or tiles(of)
        pc = context(world, of)
        pc.start_keep()
        coarse = np.zeros((SHAPE[0] // 4, SHAPE[1] // 4), np.float32)
        inputs = {"map": {s["id"]: s for s in specs(of)}, "specs": specs(of), "box": BOX, "coarse": coarse}
        store = store_mod.Store(self.store)
        try:
            kept = planes_keep.PieceKeep("planes.land", os.path.join(self.folder, "scratch-%d" % self.runs), cells, BOX, lambda line: None, pc, inputs, {},
                                         world, {"up_land": types.SimpleNamespace(coarse=coarse)}, pf.load_today(pc.keep),
                                         pfs.earlier_near(cells, pf.READ_CELLS), store=store)
            rows, laid = {}, []
            order = CommitOrder(lambda: pf._live_json(pc.keep, "water.json"), {"water rooms": lambda: pf._live_json(pc.keep, "water.json")["rooms"]})

            def work(k):
                got = kept.replay(k)
                if got is not None:
                    return got
                if cells[k] in fail:
                    return "failed", "made to fail", "", None
                res = solve(pf.load_today(pc.keep), cells[k], of)
                kept.save(k, ("solved", {}, res))
                return "solved", {}, res, None

            def commit(k, outcome, *_):
                order.before(k)
                if outcome[0] == "failed":
                    rows[k] = {"failed": True}
                    kept.failed(k)
                else:
                    lay(pc, "T%03d" % k, outcome[2])
                    kept.committed(k)
                order.after(k)
                laid.append(k)
                if len(laid) == stop:
                    kept.rec.close()
                    raise Stopped
            if jobs == 1:
                for k in range(len(cells)):
                    commit(k, work(k))
            else:
                pfs.tiles_side_by_side([(c, 1) for c in cells], jobs, work, commit, pf.READ_CELLS)
            runs, moved = order.finish(np.frombuffer(pf.world_raw(pc.keep, "water.bin", "zlib"), "<i4").reshape(-1, 4))
            if moved:
                pf._put_raw(pc.keep, world, "water.bin", np.ascontiguousarray(runs.astype("<i4")).tobytes(), "zlib")
            kept.finish(rows)
            pf.flush_world(pc.keep)
            pieces = {(name, key): data for name in ("tile", "cut", "tile_in") for key, data in store.reader().all_bytes("planes.land." + name).items()}
            return types.SimpleNamespace(files=files_of(world), dirty={c for k, c in enumerate(cells) if k not in kept.reuse},
                                         solved={cells[k] for k in kept.solved}, cells=cells, pieces=pieces)
        finally:
            store.close()
