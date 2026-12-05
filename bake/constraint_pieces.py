"""The surface's constraint objects as pieces of the bake store, one per change (FEAT.517, ADR 0261): a room's plate (key the room id), a
room's side cuts (the room id), a walked corridor (the exit pair "a/b") and a ridge's lip line (its id "ridge/room"). Each is stamped with the
hash of what its builder reads, within a STATED REACH (below): an object whose stamp equals its piece's is read back, any other is built
again (surface_bake.build_constraints()). tests/test_constraint_pieces.py records every read a builder makes and fails one outside its reach.

The user (2026-12-05): "we expect the blast radius of changes to be rational and small".

What a builder reads, and so what its stamp hashes:
    plate (plate_rule)       the room's record; every room whose cells meet the room's rect grown by PLATE_REACH cells (the probes at
                             12-26 units round its middle, index.at()); the room's open-water bearings and portal sides; the land (the
                             coarse fill, the water share, the mountains' relief and share) over the grown rect
    side cuts (room_cuts)    the room's record and plate; every room, bridge and deathtrap whose cells meet the rect grown by CUT_REACH
                             cells, and their plates; its exits' targets (records, plates, or none); its portal and open sides, whether the
                             inputs know the entrances; the land over the grown rect
    corridor (corridor)      the pair's walk record (`info`) and its two plates
    lip line (line_cuts)     the line's record (its ridge's strip for one room); the plates of the rooms whose cells meet its strip's box
                             grown by LIP_REACH cells (the clear ground round them); the land over that box
The code key (the import graph of bake.surface_bake) is in every stamp: a code edit rebuilds every object once.
"""
from __future__ import annotations

import hashlib
import math
import os
import pickle

import numpy as np

from bake.surface_pieces import unwrap, wrap

PLATE = "surface_plate"
CUTS = "surface_room_cuts"
CORRIDOR = "surface_corridor"
LIP = "surface_lip_line"
FILL = "surface_fill_hole"      # key a hole's first texel "j/i" (surface_bake.fill_coarse(): the covered land filled hole by hole)
PLATE_REACH = 2                 # cells round a room's rect: plate_rule()'s probes reach 26 units (1.7 cells) from its middle
CUT_REACH = 2                   # cells: room_cuts() looks 4 units over each side, a cell round the side's middle, FACE_DEEP into the land
LIP_REACH = 2                   # cells round a lip line's strip box (its samples, the water look either side)


def _sha(*chunks):
    h = hashlib.sha256()
    for c in chunks:
        c = c if isinstance(c, bytes) else repr(c).encode()
        h.update(b"%d\0" % len(c))
        h.update(c)
    return h.hexdigest()


def _value(v):
    """A value's bytes for a stamp: its pickle (the same object built the same way is the same bytes; two pickles that differ only cost a
    build again, never a wrong read back)."""
    return pickle.dumps(v, protocol=4)


