#!/usr/bin/env python3
"""The planes tiles' outcomes kept, and replayed where a hand height edit touches nothing (FEAT.163 step 3).

A release's planes stage (tools/planes_faces_stage.py) solves its tiles in order, each on the land the tiles before it left, and
commits each outcome (planes_region.run_region()'s report and result) into the world. An outcome names its reaches and steps by its
own numbers; the commit gives them their ids in water.json (planes_faces._write_world(): `base + n`), so an outcome committed again
on a world whose earlier tiles added more or fewer reaches is numbered as it would be there.

With `keep` the stage writes every solved tile's outcome to KEEP/tile_X0_X1_Y0_Y1.pkl (by its cells, not its index). With `source`
(the previous bake's KEEP, checked by world_bake.py against that bake's heights.json, basis.json) and `touched` (the area the hand's
height edit touched, the rectangles bake/touched.py makes, written by the surface: --touched FILE), a tile whose cells meet no
touched rectangle is not solved: its kept outcome is committed in its place, in tile order. Everything after the tiles (the massifs,
the word cliffs, the join, the contract, the face kinds) runs again on the world so made.
"""
from __future__ import annotations

import json
import os
import pickle
import zlib


PLANES_FILE = "room_planes.json"       # {room: [h, gx, gy]}: room_planes.solve()'s planes of the bake that kept the tiles


def _name(cells):
    return "tile_%d_%d_%d_%d.pkl" % tuple(int(v) for v in cells)


class Keep:
    """The stage's keep: `cells` the tiles' cells in tile order; `box` world.json's box. replay(k) the kept outcome of tile k or None
    (solve it); save(k, outcome) after a tile is solved."""

    def __init__(self, keep, source, touched_file, cells, box, say=print, planes=None, cores=None):
        self.keep, self.source, self.cells = keep, source, [tuple(c) for c in cells]
        self.replayed = set()
        self.land_moved = set()          # tiles outside the touched area whose land moved: solved again (replay())
        self.reuse = set()
        old_planes = self._read_planes(source) if source else None
        if keep:
            os.makedirs(keep, exist_ok=True)
            if planes is not None:
                self._write_planes(planes)
        if not (keep and source and touched_file and os.path.exists(touched_file)):
            if keep:
                say("planes and faces: every tile solved, each kept in %s" % keep)
            return
        from bake import touched
        with open(touched_file) as handle:
            doc = json.load(handle)
        rects = [tuple(r) for r in doc["rects"]]
        if planes is not None:
            # FEAT.223 J5: a tile under a room plane that moved is solved again (its pc.global_planes are not the kept tile's)
            if old_planes is None:
                say("planes and faces: no kept room planes in %s; every tile is solved" % source)
                return
            moved = touched.moved_planes(old_planes, self._plain(planes))
            extra, missing = touched.plane_rects(moved, cores or {})
            if missing:
                say("planes and faces: %d rooms with a moved plane have no core (%s...); every tile is solved" % (len(missing), missing[0]))
                return
            if extra:
                rects += extra
                doc["rects"] = [list(r) for r in rects]
                tmp = touched_file + ".part"
                with open(tmp, "w") as handle:
                    json.dump(doc, handle)
                os.replace(tmp, touched_file)
            say("planes and faces: %d room planes moved by 1e-4 or more, in the touched area" % len(moved))
        hit = set(touched.planes_tiles(rects, self.cells, box))
        self.reuse = {k for k in range(len(self.cells)) if k not in hit and os.path.exists(os.path.join(source, _name(self.cells[k])))}
        say("planes and faces: %d of %d tiles meet the area the hand's height edit touched (%d rectangles) and are solved again; %d "
            "replayed from the previous bake" % (len(self.cells) - len(self.reuse), len(self.cells), len(rects), len(self.reuse)))

    @staticmethod
    def _plain(planes):
        return {str(k): [float(v) for v in p] for k, p in planes.items()}

    @staticmethod
    def _read_planes(folder):
        try:
            with open(os.path.join(folder, PLANES_FILE)) as handle:
                return json.load(handle)
        except (OSError, ValueError):
            return None

    def _write_planes(self, planes):
        """The room planes of this solve, kept beside the tiles (sealed with them: basis.json of the folder) for the next bake to tell which moved."""
        path = os.path.join(self.keep, PLANES_FILE)
        with open(path + ".part", "w") as handle:
            json.dump(self._plain(planes), handle)
        os.replace(path + ".part", path)

    def replay(self, k, land=None):
        """The kept outcome of tile k, or None (solve it). `land` (bake-speed 4a): the key of the land the tile's window reads as the world
        stands now (planes_faces_stage land_key()); a kept outcome is replayed only where it was solved on the same land, so a change that
        reaches past the touched rectangles (a ridge's chain, a river's course) is solved again, never replayed onto other land."""
        if k not in self.reuse:
            return None
        try:
            with open(os.path.join(self.source, _name(self.cells[k])), "rb") as handle:
                kept = pickle.load(handle)
        except (OSError, EOFError, pickle.UnpicklingError, ValueError):
            return None
        kind, rep, res = kept[:3]
        if land is not None and (len(kept) < 4 or kept[3] != land):
            self.land_moved.add(k)
            return None
        self.replayed.add(k)
        if os.path.realpath(self.source) != os.path.realpath(self.keep):
            self._write(k, kind, rep, res, land)
        return kind, rep, res, None

    def save(self, k, outcome, land=None):
        """Tile k solved here (`outcome` solve()'s, before its commit) on the land keyed `land`: kept for the next bake."""
        if self.keep and outcome[0] == "solved":
            self._write(k, outcome[0], outcome[1], outcome[2], land)

    def _write(self, k, kind, rep, res, land=None):
        path = os.path.join(self.keep, _name(self.cells[k]))
        with open(path + ".part", "wb") as handle:
            pickle.dump((kind, rep, res, land), handle, protocol=pickle.HIGHEST_PROTOCOL)
        os.replace(path + ".part", path)


