from __future__ import annotations

import argparse
import copy
import json
import math
import os
import subprocess
import tempfile
import time
import zlib
from collections.abc import Callable
from concurrent.futures import FIRST_COMPLETED, wait
from concurrent.futures.process import BrokenProcessPool
from contextlib import closing, nullcontext
from dataclasses import dataclass

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.surface import cover_field
from bake.far import far_geometry as geo
from bake.far import far_levels_file as flf
from bake.far import land_drawn, land_found, land_shown
from bake.far.far_world import FILE_READS, LOADED_UNDRAWN, link_handed
from bake.planes import mouth_patch
from bake.surface import land_table
from bake.shared import keyed_table, piece_runner, pool_size, tile_pieces
from bake.shared.tile_pieces import digest_of

STEP = "far_levels"
DRIVER = "driver"
APRON = 4
LEVELS = (geo.level(2, 256, 3, APRON), geo.level(8, 256, 3, APRON), geo.level(32, 256, 3, APRON))
MARGIN_TEXELS = 2
HEIGHT_RING = 204.0
CLASS_WANDER = 9.5
CLASS_WANDER_STEP = 19.0
ROAD_CREST = 4.0
FACES_WOBBLE = 15.0
LAND_REACH = 27.0
OWNED_REACH = 8.0
FIELDS_REACH = 26.0
SEA_LOD_LEAST = 1
LOD_SLACK = 0.5
NOTES = ("cover_src",)
HARNESS = "bake/steps/far_tiles.gd"
HARNESS_DONE = "^bake step: done, its output and table parts written$"
HARNESS_BOOT_S = 300
HARNESS_TILE_S = 60
MACHINE_KEY = "FAR_TILES"
AHEAD = 4
SPARE = 2
POLL_S = 0.05
STOP_S = 20.0
NEAR_LAND = 3
CLASS_FILTER = 4.0
PLACE = geo.level(land_drawn.COARSE_TEXEL, 1024, land_drawn.MAX_DRAWS, 16)
ROOM_LEAST = 13
ROOM_REACH = 16.0
SHOWN_FILE = "classes_shown.bin"
FACES_FOUND_FILE = "faces_found.bin"
CELL = cover_field.CELL
PLACE_PICTURES = cover_field.GRASS_AT // 4 + 1
NEAR_PARTS = ("near", "cuts", "paint", "levels")


class Grid:
    def __init__(self, array, left, top, per_cell=1):
        self.array = array
        self.left = int(left)
        self.top = int(top)
        self.per_cell = int(per_cell)

    def cut(self, rect):
        c0, c1, r0, r1 = rect
        f = self.per_cell
        rows, cols = self.array.shape[:2]
        j0, j1 = min(max((r0 - self.top) * f, 0), rows), min(max((r1 - self.top) * f, 0), rows)
        i0, i1 = min(max((c0 - self.left) * f, 0), cols), min(max((c1 - self.left) * f, 0), cols)
        return self.array[j0:j1, i0:i1]


def span_of(level):
    return level["texel"] * level["tile"]


def tiles_of(land):
    rows, cols = land.array.shape[:2]
    e0, e1 = CELL * land.left - CELL / 2, CELL * (land.left + cols) - CELL / 2
    s0, s1 = CELL * land.top - CELL / 2, CELL * (land.top + rows) - CELL / 2
    keys = []
    for index, level in enumerate(LEVELS):
        span = span_of(level)
        for s in range(math.floor(s0 / span), math.ceil(s1 / span)):
            for x in range(math.floor(e0 / span), math.ceil(e1 / span)):
                if land.cut(cell_rect(level, x, s, 1)).any():
                    keys.append((index, x, s))
    return keys


def texel_points(level, x, s):
    along = (np.arange(geo.side_of(level)) - level["apron"] + 0.5) * level["texel"]
    return np.meshgrid(x * span_of(level) + along, s * span_of(level) + along)


def cell_rect(level, x, s, reach):
    span, pad = span_of(level), (MARGIN_TEXELS + level["apron"]) * level["texel"]
    c0 = math.floor((x * span - pad) / CELL + 0.5) - reach
    c1 = math.floor(((x + 1) * span + pad) / CELL + 0.5) + reach + 1
    r0 = math.floor((s * span - pad) / CELL + 0.5) - reach
    r1 = math.floor(((s + 1) * span + pad) / CELL + 0.5) + reach + 1
    return c0, c1, r0, r1


def cover_window(window, rect):
    c0, c1, r0, r1 = rect
    return window.cut(c0, r0, c1 - c0, r1 - r0)


def pictures(points, side, layers=cover_field.DRAWN_LAYERS):
    drawn = points.reshape(side, side, cover_field.LAYERS, 4)[:, :, :layers]
    return np.ascontiguousarray(drawn.transpose(2, 0, 1, 3)).tobytes()


def cover_pictures(window, key):
    level = LEVELS[key[0]]
    pe, ps = texel_points(level, key[1], key[2])
    cut = cover_window(window, cell_rect(level, key[1], key[2], cover_field.REACH))
    return pictures(cover_field.at_points(cut, pe, ps, land_table.FAR_FADE), geo.side_of(level))


def footprint(level, x, s, units):
    span, pad = span_of(level), level["apron"] * level["texel"] + units + level["texel"]
    c0 = math.floor((x * span - pad) / CELL + 0.5) - 1
    c1 = math.floor(((x + 1) * span + pad) / CELL + 0.5) + 2
    r0 = math.floor((s * span - pad) / CELL + 0.5) - 1
    r1 = math.floor(((s + 1) * span + pad) / CELL + 0.5) + 2
    return c0, c1, r0, r1


def implicit_lod(unit, texel, wander_step=0.0):
    rho = math.hypot(texel + wander_step, wander_step) / unit
    return max(0, math.ceil(math.log2(rho) + LOD_SLACK)) if rho > 0 else 0


