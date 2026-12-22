"""The land the planes tiles are laid on, and the laying of one tile (BAKE.108; docs/current/bake-steps.md, step 5, "The tiles of the planes stage").

The five grids (heights, cuts, classes, rock, paint) lie in memory every process of the tiles shares. A tile is laid where it is solved: lay() works
its window out on copies, paste() writes it into the grids, last, when nothing of the tile can fail any more. All a laying reads and writes of them
lies in the tile's window, so two tiles that are not near each other (planes_faces_stage.near()) never touch one point, and a tile starts only when
its earlier neighbours are laid. The memory has no name: it goes with the last process that holds it, however that ends.

What lay() makes is the tile's block: its window of every grid as it leaves it, its own water, and its record for the documents (tile_documents.py).
key() names all a laying reads: the result, and the state of the window before it, value by value. So a kept block is pasted only onto the very land it
was laid on, whatever made that land. seen() does the same for a solve: the heights and water it may read, as the earlier tiles left them."""
from __future__ import annotations

import hashlib
import json
import mmap
import os
import zlib

import numpy as np

from bake.land import arda_rivers
from bake.planes import tile_documents
from bake.planes.planes_faces import EDGE_HELD, MARGIN, apron_points, runs_in, sea_points, tile_blend, water_window, window_points, world_json
from bake.planes.planes_keep import TileReadError, runs_digest, seen_window
from bake.shared import land_codecs, sea_cells
from bake.shared.fineio import compress_fine, decode_fine
from bake.shared.grid import FINE, UNIT
from bake.shared.tile_pieces import digest_of
from bake.water import water_model, water_verdict

BAR_STONY = 220
TEXEL = 4
BLUE = 2
FAR = np.iinfo(np.int32).max


def shared(values):
    """A copy of the array `values` in memory this process and every one forked from it later write together."""
    grid = np.frombuffer(mmap.mmap(-1, values.nbytes), values.dtype).reshape(values.shape)
    grid[...] = values
    return grid


def part(win):
    return slice(win[0], win[1]), slice(win[2], win[3])


