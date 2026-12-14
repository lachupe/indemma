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

The base step (stage 2 reads stage 1's: the same land wherever no notch lies) is read only with current code and tables. A changed code key
(bake/shared/dirty.py ALL) drops every stored patch: the cold join. Clean start: the patches are outcomes keyed by their whole input, never a
solver's state; patched == whole, bytes (tests/test_join_pieces.py)."""
from __future__ import annotations

import pickle
import zlib

import numpy as np

from bake.shared.piece_digest import DIGEST, content_digest, digest

class Patches:
    """One pass's objects as pieces of kind `<step>.<name>` (module doc). `step` None: no store, get() always misses, nothing is kept."""

    def __init__(self, step, name, base=None, store=None):
        self.kind = None if step is None else "%s.%s" % (step, name)
        self.base = None if step is None or not base else "%s.%s" % (base, name)
        self.hits = self.misses = self.from_base = 0
        self.seen = set()
        self.d = self.memory = None
        if step is None:
            return
        from bake.shared.dirty import Dirty
        self.d = Dirty(self.kind, [self.base] if self.base else [], store=store)
        self.base_ok = bool(self.base) and self.d.base_current(self.base)

    def preload(self):
        """Every stored piece of this pass (its own and the base's) read now, so find() needs no store: in a worker of
        piece_runner.in_order(), forked after this call."""
        if self.d is not None:
            self.memory = {self.kind: {} if self.d.all else self.d.all_bytes(self.kind),
                           self.base: self.d.all_bytes(self.base) if self.base_ok else {}}
        return self

    def warm(self):
        """Whether preload() found pieces of this pass to read back: its own under the same code, or the base's."""
        return self.memory is not None and bool(self.memory.get(self.kind) or self.memory.get(self.base))

    def find(self, key, dig):
        """(source, payload) of `key` under the digest `dig`, the source "own" or "base", or (None, None); nothing noted (took() notes it,
        in the parent)."""
        if self.d is None:
            return None, None
        for source, kind in (("own", None if self.d.all else self.kind), ("base", self.base if self.base_ok else None)):
            if kind is None:
                continue
            data = self.memory[kind].get(key) if self.memory is not None else self.d.get_bytes(kind, key)
            if data is not None and data[:DIGEST] == dig:
                return source, data
        return None, None

    def took(self, key, source, data):
        """find()'s answer for `key` noted: seen, a hit or a miss, a base piece copied into this step's. Returns the payload or None."""
        if self.d is None:
            self.misses += 1
            return None
        self.seen.add(key)
        if source is None:
            self.misses += 1
            return None
        if source == "base":
            self.d.put(self.kind, key, data)
            self.from_base += 1
        self.hits += 1
        return pickle.loads(zlib.decompress(data[DIGEST:]))

    def get(self, key, dig):
        """The payload of `key` stored under the digest `dig`, or None (then compute and put())."""
        return self.took(key, *self.find(key, dig))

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


def solved_planes(solve, tables, keep, inputs, descs, hold, side_facts, say=print, **kw):
    """room_planes.solve() of the planes stage, its result a piece (FEAT.517 R2 A): kind `<store>.room_planes.solve`, key "all", read back
    where the content digest of every argument (content_digest(); of `inputs` the fields the solve reads: it reads them through the
    constraints, which read no constraint_pieces.NOT_READ field, the ledges), the planes' tuning and the stage's code key is equal: this stage's own from the last
    run, else the base step's (stage 2 reads stage 1's: the same solve when the notch left its inputs alone). The piece holds what the solve
    leaves: its planes, its report, and the tables `tables` (room_planes.solve_tables(): {name: the table solve() fills}). `solve`:
    room_planes.solve. `keep` None (no store): solved as always."""
    if not (keep or {}).get("store"):
        return solve(inputs, descs, hold, side_facts, say, **kw)
    from bake.shared.grid import TUNING
    from bake.surface.constraint_pieces import NOT_READ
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
        planes = solve(inputs, descs, hold, side_facts, say, **kw)
        pieces.put("all", dig, {"planes": planes, "report": solve.report, "globals": dict(tables), "parts": parts})
    else:
        planes = got["planes"]
        solve.report = got["report"]
        for name, value in got["globals"].items():
            table = tables[name]
            table.clear()
            table.update(value)
        say("room planes: the solve read back from the store (its inputs byte-equal)")
    say("room planes: piece %s" % pieces.done())
    return planes
