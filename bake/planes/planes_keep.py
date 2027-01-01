#!/usr/bin/env python3
"""The planes tiles' outcomes as pieces of the bake store, read back where nothing a tile reads changed (FEAT.517, worker B2; BAKE.108).

A tile leaves two pieces: its result (planes_region.run()'s report and result) and its block, the land as it is laid (bake/planes/tile_laying.py). The
result is read back where the tile's input pieces are unchanged (bake/shared/tile_pieces.py) and its earlier neighbours left the land its solve may
read as they left it when it was solved (Land.seen(), the live part of the key). The block is read back where the state of its window is the one it was
laid on (Land.key(), kept in it). NoKeep keeps nothing: every tile is solved and laid. The passes after the tiles read the whole
world so made: the word cliffs, the join and the face kinds are kept whole (bake/planes/stage_folder.py kept_pass()), the others run again.
"""
from __future__ import annotations

import collections.abc
import json
import os
import pickle
import zlib

import numpy as np

from bake.planes.named import rooms_named
from bake.planes.planes_faces import COURSE_READ, MARGIN, READ_CELLS, runs_in, window_points


class NoKeep:
    """The stage without the store. `results` {tile: its result's bytes}, `solved` and `laid` the tiles solved and laid in this run. What a tile's
    process made comes back as its return value, as in every pool of the bake, never through a file: a file that the stage reads is an input of it."""

    def __init__(self, cells):
        self.keys = [tile_key(c) for c in cells]
        self.reuse, self.results, self.solved, self.laid = set(), {}, set(), set()

    def stands(self, k, seen):
        """Whether tile k's kept result is what a solve on the land it sees (`seen`, Land.seen()) would give."""
        return False

    def block(self, k):
        """Tile k's kept block, or None."""
        return None

    def take(self, k, seen, result, block):
        """In the stage's process: what tile k's own made, its result's bytes (None: it was not solved again, the kept one stands) and its block's
        (block_bytes())."""
        if result is not None:
            self.results[k] = result
            self.solved.add(k)
        self.laid.add(k)
        self._put(k, seen, result, block)

    def _put(self, k, seen, result, block):
        pass

    def pasted(self, k, seen):
        """Tile k's kept block was pasted: nothing of it was made in this run."""

    def failed(self, k):
        """Tile k laid nothing: its solve or its laying failed."""

    def outcome(self, k):
        """Tile k's (report, result), from its bytes."""
        return outcome_of(self.results[k])

    def finish(self):
        """After the last tile."""


def tile_key(cells):
    return "%d_%d_%d_%d" % tuple(int(v) for v in cells)


ROOM, ROOMS_IN, PAIRS, CELLS, GRID, RUNS, WHOLE, NOT_READ, APART = "room", "rooms_in", "pairs", "cells", "grid", "runs", "whole", "not_read", "apart"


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
    "in.banks": not_read("tools/room_planes.py (the whole map's plane solve); reaches a tile as `plane`"),
    "in.miniatures": ROOM,
    "in.under_water": ROOM,
    "in.ridges": ROOMS_IN,
    "in.lakes": ROOMS_IN,
    "in.walks": ROOMS_IN,
    "in.entrances": ROOMS_IN,
    "in.falls": ROOMS_IN,
    "in.canyon_gorges": ROOMS_IN,
    "in.sea_cliffs": ROOMS_IN,
    "in.houses": ROOMS_IN,
    "in.sockets": ROOMS_IN,
    "in.summits": not_read("bake/surface/surface_window.py raster_summits (the surface's tiles); a tile keeps them as the land it is given"),
    "in.rivers": WHOLE,
    "in.mountain": GRID,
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
    "pc.mapxml": apart("the map: its rooms reach the tiles as in.map"),
    "pc.regions": apart("the tiles themselves: `tiles`"),
    "pc.global_planes": apart("the room planes: `plane`"),
    "pc.sea": GRID,
    "pc.aprons": WHOLE,
    "pc.hold": ROOM,
    "pc.rock_edges": ROOM,
    "pc.level_floor": ROOM,
    "pc.bed_half": ROOM,
    "pc.side_facts": ROOM,
    "pc.land_shapes": ROOM,
    "pc.waded": ROOM,
    "pc.front_stairs": ROOM,
    "pc.front_stairs_at_face": ROOM,
    "pc.waterways": WHOLE,
    "pc.laid_ground": CELLS,
    "pc.footprint_cells": CELLS,
    "pc.vacated_cells": CELLS,
    "pc.deck_cells": CELLS,
    "pc.settled_cells": CELLS,
    "pc.abrupt_faces": PAIRS,
    "pc.hill_exclusions": PAIRS,
    "pc.hand_slopes": ROOM,
    "pc.rim_sides": ROOM,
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


class SeenMountain:
    """The mountains' field (bake/mountain/field.py MountainField) as a tile's window reads it, by the whole grid's points: a point outside the
    window its key covers, less the cell the coarser grid is read across, raises, since no key names it. `up` and `share` are for the stamps of the
    constraint pieces (constraint_pieces.Reach), which decide only what is read back."""

    def __init__(self, field, cells, shape):
        self._field, self.win = field, window_of(cells, field.box, shape, READ_CELLS - 1)
        self.up, self.share = field.up, field.share

    def _inside(self, j0, j1, i0, i1):
        if j0 < self.win[0] or j1 > self.win[1] or i0 < self.win[2] or i1 > self.win[3]:
            raise TileReadError("a tile read the mountains at %s, outside the points its key covers %s" % ((j0, j1, i0, i1), self.win))

    def block(self, j0, j1, i0, i1):
        self._inside(j0, j1, i0, i1)
        return self._field.block(j0, j1, i0, i1)

    def share_block(self, j0, j1, i0, i1):
        self._inside(j0, j1, i0, i1)
        return self._field.share_block(j0, j1, i0, i1)

    def at(self, js, is_):
        if len(js):
            self._inside(int(np.min(js)), int(np.max(js)) + 1, int(np.min(is_)), int(np.max(is_)) + 1)
        return self._field.at(js, is_)


