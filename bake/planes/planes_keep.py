#!/usr/bin/env python3
"""The planes tiles' outcomes as pieces of the bake store, replayed where nothing a tile reads changed (FEAT.517, worker B2; FEAT.163 step 3
was the keep folder this replaced).

A release's planes stage (tools/planes_faces_stage.py) solves its tiles in order, each on the land the tiles before it left, and
commits each outcome (planes_region.run()'s report and result) into the world. An outcome names its reaches and steps by its
own numbers; the commit gives them their ids in water.json (planes_faces._write_world(): `base + n`), so an outcome committed again
on a world whose earlier tiles added more or fewer reaches is numbered as it would be there. PieceKeep (under world_bake --tile-pieces)
replays a tile whose input pieces are unchanged (bake/shared/tile_pieces.py) and whose earlier neighbours did in its reach what they did when it was
solved (bake/planes/tile_cut.py); no land is laid to know it. NoKeep solves every tile. Everything after the tiles (the
massifs, the word cliffs, the join, the contract, the face kinds) runs again on the world so made.
"""
from __future__ import annotations

import collections.abc
import json
import os
import pickle
import shutil
import zlib

import numpy as np

from bake.planes.named import rooms_named
from bake.planes.planes_faces import COURSE_READ, MARGIN, READ_CELLS, runs_in, window_points


class NoKeep:
    """The stage without the store: every tile solved, nothing kept (the same face to planes_faces_stage.run_in() as PieceKeep)."""
    keep = None

    def __init__(self):
        self.reuse = set()

    def replay(self, k):
        return None

    def save(self, k, outcome):
        pass

    def committed(self, k):
        pass

    def failed(self, k):
        pass


def tile_key(cells):
    return "%d_%d_%d_%d" % tuple(int(v) for v in cells)


ROOM, ROOMS_IN, PAIRS, CELLS, GRID, RUNS, WHOLE, NOT_READ, APART = "room", "rooms_in", "pairs", "cells", "grid", "runs", "whole", "not_read", "apart"
FAILED = "failed"


def not_read(reader):
    return (NOT_READ, reader)


def apart(how):
    return (APART, how)