def mip_reach(unit, lod, size):
    drift = max(int(n) - (1 << lod) * (int(n) >> lod) for n in size)
    return ((1.5 * (1 << lod) - 0.5) + drift) * unit


def reaches(level, grids):
    t = float(level["texel"])
    out = {"height": max(1.5 * t + 8.0, HEIGHT_RING), "faces": FACES_WOBBLE + t}
    if "classes" in grids:
        g = grids["classes"]
        unit = CELL / g.per_cell
        out["classes"] = CLASS_WANDER + max(ROAD_CREST, t) + mip_reach(unit, implicit_lod(unit, t, CLASS_WANDER_STEP), g.array.shape[:2])
    if "sea" in grids:
        g = grids["sea"]
        unit = CELL / g.per_cell
        out["sea"] = mip_reach(unit, max(SEA_LOD_LEAST, implicit_lod(unit, t)), g.array.shape[:2])
    for name in grids:
        if name.startswith("land."):
            out[name] = max(LAND_REACH, OWNED_REACH + t)
        elif name.startswith("fields."):
            out[name] = FIELDS_REACH
    return out


def places(value):
    if isinstance(value, dict):
        tag = value.get("#")
        if tag == "r2":
            x, y, w, h = (float(n) for n in value["v"])
            yield math.floor(x), math.ceil(x + w), -math.ceil(y + h), -math.floor(y)
        elif tag in ("v2i", "v3i"):
            x, y = int(value["v"][0]), int(value["v"][1])
            yield x, x, -y, -y
        else:
            for item in value.values():
                yield from places(item)
    elif isinstance(value, list):
        for item in value:
            yield from places(item)


def bounds(value):
    found = list(places(value))
    if not found:
        return None
    return min(f[0] for f in found), max(f[1] for f in found), min(f[2] for f in found), max(f[3] for f in found)


class Located:
    def __init__(self, items):
        self.keys = [key for key, box, _ in items]
        self.values = [value for _, _, value in items]
        held = np.array([box for _, box, _ in items], np.int64).reshape(-1, 4)
        self.c_lo, self.c_hi, self.r_lo, self.r_hi = held.T if len(held) else (np.zeros(0, np.int64),) * 4

    def meeting(self, rect):
        c0, c1, r0, r1 = rect
        hits = (self.c_lo < c1) & (self.c_hi >= c0) & (self.r_lo < r1) & (self.r_hi >= r0)
        return [(self.keys[n], self.values[n]) for n in np.flatnonzero(hits)]


class Rows:
    def __init__(self, section):
        from bake.layout import room_rows
        rooms = section.get(room_rows.ROOMS) or {}
        self.seen = {}
        for room, record in rooms.items():
            box = bounds(record.get("r"))
            self.seen[str(room)] = {"row": digest_of(record), "box": list(box) if box is not None else None}


class Reads:
    def __init__(self, land, cover, grids, rows=None, shared=None):
        self.land, self.cover, self.grids, self.rows = land, cover, grids, rows
        self.shared = dict(shared or {})

    def ctx(self):
        return {"levels": digest_of([sorted(level.items()) for level in LEVELS]), "fade": land_table.FAR_FADE, "method": land_table.FAR_METHOD,
                "field": digest_of((cover_field.VERSION, cover_field.BYTES, cover_field.REACH)),
                "bound": digest_of(sorted((name, grid.array.dtype.str, grid.array.shape, grid.left, grid.top, grid.per_cell)
                                          for name, grid in self.grids.items())), **self.shared}

    def window(self, key):
        level = LEVELS[key[0]]
        cover = cover_window(self.cover, cell_rect(level, key[1], key[2], cover_field.REACH))
        return digest_of(cover_field.digest_inputs(cover))

    def tile(self, key):
        level = LEVELS[key[0]]
        reach = reaches(level, self.grids)
        reads = {"cover_src": self.window(key)}
        for name, grid in sorted(self.grids.items()):
            reads[name] = digest_of(grid.cut(footprint(level, key[1], key[2], reach[name])))
        return reads


def drawn_bytes(level):
    return geo.side_of(level) * geo.side_of(level) * 4 * level["passes"]


@dataclass(frozen=True)
class Row:
    key: object
    name: str
    spec: dict
    size: int
    given: Callable
    made: Callable
    keep: Callable


def publish(path, data):
    with open(path + ".part", "wb") as handle:
        handle.write(data)
    os.replace(path + ".part", path)


def scratch_bytes(path):
    with open(path, "r+b") as handle:
        return handle.read()


def timed(call):
    started = time.monotonic()
    out = call()
    return out, time.monotonic() - started


