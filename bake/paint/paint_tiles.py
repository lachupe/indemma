"""The paint tiles (bake/paint/surface_paint.py paint_tile()) as pieces in the store, painted again only where an input piece a tile reads changed
(FEAT.517 bake reshaping, worker B2; bake/shared/tile_pieces.py is the rule, this file names what a paint tile reads).

A paint tile reads: its window; the plates it is handed (each plate's dict), their rooms, and for each room the rooms across its four sides
(C.index.at(), as plate_share() looks them up); the paths it is handed; the classes' marsh weight under its window (C.paint_class_fine) and the land under its window and a point round it (C.paint_land); and,
whole, the box, the paint's area and the rivers (river_distance()). Those are its record; a tile whose record is the kept one is replayed
from its piece (`paint.<stage>.tile`, the paint and the ways bytes), every other tile is painted. Cold (an empty store or another code key):
every tile is painted.
"""
from __future__ import annotations

import json
import zlib

import numpy as np

from bake.paint import secret_walks
from bake.shared import tile_pieces
from bake.shared.tile_pieces import digest_of


def _key(win):
    return "%d_%d_%d_%d" % tuple(int(v) for v in win)


def _across(C, r):
    """The rooms across a room's four sides as plate_share() finds them: [(id, terrain) or None] west, east, south, north."""
    if r is None:
        return None
    w, s, ww, hh = r["rect"]
    out = []
    for at in ((w - 0.25, r["cy"]), (w + ww + 0.25, r["cy"]), (r["cx"], s - 0.25), (r["cx"], s + hh + 0.25)):
        other = C.index.at(at[0], at[1], skip=r["id"])
        out.append(None if other is None else (other.get("id"), other.get("terrain")))
    return out


class Reader:
    """job_record() for every job of one run: each plate (with its room and the rooms across) and each path digested once, by index."""

    def __init__(self, C):
        self.C, self.plates, self.paths = C, {}, {}

    def plate(self, k):
        if k not in self.plates:
            p = self.C.plates[k]
            r = self.C.rooms.get(p["id"])
            self.plates[k] = digest_of((p, r, _across(self.C, r)))
        return self.plates[k]

    def path(self, k):
        if k not in self.paths:
            self.paths[k] = digest_of(self.C.paint_paths[k])
        return self.paths[k]

    def record(self, job):
        """{part: digest} of what paint_tile(job) reads (module doc)."""
        (y0, y1, x0, x1), plate_ids, path_ids = job
        a = self.C.paint_area
        cls = self.C.paint_class_fine[y0 - a[0]:y1 - a[0], x0 - a[2]:x1 - a[2]]
        land = self.C.paint_land[max(y0 - 1, 0):y1 + 1, max(x0 - 1, 0):x1 + 1]
        return {"win": digest_of((y0, y1, x0, x1)), "plates": digest_of([self.plate(k) for k in plate_ids]),
                "paths": digest_of([self.path(k) for k in path_ids]), "classes": digest_of(cls), "land": digest_of(land)}


class PaintPieces:
    """plan(C, jobs) -> the jobs to paint (the others' blocks in self.replayed); solved(win, paint, ways) for each painted one, put at once
    (TileRecords.keep()); finish()."""

    def __init__(self, step, say=print, store=None):
        self.step, self.say = step, say
        self.rec = tile_pieces.TileRecords(step, store=store)
        self.replayed, self.outcomes = [], {}

    def plan(self, C, jobs):
        keys = [_key(j[0]) for j in jobs]
        ctx = {"box": digest_of(C.box), "area": digest_of(list(C.paint_area)), "rivers": digest_of(getattr(C, "rivers", None))}
        reader = Reader(C)
        dirty = self.rec.plan(keys, ctx=ctx, tile_in={k: reader.record(j) for k, j in zip(keys, jobs)})
        kept = self.rec.kept_bytes([k for k in keys if k not in dirty])
        todo = []
        for k, job in zip(keys, jobs):
            data = kept.get(k)
            if data is None:
                todo.append(job)
                continue
            y0, y1, x0, x1 = job[0]
            raw = zlib.decompress(data)
            n = (y1 - y0) * (x1 - x0) * 4
            self.replayed.append(((y0, y1, x0, x1), np.frombuffer(raw[:n], np.uint8).reshape(y1 - y0, x1 - x0, 4),
                                  np.frombuffer(raw[n:2 * n], np.uint8).reshape(y1 - y0, x1 - x0, 4), secrets_of(raw[2 * n:])))
            self.outcomes[k] = None
        self.say("  paint tiles (pieces, %s): %s" % (self.step, tile_pieces.summary(self.rec, {_key(j[0]) for j in todo}, self.replayed)))
        return todo

    def solved(self, win, paint, ways, secrets):
        key = _key(win)
        self.outcomes[key] = tile_bytes(paint, ways, secrets)
        self.rec.keep(key, self.outcomes[key])

    def finish(self):
        counts = self.rec.finish(self.outcomes)
        self.say("  paint tiles (pieces, %s): put %s" % (self.step, counts))
        return counts

    def close(self):
        """End the run: a stopped one commits the tiles it painted (TileRecords.close())."""
        self.rec.close()


def tile_bytes(paint, ways, secrets=()):
    said = [json.dumps([[patch.pair, patch.window] for patch in secrets]).encode() + b"\n"] + [secret_walks.planes(patch) for patch in secrets] if secrets else []
    return zlib.compress(b"".join([np.ascontiguousarray(paint, np.uint8).tobytes(), np.ascontiguousarray(ways, np.uint8).tobytes()] + said), 1)


def secrets_of(raw):
    if not raw:
        return []
    head, _, rest = raw.partition(b"\n")
    out, at = [], 0
    for pair, window in json.loads(head):
        size = 9 * (window[1] - window[0]) * (window[3] - window[2])
        out.append(secret_walks.patch_of(pair, window, rest[at:at + size]))
        at += size
    return out
