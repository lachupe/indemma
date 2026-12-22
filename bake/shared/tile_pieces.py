"""Tiles that read their inputs and are solved again only where an input piece they read changed (FEAT.517 bake reshaping, worker B2).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded" / "we
expect the blast radius of changes to be rational and small".

A tiled step (the planes tiles, bake/planes/planes_keep.py PieceKeep; the paint tiles, bake/paint/paint_tiles.py) names, for every tile, the input
pieces the tile reads, each by its hash (digest_of(): exact bytes, never a tolerance, never a map hash or a file's stamp):

  rooms    {room: {field: digest}}  the per-room inputs (a room's spec, its plane, its floor entry...): a room whose record differs from
                                     the one the step read last time is changed, and the tiles its core (grown by the step's margin) meets
                                     are dirty (bake/shared/touched.py planes_tiles(): the margin is the step's stated read reach);
  ctx      {name: digest}           the inputs every tile reads whole (the rivers, the box...): one differs -> every tile;
  tile_in  {tile: {part: digest}}   the windows of the arrays a tile reads (its own land, water, the surface's grids): a differing part
                                     makes that tile dirty, and the live parts (what the tiles before it did in its reach, known only once
                                     they are done) are checked where the tile is solved (replay_ok()).

The step's own kinds in the piece store (one owner each, bake/shared/store.py's guard): `<step>.room`, `<step>.ctx`,
`<step>.tile_in`, `<step>.tile` (the tile's outcome bytes), a kind for each name of `beside` (what a step keeps of an outcome beside its
bytes, put and removed with them; an outcome without it is not read back) and `<step>.order` (whatever the tiles' order decides, one piece: never an
ordinal inside a tile's piece). A tile not dirty whose outcome piece exists is replayed from it; every other tile is solved. Cold (an
empty store or a changed recorded code set, bake/shared/dirty.py ALL): every tile is solved.
"""
from __future__ import annotations

import hashlib
import struct

import numpy as np

from bake.shared.dirty import Dirty
from bake.shared.store import canon, read_piece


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


