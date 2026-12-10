"""Tiles that read their inputs and are solved again only where an input piece they read changed (FEAT.517 bake reshaping, worker B2).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded" / "we
expect the blast radius of changes to be rational and small".

A tiled step (the planes tiles, bake/planes/planes_keep.py PieceKeep; the paint tiles, bake/paint/paint_tiles.py) names, for every tile, the input
pieces the tile reads, each by its hash (digest_of(): exact bytes, never a tolerance, never a map hash or a file's stamp):

  rooms    {room: {field: digest}}  the per-room inputs (a room's spec, its plane, its floor entry...): a room whose record differs from
                                     the one the step read last time is changed, and the tiles its core (grown by the step's margin) meets
                                     are dirty (bake/shared/touched.py planes_tiles(), the same mapping the old keep used, now by piece hash);
  ledges   {key: course}            a ledge course added or removed is changed (its course's rectangle, grown by the margin);
  ctx      {name: digest}           the inputs every tile reads whole (the code key, the rivers, the box...): one differs -> every tile;
  tile_in  {tile: {part: digest}}   the windows of the arrays a tile reads (its own land, water, the surface's grids): a differing part
                                     makes that tile dirty, and the live parts (the land as the tiles before it left it) are checked again
                                     where the tile is solved (replay_ok()).

The step's own kinds in the piece store (one owner each, bake/shared/store.py's guard): `<step>.room`, `<step>.ledge`, `<step>.ctx`,
`<step>.tile_in`, `<step>.tile` (the tile's outcome bytes) and `<step>.order` (whatever the tiles' order decides, one piece: never an
ordinal inside a tile's piece). A tile not dirty whose outcome piece exists is replayed from it; every other tile is solved. Cold (an
empty store or a changed code key, bake/shared/dirty.py ALL): every tile is solved. `base`: another step's kinds read as "last time" where
this step has none of its own with the same code key (release stage 2 against stage 1: its tiles away from the ledges' notches).
"""
from __future__ import annotations

import hashlib
import sqlite3
import struct

import numpy as np

from bake.shared.dirty import Dirty
from bake.shared.store import canon, load


def _feed(h, v):
    """Feed `v` into the sha256 `h` exactly: arrays by dtype, shape and bytes; floats by their bits; dicts by sorted keys."""
    if isinstance(v, np.ndarray):
        a = np.ascontiguousarray(v)
        h.update(b"A%s|%s|" % (a.dtype.str.encode(), repr(a.shape).encode()))
        h.update(a.tobytes())
    elif isinstance(v, dict):
        h.update(b"D%d|" % len(v))
        for k in sorted(v, key=repr):
            _feed(h, k)
            _feed(h, v[k])
    elif isinstance(v, (list, tuple)):
        h.update(b"L%d|" % len(v))
        for x in v:
            _feed(h, x)
    elif isinstance(v, (set, frozenset)):
        h.update(b"S%d|" % len(v))
        for d in sorted(digest_of(x) for x in v):
            h.update(d.encode())
    elif isinstance(v, (bool, np.bool_)):
        h.update(b"B1|" if v else b"B0|")
    elif isinstance(v, (float, np.floating)):
        h.update(b"F" + struct.pack("<d", float(v)))
    elif isinstance(v, (int, np.integer)):
        h.update(b"I%d|" % int(v))
    elif isinstance(v, str):
        b = v.encode("utf-8")
        h.update(b"T%d|" % len(b) + b)
    elif isinstance(v, bytes):
        h.update(b"Y%d|" % len(v) + v)
    elif v is None:
        h.update(b"N|")
    else:
        b = repr(v).encode("utf-8")
        h.update(b"R%d|" % len(b) + b)


def digest_of(v):
    """The hex sha256 of a value's exact contents (_feed())."""
    h = hashlib.sha256()
    _feed(h, v)
    return h.hexdigest()