def texels(win):
    """A window of points that lies on cell lines, in texels."""
    return tuple(v // TEXEL for v in win)


def own_weight(res):
    """(the points of a result's own cells, the weight of its land) over its window: 1 there, easing out round them, 0 on another tile's stands
    and at the window's held edge. The old water and the sea take their points out where it is laid (Land.lay())."""
    a, b, c, d = res["core"]
    game = res["game"]
    owned = game["owner"]
    ins = np.zeros(owned.shape, bool)
    ins[a:b, c:d] = True
    weight = tile_blend(ins)
    own, foreign = set(game["reg_ids"]), np.zeros(owned.shape, bool)
    for index, rid in game["oid"].items():
        if rid not in own:
            foreign |= owned == index
    weight[~ins & foreign] = 0.0
    weight[:EDGE_HELD, :] = weight[-EDGE_HELD:, :] = 0.0
    weight[:, :EDGE_HELD] = weight[:, -EDGE_HELD:] = 0.0
    return ins, weight


def outside(runs, cores):
    """The water runs (by rows, in order) less the points of `cores` (rectangles of points that do not meet), each run cut at their sides."""
    lines = sorted({c[0] for c in cores} | {c[1] for c in cores})
    at = [0, *np.searchsorted(runs[:, 0], lines).tolist(), len(runs)]
    out = [runs[:at[1]]]
    for n, line in enumerate(lines, 1):
        band = runs[at[n]:at[n + 1]]
        taken = sorted((c[2], c[3]) for c in cores if c[0] <= line < c[1])
        start, end, low = band[:, 1], band[:, 1] + band[:, 2], -1
        for left, right in [*taken, (FAR, FAR)]:
            a, b = np.maximum(start, low), np.minimum(end, left)
            stays = a < b
            out.append(np.stack([band[stays, 0], a[stays], (b - a)[stays], band[stays, 3]], 1))
            low = right
    return np.concatenate(out).astype("<i4")


def grid_runs(labels, core):
    """The runs [row, column, length, label] of equal labels over 0 in the grid of a tile's own cells."""
    runs = water_verdict.runs_of_band(labels, core[0])
    runs[:, 1] += core[2]
    return runs


def beds(land, label, res, win, core, shape):
    """`land` (a window's heights) with the bed let down under the sheet of the tile's own water (`label`, the reaches by the result's numbers),
    its pools and lips (water_verdict.sheet_beds(), on whole blocks from the grid's corner: a bed is the same whatever part it is made in). The
    heights off the window play no part: a bed is written on the tile's own water and reads two points round it."""
    block, pad = water_verdict.TILE, water_verdict.TILE_PAD
    y0, x0 = max(0, (core[0] - pad) // block * block), max(0, (core[2] - pad) // block * block)
    y1, x1 = min(shape[0], core[1] + pad), min(shape[1], core[3] + pad)
    own = (slice(core[0] - y0, core[1] - y0), slice(core[2] - x0, core[3] - x0))
    final = np.zeros((y1 - y0, x1 - x0), np.int32)
    final[own] = np.maximum(label[core[0] - win[0]:core[1] - win[0], core[2] - win[2]:core[3] - win[2]], 0)
    if not final.any():
        return land
    j0, j1, i0, i1 = max(win[0], y0), min(win[1], y1), max(win[2], x0), min(win[3], x1)
    here, there = (slice(j0 - win[0], j1 - win[0]), slice(i0 - win[2], i1 - win[2])), (slice(j0 - y0, j1 - y0), slice(i0 - x0, i1 - x0))
    before = land[here].astype(np.float32)
    lowered = np.zeros(final.shape, np.float32)
    lowered[there] = before
    reaches = [dict(reach, id=number) for number, reach in enumerate(res["game"]["water"]["_reaches"], 1)]
    water_verdict.sheet_beds(lowered, final, {"reaches": reaches, "steps": tile_documents.laid_steps(res)}, origin=(y0, x0))
    after = lowered[there]
    out = land.copy()
    out[here] = np.where(after < before - 1e-6, after.astype(np.float16), land[here])
    return out


def rock_of(land, held=EDGE_HELD):
    """rock.bin's two bytes over a window less its held edge: the share of steep points and the largest step, a texel each."""
    a = land.astype(np.float32)
    dx, dy = np.zeros_like(a), np.zeros_like(a)
    dx[:, 1:] = np.abs(a[:, 1:] - a[:, :-1])
    dx[:, 0] = dx[:, 1]
    dy[1:, :] = np.abs(a[1:, :] - a[:-1, :])
    dy[0, :] = dy[1, :]
    east, south = np.zeros_like(a), np.zeros_like(a)
    east[:, :-1], east[:, -1] = dx[:, 1:], dx[:, -1]
    south[:-1, :], south[-1, :] = dy[1:, :], dy[-1, :]
    worst = np.maximum(np.maximum(dx, dy), np.maximum(east, south))
    steep = (worst / UNIT > 1.0).astype(np.float32)
    edge = (held + TEXEL - 1) // TEXEL * TEXEL
    inner = (slice(edge, a.shape[0] - edge), slice(edge, a.shape[1] - edge))
    rows, columns = (a.shape[0] - 2 * edge) // TEXEL, (a.shape[1] - 2 * edge) // TEXEL
    share = steep[inner].reshape(rows, TEXEL, columns, TEXEL).mean(axis=(1, 3))
    most = worst[inner].reshape(rows, TEXEL, columns, TEXEL).max(axis=(1, 3))
    return np.stack([np.clip(np.round(share * 255.0), 0, 255).astype(np.uint8), np.clip(np.round(most * 8.0), 0, 255).astype(np.uint8)], 2)


def rock_texels(win, held=EDGE_HELD):
    """The texels rock_of() makes of a window."""
    t0, t1, u0, u1 = texels(win)
    edge = (held + TEXEL - 1) // TEXEL
    return t0 + edge, t1 - edge, u0 + edge, u1 - edge


def blue_of(label, reaches, before, far, sea):
    """The water's level of the class texels of a tile's own cells: the share of water in each, no less than the far rivers' (`far`); a lake's is full;
    the sea's texels (`sea`) stay `before`, and so does the sea's level where the tile has little water."""
    rows, columns = before.shape
    wet = (label > 0).reshape(rows, TEXEL, columns, TEXEL).sum(axis=(1, 3))
    out = np.maximum(land_codecs.river_paint(wet / float(TEXEL * TEXEL)), far)
    out[(wet < TEXEL) & (before == land_codecs.WATER_SEA)] = land_codecs.WATER_SEA
    lakes = np.array([False] + [reach["kind"] in ("lake", "shallow") for reach in reaches])
    if lakes.any():
        for t, u in zip(*np.nonzero(wet >= TEXEL), strict=True):
            texel = label[t * TEXEL:(t + 1) * TEXEL, u * TEXEL:(u + 1) * TEXEL]
            if lakes[np.bincount(texel[texel > 0]).argmax()]:
                out[t, u] = land_codecs.WATER_LAKE
    return np.where(sea, before, out).astype(np.uint8)


class Land:
    """The land of one run of the planes tiles: the surface's, then the tiles laid on it. `cells` the tiles' in order, `before` for each the earlier
    ones near it, `sea` the sea's mask, `aprons` the open sides' (planes_faces.load_aprons()). Made in the stage before anything is forked."""

    def __init__(self, folder, cells, before, sea, aprons):
        self.folder, self.cells, self.before, self.sea, self.aprons = folder, [tuple(c) for c in cells], before, sea, aprons
        self.meta = world_json(folder, "world.json")
        self.box, surface = self.meta["box"], self.meta["surface"]
        self.specs = {"fine": self.meta["height_fine"], "cuts": surface["cuts"], "classes": self.meta["classes"], "rock": surface["rock"], "paint": surface["paint"]["classes"]}
        self.fine = shared(decode_fine(self._read("fine"), self.specs["fine"]["codec"]).astype("<f2").reshape(self._shape("fine")))
        self.cuts, self.classes, self.rock, self.paint = (shared(np.frombuffer(zlib.decompress(self._read(name)), np.uint8).reshape(self._shape(name, *depth)))
                                                          for name, depth in (("cuts", ()), ("classes", (4,)), ("rock", (2,)), ("paint", (4,))))
        self.shape = self.fine.shape
        self.far = arda_rivers.far_kept(folder, self.classes.shape[:2])
        self.sea_per = sea_cells.mask_texels_per_cell(self.meta)
        with open(os.path.join(folder, "water.bin"), "rb") as handle:
            runs = np.frombuffer(zlib.decompress(handle.read()), "<i4").reshape(-1, 4)
        self.runs = runs[np.lexsort((runs[:, 1], runs[:, 0]))]
        self.heights, self.plates, self.water = (world_json(folder, name) for name in ("heights.json", "surface.json", "water.json"))
        self.levels = np.zeros(len(self.water["reaches"]) + 1, np.float32)
        for reach in self.water["reaches"]:
            self.levels[reach["id"]] = reach["level"]
        self.cores, self.wins = ([window_points(c, self.box, margin) for c in self.cells] for margin in (0, MARGIN))
        west, _south, _east, north = surface["paint"]["cells"]
        self.paint_at = (self.box["north"] - north) * FINE, (west - self.box["west"]) * FINE
        self.frame = digest_of([self.shape, self.box, self.sea_per, self.paint_at, self.classes.shape, self.paint.shape, np.shape(self.sea) != (1, 1)])
        self.laid, self.failed = {}, set()

    def _read(self, name):
        with open(os.path.join(self.folder, self.specs[name]["file"]), "rb") as handle:
            return handle.read()

    def _shape(self, name, *depth):
        return (self.specs[name]["height"], self.specs[name]["width"], *depth)

    def _earlier(self, k):
        """The earlier tiles near tile k that are laid, in order. Asked before each of them is laid or failed, it raises."""
        for j in self.before[k]:
            if j not in self.laid and j not in self.failed:
                raise TileReadError("tile %s asks for the land before its neighbour %s is laid" % (self.cells[k], self.cells[j]))
        return [j for j in self.before[k] if j in self.laid]

    def runs_at(self, k, win):
        """The water runs that meet a window round tile k, as its earlier neighbours left them, numbered as in water_at()."""
        near = self._earlier(k)
        a, b = np.searchsorted(self.runs[:, 0], (win[0], win[1]))
        out, number = [outside(runs_in(self.runs[a:b], *win), [self.cores[j] for j in near])], len(self.water["reaches"])
        for j in near:
            out += [runs_in(self.laid[j]["sea"], *win), runs_in(self.laid[j]["runs"], *win) + np.array([0, 0, 0, number], "<i4")]
            number += len(self.laid[j]["record"]["reaches"])
        return np.concatenate(out)

    def water_at(self, k):
        """(water.json as tile k may read it, the levels of its reaches): the surface's, with the reaches of its earlier neighbours."""
        water = dict(self.water, reaches=list(self.water["reaches"]), rooms=dict(self.water["rooms"]))
        for j in self._earlier(k):
            tile_documents.add_reaches(water, self.laid[j]["record"])
        added = [reach["level"] for reach in water["reaches"][len(self.water["reaches"]):]]
        return water, np.concatenate([self.levels, np.array(added, np.float32)])

    def today(self, k):
        """What tile k's solve is given of the land: (the heights, water.json, the reaches' levels, the water runs), none of it to be written."""
        water, levels = self.water_at(k)
        runs = self.runs_at(k, seen_window(self.cells[k], self.box, self.shape))
        runs.flags.writeable = False
        return self.heights_seen(), water, levels, runs

    def heights_seen(self):
        fine = self.fine[:]
        fine.flags.writeable = False
        return fine

    def surface(self):
        """The surface's land and water before any tile, in today()'s shape."""
        return self.heights_seen(), self.water, self.levels, self.runs

    def seen(self, k):
        """The digest of the land and water tile k's solve may read, as they stand now that its earlier neighbours are laid: the heights and the water at
        the points of planes_keep.seen_window(), and the rooms of its window that these neighbours gave to a river or took from one."""
        win = seen_window(self.cells[k], self.box, self.shape)
        water, levels = self.water_at(k)

        def river(document, rid):
            number = document["rooms"].get(rid)
            return number is not None and document["reaches"][number - 1].get("kind") == "river"
        rooms = {rid for j in self._earlier(k) for row in self.laid[j]["record"]["reaches"] for rid, east, north, _sea in row["rooms"]
                 if water_model.paints_room({"cx": east, "cy": north}, self.box, self.wins[k], FINE)}
        return digest_of([self.fine[part(win)], runs_digest(self.runs_at(k, win), levels, win), sorted(rid for rid in rooms if river(water, rid) != river(self.water, rid))])

    def _wet(self, k):
        runs = self.runs_at(k, self.wins[k])
        return water_window(runs, np.zeros(int(runs[:, 3].max()) + 1 if len(runs) else 1, np.float32), *self.wins[k])[0]

    def _off(self, win):
        """The points of a window that stay the water's as it was: the sea's and the open sides'."""
        return sea_points(self.sea, *win) | apron_points(self.aprons, *win)

    def _paint_part(self, k):
        """The texels of paint_classes.bin under tile k's window (its box may be smaller than the land's)."""
        (j0, j1, i0, i1), (row, column), (rows, columns) = self.wins[k], self.paint_at, self.paint.shape[:2]
        at = max((j0 - row) // TEXEL, 0), min((j1 - row) // TEXEL, rows), max((i0 - column) // TEXEL, 0), min((i1 - column) // TEXEL, columns)
        return at[0], max(at[1], at[0]), at[2], max(at[3], at[2])

    def key(self, k, result):
        """The digest of all lay(k) reads: the result (`result` its bytes) and, over the tile's window, every grid as it stands before."""
        win, core = self.wins[k], self.cores[k]
        own = part(texels(core))
        return digest_of([hashlib.sha256(result).hexdigest(), self.frame, win, core, self.fine[part(win)], self._wet(k), sea_points(self.sea, *win),
                          apron_points(self.aprons, *win), self.classes[own][..., BLUE], self.far[own], self.paint[part(self._paint_part(k))]])

    def lay(self, k, res, key):
        """Tile k's block: its result laid on the land as it stands, on copies. Nothing is written."""
        win, core = self.wins[k], self.cores[k]
        if tuple(res["win"]) != win or tile_documents.core_points(res) != core:
            raise ValueError("a result of the points %s, %s is laid at %s, %s" % (res["win"], tile_documents.core_points(res), win, core))
        water, raw = res["game"]["water"], res["game"]["water"]["_label"]
        ins, weight = own_weight(res)
        off = self._off(win)
        weight[~ins & self._wet(k)] = 0.0
        weight[off] = 0.0
        old = self.fine[part(win)].astype(np.float32)
        land = beds((old + (res["land"] - old) * weight).astype(np.float16), raw, res, win, core, self.shape)
        label = np.where(ins & ~off, raw, 0)
        own = (slice(core[0] - win[0], core[1] - win[0]), slice(core[2] - win[2], core[3] - win[2]))
        at = part(texels(core))
        return {"key": key, "fine": land.astype("<f2"), "rock": rock_of(land), "paint": self._painted(k, res),
                "blue": blue_of(label[own], water["_reaches"], self.classes[at][..., BLUE], self.far[at], sea_points(self.sea, *core)[::TEXEL, ::TEXEL]),
                "runs": grid_runs(label[own], core), "record": tile_documents.record_of(res, label, self.box, self.sea, self.sea_per)}

    def _painted(self, k, res):
        """The paint classes of the window with a rock's foot bare rock and a bar of the river stony."""
        at = self._paint_part(k)
        out = self.paint[part(at)].copy()

        def under(points):
            rows, columns = np.nonzero(points)
            rows, columns = (rows + self.wins[k][0] - self.paint_at[0]) // TEXEL, (columns + self.wins[k][2] - self.paint_at[1]) // TEXEL
            there = (rows >= at[0]) & (rows < at[1]) & (columns >= at[2]) & (columns < at[3])
            return rows[there] - at[0], columns[there] - at[2]
        for foot in res["game"]["rock_foot"].values():
            out[under(foot)] = (0, 0, 255, 0)
        bars = res["game"]["water"]["_bars"]
        if bars is not None and bars.any():
            rows, columns = under(bars)
            out[rows, columns, 2] = np.maximum(out[rows, columns, 2], BAR_STONY)
            out[rows, columns, 0] = 0
            out[rows, columns, 3] = 0
        return out

    def check(self, k, block):
        """Raises where the documents cannot take the block's record: asked before the block is pasted."""
        tile_documents.try_record(block["record"], self.heights, self.plates, self.water_at(k)[0])

    def paste(self, k, block):
        """Tile k's block written into the shared grids."""
        win, core = self.wins[k], self.cores[k]
        self.fine[part(win)] = block["fine"]
        self.cuts[part(core)] = 0
        self.classes[part(texels(core))][..., BLUE] = block["blue"]
        self.rock[part(rock_texels(win))] = block["rock"]
        self.paint[part(self._paint_part(k))] = block["paint"]

    def _sea_runs(self, k):
        """The surface's water under the sea and the open sides of tile k's own cells, which stays what it was."""
        core = self.cores[k]
        a, b = np.searchsorted(self.runs[:, 0], (core[0], core[1]))
        runs, off = runs_in(self.runs[a:b], *core), self._off(core)
        if not len(runs) or not off.any():
            return np.zeros((0, 4), "<i4")
        which = np.zeros(off.shape, np.int32)
        for n, (row, column, length, _reach) in enumerate(runs, 1):
            which[row - core[0], max(column - core[2], 0):column + length - core[2]] = n
        out = grid_runs(np.where(off, which, 0), core)
        out[:, 3] = runs[out[:, 3] - 1, 3]
        return out

    def take(self, k, block):
        """In the stage's process: tile k's block is pasted, by whichever process; the tiles after it may ask for the land."""
        self.laid[k] = {"runs": block["runs"].astype("<i4"), "sea": self._sea_runs(k), "record": block["record"]}

    def fail(self, k):
        """In the stage's process: tile k laid nothing."""
        self.failed.add(k)

    def write(self):
        """The land's files after the last tile: the grids, the water runs, the documents (tile_documents.fold()). Returns {tile: the counts of what
        it did to the documents}. With no tile laid the files stay as they are."""
        done = sorted(self.laid)
        if not done:
            return {}
        number, runs = len(self.water["reaches"]), [outside(self.runs, [self.cores[k] for k in done])]
        for k in done:
            runs += [self.laid[k]["sea"], self.laid[k]["runs"] + np.array([0, 0, 0, number], "<i4")]
            number += len(self.laid[k]["record"]["reaches"])
        runs = np.concatenate(runs)
        runs = np.ascontiguousarray(runs[np.lexsort((runs[:, 1], runs[:, 0]))].astype("<i4"))
        counts = tile_documents.fold([self.laid[k]["record"] for k in done], [self.cores[k] for k in done], self.shape, self.heights, self.plates, self.water)
        fine, paint, water = self.specs["fine"], self.specs["paint"], self.meta["surface"]["water"]
        for spec in (paint, fine):
            spec.setdefault("bytes", None)
        fine["codec"] = "zstd"
        water["runs_count"], water["reaches"], water["steps"] = len(runs), len(self.water["reaches"]), len(self.water["steps"])
        for name in self.specs:
            raw = getattr(self, name).tobytes()
            if name in ("fine", "paint"):
                self.specs[name]["sha256"] = hashlib.sha256(raw).hexdigest()
            packed = compress_fine(raw) if name == "fine" else zlib.compress(raw, 6)
            self._write(self.specs[name]["file"], packed)
            if name in ("fine", "paint"):
                self.specs[name]["bytes"] = len(packed)
        self._write("water.bin", zlib.compress(runs.tobytes(), 6))
        for name, document in (("heights.json", self.heights), ("surface.json", self.plates), ("water.json", self.water)):
            self._write(name, json.dumps(document).encode())
        self._write("world.json", json.dumps(self.meta, indent=1).encode())
        return dict(zip(done, counts, strict=True))

    def _write(self, name, data):
        with open(os.path.join(self.folder, name), "wb") as handle:
            handle.write(data)
