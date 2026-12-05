"""The planes join's objects as pieces (FEAT.517 round 2, worker A; storage FABLE-ROUND2.md section 2 "planes join"): objects in, patches out.

The join (tools/planes_join.py join_tiles()) runs its passes over one fine grid, one after the other. Inside a pass each object (a cave mouth,
a band of rows of the bank rule, a deck, a walked way, a hollow) reads the land and the masks in its own window and writes only there. Such
an object is a piece keyed by its identity; its value is the digest of everything it read (its record and the bytes of its windows, as they
stand at its turn) and the patch it wrote. On a later run an object whose digest is equal lays the stored patch, else it is computed and
put. Objects run in today's order, so a changed patch wakes only the later objects whose windows it touches (their digest moves).

    pieces = Patches("planes.land.join", "mouth", base="planes.world.join"...)   # step None: no store, every object computed (cold)
    got = pieces.get(key, dig)          # the payload stored under an equal digest (own step, else the base step's), or None
    pieces.put(key, dig, payload)       # the computed object's patch
    pieces.done()                       # keys not seen this run removed; puts and cursor in one transaction

The base step (stage 2 reads stage 1's: the same land wherever no notch lies) is read only under an equal code key. A changed code key
(bake/dirty.py ALL) drops every stored patch: the cold join. Clean start: the patches are outcomes keyed by their whole input, never a
solver's state; patched == whole, bytes (tests/test_join_pieces.py)."""
from __future__ import annotations

import hashlib
import pickle
import zlib

import numpy as np

from bake.store import canon

DIGEST = 20


def feed(h, part):
    """One part of an object's input into the hash `h`: an array by dtype, shape and bytes; bytes as they are; anything else by canon()."""
    if isinstance(part, np.ndarray):
        h.update(b"a%s%s" % (part.dtype.str.encode(), repr(part.shape).encode()))
        h.update(np.ascontiguousarray(part).data)
    elif isinstance(part, (bytes, bytearray, memoryview)):
        h.update(b"b%d:" % len(part))
        h.update(part)
    elif part is None:
        h.update(b"n")
    else:
        data = canon(part)
        h.update(b"j%d:" % len(data))
        h.update(data)


def digest(*parts):
    h = hashlib.sha256()                # (the fastest here: the CPU's own sha256)
    for p in parts:
        feed(h, p)
    return h.digest()[:DIGEST]


def code_key():
    """The join's code (tools/planes_join.py and everything it imports): one key for every pass's patches."""
    from bake import manifest
    return manifest.code_key("planes_join", stop=manifest.CODE_STOP["planes"])


class Patches:
    """One pass's objects as pieces of kind `<step>.<name>` (module doc). `step` None: no store, get() always misses, nothing is kept."""

    def __init__(self, step, name, base=None, store=None, code=None):
        self.kind = None if step is None else "%s.%s" % (step, name)
        self.base = None if step is None or not base else "%s.%s" % (base, name)
        self.hits = self.misses = self.from_base = 0
        self.seen = set()
        self.d = None
        if step is None:
            return
        from bake.dirty import Dirty
        code = code_key() if code is None else code
        self.d = Dirty(self.kind, [self.base] if self.base else [], store=store, code=code)
        row = self.d.store.db.execute("SELECT code FROM step WHERE name=?", (self.base,)).fetchone() if self.base else None
        self.base_ok = row is not None and row[0] == code

    def _stored(self, kind, key, dig):
        data = self.d.get_bytes(kind, key)
        if data is None or data[:DIGEST] != dig:
            return None
        return data

    def get(self, key, dig):
        """The payload of `key` stored under the digest `dig`, or None (then compute and put())."""
        if self.d is None:
            self.misses += 1
            return None
        self.seen.add(key)
        data = None if self.d.all else self._stored(self.kind, key, dig)
        if data is None and self.base_ok:
            data = self._stored(self.base, key, dig)
            if data is not None:
                self.d.put(self.kind, key, data)
                self.from_base += 1
        if data is None:
            self.misses += 1
            return None
        self.hits += 1
        return pickle.loads(zlib.decompress(data[DIGEST:]))

    def put(self, key, dig, payload):
        if self.d is None:
            return
        self.seen.add(key)
        self.d.put(self.kind, key, dig + zlib.compress(pickle.dumps(payload, protocol=4), 1))

    def done(self):
        """Puts, the removal of the keys no object had this run, the cursor: one transaction. Returns 'hits/objects' for the clock line."""
        if self.d is None:
            return "cold"
        try:
            for key in self.d._read.keys(self.kind):
                if key not in self.seen:
                    self.d.remove(self.kind, key)
            self.d.done()
        finally:
            self.d.close()
        return "%d/%d kept%s" % (self.hits, self.hits + self.misses, " (%d from the base)" % self.from_base if self.from_base else "")