TILE_READS = {
    "in.box": WHOLE,
    "in.texels": WHOLE,
    "in.coarse": GRID,
    "in.water": GRID,
    "in.detail": WHOLE,
    "in.specs": ROOM,
    "in.land_rooms": ROOM,
    "in.info": ROOM,
    "in.fixed": ROOM,
    "in.deathtraps": ROOM,
    "in.realised": ROOM,
    "in.realised_over_cellars": ROOM,
    "in.lifted": ROOM,
    "in.map": ROOM,
    "in.deck_fronts": ROOM,
    "in.open_sides": ROOM,
    "in.canyon_members": ROOM,
    "in.sea_rooms": ROOM,
    "in.sea_water": ROOM,
    "in.water_held": ROOM,
    "in.miniatures": ROOM,
    "in.under_water": ROOM,
    "in.ridges": ROOMS_IN,
    "in.lakes": ROOMS_IN,
    "in.entrances": ROOMS_IN,
    "in.falls": ROOMS_IN,
    "in.canyon_gorges": ROOMS_IN,
    "in.sea_cliffs": ROOMS_IN,
    "in.houses": ROOMS_IN,
    "in.sockets": ROOMS_IN,
    "in.summits": WHOLE,
    "in.rivers": WHOLE,
    "in.mountain": WHOLE,
    "in.sea_level": WHOLE,
    "in.way_down_reach": WHOLE,
    "in.way_hole_margin": WHOLE,
    "in.land_cells": CELLS,
    "in.room_cells": CELLS,
    "in.levels": not_read("tools/room_planes.py (the whole map's plane solve); reaches a tile as `plane`"),
    "in.water_of_the_land": not_read("tools/room_planes.py (a land room keeps its own floor); reaches a tile as `plane`"),
    "in.fine_old": not_read("bake/surface/surface_bake.py solve_all (the surface's land before it)"),
    "in.waded": not_read("tools/planes_faces_stage.py run_in; reaches a tile as pc.waded"),
    "in.house_sizes": WHOLE,
    "in.sockets_refused": not_read("bake/surface/surface_bake.py build (surface.json sockets)"),
    "in.floor_sockets": not_read("bake/surface/surface_bake.py build (surface.json sockets)"),
    "pc.world": apart("a folder: the tiles read its documents, keyed as heights.* and water.*"),
    "pc.world_out": apart("the folder the stage writes"),
    "pc.out": apart("the stage's scratch folder"),
    "pc.mapxml": apart("the map: its rooms reach the tiles as in.map"),
    "pc.keep": apart("the stage's keep object"),
    "pc.regions": apart("the tiles themselves: `tiles`"),
    "pc.global_planes": apart("the room planes: `plane`"),
    "pc.sea": GRID,
    "pc.aprons": WHOLE,
    "pc.hold": ROOM,
    "pc.rock_edges": ROOM,
    "pc.side_facts": ROOM,
    "pc.land_shapes": ROOM,
    "pc.waded": ROOM,
    "pc.front_stairs": ROOM,
    "pc.front_stairs_at_face": ROOM,
    "pc.waterways": WHOLE,
    "pc.footprint_cells": CELLS,
    "pc.vacated_cells": CELLS,
    "pc.abrupt_faces": PAIRS,
    "pc.hill_exclusions": PAIRS,
    "pc.hand_slopes": ROOM,
    "pc.canyons": ROOMS_IN,
    "pc.crests": ROOMS_IN,
    "pc.saddles": ROOMS_IN,
    "heights.rooms": ROOM,
    "plane": ROOM,
    "water.level": ROOM,
    "water.kind": ROOM,
    "land.fine": GRID,
    "land.water": RUNS,
    "descs": ROOM,
    "water.vessels": WHOLE,
    "water.deck_fronts": WHOLE,
    "water.decks": WHOLE,
    "water.docks": WHOLE,
    "water.courses": WHOLE,
    "water.marsh": WHOLE,
    "water.constants": WHOLE,
    "water.marsh_steps": WHOLE,
    "tiles": WHOLE,
    "box": WHOLE,
    "whole.land": GRID,
}


class TileReadError(Exception):
    pass


def kind_of(name):
    row = TILE_READS.get(name)
    if row is None:
        raise TileReadError("%s: no row in planes_keep.TILE_READS (name what a tile reads of it)" % name)
    return row[0] if isinstance(row, tuple) else row


def _by_room(name, value):
    if isinstance(value, dict):
        return {str(k): v for k, v in value.items()}
    if isinstance(value, (list, tuple, set, frozenset)) and all(isinstance(x, str) for x in value):
        return {x: True for x in value}
    if isinstance(value, (list, tuple)) and all(isinstance(x, dict) and "id" in x for x in value):
        return {str(x["id"]): x for x in value}
    raise TileReadError("%s: TILE_READS says room, the value is neither {room: value}, [room] nor [{id}]" % name)


def window_of(cells, box, shape, margin=None):
    """The points of the grid `shape` within `margin` cells (READ_CELLS) of a tile's own: the reach its key covers."""
    j0, j1, i0, i1 = window_points(cells, box, READ_CELLS if margin is None else margin)
    return max(j0, 0), min(j1, shape[0]), max(i0, 0), min(i1, shape[1])


def seen_window(cells, box, shape):
    """The points of the land a tile's solve may read: its window and COURSE_READ points round it, well inside window_of()."""
    j0, j1, i0, i1 = window_points(cells, box, MARGIN)
    return max(j0 - COURSE_READ, 0), min(j1 + COURSE_READ, shape[0]), max(i0 - COURSE_READ, 0), min(i1 + COURSE_READ, shape[1])


