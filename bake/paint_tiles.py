"""The paint tiles (bake/surface_paint.py paint_tile()) as pieces in the store, painted again only where an input piece a tile reads changed
(FEAT.517 bake reshaping, worker B2; bake/tile_pieces.py is the rule, this file names what a paint tile reads).

A paint tile reads: its window; the plates it is handed (each plate's dict), their rooms, and for each room the rooms across its four sides
(C.index.at(), as plate_share() looks them up); the paths it is handed; the classes' marsh weight under its window (C.paint_class_fine); and,
whole, the box, the paint's area and the rivers (river_distance()). Those are its record; a tile whose record is the kept one is replayed
from its piece (`paint.<stage>.tile`, the paint and the ways bytes), every other tile is painted. Cold (an empty store or another code key):
every tile is painted.
"""
from __future__ import annotations

import zlib

import numpy as np

from bake import tile_pieces
from bake.tile_pieces import digest_of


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


def job_record(C, job):
    """{part: digest} of what paint_tile(job) reads (module doc)."""
    (y0, y1, x0, x1), plate_ids, path_ids = job
    plates = []
    for k in plate_ids:
        p = C.plates[k]
        r = C.rooms.get(p["id"])
        plates.append((p, r, _across(C, r)))
    paths = [C.paint_paths[k] for k in path_ids]
    a = C.paint_area
    cls = C.paint_class_fine[y0 - a[0]:y1 - a[0], x0 - a[2]:x1 - a[2]]
    return {"win": digest_of((y0, y1, x0, x1)), "plates": digest_of(plates), "paths": digest_of(paths), "classes": digest_of(cls)}


class PaintPieces:
    """plan(C, jobs) -> the jobs to paint (the others' blocks in self.replayed); solved(win, paint, ways) for each painted one; finish()."""

    def __init__(self, step, code, say=print, store=None):
        self.step, self.say = step, say
        self.rec = tile_pieces.TileRecords(step, code, store=store)
        self.replayed, self.outcomes = [], {}

    def plan(self, C, jobs):
        keys = [_key(j[0]) for j in jobs]
        ctx = {"box": digest_of(C.box), "area": digest_of(list(C.paint_area)), "rivers": digest_of(getattr(C, "rivers", None))}
        dirty = self.rec.plan(keys, ctx=ctx, tile_in={k: job_record(C, j) for k, j in zip(keys, jobs)})
        todo = []
        for k, job in zip(keys, jobs):
            data = None if k in dirty else self.rec.replay_bytes(k)
            if data is None:
                todo.append(job)
                continue
            y0, y1, x0, x1 = job[0]
            raw = zlib.decompress(data)
            n = (y1 - y0) * (x1 - x0) * 4
            self.replayed.append(((y0, y1, x0, x1), np.frombuffer(raw[:n], np.uint8).reshape(y1 - y0, x1 - x0, 4),
                                  np.frombuffer(raw[n:], np.uint8).reshape(y1 - y0, x1 - x0, 4)))
            self.outcomes[k] = None if self.rec.source == self.step else data
        self.say("  paint tiles (pieces, %s): %s" % (self.step, tile_pieces.summary(self.rec, {_key(j[0]) for j in todo}, self.replayed)))
        return todo

    def solved(self, win, paint, ways):
        self.outcomes[_key(win)] = tile_bytes(paint, ways)

    def finish(self):
        counts = self.rec.finish(self.outcomes)
        self.say("  paint tiles (pieces, %s): put %s" % (self.step, counts))
        self.rec.close()
        return counts


def tile_bytes(paint, ways):
    return zlib.compress(np.ascontiguousarray(paint, np.uint8).tobytes() + np.ascontiguousarray(ways, np.uint8).tobytes(), 1)