# ---------------------------------------------------------------------------------------------------------------------------------
# FEAT.517 (bake reshaping, worker B2): the tiles' outcomes as pieces in the store, solved again where an input piece they read changed
# (bake/tile_pieces.py). The touched area (bake/touched.py's tolerance compare) and the heights-sha seal (bake/tile_keep.py basis.json)
# are not read on this path; Keep above stays for the bakes that do not use the store until the final merge deletes it.
# ---------------------------------------------------------------------------------------------------------------------------------
MARGIN_CELLS = 32           # a changed room or ledge reaches this far (bake/touched.py MARGIN_CELLS: floors within 6 cells, land within 25)


def tile_key(cells):
    return "%d_%d_%d_%d" % tuple(int(v) for v in cells)


def fine_window(cells, box, margin):
    """The fine points (j0, j1, i0, i1) of a tile's cells (x0, x1, y0, y1) grown by `margin` cells (planes_faces.window_points())."""
    from bake.grid import FINE
    x0, x1, y0, y1 = cells
    return ((box["north"] - y1 - margin) * FINE, (box["north"] - y0 + margin + 1) * FINE,
            (x0 - margin - box["west"]) * FINE, (x1 + margin - box["west"] + 1) * FINE)


def _cell_pairs(v):
    return isinstance(v, (list, tuple, set, frozenset)) and len(v) > 0 and all(
        isinstance(c, (list, tuple)) and len(c) == 2 and all(isinstance(x, (int,)) or hasattr(x, "__index__") for x in c) for c in v)


def _rooms_of(x):
    """The rooms a record names (its `rooms`: a list or a dict keyed by room; or its `room`), as strings; empty: none."""
    rooms = x.get("rooms")
    if isinstance(rooms, dict):
        return {str(r) for r in rooms}
    if isinstance(rooms, (list, tuple)) and rooms and all(isinstance(r, (str, int)) for r in rooms):
        return {str(r) for r in rooms}
    return {str(x["room"])} if isinstance(x.get("room"), (str, int)) else set()


