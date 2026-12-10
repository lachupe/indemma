"""The dirty set a bake step works from (FEAT.517 bake reshaping, worker D's shared contract; bake/shared/store.py is the store).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded".

    d = Dirty("side_first", ["edge", "side_row"])
    if d.skip:                                                         # no input kind changed and the code key is equal: do not run
        return
    keys = d.keys("edge")                                              # ALL, or the keys changed since the step's cursor
    ...compute outside the lock (Godot, pools)...
    d.put("tile", "0/3/4", data)                                       # bytes, or any value canon() takes; buffered
    d.remove("tile", "0/9/9")
    d.done()                                                           # puts, removals and the cursor in ONE transaction

keys(kind) is ALL when the store is new for this step or its code key changed (every piece of every input kind is dirty), else the
sorted keys of the kind whose seq is past the step's cursor, removals included (get_bytes(kind, key) is None for a removed one).
`ALL` is a sentinel, not a list: write `d.keys_or_all(kind)` to get the list of every live key when it is ALL. The cursor is the store's
seq when the Dirty was made (what the step read), not the seq of done(): a change another step commits during the compute stays dirty
for the next run. A put or removal of a kind another step owns raises WrongOwner at once (the guard of bake/shared/store.py); two writes of one
(kind, key) with different bytes raise SecondWrite at done(). Nothing is written before done(); a step that fails leaves the cursor.
Inputs are only read: a step lists the kinds it reads in `input_kinds` and writes its own kinds.
"""
from __future__ import annotations

from bake.shared import store as store_mod
from bake.shared.store import Store, Tx, WrongOwner, canon, digest, store_path


class _All:
    def __repr__(self):
        return "ALL"

    def __iter__(self):
        raise TypeError("ALL is not a list of keys: use Dirty.keys_or_all(kind)")

    def __bool__(self):
        return True


ALL = _All()


class Dirty:
    def __init__(self, step, input_kinds, store=None):
        from bake.shared import manifest
        self.step, self.input_kinds, self.code = step, list(input_kinds), manifest.step_code(step)
        self._own = store is None
        self.store = store if store is not None else Store(store_path())
        db = self.store.db
        row = db.execute("SELECT code, seen FROM step WHERE name=?", (step,)).fetchone()
        self.known = row is not None
        self.cursor = row[1] if row else -1
        seq = db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
        self.read_seq = int(seq[0]) if seq else 0
        self.all = (not self.known) or row[0] != self.code
        self._read = Tx(db, 0)      # reads only
        self._changed = None
        self.puts, self.removals = {}, {}

    def _moved(self):
        if self._changed is None:
            # a change committed after this Dirty was made is not ours yet: the window is (cursor, read_seq]
            self._changed = {kind: sorted(r[0] for r in self.store.db.execute(
                "SELECT key FROM piece WHERE kind=? AND seq>? AND seq<=?", (kind, self.cursor, self.read_seq)))
                for kind in self.input_kinds}
        return self._changed

    @property
    def skip(self):
        """True when the step need not run: code key equal and none of its input kinds changed since its cursor."""
        return not self.all and not any(self._moved().values())

    def keys(self, kind):
        if kind not in self.input_kinds:
            raise KeyError("%s reads %s, not %s (declare it in input_kinds)" % (self.step, self.input_kinds, kind))
        return ALL if self.all else list(self._moved()[kind])

    def keys_or_all(self, kind):
        k = self.keys(kind)
        return self._read.keys(kind) if k is ALL else k

    def held(self, kind):
        """Every live key of a kind, sorted."""
        return self._read.keys(kind)

    def get_bytes(self, kind, key):
        return self._read.get_bytes(kind, key)

    def all_bytes(self, kind):
        return self._read.all_bytes(kind)

    def _owned(self, kind, key):
        owner = self._read._owner(kind)
        if owner is not None and owner != self.step:
            raise WrongOwner(kind, key, owner, self.step)
        if kind in self.input_kinds:
            raise WrongOwner(kind, key, "(input of %s)" % self.step, self.step)

    def put(self, kind, key, data):
        self._owned(kind, key)
        data = bytes(data) if isinstance(data, (bytes, bytearray, memoryview)) else canon(data)
        self.removals.pop((kind, key), None)
        self.puts[(kind, key)] = data

    def remove(self, kind, key):
        self._owned(kind, key)
        self.puts.pop((kind, key), None)
        self.removals[(kind, key)] = None

    def done(self):
        """Puts, removals and the cursor in one transaction; returns {"changed", "same", "removed"}."""
        with self.store.tx() as tx:
            for (kind, key), data in sorted(self.puts.items()):
                tx.put_bytes(kind, key, data, self.step)
            for kind, key in sorted(self.removals):
                tx.remove(kind, key, self.step)
            tx.db.execute("INSERT OR REPLACE INTO step VALUES (?,?,?)", (self.step, self.code, self.read_seq))
            counts = dict(tx.puts)
        self.puts, self.removals = {}, {}
        return counts

    def close(self):
        if self._own:
            self.store.close()