def runs_digest(runs, levels, win):
    """The digest of the water under a window: its wet points and their level, whichever reaches they are of and however the runs are cut."""
    from bake.shared.tile_pieces import digest_of
    _j0, _j1, i0, i1 = win
    runs = runs_in(runs, *win)
    runs = runs[np.lexsort((runs[:, 1], runs[:, 0]))]
    row, start, end, level = runs[:, 0], np.maximum(runs[:, 1], i0), np.minimum(runs[:, 1] + runs[:, 2], i1), levels[runs[:, 3]]
    first = np.ones(len(runs), bool)
    first[1:] = (row[1:] != row[:-1]) | (start[1:] != end[:-1]) | (level[1:] != level[:-1])
    last = np.roll(first, -1)
    return digest_of([np.stack([row[first], start[first], end[last]], 1).astype(np.int64), level[first]])


class SeenLand:
    """The surface's land as a tile's solve sees it, by the whole grid's points: a point outside seen_window() raises, since no key names it."""

    def __init__(self, fine, cells, box):
        self._fine, self.shape, self.win = fine, fine.shape, seen_window(cells, box, fine.shape)

    def __getitem__(self, at):
        for part, low, high in zip(at, self.win[0::2], self.win[1::2], strict=True):
            first, last = (part.start, part.stop) if isinstance(part, slice) else (part, part + 1)
            if first < low or last > high:
                raise TileReadError("a tile read the land at %s, outside the points its key covers %s" % (at, self.win))
        return self._fine[at]


def _cells(name, value):
    out = set()
    for c in value:
        if not (isinstance(c, (list, tuple)) and len(c) == 2):
            raise TileReadError("%s: TILE_READS says cells, %r is not a cell (x, y)" % (name, c))
        out.add((int(c[0]), int(c[1])))
    return out


class Inputs:
    """What the planes tiles read, sorted by TILE_READS into the records bake/shared/tile_pieces.py compares: `fields` {name: {room: value}},
    `ctx` {name: digest}, `windows` {name: grid} and `runs` {name: (water runs, levels)} (windowed per tile), `cells` {name: set of (x, y)} (per
    tile, the cells in its window)."""

    def __init__(self, room_ids, fine_shape):
        self.ids, self.fine_shape = set(room_ids), fine_shape
        self.fields, self.ctx, self.windows, self.runs, self.cells = {}, {}, {}, {}, {}

    def add(self, name, value):
        from bake.shared.tile_pieces import digest_of
        kind = kind_of(name)
        if kind in (NOT_READ, APART):
            raise TileReadError("%s: TILE_READS says %s (%s), it keys no tile" % (name, kind, TILE_READS[name][1]))
        if value is None or kind == WHOLE:
            self.ctx[name] = digest_of(value)
        elif kind == GRID:
            self.windows[name] = value
        elif kind == RUNS:
            self.runs[name] = value
        elif kind == CELLS:
            self.cells[name] = _cells(name, value)
        elif kind == ROOM:
            self.fields[name] = _by_room(name, value)
        elif kind == ROOMS_IN:
            by_room, none = {}, []
            for x in (value.values() if isinstance(value, dict) else value):
                rooms = rooms_named(x, self.ids)
                for r in rooms:
                    by_room.setdefault(r, []).append(x)
                if not rooms:
                    none.append(x)
            self.fields[name] = by_room
            if none:
                self.ctx[name] = digest_of(none)
        elif kind == PAIRS:
            by_room = {}
            for pair, owner in value.items():
                for r in pair:
                    by_room.setdefault(str(r), []).append((sorted(str(x) for x in pair), owner))
            self.fields[name] = {r: sorted(v) for r, v in by_room.items()}

    def rooms(self):
        """{room: tile_pieces.record() of its fields}, the rooms' records made on the pool (piece_runner.map_ordered(): pure, by the fork)."""
        from bake.shared import piece_runner, pool_size
        from bake.shared.tile_pieces import record
        out = {}
        for name, by_room in self.fields.items():
            for room, v in by_room.items():
                out.setdefault(room, {})[name] = v
        names = list(out)
        made = piece_runner.map_ordered(lambda room: record(out[room]), names, pool_size.workers_for("planes_records", len(names)),
                                        "planes_records")
        return dict(zip(names, made))

    def tile_in(self, cells, box, margin=READ_CELLS):
        """The window parts of one tile: each grid and the water under its cells grown by `margin`, each cell set within them."""
        from bake.shared.tile_pieces import digest_of, window_digest
        win = window_points(cells, box, margin)
        x0, x1, y0, y1 = cells
        out = {"w." + n: window_digest(a, win, self.fine_shape) for n, a in self.windows.items()}
        for n, (runs, levels) in self.runs.items():
            out["w." + n] = runs_digest(runs, levels, window_of(cells, box, self.fine_shape, margin))
        for n, s in self.cells.items():
            out["c." + n] = digest_of(sorted(c for c in s if x0 - margin <= c[0] <= x1 + margin and y0 - margin <= c[1] <= y1 + margin))
        return out