class Reach:
    """The stated reach of each builder, as the hash of what lies in it. One a build (the rooms, the land and the context of `C`)."""

    def __init__(self, C, code):
        self.C, self.code = C, code
        self.tables = (C.rooms, C.bridges, C.traps)
        self._rec = {}
        self._plate = {}
        ups = [C.up_land, C.up_water]
        mountain = getattr(C, "mountain", None)
        self.mountain = mountain
        self.ups = ups
        self.head = _sha(code, C.detail, sorted(C.box.items()) if isinstance(C.box, dict) else C.box, C.rows, C.columns,
                         C.entrances is None)
        # (a plate's and its cuts' stamps read the same rect at the same reach: each is hashed once a build. The land sources and the
        # cells' index are made before the first stamp and never replaced in a build, so a hash by (rect, margin) stays true)
        self._ids, self._land = {}, {}

    # --- records --------------------------------------------------------------------------------------------------------------
    def record(self, i):
        """The hash of room `i`'s record (a room, a bridge or a deathtrap), "none" for an id the map has not."""
        if i not in self._rec:
            for table in self.tables:
                if i in table:
                    self._rec[i] = _sha(_value(table[i]))
                    break
            else:
                self._rec[i] = "none"
        return self._rec[i]

    def begin(self):
        """Forget the hashes: a kind's stamps are made at once, after the steps that move plates and rooms (terraces, beds, pads, bridges)."""
        self._plate = {}
        self._rec = {}

    def plate(self, plates, i):
        """The hash of plate `i` as it stands now, "none" for none (kept until begin())."""
        if i not in self._plate:
            p = plates.get(i)
            self._plate[i] = "none" if p is None else _sha(_value(p))
        return self._plate[i]

    def ids_in(self, rect, margin):
        """Every room, bridge and deathtrap whose cells (C.all_index's buckets) meet the rect (west, south, width, height in cells) grown
        by `margin` cells: what RectIndex.at() and near() can return for a place in it."""
        memo = (tuple(rect), margin)
        if memo in self._ids:
            return self._ids[memo]
        w, s, ww, hh = rect
        x0, x1 = int(math.floor(w - margin + 0.5)), int(math.floor(w + ww + margin + 0.5))
        y0, y1 = int(math.floor(s - margin + 0.5)), int(math.floor(s + hh + margin + 0.5))
        cells = self.C.all_index.cells
        out = set()
        for cx in range(x0, x1 + 1):
            for cy in range(y0, y1 + 1):
                out.update(cells.get((cx, cy), ()))
        self._ids[memo] = sorted(out, key=int)
        return self._ids[memo]

    # --- the land ---------------------------------------------------------------------------------------------------------------
    def points(self, rect, margin):
        """The fine points (j0, j1, i0, i1) of the rect grown by `margin` cells, clamped to the box."""
        from bake.ctx import pt_of
        w, s, ww, hh = rect
        i0, j1 = pt_of(w - margin, s - margin)
        i1, j0 = pt_of(w + ww + margin, s + hh + margin)
        C = self.C
        return (max(int(math.floor(j0)) - 1, 0), min(int(math.ceil(j1)) + 2, C.rows),
                max(int(math.floor(i0)) - 1, 0), min(int(math.ceil(i1)) + 2, C.columns))

    def land(self, rect, margin):
        """The hash of every source sample base_points(), wet_at() and the mountains' field read at the fine points of the grown rect: the
        coarse fill and the water share (texels), the relief and the share (the mid grid)."""
        memo = (tuple(rect), margin)
        if memo in self._land:
            return self._land[memo]
        j0, j1, i0, i1 = self.points(rect, margin)
        if j0 >= j1 or i0 >= i1:
            return "outside"
        parts = []
        sources = [(self.ups[0], None), (self.ups[1], None)]
        if self.mountain is not None:
            sources += [(self.mountain.up, None), (self.mountain.up, self.mountain.share)]
        for up, source in sources:
            c = up.coarse if source is None else source
            # (grid._axis: y0 and y1 = y0 + 1 clamped never fall along the points, so the texels the points read run from y0 of the first
            # point to y1 of the last: the bounds the slices' min and max gave, without a pass over them)
            ya, yb = int(min(up.y0[j0], up.y1[j0])), int(max(up.y0[j1 - 1], up.y1[j1 - 1]))
            xa, xb = int(min(up.x0[i0], up.x1[i0])), int(max(up.x0[i1 - 1], up.x1[i1 - 1]))
            block = np.ascontiguousarray(c[ya:yb + 1, xa:xb + 1])
            parts.append(repr((ya, yb, xa, xb, block.dtype.str)).encode() + block.tobytes())
        self._land[memo] = _sha(*parts)
        return self._land[memo]

    # --- the stamps -------------------------------------------------------------------------------------------------------------
    def plate_stamp(self, r):
        C, i = self.C, r["id"]
        near = self.ids_in(r["rect"], PLATE_REACH)
        sides = [(i, k) in C.open_water for k in range(8)] + [repr(C.portal_sides.get((i, letter))) for letter in "wesn"]
        return _sha(self.head, "plate", self.record(i), [(k, self.record(k)) for k in near], sides, self.land(r["rect"], PLATE_REACH))

    def cuts_stamp(self, r, plates):
        C, i = self.C, r["id"]
        near = self.ids_in(r["rect"], CUT_REACH)
        targets = sorted({t for _d, ts, _f in r["exits"] for t in ts}, key=str)
        sides = [(repr(C.portal_sides.get((i, letter))), (i, letter) in C.open_side_letters) for letter in "nesw"]
        return _sha(self.head, "cuts", self.record(i), self.plate(plates, i), [(k, self.record(k), self.plate(plates, k)) for k in near],
                    [(t, self.record(t), self.plate(plates, t)) for t in targets], sides, self.land(r["rect"], CUT_REACH))

    def corridor_stamp(self, key, info, plates):
        return _sha(self.head, "corridor", key, _value(info), self.plate(plates, key[0]), self.plate(plates, key[1]))

    def lip_rect(self, ln):
        """The cells (west, south, width, height) of a lip line's strip: its room's middle out to `far` units along `dir`, its sideways spread."""
        from bake.ctx import point_cell
        x, y = point_cell(float(ln["ci"]), float(ln["cj"]))
        far = (max(float(ln["far"]), float(np.max(ln["d"]))) + 16.0) / 16.0
        return (x - far, y - far, 2 * far, 2 * far)

    def lip_stamp(self, ln, plates):
        rect = self.lip_rect(ln)
        near = self.ids_in(rect, LIP_REACH)
        return _sha(self.head, "lip", _value(ln), [(k, self.plate(plates, k)) for k in near], self.land(rect, LIP_REACH))


