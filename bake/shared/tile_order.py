"""The planes tiles committed out of order, the world put back in tile order (BAKE.10b).

planes_faces_stage.tiles_side_by_side() commits a tile as soon as its result is back, once every tile near it that comes before
it is committed (a tile reads and writes the world only within its reach: BAKE.10, a commit patches only its window). Two tiles
that are not near each other then commit in either order. What a commit patches in their windows does not depend on that order;
what it adds to the world's documents does:

- the new reaches are appended to water.json `reaches` with the ids len(reaches) + 1, ...; their steps (`upper`, `lower`), the
  water rooms' reaches (`rooms`) and the water runs (water.bin's fourth column) name those ids;
- the steps are appended to water.json `steps`;
- new keys are inserted into dicts (water.json `rooms`, heights.json `fixed`, surface.json's banks, the
  massifs' and word cliffs' stashed planes, the rooms seen) in commit order.

CommitOrder records, around each commit, where its reaches went and which keys it inserted, and finish() renumbers the reaches and
reorders the lists and dicts as the commits in tile order would have left them. The values a commit writes into a dict are its
own window's rooms', which no tile far from it writes (the rooms are a tile's by their middles), so only the order of the keys
moves. Commits in tile order (one process, or results back in order) leave nothing to do.
"""
import numpy as np


class CommitOrder:
    """`water` returns water.json's live document; `keyed` maps a name to a function returning a live dict (or None while it does
    not exist yet). Call before(k) and after(k) round tile k's commit; finish() at the end, before the world is flushed."""

    def __init__(self, water, keyed):
        self.water, self.keyed = water, dict(keyed)
        doc = water()
        self.reaches_before = len(doc["reaches"])
        self.start = {name: self._len(name) for name in self.keyed}
        self.seq = []                      # tile indices in commit order
        self.base = {}                     # tile -> len(reaches) before its commit
        self.count = {}                    # tile -> the reaches it appended
        self.added = {name: {} for name in self.keyed}
        self._open = None

    def _len(self, name):
        d = self.keyed[name]()
        return 0 if d is None else len(d)

    def before(self, k):
        self._open = (k, len(self.water()["reaches"]), {name: self._len(name) for name in self.keyed})

    def after(self, k):
        k_, n_reaches, lens = self._open
        assert k_ == k, (k_, k)
        self._open = None
        self.seq.append(k)
        self.base[k] = n_reaches
        self.count[k] = len(self.water()["reaches"]) - n_reaches
        for name in self.keyed:
            d = self.keyed[name]()
            keys = list(d)[lens[name]:] if d is not None else []
            self.added[name][k] = keys

    def in_order(self):
        return self.seq == sorted(self.seq)

    def id_map(self):
        """old reach id -> its id had the tiles committed in tile order (a numpy array; ids up to reaches_before stay)."""
        total = self.reaches_before + sum(self.count.values())
        ids = np.arange(total + 1, dtype=np.int64)
        base_in = self.reaches_before
        for k in sorted(self.seq):
            n = self.count[k]
            ids[self.base[k] + 1:self.base[k] + n + 1] = np.arange(base_in + 1, base_in + n + 1)
            base_in += n
        return ids

    def finish(self, runs=None):
        """The documents put in tile order, in place; `runs` (water.bin's (n, 4) runs) renumbered, returned (None: nothing to
        change). Returns (runs, changed)."""
        if self.in_order():
            return runs, False
        ids = self.id_map()
        R0 = self.reaches_before
        doc = self.water()
        reaches = doc["reaches"]
        assert len(reaches) == len(ids) - 1, (len(reaches), len(ids))
        tile_of = np.full(len(ids), -1, np.int64)          # out id -> the tile that made it
        for k in self.seq:
            tile_of[self.base[k] + 1:self.base[k] + self.count[k] + 1] = k
        for n, e in enumerate(reaches):
            assert int(e["id"]) == n + 1, (n, e.get("id"))
        new = reaches[:R0]
        for k in sorted(self.seq):
            new.extend(reaches[self.base[k]:self.base[k] + self.count[k]])
        for e in new:
            e["id"] = int(ids[int(e["id"])])
        reaches[:] = new
        # the steps: the bake's (ids up to R0) first, as they stand, then the tiles' in tile order, each tile's in its own order
        steps = doc["steps"]
        keyed_steps = []
        for pos, st in enumerate(steps):
            u = int(st["upper"])
            keyed_steps.append(((-1 if u <= R0 else int(tile_of[u])), pos, st))
        keyed_steps.sort(key=lambda t: (t[0], t[1]))
        for _t, _p, st in keyed_steps:
            st["upper"], st["lower"] = int(ids[int(st["upper"])]), int(ids[int(st["lower"])])
        steps[:] = [st for _t, _p, st in keyed_steps]
        rooms = doc["rooms"]
        for q in rooms:
            rooms[q] = int(ids[int(rooms[q])])
        for name in self.keyed:
            self._reorder(name)
        if runs is not None:
            runs = runs.copy()
            runs[:, 3] = ids[runs[:, 3]].astype(runs.dtype)
        return runs, True

    def _reorder(self, name):
        d = self.keyed[name]()
        if d is None:
            return
        n0 = self.start[name]
        keys = list(d)
        order = keys[:n0]
        for k in sorted(self.seq):
            order.extend(self.added[name][k])
        assert len(order) == len(keys) and set(order) == set(keys), (name, len(order), len(keys))
        if order == keys:
            return
        items = [(key, d[key]) for key in order]
        d.clear()
        d.update(items)
