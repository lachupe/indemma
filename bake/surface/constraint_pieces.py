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
The code is not in a stamp: the pieces name the surface step's recorded code set (bake/shared/dirty.py), and a changed set reads none back.
"""
from __future__ import annotations

import hashlib
import math
import os
import pickle
from types import SimpleNamespace

import numpy as np

from bake.shared.surface_pieces import unwrap, wrap
from bake.shared.surface_resume import key_of_parts, key_parts, unshared, value_bytes

PLATE = "surface_plate"
CUTS = "surface_room_cuts"
CORRIDOR = "surface_corridor"
LIP = "surface_lip_line"
FILL = "surface_fill_hole"
PLATE_REACH = 2
CUT_REACH = 2
LIP_REACH = 2


def _sha(*chunks):
    h = hashlib.sha256()
    for c in chunks:
        c = c if isinstance(c, bytes) else repr(c).encode()
        h.update(b"%d\0" % len(c))
        h.update(c)
    return h.hexdigest()


class Reach:
    """The stated reach of each builder, as the hash of what lies in it. One a build (the rooms, the land and the context of `C`)."""

    def __init__(self, C):
        self.C = C
        self.tables = (C.rooms, C.bridges, C.traps)
        self._rec = {}
        self._plate = {}
        ups = [C.up_land, C.up_water]
        mountain = getattr(C, "mountain", None)
        self.mountain = mountain
        self.ups = ups
        self.head = _sha(C.detail, sorted(C.box.items()) if isinstance(C.box, dict) else C.box, C.rows, C.columns,
                         C.entrances is None)
        self._ids, self._land = {}, {}

    def record(self, i):
        """The hash of room `i`'s record (a room, a bridge or a deathtrap), "none" for an id the map has not."""
        if i not in self._rec:
            for table in self.tables:
                if i in table:
                    self._rec[i] = _sha(value_bytes(table[i]))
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
            self._plate[i] = "none" if p is None else _sha(value_bytes(p))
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

    def points(self, rect, margin):
        """The fine points (j0, j1, i0, i1) of the rect grown by `margin` cells, clamped to the box."""
        from bake.shared.ctx import pt_of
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
            ya, yb = int(min(up.y0[j0], up.y1[j0])), int(max(up.y0[j1 - 1], up.y1[j1 - 1]))
            xa, xb = int(min(up.x0[i0], up.x1[i0])), int(max(up.x0[i1 - 1], up.x1[i1 - 1]))
            block = np.ascontiguousarray(c[ya:yb + 1, xa:xb + 1])
            parts.append(repr((ya, yb, xa, xb, block.dtype.str)).encode() + block.tobytes())
        self._land[memo] = _sha(*parts)
        return self._land[memo]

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
        return _sha(self.head, "corridor", key, value_bytes(info), self.plate(plates, key[0]), self.plate(plates, key[1]))

    def lip_rect(self, ln):
        """The cells (west, south, width, height) of a lip line's strip: its room's middle out to `far` units along `dir`, its sideways spread."""
        from bake.shared.ctx import point_cell
        x, y = point_cell(float(ln["ci"]), float(ln["cj"]))
        far = (max(float(ln["far"]), float(np.max(ln["d"]))) + 16.0) / 16.0
        return (x - far, y - far, 2 * far, 2 * far)

    def lip_stamp(self, ln, plates):
        rect = self.lip_rect(ln)
        near = self.ids_in(rect, LIP_REACH)
        return _sha(self.head, "lip", value_bytes(ln), [(k, self.plate(plates, k)) for k in near], self.land(rect, LIP_REACH))


ENV = "MUME_CONSTRAINT_PIECES"
OWNER = "surface"
INPUTS = "surface_inputs"
INPUTS_KEY = "pickle"


def inputs_kind(stage):
    return "%s.%s" % (INPUTS, stage)


def put_inputs(store, inputs, stage):
    """The surface's inputs (surface_io.surface_inputs()), one piece of stage `stage`: what the paint step reads. The piece holds their values
    alone (surface_resume.unshared()): a run that read parts of the land back puts the bytes of the run that made them."""
    data = unshared(inputs)
    with store.tx() as tx:
        tx.put_bytes(inputs_kind(stage), INPUTS_KEY, data, "%s.%s" % (OWNER, stage))
        return dict(tx.puts, bytes=len(data))


def inputs_of(reader, stage):
    data = reader.get_bytes(inputs_kind(stage), INPUTS_KEY)
    if data is None:
        raise LookupError("no %s piece in the store: the world bake of stage %s has not put the surface's inputs" % (inputs_kind(stage), stage))
    return pickle.loads(data)


def announce(keep):
    """Name the store of the surface's pieces for this bake's processes (surface_io.surface_stage()):
    `keep` tile_keep.tile_keep_of()'s {"store": path or None (the checkout's)}, or None: no pieces, nothing named."""
    if keep:
        from bake.shared.store import store_path
        os.environ[ENV] = keep.get("store") or store_path()
    else:
        os.environ.pop(ENV, None)


ROOM_PLANES_READS = ("rooms", "bridges", "beds", "plate_by_id", "columns", "rows", "portal_sides", "sea_water", "up_land", "up_water", "mountain", "detail", "box")


def handed_parts(C):
    """{part: sum} of what room_planes.solve() reads of the constraints `C`."""
    return key_parts("room planes' constraints", {name: getattr(C, name) for name in ROOM_PLANES_READS})


def handed(C):
    """What the planes' process takes of the surface's constraints instead of building them again, with the sums they had when they were built
    (solved_surface()); None where `C` holds no whole surface."""
    parts = getattr(C, "handed_parts", None)
    return {"parts": parts, "reads": {name: getattr(C, name) for name in ROOM_PLANES_READS}} if parts else None


def taken(passed, say=print):
    """The constraints of handed(), `sum` their one sum; None where nothing was given or a part is not as it was built: the solve then builds its own."""
    if passed is None:
        return None
    C = SimpleNamespace(**passed["reads"])
    parts = handed_parts(C)
    if parts != passed["parts"]:
        say("room planes: the surface's constraints are built again, for these changed after they were built: %s" % ", ".join(
            sorted(name for name in parts if parts[name] != passed["parts"].get(name))))
        return None
    C.sum = key_of_parts(parts)
    return C


WINDOW_KINDS = (PLATE, CUTS, CORRIDOR)
ALL_KINDS = WINDOW_KINDS + (FILL, LIP)


class Readback:
    def __init__(self, path, kinds=ALL_KINDS):
        from bake.shared.code_ran import Kept
        from bake.shared.store import Store
        store = Store(path, create=False)
        try:
            store.db.execute("BEGIN")
            reader = store.reader()
            self.fresh = Kept.of(reader, OWNER, reader.step(OWNER)["code"], join=False).fresh()
            self.read = {kind: reader.all_bytes(kind) if self.fresh else {} for kind in kinds}
        finally:
            store.close()
        self.built = {}

    def kept(self, kind):
        return self.read[kind]

    def live_key(self, kind, key):
        pass

    def put(self, kind, key, data):
        pass


def readback(kinds=ALL_KINDS):
    path = os.environ.get(ENV)
    if not path or not os.path.isfile(path):
        return None
    reader = Readback(path, kinds)
    return reader if reader.fresh else None


def window_pieces():
    return readback(WINDOW_KINDS)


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


def constraints(inputs, workers, say, caller, pieces=None):
    from bake.surface import surface_bake
    if pieces is None and caller != OWNER:
        pieces = readback()
    return surface_bake.build_constraints(inputs, workers, say, caller=caller, pieces=pieces)