class Feed:
    def __init__(self, folder, rows, driver, files=None):
        self.folder, self.rows, self.driver, self.files = folder, rows, driver, dict(files or {})
        self.left = list(rows)
        self.at = {row.name: n for n, row in enumerate(rows)}
        self.spent = {"given": 0.0, "made": 0.0, "recovery": 0.0}
        self.recovered = self.prepared = 0
        self.spoiled = []
        self.waited = None
        self.tasks = None
        self.giving, self.making, self.given = {}, {}, set()

    def cover(self, row):
        return os.path.join(self.folder, "cover_%s.bin" % row.name)

    def drawn(self, row):
        return os.path.join(self.folder, "drawn_%s.bin" % row.name)

    def work(self, what, at):
        row = self.rows[at]
        if what == "given":
            return timed(lambda: publish(self.cover(row), row.given()))
        return timed(lambda: self.reduced(row))

    def ask(self, what, row):
        if self.tasks is None:
            self.tasks = piece_runner.Tasks(STEP, self.work, len(self.rows))
        return self.tasks.give(what, self.at[row.name])

    def answered(self, what, asked, name):
        value, seconds = self.tasks.value(asked.pop(name))
        self.spent[what] += seconds
        if what == "given":
            self.prepared += 1
        return value

    def give(self):
        for name in [name for name, future in self.giving.items() if future.done()]:
            self.answered("given", self.giving, name)
        waiting = [row for row in self.left if row.name not in self.making and not os.path.exists(self.drawn(row))]
        workers = self.tasks.workers if self.tasks is not None else pool_size.workers_for(STEP, len(self.rows))
        lacking = [row for row in waiting if row.name not in self.given and not os.path.exists(self.cover(row))]
        ready = sum(row.name in self.given for row in waiting) - len(self.giving)
        room = min(workers + SPARE - len(self.giving), AHEAD * workers - ready - len(self.giving))
        for row in lacking[:max(0, room)]:
            self.giving[row.name] = self.ask("given", row)
            self.given.add(row.name)

    def reduced(self, row):
        raw = scratch_bytes(self.drawn(row))
        return row.made(raw) if len(raw) == row.size else None

    def take(self):
        for row in self.left:
            if row.name not in self.making and row not in self.spoiled and os.path.exists(self.drawn(row)):
                self.making[row.name] = self.ask("made", row)
        for name in [name for name, future in self.making.items() if future.done()]:
            self.kept(self.rows[self.at[name]], self.answered("made", self.making, name))

    def kept(self, row, data):
        if data is None:
            self.spoiled.append(row)
            return
        row.keep(data)
        self.left.remove(row)
        os.remove(self.drawn(row))
        os.remove(self.cover(row))

    def finish(self):
        try:
            self.take()
            while self.making:
                wait(self.making.values(), return_when=FIRST_COMPLETED)
                self.take()
            for name in [name for name, future in self.giving.items() if future.done()]:
                self.answered("given", self.giving, name)
        except BrokenProcessPool:
            self.finish_alone()
            return "a worker died"
        return ""

    def finish_alone(self):
        made = [name for name, future in self.making.items() if future.done() and future.exception() is None]
        for name in made:
            self.kept(self.rows[self.at[name]], self.answered("made", self.making, name))
        self.close()
        self.making.clear()
        self.giving.clear()
        before = len(self.left)
        started = time.monotonic()
        for row in list(self.left):
            if os.path.exists(self.drawn(row)) and os.path.getsize(self.drawn(row)) == row.size:
                self.kept(row, self.reduced(row))
        self.recovered = before - len(self.left)
        self.spent["recovery"] = time.monotonic() - started

    def close(self):
        if self.tasks is not None:
            self.tasks.close()
            self.tasks = None

    def turn(self, driver):
        if driver != self.driver:
            return False
        self.take()
        if self.spoiled:
            return False
        self.give()
        return True


def moved_rooms(record):
    held = []
    for room in getattr(record, "moved", {}).get("rooms", ()):
        boxes = [r["box"] for r in (record.prev["room"].get(room), record.new["room"].get(room)) if r and r.get("box")]
        held.extend((room, box, None) for box in boxes)
    return Located(held)


def plan_report(record, keys, names, say=print):
    dirty = [k for k in keys if names[k] in record.dirty]
    counts = tile_pieces.reason_counts(record)
    moved = getattr(record, "moved", {"ctx": [], "rooms": []})
    say("far levels plan: %d of %d tiles to draw; reasons (tiles each): %s" % (
        len(dirty), len(keys), "; ".join("%s %d" % kv for kv in sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))) or "none"))
    say("far levels plan: changed: ctx %s; %d rooms %s" % (",".join(moved["ctx"]) or "same", len(moved["rooms"]),
                                                         " ".join(moved["rooms"][:40]) + (" ..." if len(moved["rooms"]) > 40 else "")))
    say("far levels plan: this run draws on %s; the kept tiles were drawn on %s" % (
        record.new["ctx"][DRIVER], record.prev["ctx"].get(DRIVER) or "no recorded driver"))
    rooms = moved_rooms(record)
    for k in dirty:
        level = LEVELS[k[0]]
        near = sorted({room for room, _ in rooms.meeting(footprint(level, k[1], k[2], FIELDS_REACH))})
        say("  %s texel %d: %s%s" % (names[k], level["texel"], "; ".join(record.why.get(names[k], [])),
                                    "; rooms changed here: " + " ".join(near) if near else ""))
    return dirty


class TileFiles:
    def __init__(self, reads, folder, say=print):
        self.reads, self.folder, self.say = reads, folder, say
        self.digests = {}
        os.makedirs(folder)

    def cover(self, key):
        return os.path.join(self.folder, "cover_%s.bin" % geo.tile_name(key))

    def write_cover(self, key):
        made = cover_pictures(self.reads.cover, key)
        publish(self.cover(key), zlib.compress(made, 1))
        return digest_of(made)

    def work_out(self, keys):
        todo = [key for key in keys if key not in self.digests]
        if not todo:
            return
        started = time.monotonic()
        piece_runner.as_done(self.write_cover, todo, pool_size.workers_for(STEP, len(todo)), self.digests.__setitem__, step=STEP, min_items=2)
        self.say("  far levels: %d cover fields worked out in %.1f s on %d workers" % (len(todo), time.monotonic() - started, piece_runner.RUNS[-1][2]))

    def compressed(self, raw):
        return zlib.compress(raw, 6)


def digested(what, places, inputs, say):
    out, seconds = timed(lambda: {name: inputs(at) for name, at in places.items()})
    say("  far levels: the inputs of %d %s digested in %.1f s" % (len(out), what, seconds))
    return out


def tile_inputs(reads, keys, names, record, files):
    out, moved = digested("far tiles", {names[k]: k for k in keys}, reads.tile, files.say), []
    for k in keys:
        now = out[names[k]]
        prev = record.prev["tile_in"].get(names[k])
        if prev is not None and prev.get("cover_src") == now["cover_src"] and "field" in prev:
            now["field"] = prev["field"]
        elif prev is not None and names[k] in record.has_tile:
            moved.append(k)
    files.work_out(moved)
    for k in moved:
        out[names[k]]["field"] = files.digests[k]
    return out