def seen_whole(whole, cells):
    """The whole map's parts (surface_bake.whole_map_of()) as the window of the tile at `cells` sees them."""
    field = whole["mountain"]
    return whole if field is None else dict(whole, mountain=SeenMountain(field, cells, (field.up.rows, field.up.columns)))


def _cells(name, value):
    if isinstance(value, dict):
        return dict(zip(sorted(_cells(name, list(value))), (value[c] for c in sorted(value)), strict=True))
    out = set()
    for c in value:
        if not (isinstance(c, (list, tuple)) and len(c) == 2):
            raise TileReadError("%s: TILE_READS says cells, %r is not a cell (x, y)" % (name, c))
        out.add((int(c[0]), int(c[1])))
    return out


class Inputs:
    """What the planes tiles read, sorted by TILE_READS into the records bake/shared/tile_pieces.py compares: `fields` {name: {room: value}},
    `ctx` {name: digest}, `windows` {name: grid} and `runs` {name: (water runs, levels)} (windowed per tile), `cells` {name: set of (x, y), or {(x, y): value}} (per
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
            near = sorted(c for c in s if x0 - margin <= c[0] <= x1 + margin and y0 - margin <= c[1] <= y1 + margin)
            out["c." + n] = digest_of([(c, s[c]) for c in near] if isinstance(s, dict) else near)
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


class PieceKeep(NoKeep):
    """The planes tiles against the store: NoKeep with kept results and blocks, each put as its tile is done, so a stopped run goes on where it was.
    `step` the step's name ("planes.land"), `whole` the whole map's parts the windows take (surface_bake.whole_map_of()), its filled land keyed as a
    grid; `surface` the surface's land and water before any tile (Land.surface())."""

    def __init__(self, step, cells, box, say, pc, inputs, descs, world, whole, surface, store=None):
        import time
        from bake.shared import tile_pieces, touched
        began = time.time()
        super().__init__(cells)
        self.say, self.box, self.cells = say, box, [tuple(c) for c in cells]
        self.seen_of = {}
        self.rec = tile_pieces.TileRecords(step, store=store, beside=("block",))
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
        fine, _doc, levels, runs = surface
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
        kept = self.rec.kept_bytes([self.keys[k] for k in self.reuse])
        self.results = {k: kept[self.keys[k]] for k in self.reuse if self.keys[k] in kept}
        self.blocks = {by_key[t]: data for t, data in self.rec.beside_bytes("block").items() if t in by_key}
        say("planes and faces (pieces, %s): %s (records %.1fs)" % (step, tile_pieces.summary(self.rec, dirty, self.reuse), time.time() - began))

    def stands(self, k, seen):
        return k in self.reuse and k in self.results and self.rec.replay_ok(self.keys[k], {"seen": seen})

    def block(self, k):
        return block_of(self.blocks[k]) if k in self.blocks else None

    def _put(self, k, seen, result, block):
        self.rec.keep(self.keys[k], result, {"seen": seen}, {"block": block})
        self.blocks.pop(k, None)

    def pasted(self, k, seen):
        self.seen_of[k] = seen
        self.blocks.pop(k, None)

    def failed(self, k):
        self.results.pop(k, None)

    def finish(self):
        """The records of the tiles read back, the failed ones' pieces gone, the cursor. The log counts as `the land moved` a tile solved though its own
        inputs stood, and names the tiles laid again on another land without being solved."""
        live = {self.keys[k]: {"seen": seen} for k, seen in self.seen_of.items()}
        failed = {t for k, t in enumerate(self.keys) if k not in self.seen_of and k not in self.laid}
        d = self.rec.d
        old_planes = set(d.store.reader().keys(self.rec.kind("plane")))
        for room, plane in self._planes.items():
            d.put(self.rec.kind("plane"), room, plane)
        for room in old_planes - set(self._planes):
            d.remove(self.rec.kind("plane"), room)
        counts = self.rec.finish(dict.fromkeys(live), live=live, failed=failed)
        moved = len(self.solved & self.reuse)
        self.say("planes and faces (pieces, %s): put %s; of %d tiles %d solved (%d dirty, %d the land moved), %d laid again unsolved, %d pasted, %d failed"
                 % (self.rec.step, json.dumps(counts, sort_keys=True), len(self.keys), len(self.solved), len(self.solved) - moved, moved,
                    len(self.laid - self.solved), len(self.seen_of), len(failed)))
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


def outcome_of(data):
    """The (report, result) of outcome_bytes()."""
    _kind, rep, res = pickle.loads(zlib.decompress(data))
    return rep, res


def block_bytes(block):
    """A tile's block as its piece holds it: equal values are equal bytes."""
    from bake.shared.surface_resume import unshared
    return zlib.compress(unshared(plain(block)), 1)


def block_of(data):
    return pickle.loads(zlib.decompress(data))