class Inputs:
    """What the planes tiles read, sorted into the records bake/tile_pieces.py compares: `rooms` {room: {field: digest}}, `ctx`
    {name: digest}, `windows` {name: grid} (windowed per tile), `cells` {name: set of (x, y)} (per tile, the cells in its window)."""

    def __init__(self, room_ids, fine_shape):
        self.ids, self.fine_shape = set(room_ids), fine_shape
        self.fields, self.ctx, self.windows, self.cells = {}, {}, {}, {}

    def add(self, name, value):
        """Sort one input: a dict keyed by rooms -> per room; a list of rooms -> membership per room; a list of {"id"} -> per room;
        a grid over the fine land's box -> windowed; a list of cells -> per tile; anything else -> ctx (every tile reads it whole)."""
        from bake.tile_pieces import digest_of, grid_like
        ids = self.ids
        if grid_like(value, self.fine_shape):
            self.windows[name] = value
        elif isinstance(value, dict) and value and all(str(k) in ids for k in value):
            self.fields[name] = {str(k): v for k, v in value.items()}
        elif isinstance(value, (list, tuple, set, frozenset)) and value and all(isinstance(x, str) and x in ids for x in value):
            self.fields[name] = {x: True for x in value}
        elif isinstance(value, list) and value and all(isinstance(x, dict) and str(x.get("id")) in ids for x in value):
            self.fields[name] = {str(x["id"]): x for x in value}
        elif isinstance(value, list) and value and all(isinstance(x, dict) and _rooms_of(x) and _rooms_of(x) <= ids for x in value):
            by_room = {}                 # a list of records each naming its rooms (sockets, ridges, lakes...): each record is its rooms'
            for n, x in enumerate(value):
                for r in _rooms_of(x):
                    by_room.setdefault(r, []).append(x)
            self.fields[name] = by_room
        elif _cell_pairs(value):
            self.cells[name] = {(int(c[0]), int(c[1])) for c in value}
        else:
            self.ctx[name] = digest_of(value)

    def rooms(self):
        from bake.tile_pieces import record
        out = {}
        for name, by_room in self.fields.items():
            for room, v in by_room.items():
                out.setdefault(room, {})[name] = v
        return {room: record(f) for room, f in out.items()}

    def tile_in(self, cells, box, margin=MARGIN_CELLS):
        """The window parts of one tile: each grid under its cells grown by `margin`, each cell set within them."""
        from bake.tile_pieces import digest_of, window_digest
        win = fine_window(cells, box, margin)
        x0, x1, y0, y1 = cells
        out = {"w." + n: window_digest(a, win, self.fine_shape) for n, a in self.windows.items()}
        for n, s in self.cells.items():
            out["c." + n] = digest_of(sorted(c for c in s if x0 - margin <= c[0] <= x1 + margin and y0 - margin <= c[1] <= y1 + margin))
        return out


