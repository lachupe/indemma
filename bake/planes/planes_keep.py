#!/usr/bin/env python3
"""The planes tiles' outcomes as pieces of the bake store, replayed where nothing a tile reads changed (FEAT.517, worker B2; FEAT.163 step 3
was the keep folder this replaced).

A release's planes stage (tools/planes_faces_stage.py) solves its tiles in order, each on the land the tiles before it left, and
commits each outcome (planes_region.run()'s report and result) into the world. An outcome names its reaches and steps by its
own numbers; the commit gives them their ids in water.json (planes_faces._write_world(): `base + n`), so an outcome committed again
on a world whose earlier tiles added more or fewer reaches is numbered as it would be there. PieceKeep (under world_bake --tile-pieces)
replays a tile whose input pieces are unchanged (bake/shared/tile_pieces.py); NoKeep solves every tile. Everything after the tiles (the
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
from bake.planes.planes_faces import READ_CELLS, window_points


class NoKeep:
    """The stage without the store: every tile solved, nothing kept (the same face to planes_faces_stage.run_in() as PieceKeep)."""
    keep = None

    def __init__(self):
        self.reuse = set()

    def replay(self, k, land=None):
        return None

    def save(self, k, outcome, land=None):
        pass

    def committed(self, k):
        pass


def tile_key(cells):
    return "%d_%d_%d_%d" % tuple(int(v) for v in cells)


ROOM, ROOMS_IN, PAIRS, CELLS, GRID, WHOLE, NOT_READ, APART = "room", "rooms_in", "pairs", "cells", "grid", "whole", "not_read", "apart"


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


def _cells(name, value):
    out = set()
    for c in value:
        if not (isinstance(c, (list, tuple)) and len(c) == 2):
            raise TileReadError("%s: TILE_READS says cells, %r is not a cell (x, y)" % (name, c))
        out.add((int(c[0]), int(c[1])))
    return out


class Inputs:
    """What the planes tiles read, sorted by TILE_READS into the records bake/shared/tile_pieces.py compares: `fields` {name: {room: value}},
    `ctx` {name: digest}, `windows` {name: grid} (windowed per tile), `cells` {name: set of (x, y)} (per tile, the cells in its window)."""

    def __init__(self, room_ids, fine_shape):
        self.ids, self.fine_shape = set(room_ids), fine_shape
        self.fields, self.ctx, self.windows, self.cells = {}, {}, {}, {}

    def add(self, name, value):
        from bake.shared.tile_pieces import digest_of
        kind = kind_of(name)
        if kind in (NOT_READ, APART):
            raise TileReadError("%s: TILE_READS says %s (%s), it keys no tile" % (name, kind, TILE_READS[name][1]))
        if value is None or kind == WHOLE:
            self.ctx[name] = digest_of(value)
        elif kind == GRID:
            self.windows[name] = value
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
        """The window parts of one tile: each grid under its cells grown by `margin`, each cell set within them."""
        from bake.shared.tile_pieces import digest_of, window_digest
        win = window_points(cells, box, margin)
        x0, x1, y0, y1 = cells
        out = {"w." + n: window_digest(a, win, self.fine_shape) for n, a in self.windows.items()}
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
    """The planes tiles against the store: the same face to planes_faces_stage.run_in() as NoKeep (keep, reuse, replay(), save()), and
    finish() after the tiles (the pieces, the order piece, the cursor). `step` the step's name ("planes.land"),
    `scratch` a folder the tiles' processes hand their outcomes back through; `whole` the whole map's parts the windows take
    (surface_bake.whole_map_of()), its filled land keyed as a grid."""

    def __init__(self, step, scratch, cells, box, say, pc, inputs, descs, world, whole, store=None):
        import time
        from bake.shared import tile_pieces, touched
        began = time.time()
        self.say, self.box, self.cells = say, box, [tuple(c) for c in cells]
        self.keys = [tile_key(c) for c in self.cells]
        self.keep = os.path.join(scratch, "tile-pieces")
        shutil.rmtree(self.keep, ignore_errors=True)
        os.makedirs(self.keep)
        self.rec = tile_pieces.TileRecords(step, store=store)
        with open(os.path.join(world, "world.json")) as handle:
            meta = json.load(handle)
        fine_shape = (meta["height_fine"]["height"], meta["height_fine"]["width"])
        with open(os.path.join(world, "heights.json")) as handle:
            hdoc = json.load(handle)
        with open(os.path.join(world, "water.json")) as handle:
            wdoc = json.load(handle)
        levels = {int(r["id"]): r["level"] for r in wdoc.get("reaches", [])}
        ids = {str(k) for k in (inputs.get("map") or {})} | set(hdoc.get("rooms", {})) | {str(k) for k in pc.global_planes}
        got = Inputs(ids, fine_shape)
        for name, value in sorted(inputs.items()):
            if kind_of("in." + name) != NOT_READ:
                got.add("in." + name, value)
        got.add("heights.rooms", hdoc.get("rooms", {}))
        got.add("plane", {str(k): [float(x) for x in v] for k, v in pc.global_planes.items()})
        got.add("water.level", {str(r): levels.get(int(n)) for r, n in wdoc.get("rooms", {}).items()})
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

    def replay(self, k, land=None):
        """Tile k's kept outcome (kind, rep, res, None) where it is clean and the land it reads (`land`, the live part) is the kept one."""
        if k not in self.reuse:
            return None
        t = self.keys[k]
        if land is not None and not self.rec.replay_ok(t, {"land": land}):
            return None
        data = self.rec.replay_bytes(t)
        if data is None:
            return None
        kind, rep, res = pickle.loads(zlib.decompress(data))
        self._live(k, land, None)
        return kind, rep, res, None

    def _live(self, k, land, data):
        """Hand tile k's live part (and its outcome's bytes, None when replayed) back to the parent (a tile's process writes, finish() reads)."""
        path = os.path.join(self.keep, self.keys[k])
        if data is not None:
            with open(path + ".part", "wb") as handle:
                handle.write(data)
            os.replace(path + ".part", path + ".pkz")
        with open(path + ".live.part", "w") as handle:
            json.dump({"land": land}, handle)
        os.replace(path + ".live.part", path + ".live")

    def save(self, k, outcome, land=None):
        if outcome[0] == "solved":
            self._live(k, land, outcome_bytes(outcome[1], outcome[2]))

    def committed(self, k):
        """Tile k committed into the world (in the parent): an outcome solved in this run is put at once with the land it was solved on
        (TileRecords.keep()), so a stopped run keeps it and the next run replays it; a replayed tile's piece stands as it is."""
        path = os.path.join(self.keep, self.keys[k])
        if not os.path.exists(path + ".pkz"):
            return
        with open(path + ".pkz", "rb") as handle:
            data = handle.read()
        with open(path + ".live") as handle:
            live = {q: v for q, v in json.load(handle).items() if v is not None}
        self.rec.keep(self.keys[k], data, live)

    def finish(self, rows):
        """After the tiles (in the parent): every tile's outcome and live part put, the order piece, the cursor; `rows` {k: report row}.
        A clean tile solved all the same had other land under it than its kept outcome (replay()): the log counts it as `land moved`."""
        outcomes, live, failed, replayed, moved = {}, {}, set(), 0, 0
        for k, t in enumerate(self.keys):
            path = os.path.join(self.keep, t)
            row = rows.get(k) or {}
            if row.get("failed") or not os.path.exists(path + ".live"):
                failed.add(t)
                continue
            with open(path + ".live") as handle:
                live[t] = {q: v for q, v in json.load(handle).items() if v is not None}
            if os.path.exists(path + ".pkz"):
                with open(path + ".pkz", "rb") as handle:
                    outcomes[t] = handle.read()
                moved += k in self.reuse
                continue
            replayed += 1
            outcomes[t] = None
        order = [[t, (rows.get(k) or {}).get("write", {}).get("reaches_added"), (rows.get(k) or {}).get("write", {}).get("steps_added")]
                 for k, t in enumerate(self.keys)]
        d = self.rec.d
        old_planes = set(d.store.reader().keys(self.rec.kind("plane")))
        for room, plane in self._planes.items():
            d.put(self.rec.kind("plane"), room, plane)
        for room in old_planes - set(self._planes):
            d.remove(self.rec.kind("plane"), room)
        counts = self.rec.finish(outcomes, live=live, order=order, failed=failed)
        self.say("planes and faces (pieces, %s): put %s; %d tiles replayed, %d solved (%d dirty, %d land moved), %d failed"
                 % (self.rec.step, json.dumps(counts, sort_keys=True), replayed, len(self.keys) - replayed - len(failed),
                    len(self.keys) - replayed - len(failed) - moved, moved, len(failed)))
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