class FarTiles:
    def __init__(self, reads, keys, folder, driver, store, say):
        self.reads, self.keys, self.say = reads, keys, say
        self.names = {key: geo.tile_name(key) for key in keys}
        self.files = TileFiles(reads, folder, say)
        self.drawn = {}
        self.record = tile_pieces.TileRecords(STEP, store=store)
        self.record.plan([self.names[k] for k in keys], rooms=reads.rows.seen if reads.rows is not None else {},
                         ctx=dict(reads.ctx(), **{DRIVER: driver}), tile_in=tile_inputs(reads, keys, self.names, self.record, self.files),
                         rooms_decide=False, notes=NOTES)

    def report(self):
        return plan_report(self.record, self.keys, self.names, self.say)

    def rows(self):
        dirty = self.record.dirty
        kept = self.record.kept_bytes([self.names[k] for k in self.keys if self.names[k] not in dirty])
        self.todo = [k for k in self.keys if self.names[k] not in kept]
        self.replayed = {k: kept[self.names[k]] for k in self.keys if k not in set(self.todo)}
        self.files.work_out(self.todo)
        return [self.row(k) for k in self.todo]

    def row(self, key):
        level = LEVELS[key[0]]
        spec = {"name": self.names[key], "level": key[0], "x": key[1], "s": key[2], **level}
        return Row(key, self.names[key], spec, drawn_bytes(level), None, self.files.compressed, lambda data: self.keep(key, data))

    def keep(self, key, data):
        name = self.names[key]
        self.record.new["tile_in"][name]["field"] = self.files.digests[key]
        self.drawn[key] = data
        self.record.keep(name, data)

    def finish(self):
        self.say("  far levels (pieces, %s): %s" % (STEP, tile_pieces.summary(self.record, {self.names[k] for k in self.todo}, list(self.replayed))))
        self.record.finish({self.names[k]: None for k in self.replayed})
        return {**self.drawn, **self.replayed}


class MiniRecords(tile_pieces.TileRecords):
    def kind(self, name):
        return self.step if name == "tile" else "%s_%s" % (self.step, name)


@dataclass(frozen=True)
class Mini:
    space: str
    corner: tuple
    size: tuple
    laid: object
    at: tuple


def cells_round(corner, units, pad):
    c0, r0 = (math.floor((at - pad) / CELL + 0.5) for at in corner)
    c1, r1 = (math.floor((at + size + pad) / CELL + 0.5) + 1 for at, size in zip(corner, units, strict=True))
    return c0, c1, r0, r1


def near_window(corner, units):
    c0, c1, r0, r1 = cells_round(corner, units, 0.0)
    return c0 - NEAR_LAND, r0 - NEAR_LAND, max(c1 - c0, r1 - r0) + 2 * NEAR_LAND


def minis_of(shown, footprints, box):
    per = shown.shape[1] // (box["east"] - box["west"] + 1)
    unit = CELL / per
    first = (CELL * box["west"] - CELL / 2, -CELL * box["north"] - CELL / 2)
    found = []
    for footprint in footprints:
        laid = land_shown.with_miniature(shown, footprint, box)
        rows, cols = land_shown.own_box(shown, footprint, box)
        moved = land_shown.changed(shown[rows, cols], laid[rows, cols])
        if moved is None:
            continue
        at = (moved[0] + cols.start, moved[1] + rows.start, moved[2] + cols.start, moved[3] + rows.start)
        grow = CLASS_WANDER + CLASS_FILTER
        low = [math.floor((first[k] + unit * at[k] - grow) / 2.0) for k in (0, 1)]
        high = [math.ceil((first[k] + unit * at[k + 2] + grow) / 2.0) for k in (0, 1)]
        found.append(Mini(footprint.space, tuple(low), (high[0] - low[0], high[1] - low[1]), laid[at[1]:at[3], at[0]:at[2]].copy(), at))
    return found