ENV = "MUME_CONSTRAINT_PIECES"      # the store the owner's pieces are in, for the bake's other processes (announce())
OWNER = "surface"                   # the one step that puts them (surface_pieces.STEP: bake/store.py's guard, one owner a kind)


def announce(keep):
    """Name the store of the surface's pieces for this bake's processes (surface_io.surface_stage(), beside constraints_cache.announce()):
    `keep` tile_keep.tile_keep_of()'s {"store": path or None (the checkout's)}, or None: no pieces, nothing named."""
    if keep:
        from bake.store import store_path
        os.environ[ENV] = keep.get("store") or store_path()
    else:
        os.environ.pop(ENV, None)


class Readback:
    """The constraint objects as a step that does not own them reads them (land_features, room_planes, paint_stage: constraints_cache on
    a miss): kept() is the owner's pieces, an object whose stamp is its piece's is read back, any other is built and NOT put (put() and
    live_key() do nothing: only the owner writes its kinds, and only its own run says which keys are live)."""

    def __init__(self, path):
        from bake.store import Store, Tx
        self.store = Store(path)
        self._read = Tx(self.store.db, 0)
        self.read = {}
        self.built = {}

    def kept(self, kind):
        if kind not in self.read:
            self.read[kind] = self._read.all_bytes(kind)
        return self.read[kind]

    def live_key(self, kind, key):
        pass

    def put(self, kind, key, data):
        pass

    def close(self):
        self.store.close()


def readback():
    """A Readback of the store announce() named, or None (no pieces in this bake: every object is built)."""
    path = os.environ.get(ENV)
    return Readback(path) if path and os.path.exists(path) else None


def take(pieces, kind, stamps):
    """{key: object} of the pieces whose stamp is the object's own (read back); every key in `stamps` is live this run."""
    got = {}
    if pieces is None:
        return got
    kept = pieces.kept(kind)
    for key, stamp in stamps.items():
        pieces.live_key(kind, key)
        data = unwrap(kept.get(key), stamp)
        if data is not None:
            got[key] = pickle.loads(data)
    return got


def put(pieces, kind, key, stamp, obj):
    if pieces is not None:
        pieces.put(kind, key, wrap(stamp, pickle.dumps(obj, protocol=4)))