class TileInputs(collections.abc.Mapping):
    """The surface's inputs as a tile sees them (RegionContext.inputs, its window's build): a name TILE_READS marks not_read raises,
    a name it lacks raises, every name read is recorded in `read`. `over` replaces names (the window's own specs)."""

    def __init__(self, inputs, over=None, read=None):
        self._inputs, self._over = inputs, dict(over or {})
        self.read = set() if read is None else read

    def __getitem__(self, name):
        kind = kind_of("in." + name)
        if kind == NOT_READ:
            raise TileReadError("in.%s: TILE_READS says not_read (%s), yet a tile read it" % (name, TILE_READS["in." + name][1]))
        self.read.add(name)
        return self._over[name] if name in self._over else self._inputs[name]

    def __iter__(self):
        return iter(set(self._inputs) | set(self._over))

    def __len__(self):
        return len(set(self._inputs) | set(self._over))

    def replaced(self, **over):
        return TileInputs(self._inputs, {**self._over, **over}, self.read)


def context_fields(pc):
    """Every field of the planes context TILE_READS keys as a tile's input (the others are keyed apart under another name)."""
    import dataclasses
    return [f.name for f in dataclasses.fields(pc) if kind_of("pc." + f.name) != APART]


class PieceKeep:
    """The planes tiles against the store: the same face to planes_faces_stage.run_in() as NoKeep (keep, reuse, replay(), save(),
    committed(), failed()), and finish() after the tiles (the pieces, the order piece, the cursor). `step` the step's name ("planes.land"),
    `scratch` a folder the tiles' processes hand their outcomes back through; `whole` the whole map's parts the windows take
    (surface_bake.whole_map_of()), its filled land keyed as a grid; `today` the surface's land and water before any tile
    (planes_faces.load_today()); `before` for each tile the earlier ones near it (planes_faces_stage.earlier_near())."""

    def __init__(self, step, scratch, cells, box, say, pc, inputs, descs, world, whole, today, before, store=None):
        import time
        from bake.shared import tile_pieces, touched
        began = time.time()
        self.say, self.box, self.cells = say, box, [tuple(c) for c in cells]
        self.keys = [tile_key(c) for c in self.cells]
        self.before, self.after = before, [[n for n, earlier in enumerate(before) if k in earlier] for k in range(len(before))]
        self.laid, self.near_of, self.solved = {}, {}, set()
        self.keep = os.path.join(scratch, "tile-pieces")
        shutil.rmtree(self.keep, ignore_errors=True)
        os.makedirs(self.keep)
        self.rec = tile_pieces.TileRecords(step, store=store, beside=("cut",))
        self.kept_cuts = self.rec.beside_of("cut")
        with open(os.path.join(world, "world.json")) as handle:
            meta = json.load(handle)
        self.shape = (meta["height_fine"]["height"], meta["height_fine"]["width"])
        with open(os.path.join(world, "heights.json")) as handle:
            hdoc = json.load(handle)
        with open(os.path.join(world, "water.json")) as handle:
            wdoc = json.load(handle)
        reaches = {int(r["id"]): r for r in wdoc.get("reaches", [])}
        ids = {str(k) for k in (inputs.get("map") or {})} | set(hdoc.get("rooms", {})) | {str(k) for k in pc.global_planes}
        got = Inputs(ids, self.shape)
        for name, value in sorted(inputs.items()):
            if kind_of("in." + name) != NOT_READ:
                got.add("in." + name, value)
        got.add("heights.rooms", hdoc.get("rooms", {}))
        got.add("plane", {str(k): [float(x) for x in v] for k, v in pc.global_planes.items()})
        for name in ("level", "kind"):
            got.add("water." + name, {str(r): (reaches.get(int(n)) or {}).get(name) for r, n in wdoc.get("rooms", {}).items()})
        fine, _doc, levels, runs = today
        got.add("land.fine", fine)
        got.add("land.water", (runs, levels))
        for name in context_fields(pc):
            got.add("pc." + name, getattr(pc, name))
        got.add("descs", {str(k): v for k, v in descs.items() if str(k) in ids})
        for name in ("vessels", "deck_fronts", "decks", "docks", "courses", "marsh", "constants", "marsh_steps"):
            got.add("water." + name, wdoc.get(name))
        got.add("tiles", self.cells)
        got.add("box", box)
        got.add("whole.land", whole["up_land"].coarse)
        rooms = got.rooms()
        for room, rec in rooms.items():
            core = (hdoc.get("rooms", {}).get(room) or {}).get("core") or ((inputs.get("info") or {}).get(room) or {}).get("core")
            if core:
                rec["_rect"] = [int(v) for v in core]
            else:
                r = (inputs.get("map") or {}).get(room, {}).get("rect")
                if r:
                    x, y, w, h = r
                    rec["_rect"] = list(touched.points_of((int(np.floor(x + 0.5)), int(np.floor(y + 0.5)),
                                                           int(np.ceil(x + w - 0.5)), int(np.ceil(y + h - 0.5))), box))
        self._rooms_new = rooms
        self._planes = {str(k): [float(x) for x in v] for k, v in pc.global_planes.items()}
        tile_in = {k: got.tile_in(c, box) for k, c in zip(self.keys, self.cells)}
        by_key = dict(zip(self.keys, range(len(self.keys))))

        def room_rect(room):
            out = []
            for rec in (rooms.get(room), self.rec.prev["room"].get(room)):
                if rec and rec.get("_rect"):
                    out.append(touched.grow(tuple(rec["_rect"]), READ_CELLS))
            return out

        def meets(rects):
            return {self.keys[k] for k in touched.planes_tiles(rects, self.cells, box)}

        dirty = self.rec.plan(self.keys, rooms=rooms, ctx=got.ctx, tile_in=tile_in, room_rect=room_rect, meets=meets)
        self.reuse = {by_key[t] for t in self.keys if t not in dirty}
        say("planes and faces (pieces, %s): %s (records %.1fs)" % (step, tile_pieces.summary(self.rec, dirty, self.reuse), time.time() - began))

    def near(self, k):
        """What the earlier tiles near tile k did inside its reach, in the order they are laid: [[tile, tile_cut.Laid.cut()]], `failed` for one
        that laid nothing. Known once each of them is laid or failed; asked before, it raises."""
        out = []
        for j in self.before[k]:
            if j not in self.laid:
                raise TileReadError("tile %s asks for its key before its neighbour %s is laid" % (self.keys[k], self.keys[j]))
            cuts = self.laid[j]
            out.append([self.keys[j], FAILED if cuts is None else cuts[self.keys[k]]])
        return out

    def replay(self, k):
        """Tile k's kept outcome (kind, rep, res, None) where its own inputs stand and its earlier neighbours did in its reach what they did when
        it was solved."""
        if k not in self.reuse or not self.rec.replay_ok(self.keys[k], {"near": self.near(k)}):
            return None
        data = self.rec.replay_bytes(self.keys[k])
        return None if data is None else (*pickle.loads(zlib.decompress(data)), None)

    def _path(self, k, end):
        return os.path.join(self.keep, self.keys[k] + end)

    def save(self, k, outcome):
        """Tile k's solved outcome handed to the parent as files (a tile's process writes, committed() reads): what it does in the reach of each
        later tile near it, then the outcome's bytes."""
        from bake.planes.tile_cut import Laid
        _kind, rep, res = outcome[:3]
        laid = Laid(res, self.shape, self.box)
        cuts = {self.keys[n]: laid.cut(window_of(self.cells[n], self.box, self.shape)) for n in self.after[k]}
        for end, data in ((".cut", json.dumps(cuts).encode()), (".pkz", outcome_bytes(rep, res))):
            with open(self._path(k, end) + ".part", "wb") as handle:
                handle.write(data)
            os.replace(self._path(k, end) + ".part", self._path(k, end))

    def committed(self, k):
        """Tile k laid (in the parent): the tiles after it may ask for their keys. An outcome solved in this run is put at once with the key it
        was solved under (TileRecords.keep()), so a stopped run keeps it and the next run replays it; a replayed tile's pieces stand as they are."""
        self.near_of[k] = self.near(k)
        if not os.path.exists(self._path(k, ".pkz")):
            self.laid[k] = self.kept_cuts[self.keys[k]]
            return
        with open(self._path(k, ".pkz"), "rb") as handle:
            data = handle.read()
        with open(self._path(k, ".cut")) as handle:
            self.laid[k] = json.load(handle)
        self.solved.add(k)
        self.rec.keep(self.keys[k], data, {"near": self.near_of[k]}, {"cut": self.laid[k]})

    def failed(self, k):
        """Tile k laid nothing (its solve or its laying failed): its pieces go, and the tiles after it are keyed on that."""
        self.laid[k] = None

    def finish(self, rows):
        """After the tiles (in the parent): the records of the tiles read back, the failed ones' pieces gone, the order piece, the cursor; `rows`
        {k: report row}. The log counts as `neighbour moved` a tile solved though its own inputs stood."""
        done = [k for k in range(len(self.keys)) if self.laid.get(k) is not None]
        failed = {t for k, t in enumerate(self.keys) if self.laid.get(k) is None}
        order = [[t, (rows.get(k) or {}).get("write", {}).get("reaches_added"), (rows.get(k) or {}).get("write", {}).get("steps_added")]
                 for k, t in enumerate(self.keys)]
        d = self.rec.d
        old_planes = set(d.store.reader().keys(self.rec.kind("plane")))
        for room, plane in self._planes.items():
            d.put(self.rec.kind("plane"), room, plane)
        for room in old_planes - set(self._planes):
            d.remove(self.rec.kind("plane"), room)
        counts = self.rec.finish({self.keys[k]: None for k in done}, live={self.keys[k]: {"near": self.near_of[k]} for k in done}, order=order,
                                 failed=failed)
        moved = len(self.solved & self.reuse)
        self.say("planes and faces (pieces, %s): put %s; %d tiles replayed, %d solved (%d dirty, %d neighbour moved), %d failed"
                 % (self.rec.step, json.dumps(counts, sort_keys=True), len(done) - len(self.solved), len(self.solved), len(self.solved) - moved,
                    moved, len(failed)))
        self.rec.close()
        return counts


def plain(value):
    """`value` as its bytes may depend on it: arrays in C order, dicts and lists as they stand. A set has no order of its own, so a result
    that holds one is refused."""
    if isinstance(value, np.ndarray):
        return np.asarray(value, order="C")
    if isinstance(value, dict):
        return {k: plain(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return (list if isinstance(value, list) else tuple)(plain(v) for v in value)
    if isinstance(value, (set, frozenset)):
        raise TypeError("a tile's result holds a set: its order is no value, sort it")
    return value


def outcome_bytes(rep, res):
    """A tile's outcome as its piece holds it: equal values are equal bytes, whichever objects they share (a window made ahead comes out of a
    pickle, one the tile makes itself does not)."""
    from bake.shared.surface_resume import unshared
    return zlib.compress(unshared(plain(("solved", rep, res))), 1)