def window_digest(a, win, fine_shape):
    """The digest of the part of `a` under the fine-point window `win` (j0, j1, i0, i1; clipped): `a` is a grid over the same box as the
    fine land at 1/f of its points (f = 1, 2, 4 or 8; its first two dimensions). Anything else: its whole digest."""
    if isinstance(a, np.ndarray) and a.ndim >= 2:
        H, W = fine_shape
        for f in (1, 2, 4, 8):
            if a.shape[0] * f == H and a.shape[1] * f == W:
                j0, j1, i0, i1 = win
                return digest_of(a[max(j0 // f, 0):max(-(-j1 // f), 0), max(i0 // f, 0):max(-(-i1 // f), 0)])
    if isinstance(a, dict):
        return digest_of({k: window_digest(v, win, fine_shape) for k, v in a.items()})
    return digest_of(a)


def grid_like(a, fine_shape):
    """True when `a` (or every array in the dict `a`) is a grid over the fine land's box (window_digest() windows it)."""
    if isinstance(a, dict):
        return bool(a) and any(grid_like(v, fine_shape) for v in a.values())
    if isinstance(a, np.ndarray) and a.ndim >= 2:
        H, W = fine_shape
        return any(a.shape[0] * f == H and a.shape[1] * f == W for f in (1, 2, 4, 8))
    return False


def read_piece(path, kind, key):
    """A piece's bytes read on a fresh read-only connection (a tile's forked process never uses its parent's): None for none."""
    db = sqlite3.connect("file:%s?mode=ro" % path, uri=True, timeout=120)
    try:
        row = db.execute("SELECT value FROM piece WHERE kind=? AND key=? AND hash IS NOT NULL", (kind, key)).fetchone()
        return bytes(row[0]) if row is not None and row[0] is not None else None
    finally:
        db.close()


class TileRecords:
    """One run of a tiled step against the store (bake/shared/dirty.py's contract). plan() says which tiles are dirty and why; replay_bytes()
    the kept outcome of a clean tile (in any process); finish() puts the step's pieces and moves its cursor (Dirty.done())."""

    def __init__(self, step, base=None, store=None):
        self.step, self.base = step, base
        self.d = Dirty(step, [], store=store)
        self.path = self.d.store.path
        db = self.d.store.db
        self.source = None                  # the step whose kinds are "last time" (this one, the base, or None: cold)
        if not self.d.all:
            self.source = step
        elif base:
            row = db.execute("SELECT code FROM step WHERE name=?", (base,)).fetchone()
            if row is not None and row[0] == self.d.code:
                self.source = base
        self.prev = {"room": {}, "ledge": {}, "ctx": {}, "tile_in": {}}
        if self.source:
            for name in self.prev:
                self.prev[name] = {k: load(v) for k, v in self.d.store.db.execute(
                    "SELECT key, value FROM piece WHERE kind=? AND hash IS NOT NULL", ("%s.%s" % (self.source, name),))}
            self.has_tile = {r[0] for r in db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL", ("%s.tile" % self.source,))}
        else:
            self.has_tile = set()
        self.new = {"room": {}, "ledge": {}, "ctx": {}, "tile_in": {}}
        self.why = {}
        self.dirty = None

    def kind(self, name, step=None):
        return "%s.%s" % (step or self.step, name)

    def plan(self, tiles, rooms=None, ledges=None, ctx=None, tile_in=None, room_rect=None, ledge_rect=None, meets=None):
        """The dirty tiles ({tile key}) and self.why {tile: [reasons]}. `tiles` [tile key] in order; `rooms`, `ledges`, `ctx`, `tile_in` the
        records as the module doc names them; room_rect(room) -> the room's rectangles grown by the margin (as it was and as it is; empty: unknown ->
        every tile); ledge_rect(course) the same for a ledge; meets(rects) -> {tile key} those rectangles reach."""
        self.new = {"room": dict(rooms or {}), "ledge": dict(ledges or {}), "ctx": dict(ctx or {}), "tile_in": dict(tile_in or {})}
        self.tiles = list(tiles)
        why = {t: [] for t in self.tiles}
        if self.source is None:
            self.dirty = set(self.tiles)
            for t in self.tiles:
                why[t].append("cold" if not self.base else "cold (no %s or %s of this code)" % (self.step, self.base))
            self.why = why
            return self.dirty
        p = self.prev
        moved_ctx = sorted(k for k in set(p["ctx"]) | set(self.new["ctx"]) if p["ctx"].get(k) != self.new["ctx"].get(k))
        if moved_ctx:
            for t in self.tiles:
                why[t].append("ctx " + ",".join(moved_ctx[:4]))
        rects, unknown = [], []
        moved_rooms = sorted(k for k in set(p["room"]) | set(self.new["room"]) if p["room"].get(k) != self.new["room"].get(k))
        import collections
        self.moved_fields = collections.Counter()       # which field of the room records moved, over the moved rooms (the change log's why)
        for k in moved_rooms:
            a, b = p["room"].get(k) or {}, self.new["room"].get(k) or {}
            self.moved_fields.update(q for q in set(a) | set(b) if a.get(q) != b.get(q))
        for room in moved_rooms:
            got = room_rect(room) if room_rect else None
            (rects.extend((r, "room " + room) for r in got) if got else unknown.append(room))
        moved_ledges = sorted(set(p["ledge"]) ^ set(self.new["ledge"]))
        for key in moved_ledges:
            course = self.new["ledge"].get(key, p["ledge"].get(key))
            got = ledge_rect(course) if ledge_rect else None
            (rects.extend((r, "ledge " + key[:12]) for r in got) if got else unknown.append("ledge " + key[:12]))
        if unknown:
            for t in self.tiles:
                why[t].append("no rectangle for %s" % ",".join(unknown[:4]))
        for r, label in rects:
            for t in meets([r]):
                if t in why and label not in why[t]:
                    why[t].append(label)
        for t in self.tiles:
            a, b = p["tile_in"].get(t), self.new["tile_in"].get(t)
            if a is None:
                why[t].append("new tile")
            elif b is not None:
                parts = sorted(q for q in set(a) | set(b) if q not in LIVE and a.get(q) != b.get(q))
                if parts:
                    why[t].append("window " + ",".join(parts[:4]))
            if t not in self.has_tile:
                why[t].append("no kept outcome")
        self.why = {t: w for t, w in why.items() if w}
        self.dirty = set(self.why)
        self.moved = {"ctx": moved_ctx, "rooms": moved_rooms, "ledges": moved_ledges}
        return self.dirty

    def replay_ok(self, tile, live):
        """`live` {part: digest} (the parts the tile reads as the tiles before it left them, read where it is solved): True when they
        are the kept ones too."""
        kept = self.prev["tile_in"].get(tile) or {}
        return all(kept.get(q) == v for q, v in live.items())

    def replay_bytes(self, tile):
        """The kept outcome's bytes of a clean tile (read on a fresh connection: any process), or None."""
        if self.dirty is None or tile in self.dirty or self.source is None:
            return None
        return read_piece(self.path, self.kind("tile", self.source), tile)

    def kept_bytes(self, tiles):
        """{tile: kept outcome bytes} of the clean `tiles` that have one, read in one query (this process's own connection)."""
        if self.source is None or not tiles:
            return {}
        want = set(t for t in tiles if t not in (self.dirty or ()))
        return {k: bytes(v) for k, v in self.d.store.db.execute("SELECT key, value FROM piece WHERE kind=? AND hash IS NOT NULL",
                                                                 (self.kind("tile", self.source),)) if k in want}

    def finish(self, outcomes, live=None, order=None, failed=()):
        """Put the step's pieces: `outcomes` {tile: bytes} of every tile that has one (solved here or replayed; None: this step's kept
        piece stands as it is); `live` {tile: {part:
        digest}} the live parts as read; `order` the order piece's value (None: none); `failed` the tiles with no outcome (their pieces are
        removed, so the next run solves them). Returns Dirty.done()'s counts."""
        d = self.d
        for name in ("room", "ledge", "ctx"):
            for k, v in self.new[name].items():
                d.put(self.kind(name), k, v)
            old_keys = set(r[0] for r in d.store.db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL", (self.kind(name),)))
            for k in old_keys - set(self.new[name]):
                d.remove(self.kind(name), k)
        live = live or {}
        for t in self.tiles:
            if t in failed or t not in outcomes:
                d.remove(self.kind("tile"), t)
                d.remove(self.kind("tile_in"), t)
                continue
            if outcomes[t] is not None:
                d.put(self.kind("tile"), t, outcomes[t])
            d.put(self.kind("tile_in"), t, dict(self.new["tile_in"].get(t) or {}, **live.get(t, {})))
        old_tiles = set(r[0] for r in d.store.db.execute("SELECT key FROM piece WHERE kind=? AND hash IS NOT NULL", (self.kind("tile"),)))
        for t in old_tiles - set(self.tiles):
            d.remove(self.kind("tile"), t)
            d.remove(self.kind("tile_in"), t)
        if order is not None:
            d.put(self.kind("order"), "tiles", order)
        return d.done()

    def close(self):
        self.d.close()


LIVE = ("land",)        # the tile_in parts read where the tile is solved (the land the tiles before it left), checked by replay_ok()


def record(fields):
    """A per-room record: {field: digest} of the fields given (None values left out)."""
    return {k: digest_of(v) for k, v in fields.items() if v is not None}


def summary(rec, solved, replayed):
    """One line: why the dirty tiles are dirty (counts by first reason word) and what was replayed."""
    import collections
    reasons = collections.Counter(w.split(" ")[0] for t in rec.dirty for w in rec.why.get(t, [])[:1])
    moved = getattr(rec, "moved", {"ctx": [], "rooms": [], "ledges": []})
    return ("%d of %d tiles dirty (%s), %d replayed from %s; changed pieces: %d rooms, %d ledges, ctx %s"
            % (len(solved), len(rec.tiles), ", ".join("%s %d" % kv for kv in sorted(reasons.items())) or "none", len(replayed),
               rec.source or "-", len(moved["rooms"]), len(moved["ledges"]), ",".join(moved["ctx"]) or "same")
            + ("; room fields moved: %s" % ", ".join("%s %d" % kv for kv in getattr(rec, "moved_fields", {}).most_common(8))
               if getattr(rec, "moved_fields", None) else ""))


__all__ = ["TileRecords", "digest_of", "window_digest", "grid_like", "read_piece", "record", "summary", "canon", "LIVE"]
