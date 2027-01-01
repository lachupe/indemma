"""The surface's results as pieces of the bake store (FEAT.517 B1; bake/shared/dirty.py, bake/shared/store.py): the release tiles (with their cores'
held points), the borders' relief per room, the hand courses, the FLOW networks' drains, the crags' and the blades' row bands. One step,
`surface`, owns their kinds.

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed." / "we expect the
blast radius of changes to be rational and small".

Each piece is the hash of everything its part read (its inputs) and its result: a part whose inputs hash the same as its piece's takes
the piece's result, any other is computed again and put. A piece hash, never a tolerance, an area or a map hash: a bake on a primed
store gives the bytes a bake on an empty one gives (tests/test_surface_pieces.py, the proof on the kept inputs).

    pieces = Pieces(store)               # store None: the checkout's (store_path())
    kept = pieces.kept(KIND)             # {key: bytes} read before a pool forks
    got = unwrap(kept.get(key), digest)  # the result's bytes, or None: compute
    pieces.put(KIND, key, wrap(digest, result))
    pieces.done(say)                     # every put, and the pieces of parts no longer there removed, in one transaction
    pieces.end(); pieces.write(say)      # the same in two calls: write() may run in a process forked after end()
"""
from __future__ import annotations

import hashlib

import numpy as np

STEP = "surface"
TILE = "surface_tile"           # key "ty/tx" (bake/surface/surface_tile.py)
BORDER = "surface_border"       # key the room id (bake/surface/surface_borders.py)
CRAG = "surface_crag_band"      # key the band's first row (bake/surface/surface_blades.py crag_all())
BLADE = "surface_blade_band"    # key the band's first row (bake/surface/surface_blades.py unblade_all())
RIVER = "surface_river"         # key the hand course's id (bake/surface/surface_rivers.py finish_rivers(); a canyon's course is made every time)
DRAIN = "surface_drain"         # key the network's first FLOW exit "up>down" (bake/surface/surface_rivers.py drain_flows())
LAND_BLOCK = "land_block"       # key "by/bx": the land as it leaves the tiles, 8 x 8 cells on the 1/1024 grid (surface_bake.blend_blocks())
LAND_STAMP = "land_block_stamp" # key "by/bx": the hash of what the block was blended from (its tiles' inputs hashes, its old grid)
_MAGIC = b"surface-piece-1\0"


class Hasher:
    """sha256 over a part's inputs, each put with its length (no two inputs run together); arrays by dtype, shape and bytes."""

    def __init__(self, *head):
        self.h = hashlib.sha256()
        for value in head:
            self.text(repr(value))

    def chunk(self, data):
        self.h.update(b"%d\0" % len(data))
        self.h.update(data)

    def text(self, value):
        self.chunk(value.encode())

    def array(self, a):
        if a is None:
            return self.chunk(b"none")
        a = np.ascontiguousarray(a)
        self.chunk(a.dtype.str.encode() + repr(a.shape).encode())
        self.chunk(a.tobytes())

    def value(self, v):
        """Any value the surface's resume reads (surface_resume.value_bytes(): a set by its members, an array by its bytes)."""
        from bake.shared.surface_resume import value_bytes
        self.chunk(value_bytes(v))

    def hexdigest(self):
        return self.h.hexdigest()


def objects_digest(C, idx, pieces):
    """One hash text of the plates and corridors `idx` names (objects_for_window()'s {"plates": [k], "corridors": [k]}): each by its index
    and its value's hash, the values hashed once a run (kept on `pieces`, never on the context: a new build is new lists)."""
    cache = pieces.object_digests
    if cache is None or cache["plates"] is not C.plates or cache["corridors"] is not C.corridors:
        cache = pieces.object_digests = {"plates": C.plates, "corridors": C.corridors, "plate": {}, "corridor": {}}
    out = []
    for kind, objects, seen in (("plates", C.plates, cache["plate"]), ("corridors", C.corridors, cache["corridor"])):
        for k in idx.get(kind, ()):
            if k not in seen:
                hx = Hasher()
                hx.value(objects[k])
                seen[k] = hx.hexdigest()
            out.append("%s %d %s" % (kind, k, seen[k]))
    return "\n".join(out)


def wrap(digest, result):
    """A piece's bytes: the hash of its inputs (64 hex), then the result's bytes."""
    return _MAGIC + digest.encode("ascii") + bytes(result)


def unwrap(data, digest):
    """The result's bytes of a piece whose inputs hash is `digest`; None for none or another hash."""
    if data is None or not data.startswith(_MAGIC):
        return None
    at = len(_MAGIC)
    if data[at:at + 64] != digest.encode("ascii"):
        return None
    return data[at + 64:]


class Pieces:
    """The surface's pieces in one Dirty (bake/shared/dirty.py) of the step `surface`: kept() reads a kind, put() buffers, done() writes: end() and write()."""

    def __init__(self, store=None, *, calculation=None):
        from bake.shared.dirty import Dirty
        self.d = Dirty(STEP, [], store=store, own_line=True, calculation=calculation)
        self.read = {}
        self.live = {}
        self.built = {}                 # {kind: objects built (not read back)} of the constraint pieces (surface_bake.by_piece())
        self.object_digests = None          # objects_digest()'s cache for this run

    def kept(self, kind):
        """{key: bytes} of the kind's pieces; the kind's parts are those put or named live() this run (done() removes the others)."""
        if kind not in self.read:
            self.read[kind] = self.d.kept_bytes(kind)
            self.live[kind] = set()
        return self.read[kind]

    def live_key(self, kind, key):
        self.kept(kind)
        self.live[kind].add(key)

    def put(self, kind, key, data):
        self.live_key(kind, key)
        if self.read[kind].get(key) != data:
            self.d.put(kind, key, data)

    def done(self, say=None):
        self.end()
        return self.write(say)

    def end(self):
        for kind, keys in sorted(self.live.items()):
            for key in sorted(set(self.d.held(kind)) - keys):
                self.d.remove(kind, key)
        self.d.end()

    def write(self, say=None):
        counts = self.d.done()
        self.d.close()
        if say:
            say("  surface " + self.d.line(counts["same"], counts["changed"]))
            say("  surface pieces: %d changed, %d same, %d removed" % (counts["changed"], counts["same"], counts["removed"]))
        return counts