class TileRecords:
    """One run of a tiled step against the store (bake/shared/dirty.py's contract). plan() says which tiles are dirty and why; replay_bytes()
    the kept outcome of a clean tile (in any process); keep() puts a solved tile's pieces as it is done, so a stopped run keeps it;
    finish() puts the step's other pieces and moves its cursor (Dirty.done())."""

    def __init__(self, step, store=None, beside=()):
        self.step, self.beside = step, tuple(beside)
        self.d = Dirty(step, [], store=store, own_line=True)
        self.path = self.d.store.path
        self.warm = not self.d.all or self.d.resuming
        self.prev = {"room": {}, "ctx": {}, "tile_in": {}}
        self.has_tile = set()
        if self.warm:
            for name in self.prev:
                self.prev[name] = self.d.store.reader().all(self.kind(name))
            self.has_tile = set.intersection(*(set(self.d.store.reader().keys(self.kind(name))) for name in ("tile", *self.beside)))
        self.new = {"room": {}, "ctx": {}, "tile_in": {}}
        self.why = {}
        self.dirty = None
        self.kept = set()

    def kind(self, name):
        return "%s.%s" % (self.step, name)

    def beside_of(self, name):
        """{tile: value} of the kept pieces of `name` (one of `beside`)."""
        return self.d.store.reader().all(self.kind(name)) if self.warm else {}

    def _drop(self, tile):
        for name in ("tile", "tile_in", *self.beside):
            self.d.remove(self.kind(name), tile)

    def plan(self, tiles, rooms=None, ctx=None, tile_in=None, room_rect=None, meets=None, rooms_decide=True, notes=()):
        """The dirty tiles ({tile key}) and self.why {tile: [reasons]}. `tiles` [tile key] in order; `rooms`, `ctx`, `tile_in` the records as
        the module doc names them; room_rect(room) -> the room's rectangles grown by the margin (as it was and as it is; empty: unknown ->
        every tile); meets(rects) -> {tile key} those rectangles reach. rooms_decide False: the rooms are recorded and their moves named
        (self.moved), never a reason a tile is dirty. `notes`: tile_in parts kept with the tile, never compared (a step's own shortcut to a
        part it does compare)."""
        self.new = {"room": dict(rooms or {}), "ctx": dict(ctx or {}), "tile_in": dict(tile_in or {})}
        self.tiles = list(tiles)
        why = {t: [] for t in self.tiles}
        if not self.warm:
            self.dirty = set(self.tiles)
            for t in self.tiles:
                why[t].append("cold (%s)" % self.d.code.why)
            self.why = why
            return self.dirty
        p = self.prev
        moved_ctx = sorted(k for k in set(p["ctx"]) | set(self.new["ctx"]) if p["ctx"].get(k) != self.new["ctx"].get(k))
        if moved_ctx:
            for t in self.tiles:
                why[t].append("ctx " + ",".join(moved_ctx))
        rects, unknown = [], []
        moved_rooms = sorted(k for k in set(p["room"]) | set(self.new["room"]) if p["room"].get(k) != self.new["room"].get(k))
        import collections
        self.moved_fields = collections.Counter()
        for k in moved_rooms:
            a, b = p["room"].get(k) or {}, self.new["room"].get(k) or {}
            self.moved_fields.update(q for q in set(a) | set(b) if a.get(q) != b.get(q))
        for room in moved_rooms if rooms_decide else ():
            got = room_rect(room) if room_rect else None
            (rects.extend((r, "room " + room) for r in got) if got else unknown.append(room))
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
                parts = sorted(q for q in set(a) | set(b) if q not in LIVE and q not in notes and a.get(q) != b.get(q))
                if parts:
                    why[t].append("window " + ",".join(parts))
            if t not in self.has_tile:
                why[t].append("no kept outcome")
        self.why = {t: w for t, w in why.items() if w}
        self.dirty = set(self.why)
        self.moved = {"ctx": moved_ctx, "rooms": moved_rooms}
        return self.dirty

    def replay_ok(self, tile, live):
        """`live` {part: digest} (the parts the tile reads as the tiles before it left them, read where it is solved): True when they
        are the kept ones too."""
        kept = self.prev["tile_in"].get(tile) or {}
        return all(kept.get(q) == v for q, v in live.items())

    def replay_bytes(self, tile):
        """The kept outcome's bytes of a clean tile (read on a fresh connection: any process), or None."""
        if self.dirty is None or tile in self.dirty or not self.warm:
            return None
        return read_piece(self.path, self.kind("tile"), tile)

    def kept_bytes(self, tiles):
        """{tile: kept outcome bytes} of the clean `tiles` that have one, read in one query (this process's own connection)."""
        if not self.warm or not tiles:
            return {}
        want = set(t for t in tiles if t not in (self.dirty or ()))
        return {k: v for k, v in self.d.store.reader().all_bytes(self.kind("tile")).items() if k in want}

    def _records(self):
        d = self.d
        for name in ("room", "ctx"):
            for k, v in self.new[name].items():
                d.put(self.kind(name), k, v)
            for k in set(d.store.reader().keys(self.kind(name))) - set(self.new[name]):
                d.remove(self.kind(name), k)

    def keep(self, tile, outcome, live=None, beside=None):
        """A solved tile's outcome put as it is done (Dirty.checkpoint()): a run stopped later keeps it and the next run replays it. The
        first one also puts the step's room and ctx records and takes the input record from every dirty tile, so a tile not yet solved is
        solved by the next run."""
        d = self.d
        if not self.kept:
            self._records()
            for t in sorted(self.dirty or ()):
                d.remove(self.kind("tile_in"), t)
        d.put(self.kind("tile"), tile, outcome)
        for name in self.beside:
            d.put(self.kind(name), tile, beside[name])
        d.put(self.kind("tile_in"), tile, dict(self.new["tile_in"].get(tile) or {}, **(live or {})))
        self.kept.add(tile)
        d.checkpoint()

    def finish(self, outcomes, live=None, order=None, failed=()):
        """Put the step's pieces: `outcomes` {tile: bytes} of every tile that has one (solved here or replayed; None: this step's kept
        piece stands as it is); `live` {tile: {part:
        digest}} the live parts as read; `order` the order piece's value (None: none); `failed` the tiles with no outcome (their pieces are
        removed, so the next run solves them). Returns Dirty.done()'s counts."""
        d = self.d
        if not self.kept:
            self._records()
        live = live or {}
        for t in self.tiles:
            if t in self.kept:
                continue
            if t in failed or t not in outcomes:
                self._drop(t)
                continue
            if outcomes[t] is not None:
                d.put(self.kind("tile"), t, outcomes[t])
            d.put(self.kind("tile_in"), t, dict(self.new["tile_in"].get(t) or {}, **live.get(t, {})))
        old_tiles = set(d.store.reader().keys(self.kind("tile")))
        for t in old_tiles - set(self.tiles):
            self._drop(t)
        if order is not None:
            d.put(self.kind("order"), "tiles", order)
        return d.done()

    def close(self):
        self.d.close()


LIVE = ("near",)


def record(fields):
    """A per-room record: {field: digest} of the fields given (None values left out)."""
    return {k: digest_of(v) for k, v in fields.items() if v is not None}


def reason_parts(reason):
    """A reason as the parts it names: "window a,b" -> ["window a", "window b"], "room X" -> ["room"], "cold (why)" as it is."""
    head, _, rest = reason.partition(" ")
    if head in ("window", "ctx") and rest:
        return ["%s %s" % (head, part) for part in rest.split(",")]
    if head == "room":
        return ["room"]
    return [reason]


def reason_counts(rec):
    """{reason part: tiles} over the dirty tiles, every reason of a tile counted (reason_parts())."""
    import collections
    return collections.Counter(part for t in rec.dirty for part in sorted({p for w in rec.why.get(t, []) for p in reason_parts(w)}))


def summary(rec, solved, replayed):
    """One line: why the dirty tiles are dirty (tiles per reason part, reason_counts()) and what was replayed."""
    reasons = reason_counts(rec)
    moved = getattr(rec, "moved", {"ctx": [], "rooms": []})
    return (rec.d.line(len(replayed), len(solved)) + "; %d of %d tiles dirty (%s), %d replayed; changed pieces: %d rooms, ctx %s"
            % (len(solved), len(rec.tiles), ", ".join("%s %d" % kv for kv in sorted(reasons.items())) or "none", len(replayed),
               len(moved["rooms"]), ",".join(moved["ctx"]) or "same")
            + ("; room fields moved: %s" % ", ".join("%s %d" % kv for kv in getattr(rec, "moved_fields", {}).most_common(8))
               if getattr(rec, "moved_fields", None) else ""))


__all__ = ["TileRecords", "digest_of", "window_digest", "grid_like", "read_piece", "record", "summary", "reason_parts", "reason_counts", "canon",
           "LIVE"]