class PieceKeep:
    """The planes tiles against the store: the same face to planes_faces_stage.run_in() as Keep (keep, reuse, replayed, land_moved,
    replay(), save()), and finish() after the tiles (the pieces, the order piece, the cursor). `step` the step's name ("planes.land",
    "planes.world"), `base` the step whose pieces stand for "last time" where this one has none (release stage 2: "planes.land").
    `scratch` a folder the tiles' processes hand their outcomes back through."""

    def __init__(self, step, base, scratch, cells, box, say, pc, inputs, descs, world, code, store=None):
        import time
        import numpy as np
        from bake import tile_pieces, touched
        began = time.time()
        from bake.tile_pieces import digest_of
        self.say, self.box, self.cells = say, box, [tuple(c) for c in cells]
        self.keys = [tile_key(c) for c in self.cells]
        self.keep = os.path.join(scratch, "tile-pieces")
        os.makedirs(self.keep, exist_ok=True)
        self.replayed, self.land_moved = set(), set()
        self.rec = tile_pieces.TileRecords(step, code, base=base, store=store)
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
            got.add("in." + name, value)
        got.add("heights.rooms", hdoc.get("rooms", {}))
        got.add("plane", {str(k): [float(x) for x in v] for k, v in pc.global_planes.items()})
        got.add("water.level", {str(r): levels.get(int(n)) for r, n in wdoc.get("rooms", {}).items()})
        for name in ("side_facts", "rock_edges", "hold", "waded", "vacated_cells", "footprint_cells", "land_shapes", "aprons", "sea"):
            value = getattr(pc, name, None)
            if value is not None:
                got.add("pc." + name, value if not isinstance(value, set) or not value or not all(isinstance(x, str) for x in value)
                        else sorted(value))
        by_room = {}
        for pair, owner in (getattr(pc, "abrupt_faces", None) or {}).items():
            for r in pair:
                by_room.setdefault(str(r), []).append((sorted(str(x) for x in pair), owner))
        got.fields["pc.abrupt_faces"] = {r: sorted(v) for r, v in by_room.items()}
        got.fields["descs"] = {str(k): v for k, v in descs.items() if str(k) in ids}
        for name in ("vessels", "deck_fronts", "decks", "docks", "courses", "marsh", "constants", "marsh_steps"):
            got.ctx["water." + name] = digest_of(wdoc.get(name))
        got.ctx["tiles"] = digest_of(self.cells)
        got.ctx["box"] = digest_of(box)
        rooms = got.rooms()
        for room, rec in rooms.items():
            core = (hdoc.get("rooms", {}).get(room) or {}).get("core") or ((inputs.get("info") or {}).get(room) or {}).get("core")
            if core:
                rec["_rect"] = [int(v) for v in core]
            else:
                r = (inputs.get("map") or {}).get(room, {}).get("rect")
                if r:          # (x, y, w, h) cells, centre-based: the cells it covers
                    x, y, w, h = r
                    rec["_rect"] = list(touched.points_of((int(np.floor(x + 0.5)), int(np.floor(y + 0.5)),
                                                           int(np.ceil(x + w - 0.5)), int(np.ceil(y + h - 0.5))), box))
        ledges = {}
        try:
            with open(os.path.join(world, "ledges.json")) as handle:
                for x in json.load(handle).get("ledges", []):
                    if x.get("course"):
                        ledges[digest_of(touched._ledge_key(x))] = {"rooms": [str(r) for r in x.get("rooms", [])], "course": x["course"]}
        except (OSError, ValueError):
            pass
        self._rooms_new = rooms
        self._planes = {str(k): [float(x) for x in v] for k, v in pc.global_planes.items()}     # the room planes, this step's output piece
        tile_in = {k: got.tile_in(c, box) for k, c in zip(self.keys, self.cells)}
        by_key = dict(zip(self.keys, range(len(self.keys))))

        def room_rect(room):
            out = []
            for rec in (rooms.get(room), self.rec.prev["room"].get(room)):
                if rec and rec.get("_rect"):
                    out.append(touched.grow(tuple(rec["_rect"]), MARGIN_CELLS))
            return out

        def ledge_rect(course):
            return touched.ledge_rects(None, {"ledges": [course]}, box, MARGIN_CELLS)

        def meets(rects):
            return {self.keys[k] for k in touched.planes_tiles(rects, self.cells, box)}

        dirty = self.rec.plan(self.keys, rooms=rooms, ledges=ledges, ctx=got.ctx, tile_in=tile_in, room_rect=room_rect,
                              ledge_rect=ledge_rect, meets=meets)
        self.reuse = {by_key[t] for t in self.keys if t not in dirty}
        say("planes and faces (pieces, %s): %s (records %.1fs)" % (step, tile_pieces.summary(self.rec, dirty, self.reuse), time.time() - began))

    def replay(self, k, land=None):
        """Tile k's kept outcome (kind, rep, res, None) where it is clean and the land it reads (`land`, the live part) is the kept one."""
        if k not in self.reuse:
            return None
        t = self.keys[k]
        if land is not None and not self.rec.replay_ok(t, {"land": land}):
            self.land_moved.add(k)
            return None
        data = self.rec.replay_bytes(t)
        if data is None:
            return None
        kind, rep, res = pickle.loads(zlib.decompress(data))
        self.replayed.add(k)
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

    def finish(self, rows):
        """After the tiles (in the parent): every tile's outcome and live part put, the order piece, the cursor; `rows` {k: report row}."""
        outcomes, live, failed, replayed = {}, {}, set(), 0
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
                continue
            replayed += 1                                # (replayed in a tile's process: self.replayed is that process's)
            if self.rec.source == self.rec.step:
                outcomes[t] = None                       # replayed from this step's own piece: it stands
            else:
                outcomes[t] = self.rec.replay_bytes(t)   # replayed from the base step's: this step's piece now
        order = [[t, (rows.get(k) or {}).get("write", {}).get("reaches_added"), (rows.get(k) or {}).get("write", {}).get("steps_added")]
                 for k, t in enumerate(self.keys)]
        d = self.rec.d
        old_planes = {r[0] for r in d.store.db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL", (self.rec.kind("plane"),))}
        for room, plane in self._planes.items():
            d.put(self.rec.kind("plane"), room, plane)
        for room in old_planes - set(self._planes):
            d.remove(self.rec.kind("plane"), room)
        counts = self.rec.finish(outcomes, live=live, order=order, failed=failed)
        self.say("planes and faces (pieces, %s): put %s; %d tiles replayed, %d solved, %d failed"
                 % (self.rec.step, json.dumps(counts, sort_keys=True), replayed, len(self.keys) - replayed - len(failed), len(failed)))
        self.rec.close()
        return counts


def outcome_bytes(rep, res):
    """A solved tile's outcome as its piece's bytes: its report without the seconds it took (`timing`: the clock, not the outcome) and
    its result, pickled and compressed."""
    rep = {k: v for k, v in rep.items() if k != "timing"}
    return zlib.compress(pickle.dumps(("solved", rep, res), protocol=pickle.HIGHEST_PROTOCOL), 1)