class NearLand:
    found = None

    def __init__(self, reads, points, shown, footprints, box, tiles):
        self.reads, self.points, self.box = reads, points, box
        self.shown = shown
        per = shown.shape[1] // (box["east"] - box["west"] + 1)
        self.classes = Grid(shown, box["west"], -box["north"], per)
        self.grids = dict({name: grid for name, grid in reads.grids.items() if name != "height"}, classes=self.classes)
        self.coarse = reads.grids.get("height")
        self.tiles = list(tiles)
        self.minis = minis_of(shown, footprints, box)

    def ctx(self):
        return dict(self.reads.shared, method=land_table.FAR_METHOD, tone=digest_of((land_drawn.draws(True), land_drawn.draws(False), land_drawn.reduces((1.0, 1.0), True), land_drawn.reduces((1.0, 1.0), False))),
                    level=digest_of(sorted(PLACE.items())), place=digest_of((land_table.PLACE_SET, land_table.PLACE_GLOBALS, land_table.FAR_SET)),
                    field=digest_of((cover_field.VERSION, cover_field.BYTES, cover_field.REACH, PLACE_PICTURES)),
                    bound=digest_of(sorted((name, grid.array.dtype.str, grid.array.shape, grid.left, grid.top, grid.per_cell)
                                           for name, grid in self.grids.items())))

    def cover(self, corner, units):
        return cover_window(self.reads.cover, cells_round(corner, units, MARGIN_TEXELS * PLACE["texel"] + cover_field.REACH * CELL))

    def inputs(self, corner, units, classes=None):
        cover = self.cover(corner, units)
        out = {"cover_src": digest_of(cover_field.digest_inputs(cover))}
        reach = dict(reaches(PLACE, self.grids), classes=CLASS_WANDER + CLASS_FILTER)
        grids = self.grids if classes is None else dict(self.grids, classes=classes)
        for name, grid in sorted(grids.items()):
            out[name] = digest_of(grid.cut(cells_round(corner, units, reach[name] + PLACE["texel"])))
        if self.coarse is not None:
            out["height"] = digest_of(self.coarse.cut(cells_round(corner, units, HEIGHT_RING)))
        out.update(zip(NEAR_PARTS, (digest_of(part) for part in self.points.window(*near_window(corner, units))), strict=True))
        return out

    def given(self, corner, units):
        side = int(max(units) / PLACE["texel"])
        along = (np.arange(side) + 0.5) * PLACE["texel"]
        pe, ps = np.meshgrid(corner[0] + along, corner[1] + along)
        field = pictures(cover_field.at_points(self.cover(corner, (max(units),) * 2), pe, ps, land_table.NEAR_FADE), side, PLACE_PICTURES)
        near = b"".join(part.tobytes() for part in self.points.window(*near_window(corner, units)))
        return zlib.compress(field + near, 1)

    def rooms(self, corner, units):
        grounds = self.grids["fields.grounds"]
        return bool((grounds.cut(cells_round(corner, units, ROOM_REACH))[..., 3] >= ROOM_LEAST).any())

    def with_found(self, patches):
        if not patches:
            return None
        found = copy.copy(self)
        found.points = land_found.points_found(self.points, patches)
        faces = self.grids["faces"]
        found.grids = dict(self.grids, faces=Grid(land_found.faces_found(faces.array, patches), faces.left, faces.top, faces.per_cell))
        shapes = [land_found.geometry(patches[name], self.box) for name in sorted(patches)]
        found.tiles = [key for key in self.tiles if any(land_found.meets(key, shape) for shape in shapes)]
        return found

    def files(self):
        out = {SHOWN_FILE: zlib.compress(self.shown.tobytes(), 1), **{mini_file(n): mini.laid.tobytes() for n, mini in enumerate(self.minis)}}
        if self.found is not None:
            out[FACES_FOUND_FILE] = np.ascontiguousarray(self.found.grids["faces"].array).tobytes()
        return out


def mini_file(at):
    return "mini_%d.bin" % at


def place_name(key):
    return "%d_%d" % key


def place_spec(kind, name, corner, units, rooms):
    left, top, cells = near_window(corner, units)
    return {"kind": kind, "name": name, "window": [left - 0.5, 0.5 - top, cells], **PLACE, "units": list(units), "rooms": rooms,
            "draws": land_drawn.draws(rooms), "reduces": land_drawn.reduces(units, rooms)}


def reduced(units, rooms):
    def made(raw):
        return land_drawn.pack(land_drawn.reduce(raw, units, rooms))
    return made


def drawn_size(units, rooms):
    return land_drawn.bytes_of(land_drawn.reduces(units, rooms))


def tile_place(key):
    pad = PLACE["apron"] * PLACE["texel"]
    return tuple(span_of(PLACE) * at - pad for at in key), (geo.side_of(PLACE) * PLACE["texel"],) * 2


class PlaceTiles:
    inner = None

    def __init__(self, near, driver, store, say):
        self.near, self.say = near, say
        self.at = {place_name(key): (key, "place", near) for key in near.tiles}
        if near.found is not None:
            self.at.update({land_found.name_of(key): (key, "found", near.found) for key in near.found.tiles})
        self.record = tile_pieces.TileRecords(land_drawn.STEP, store=store)
        self.record.plan(list(self.at), ctx=dict(near.ctx(), **{DRIVER: driver}),
                         tile_in=digested("near tiles", self.at, lambda at: at[2].inputs(*tile_place(at[0])), say))

    def rows(self):
        return [self.row(name) for name in self.at if name in self.record.dirty]

    def row(self, name):
        key, kind, source = self.at[name]
        corner, units = tile_place(key)
        rooms = source.rooms(corner, units)
        spec = dict(place_spec(kind, "place_" + name, corner, units, rooms), x=key[0], s=key[1])
        return Row(name, spec["name"], spec, drawn_size(units, rooms), lambda: source.given(corner, units), reduced(units, rooms),
                   lambda data: self.keep(name, data))

    def keep(self, name, data):
        if self.inner is not None:
            self.record.d.run.take(self.inner.record.d.run.code())
        self.record.keep(name, data)

    def report(self):
        self.say("land drawn plan: %d of %d %s to draw" % (len(self.record.dirty), len(self.at), self.record.step))
        return sorted(self.record.dirty)

    def finish(self):
        self.record.finish({name: None for name in self.at if name not in self.record.dirty})
        self.say("  land drawn (pieces, %s): %s" % (self.record.step, tile_pieces.summary(
            self.record, self.record.dirty, [name for name in self.at if name not in self.record.dirty])))


class MiniTiles(PlaceTiles):
    def __init__(self, near, driver, store, say):
        self.near, self.say = near, say
        self.at = {mini.space: (n, tuple(2.0 * v for v in mini.corner), tuple(2.0 * v for v in mini.size)) for n, mini in enumerate(near.minis)}
        self.record = MiniRecords(land_drawn.MINI, store=store, beside=("box",))
        self.record.plan(list(self.at), ctx=dict(near.ctx(), **{DRIVER: driver}),
                         tile_in=digested("miniatures", self.at, lambda at: near.inputs(at[1], at[2], self.classes(near.minis[at[0]])), say))

    def classes(self, mini):
        laid = self.near.shown.copy()
        laid[mini.at[1]:mini.at[3], mini.at[0]:mini.at[2]] = mini.laid
        return Grid(laid, self.near.classes.left, self.near.classes.top, self.near.classes.per_cell)

    def row(self, name):
        n, corner, units = self.at[name]
        mini = self.near.minis[n]
        spec = dict(place_spec("mini", "mini_%d" % n, corner, units, False), corner=list(mini.corner), size=list(mini.size), classes=mini_file(n),
                    classes_at=list(mini.at[:2]), classes_size=[mini.at[2] - mini.at[0], mini.at[3] - mini.at[1]])
        box = {"corner": list(mini.corner), "size": list(mini.size)}
        return Row(name, spec["name"], spec, drawn_size(units, False), lambda: self.near.given(corner, units), reduced(units, False),
                   lambda data: self.record.keep(name, data, beside={"box": box}))


