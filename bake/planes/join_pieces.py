"""The planes join's objects as pieces (FEAT.517 round 2, worker A; storage FABLE-ROUND2.md section 2 "planes join"): objects in, patches out.

The join (tools/planes_join.py join_tiles()) runs its passes over one fine grid, one after the other. Inside a pass each object (a cave mouth,
a band of rows of the bank rule, a deck, a hollow) reads the land and the masks in its own window and writes only there. Such an object is a
piece keyed by its identity; its value is the digest of everything it read (its record and the bytes of its windows, as they stand at its
turn) and the patch it wrote. On a later run an object whose digest is equal lays the stored patch, else it is computed and
put. Objects run in today's order, so a changed patch wakes only the later objects whose windows it touches (their digest moves).

    pieces = Patches("planes.land.join", "mouth")   # step None: no store, every object computed (cold)
    got = pieces.get(key, dig)          # the payload stored under an equal digest, or None
    pieces.put(key, dig, payload)       # the computed object's patch
    pieces.done()                       # keys not seen this run removed; puts and cursor in one transaction

A changed code key (bake/shared/dirty.py ALL) drops every stored patch: the cold join. Clean start: the patches are outcomes keyed by their whole input, never a
solver's state; patched == whole, bytes (tests/test_join_pieces.py)."""
from __future__ import annotations

import pickle
import zlib

import numpy as np

from bake.shared.piece_digest import DIGEST, content_digest, digest

class Patches:
    """One pass's objects as pieces of kind `<step>.<name>` (module doc). `step` None: no store, get() always misses, nothing is kept."""

    def __init__(self, step, name, store=None):
        self.kind = None if step is None else "%s.%s" % (step, name)
        self.hits = self.misses = 0
        self.seen = set()
        self.d = self.memory = None
        if step is None:
            return
        from bake.shared.dirty import Dirty
        self.d = Dirty(self.kind, [], store=store)

    def preload(self):
        """Every stored piece of this pass read now, so find() needs no store: in a worker of piece_runner.in_order(), forked after this call."""
        if self.d is not None:
            self.memory = {} if self.d.all else self.d.all_bytes(self.kind)
        return self

    def find(self, key, dig):
        """The stored bytes of `key` under the digest `dig`, or None; nothing noted (took() notes it, in the parent)."""
        if self.d is None or self.d.all:
            return None
        data = self.memory.get(key) if self.memory is not None else self.d.get_bytes(self.kind, key)
        return data if data is not None and data[:DIGEST] == dig else None

    def took(self, key, data):
        """find()'s answer for `key` noted: seen, a hit or a miss. Returns the payload or None."""
        if self.d is not None:
            self.seen.add(key)
        if data is None:
            self.misses += 1
            return None
        self.hits += 1
        return pickle.loads(zlib.decompress(data[DIGEST:]))

    def get(self, key, dig):
        """The payload of `key` stored under the digest `dig`, or None (then compute and put())."""
        return self.took(key, self.find(key, dig))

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
        return "%d/%d kept" % (self.hits, self.hits + self.misses)


def solved_planes(solve, tables, keep, inputs, descs, hold, side_facts, say=print, constraints=None, **kw):
    """room_planes.solve() of the planes stage, its result a piece (FEAT.517 R2 A): kind `<store>.room_planes.solve`, key "all", read back
    where the content digest of every argument (content_digest()), the planes' tuning and the stage's code key is equal. The piece holds what the
    solve leaves: its planes, its report and the tables returned with the solution. `solve`: room_planes.solve. `keep` None (no store): solved
    as always. `constraints` (constraint_pieces.taken()) are keyed by their sum: the code that built them did not run here, so the piece's code
    does not name it."""
    if constraints is not None:
        kw["constraints"] = constraints
    if not (keep or {}).get("store"):
        return solve(inputs, descs, hold, side_facts, say, result=tables, **kw)
    from bake.shared.common import Clock
    from bake.shared.grid import TUNING
    clock = Clock()
    named = dict({"inputs": inputs, "descs": descs, "hold": hold, "side_facts": side_facts}, **kw)
    if constraints is not None:
        named["constraints"] = constraints.sum
    parts = {name: content_digest(value).hex() for name, value in sorted(named.items())}
    dig = digest(parts, dict(TUNING))
    clock.lap("keyed")
    pieces = Patches(keep["store"] + ".room_planes", "solve")
    got = pieces.get("all", dig)
    clock.lap("asked")
    if got is None:
        planes = solve(inputs, descs, hold, side_facts, say, result=tables, **kw)
        clock.lap("solved")
        pieces.put("all", dig, {"planes": planes, "result": tables})
    else:
        planes = got["planes"]
        tables.update(got["result"])
        say("room planes: the solve read back from the store (its inputs byte-equal)")
    say("room planes: piece %s" % pieces.done())
    clock.lap("kept")
    say(clock.line("room planes, their piece"))
    return planes
