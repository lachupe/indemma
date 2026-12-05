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
import json
import pickle
import zlib

import numpy as np

from bake.store import canon

DIGEST = 20


def feed(h, part):
    """One part of an object's input into the hash `h`: an array by dtype, shape and bytes; bytes as they are; a list, tuple or dict part
    by part (keys sorted as strings); anything else by canon()."""
    if isinstance(part, np.ndarray):
        h.update(b"a%s%s" % (part.dtype.str.encode(), repr(part.shape).encode()))
        h.update(np.ascontiguousarray(part).data)
    elif isinstance(part, (bytes, bytearray, memoryview)):
        h.update(b"b%d:" % len(part))
        h.update(part)
    elif part is None:
        h.update(b"n")
    elif isinstance(part, (list, tuple)):
        h.update(b"l%d:" % len(part))
        for p in part:
            feed(h, p)
    elif isinstance(part, dict):
        h.update(b"d%d:" % len(part))
        for k in sorted(part, key=str):
            feed(h, str(k))
            feed(h, part[k])
    elif isinstance(part, np.generic):
        feed(h, np.asarray(part))
    else:
        data = canon(part)
        h.update(b"j%d:" % len(data))
        h.update(data)


def digest(*parts):
    h = hashlib.sha256()
    for p in parts:
        feed(h, p)
    return h.digest()[:DIGEST]


def _plain_json(o):
    if isinstance(o, np.ndarray):
        return {"__ndarray__": [o.dtype.str, list(o.shape), hashlib.sha256(np.ascontiguousarray(o).data).hexdigest()]}
    if isinstance(o, np.generic):
        return o.item()
    if isinstance(o, (set, frozenset)):
        return {"__set__": sorted(o, key=repr)}
    raise TypeError("no content digest for %s" % type(o).__name__)


def content_digest(value):
    """The digest of a value's content: JSON with sorted keys (an array by dtype, shape and the sha256 of its bytes, a set sorted). A
    pickle's bytes are no such digest: they follow which objects are shared, so equal inputs of two stages pickled apart."""
    return hashlib.sha256(json.dumps(value, sort_keys=True, default=_plain_json, separators=(",", ":")).encode("utf-8")).digest()[:DIGEST]


def code_key():
    """The planes stage's code (tools/planes_faces_stage.py, the join and everything they import; the tiles' pieces' key, so one process
    reads the files once): one key for every pass's patches."""
    from bake import manifest
    return manifest.code_key("planes_faces_stage", stop=manifest.CODE_STOP["planes"])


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


SOLVE_GLOBALS = ("UPDOWN_PAIRS", "ROOMS", "LEVELS", "KLASS")


def solved_planes(room_planes, keep, inputs, descs, hold, side_facts, say=print, **kw):
    """room_planes.solve() of the planes stage, its result a piece (FEAT.517 R2 A): kind `<store>.room_planes.solve`, key "all", read back
    where the content digest of every argument (content_digest(); of `inputs` the fields the solve reads: it reads them through the
    constraints, which read no constraints_cache.NOT_READ field, the ledges), the planes' tuning and the stage's code key is equal: this stage's own from the last
    run, else the base step's (stage 2 reads stage 1's: the same solve when the notch left its inputs alone). The piece holds what the solve
    leaves: its planes, its report and state, and the module's tables (SOLVE_GLOBALS). `keep` None (no store, or a stored state given):
    solved as always."""
    if not (keep or {}).get("store"):
        return room_planes.solve(inputs, descs, hold, side_facts, say, **kw)
    from bake.grid import TUNING
    from bake.constraints_cache import NOT_READ
    read = {k: v for k, v in inputs.items() if k not in NOT_READ}
    named = dict({"inputs": read, "descs": descs, "hold": hold, "side_facts": side_facts}, **kw)
    parts = {name: content_digest(value).hex() for name, value in sorted(named.items())}
    dig = digest(parts, dict(TUNING))
    pieces = Patches(keep["store"] + ".room_planes", "solve", (keep["base"] + ".room_planes") if keep.get("base") else None)
    got = pieces.get("all", dig)
    if got is None:
        if pieces.base_ok:
            data = pieces.d.get_bytes(pieces.base, "all")
            if data is not None:
                was = pickle.loads(zlib.decompress(data[DIGEST:])).get("parts") or {}
                say("room planes: not the base's solve: %s differ" % ", ".join(k for k in sorted(parts) if was.get(k) != parts[k]))
        planes = room_planes.solve(inputs, descs, hold, side_facts, say, **kw)
        pieces.put("all", dig, {"planes": planes, "report": room_planes.solve.report, "state": getattr(room_planes.solve, "state", None),
                                "globals": {name: getattr(room_planes, name) for name in SOLVE_GLOBALS}, "parts": parts})
    else:
        planes = got["planes"]
        room_planes.solve.report, room_planes.solve.state = got["report"], got["state"]
        for name, value in got["globals"].items():
            table = getattr(room_planes, name)
            table.clear()
            table.update(value)
        say("room planes: the solve read back from the store (its inputs byte-equal)")
    say("room planes: piece %s" % pieces.done())
    return planes