def draw_step(reads, keys, draw, folder, store=None, say=print, plan_only=False, near=None):
    started = time.monotonic()
    driver = draw.driver(folder)
    say("  far levels: Godot named the driver in %.1f s: %s" % (time.monotonic() - started, driver))
    tiles = os.path.join(folder, "tiles")
    sets, rows = [], []
    try:
        sets.append(FarTiles(reads, keys, tiles, driver, store, say))
        if not plan_only:
            rows += sets[0].rows()
        for made in (PlaceTiles, MiniTiles) if near is not None else ():
            sets.append(made(near, driver, store, say))
            if not plan_only:
                rows += sets[-1].rows()
        if near is not None:
            sets[1].inner = sets[2]
        if plan_only:
            reports = [part.report() for part in sets]
            return reports[0]
        if rows:
            draw_rows(draw, Feed(tiles, rows, driver, near.files() if near is not None else None), say)
        started = time.monotonic()
        drawn = sets[0].finish()
        for part in sets[1:]:
            part.finish()
        say("  far levels: %d drawn tiles kept in the store in %.1f s" % (len(rows), time.monotonic() - started))
        return drawn
    finally:
        for part in reversed(sets):
            part.record.close()


def draw_rows(draw, feed, say):
    try:
        (drew, failure), elapsed = timed(lambda: draw(feed))
        if drew == feed.driver:
            died = feed.finish()
            failure = failure or died
    finally:
        feed.close()
    count = len(feed.rows)
    done = count - len(feed.left)
    say("  far levels: Godot and the card drew %d of %d tiles in %.1f s on %s" % (done, count, elapsed, drew or "no driver"))
    say("  far levels: Godot %s for an input" % ("waited %.1f s of them" % feed.waited if feed.waited is not None else "did not say how long it waited"))
    say("  far levels: %d near inputs worked out by the workers in %.1f s of theirs" % (feed.prepared, feed.spent["given"]))
    say("  far levels: %d tiles compressed by the workers in %.1f s of theirs" % (done - feed.recovered, feed.spent["made"]))
    if feed.recovered:
        say("  far levels: drawn tiles recovered and kept by the parent: %d in %.1f s" % (feed.recovered, feed.spent["recovery"]))
    if drew != feed.driver:
        failure = "it drew on %s, the run was planned on %s, so none of its tiles is kept" % (drew or "no driver", feed.driver)
    if failure or feed.left:
        raise RuntimeError("far levels: the harness drew %d of %d tiles and failed (%s); the %d drawn on %s are kept, a rerun draws the %d left"
                           % (count - len(feed.left), count, failure or "no reason given", count - len(feed.left), feed.driver, len(feed.left)))


def pack(drawn, store=None, say=print):
    from bake.far import far_packed
    return far_packed.pack_step(LEVELS, drawn, store, say)


def build(reads, draw, store=None, say=print, plan_only=False, near=None):
    from bake.shared import paths
    with tempfile.TemporaryDirectory(dir=paths.scratch()) as folder:
        drawn = draw_step(reads, tiles_of(reads.land), draw, folder, store, say, plan_only, near)
    if plan_only:
        return drawn
    return pack(drawn, store, say)


def export(out_dir, blobs, say=print):
    os.makedirs(out_dir, exist_ok=True)
    parts = flf.write(out_dir, LEVELS, blobs)
    say("  far levels: %d tiles in %s" % (len(blobs), ", ".join("%s %.1f MB" % (p["file"], p["bytes"] / 1e6) for p in parts)))


def machine_allows():
    from bake.shared import paths
    return paths.machine(MACHINE_KEY, "off") == "on"


def machine_refusal(todo=None):
    if machine_allows():
        return ""
    what = "%d tiles to draw and this machine draws none" % todo if todo is not None else "this machine draws no far tiles"
    return "far levels: %s (machine.conf %s=on, a capture-class GPU; tools/machine.sh --show)" % (what, MACHINE_KEY)


def raster_grids(meta, raw):
    from bake.far import far_rasters
    width, height = int(meta["width"]), int(meta["height"])
    left, top = int(meta["west"]), -int(meta["north"])
    out = {"fields." + name: Grid(np.frombuffer(raw[name], np.uint8).reshape(height, width, far_rasters.DEPTH), left, top)
           for name in far_rasters.FIELDS}
    return out


class Pieces:
    def __init__(self, input_dir, store, map_path=None):
        from bake.far import far_rasters
        from bake.land_inputs import land_inputs
        from bake.layout import room_rows
        from bake.shared import paths
        from bake.shared.store import Store, store_path
        source = closing(Store(store_path(), create=False)) if store is None else nullcontext(store)
        with source as handle:
            state = room_rows.read(handle.reader())
            self.land, images = land_inputs.from_pieces(input_dir, handle, map_path or paths.map_path())
            meta, raw = far_rasters.read(handle)
        self.rows = state[room_rows.SECTION]
        box = self.land.box
        held = tuple(int(meta[k]) for k in ("west", "north", "width", "height"))
        if held != (box.west, box.north, box.wide, box.deep):
            raise RuntimeError("far levels: the far rasters are of the box %s, the land's is %s: step 8g runs again"
                               % (held, (box.west, box.north, box.wide, box.deep)))
        self.grids = {"land." + name: Grid(image, box.west, -box.north) for name, image in images.items()}
        self.grids.update(raster_grids(meta, raw))
        self.files = dict(far_rasters.files(meta, raw), **{land_inputs.FILE: land_inputs.file_bytes(self.land, images)})

    def shared(self):
        from bake.land_inputs import land_inputs
        return {"land.format": digest_of((land_inputs.FORMAT, land_inputs.VERSION, self.land.box.key(), self.land.said)),
                "land.palette": digest_of(sorted(self.land.palette.items()))}


def picture_sums(project=PROJECT):
    out = {}
    for rel in land_table.GROUND_MAPS.values():
        for name in (rel, rel + ".import"):
            path = os.path.join(project, name)
            if not os.path.exists(path):
                raise SystemExit("far levels: the ground picture %s is missing; the far tiles draw with it" % name)
            with open(path, "rb") as handle:
                out["asset." + name] = digest_of(handle.read())
    return out


def harness_seconds(tiles):
    return HARNESS_BOOT_S + tiles * HARNESS_TILE_S


def harness_tail(run_out, lines=25):
    said = []
    for name in ("meta.txt", "godot.log"):
        path = os.path.join(run_out, name)
        if os.path.exists(path):
            with open(path, errors="replace") as handle:
                said.append("far levels: the end of the harness's %s:\n%s" % (name, "".join(handle.readlines()[-lines:])))
    return "\n".join(said) if said else "far levels: the harness left no log in %s" % run_out


class GodotDraw:
    def __init__(self, input_dir, inputs, say=print):
        self.input_dir, self.inputs, self.say = input_dir, inputs, say

    def driver(self, folder):
        refusal = machine_refusal()
        if refusal:
            raise SystemExit(refusal)
        driver, failure = self.run(Feed(os.path.join(folder, "driver"), [], None))
        if failure or not driver:
            raise RuntimeError("far levels: the harness named no GPU driver (%s); the tiles are keyed by the driver that draws them"
                               % (failure or "no driver.json"))
        return driver

    def __call__(self, feed):
        refusal = machine_refusal(len(feed.rows))
        if refusal:
            raise SystemExit(refusal)
        return self.run(feed)

    def lay(self, feed):
        os.makedirs(feed.folder, exist_ok=True)
        if feed.rows:
            link_handed(self.input_dir, feed.folder)
            for name, data in {**self.inputs, **feed.files}.items():
                with open(os.path.join(feed.folder, name), "wb") as handle:
                    handle.write(data)
        with open(os.path.join(feed.folder, "jobs.json"), "w") as handle:
            json.dump({"tiles": [row.spec for row in feed.rows]}, handle)

    def named(self, jobs):
        path = os.path.join(jobs, "driver.json")
        if not os.path.exists(path):
            return ""
        with open(path) as handle:
            return json.load(handle).get("driver", "")

    def waited(self, jobs):
        path = os.path.join(jobs, "waited.json")
        if not os.path.exists(path):
            return None
        with open(path) as handle:
            return json.load(handle)["input_wait_s"]

    def watch(self, process, feed):
        while process.poll() is None:
            driver = self.named(feed.folder)
            if driver and feed.rows and not feed.turn(driver):
                self.stop(process, feed.folder)
                break
            time.sleep(POLL_S)
        return process.wait()

    def stop(self, process, jobs):
        with open(os.path.join(jobs, "stop"), "w"):
            pass
        try:
            process.wait(STOP_S)
        except subprocess.TimeoutExpired:
            process.terminate()
            process.wait()

    def run(self, feed):
        jobs = feed.folder
        self.lay(feed)
        data = os.path.join(jobs, "data")
        os.makedirs(data)
        limit = harness_seconds(len(feed.rows))
        run_out = os.path.join(jobs, "run")
        command = ["tools/headless_gpu_run.sh", "--gpu=auto", "--method=" + land_table.FAR_METHOD, "--out=" + run_out, "--data=" + data,
                   "--timeout=%d" % limit, "--done=" + HARNESS_DONE, "--",
                   "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
        parts = os.path.join(jobs, "parts")
        env = keyed_table.godot_env(parts, dict(os.environ, GODOT_SLOT_TIMEOUT=str(limit), GODOT_SLOT_UNCAPPED="1"))
        process = subprocess.Popen(["tools/godot_slot.sh"] + command, cwd=PROJECT, env=env)
        try:
            status = self.watch(process, feed)
            failure = "" if status == 0 else "the harness exited %d" % status
        except KeyboardInterrupt:
            self.stop(process, jobs)
            failure = "interrupted"
        except BaseException:
            self.stop(process, jobs)
            raise
        if not failure:
            try:
                keyed_table.hand(keyed_table.godot_parts(parts, 1))
            except keyed_table.PartsLost as lost:
                failure = str(lost)
        if failure:
            self.say(harness_tail(run_out))
        feed.waited = self.waited(jobs)
        return self.named(jobs), failure


class Handed:
    def __init__(self, world):
        self.world = world
        self.meta = self.spec("world.json")
        self.box = self.meta["box"]
        self.left, self.top = self.box["west"], -self.box["north"]

    def spec(self, name):
        return self.world.json(self.named(name))

    def raster(self, spec, depth=None, dtype=np.uint8):
        from bake.shared import world_io
        self.named(spec["file"])
        return world_io.read_raster(self.world, spec, dtype, depth)

    def named(self, name):
        if name not in FILE_READS:
            raise KeyError("far levels: %s is no file the far step may read (FILE_READS)" % name)
        return name

    def cover(self):
        tex = self.raster(self.meta["surface"]["cover"], 4)
        return cover_field.Window.from_cover(tex, self.box, self.meta["surface"]["cover"].get("plots", ()))

    def sea(self):
        return self.raster(self.spec("sea_mask.json"))

    def land(self):
        rows, cols = self.box["north"] - self.box["south"] + 1, self.box["east"] - self.box["west"] + 1
        sea = self.sea()
        per = sea.shape[0] // rows
        return Grid((sea.reshape(rows, per, cols, per) < 255).any(axis=(1, 3)), self.left, self.top)

    def grids(self):
        from bake.shared import world_io
        meta, surface = self.meta, self.meta["surface"]
        per = meta["classes"]["texels_per_room"]
        self.named(meta["height"]["file"])
        classes = self.raster(meta["classes"], 4)
        sea = self.sea()
        out = {
            "height": Grid(world_io.read_coarse(self.world, meta), self.left, self.top, meta["height"]["texels_per_room"]),
            "classes": Grid(classes, self.left, self.top, per),
            "faces": Grid(self.raster(surface["faces"], 2), self.left, self.top, surface["faces"]["per_cell"]),
        }
        if sea.shape == classes.shape[:2]:
            out["sea"] = Grid(sea, self.left, self.top, per)
        return out

    def shared(self):
        return {"box": digest_of(sorted(self.box.items())), "detail_baked": bool(self.meta["height"].get("detail_baked", False))}


def points_of(handed, store):
    from bake.shared import land_codecs, land_samples, world_io
    surface = handed.meta["surface"]
    for name in ("height_fine.bin", "water.bin", "water_sheet.bin"):
        handed.named(name)
    fine = world_io.read_fine_grid(handed.world, handed.meta)
    sheet = surface["water_sheet"]
    raw = zlib.decompress(handed.world.read_bytes(handed.named(sheet["file"])))
    levels = land_shown.water_levels(world_io.read_runs(handed.world), handed.spec("water.json")["reaches"],
                                     land_codecs.decode_sheet(raw, int(sheet["runs_count"]), int(sheet["points"])), fine.shape)
    return land_shown.Points(handed.box, fine, land_samples.load_cuts(handed.world),
                             land_shown.painted(store.reader().all_bytes(land_shown.PAINT_KIND), fine.shape), levels)


def shown_classes(handed, layout, points):
    from bake.edge_land.land_cells import CellFile
    from bake.inputs import regions
    from bake.shared import land_samples
    box = handed.box
    cells = CellFile(handed.world)
    classes = handed.raster(handed.meta["classes"], 4)
    filler = keyed_table.column(keyed_table.load(regions.REGIONS)["regions"], "filler")
    world = land_shown.forest_world(layout["forest"], filler, land_shown.taken_cells(layout),
                                    lambda x, y: bool(cells.land(np.array([x]), np.array([y]))[0]), classes, box,
                                    lambda cell: land_samples.sample_drawn(points.heights, points.cuts, box, cell[0], cell[1]))
    return land_shown.forested(classes, land_shown.band(world), filler, box)


def outdoor_cells(grid):
    rows, columns = np.nonzero(grid.array.any(-1))
    return [(int(c) + grid.left, -(int(r) + grid.top)) for r, c in zip(rows, columns, strict=True)]


def near_of(handed, reads, store, say=print):
    from bake.layout import baked_layout
    started = time.monotonic()
    held = baked_layout.read(store.reader(), land_shown.LAYOUT)["layout"]
    layout = {name: baked_layout.plain(value) for name, value in held.items()}
    points = points_of(handed, store)
    tiles = geo.near_tiles(reads.land, outdoor_cells(reads.grids["fields.grounds"]))
    near = NearLand(reads, points, shown_classes(handed, layout, points), land_shown.footprints(layout), handed.box, tiles)
    near.found = near.with_found(store.reader().all(mouth_patch.PIECES))
    say("  land drawn: %d near tiles drawn once more for the mouths hidden on their face" % (len(near.found.tiles) if near.found is not None else 0))
    say("  land drawn: %d near tiles and %d miniatures over the shown land, read in %.1f s" % (len(near.tiles), len(near.minis), time.monotonic() - started))
    return near


def reads_of(handed, pieces, pictures):
    return Reads(handed.land(), handed.cover(), dict(handed.grids(), **pieces.grids), Rows(pieces.rows),
                 dict(handed.shared(), **pieces.shared(), **pictures))


def run(input_dir, out_dir, store=None, map_path=None, say=print, plan_only=False):
    from bake.shared import world_io
    from bake.shared.store import Store, store_path
    started = time.monotonic()
    handed = Handed(world_io.WorldFolder(input_dir))
    pieces = Pieces(input_dir, store, map_path)
    reads = reads_of(handed, pieces, picture_sums())
    say("  far levels: the land, its rasters and the room rows read in %.1f s" % (time.monotonic() - started))
    with closing(Store(store_path(), create=False)) if store is None else nullcontext(store) as source:
        near = near_of(handed, reads, source, say)
    blobs = build(reads, GodotDraw(input_dir, pieces.files, say), store=store, say=say, plan_only=plan_only, near=near)
    if plan_only:
        return blobs
    export(out_dir, blobs, say)


def main(argv=None):
    parser = argparse.ArgumentParser(description="python3 -m bake.far.far_levels --in=DIR --out=DIR: draw the far levels of the land in DIR and write far_levels.<n>.bin into the out folder")
    parser.add_argument("--in", dest="input_dir", default=None)
    parser.add_argument("--out", default=None)
    parser.add_argument("--map", default=None)
    parser.add_argument("--machine", action="store_true", help="draw nothing: exit 1 with one line where this machine draws no far tiles")
    parser.add_argument("--plan", action="store_true", help="draw and write nothing: list the tiles a run would draw, each with the parts and rooms that changed")
    args = parser.parse_args(argv)
    if args.machine:
        refusal = machine_refusal()
        if refusal:
            raise SystemExit(refusal)
        return
    if args.plan:
        if not args.input_dir:
            parser.error("--in is required")
        run(args.input_dir, None, map_path=args.map, plan_only=True)
        return
    if not args.input_dir or not args.out:
        parser.error("--in and --out are required")
    run(args.input_dir, args.out, map_path=args.map)


if __name__ == "__main__":
    main()
