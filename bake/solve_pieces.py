"""The stored states of the global solves as pieces of the bake store (FEAT.517 final merge, FEAT.518 / ADR 0260): what the next bake's
incremental solve starts from, read from the store instead of a run folder's snapshot.

  first solve (bake/room_heights.py, solver.local_solve()): step `solve_state.first`, kind `solve_state.first.height`, key the room id,
      value its first-solve height (on the grid). Written by the real pass of the land stage only (a story trial pass solves from other
      shifts: it stays cold, as its own inputs say).
  room planes (tools/room_planes.py solve(stored=)): step `<tiles step>.solve` (planes.land.solve, planes.world.solve), kinds
      `<step>.x` (key the room id: the solve's own [h, gx, gy] columns, unrounded) and `<step>.rows` (keys "free": the rooms in column
      order, "extra": the rows the refine rounds added). Stage 2 reads stage 1's where it has none of its own (`base`).

A step whose code key changed (bake/dirty.py ALL) has no stored state: the cold solve. Values go through bake/store.py canon() (floats
exact: json writes repr). One writer each: these functions.
"""
from __future__ import annotations

import numpy as np

from bake.dirty import Dirty
from bake.store import load

FIRST_STEP = "solve_state.first"
FIRST = FIRST_STEP + ".height"


def _code(module):
    from bake import manifest
    return manifest.code_key(module, stop=manifest.NO_BYTES)


def load_first(store=None, code=None):
    """{room id (the solve's own str keys): height} of the last real pass's first solve, or None (no store state, or another code key)."""
    d = Dirty(FIRST_STEP, [], store=store, code=code or _code("bake.room_heights"))
    try:
        if d.all:
            return None
        got = {k: float(load(v)) for k, v in d.all_bytes(FIRST).items()}
        return got or None
    finally:
        d.close()


def put_first(first, store=None, code=None):
    """Puts the first solve {room: height} (rooms gone are removed) and moves the step's cursor."""
    d = Dirty(FIRST_STEP, [], store=store, code=code or _code("bake.room_heights"))
    try:
        keep = {str(k) for k in first}
        for k, v in first.items():
            d.put(FIRST, str(k), float(v))
        for k in d.all_bytes(FIRST):
            if k not in keep:
                d.remove(FIRST, k)
        d.done()
    finally:
        d.close()


def _key(k):
    return [_key(x) for x in k] if isinstance(k, tuple) else k


def _tuple(k):
    return tuple(_tuple(x) for x in k) if isinstance(k, list) else k


def load_planes(step, base=None, store=None, code=None):
    """room_planes.solve()'s `stored` ({"col", "x", "extra"}) from step `<step>.solve`, else from `<base>.solve` (same code key), or None."""
    code = code or _code("tools.room_planes")
    for name in [step] + ([base] if base else []):
        d = Dirty(name + ".solve", [], store=store, code=code)
        try:
            if d.all:
                continue
            rows = {k: load(v) for k, v in d.all_bytes(name + ".solve.rows").items()}
            xs = {k: load(v) for k, v in d.all_bytes(name + ".solve.x").items()}
        finally:
            d.close()
        free = rows.get("free")
        if not free or any(str(i) not in xs for i in free):
            continue
        x = np.array([v for i in free for v in xs[str(i)]], dtype=float)
        extra = {_tuple(k): ({int(c): v for c, v in coef}, rhs, w) for k, coef, rhs, w in rows.get("extra") or []}
        return {"col": {i: 3 * n for n, i in enumerate(free)}, "x": x, "extra": extra}
    return None


def put_planes(step, state, store=None, code=None):
    """Puts room_planes.solve.state under `<step>.solve`: one x piece a room, the column order and the added rows."""
    name = step + ".solve"
    d = Dirty(name, [], store=store, code=code or _code("tools.room_planes"))
    try:
        col, x = state["col"], state["x"]
        free = sorted(col, key=lambda i: col[i])
        for i in free:
            c = col[i]
            d.put(name + ".x", str(i), [float(x[c]), float(x[c + 1]), float(x[c + 2])])
        keep = {str(i) for i in free}
        for k in d.all_bytes(name + ".x"):
            if k not in keep:
                d.remove(name + ".x", k)
        extra = sorted(([_key(k), sorted([int(c), float(v)] for c, v in coef.items()), float(rhs), float(w)]
                        for k, (coef, rhs, w) in state["extra"].items()), key=repr)
        d.put(name + ".rows", "free", list(free))
        d.put(name + ".rows", "extra", extra)
        d.done()
    finally:
        d.close()


def clear(store=None):
    """Forgets every stored solve state (the first solve's step and every `*.solve` step): the next bake's solves run cold, as a bake
    without the store does. Returns the steps forgotten. (The proof's "incremental, states cleared" bake: every file byte-equal to cold.)"""
    from bake.store import Store, store_path
    own = store is None
    store = store if store is not None else Store(store_path())
    try:
        with store.tx() as tx:
            names = [r[0] for r in tx.db.execute("SELECT name FROM step WHERE name=? OR name LIKE '%.solve'", (FIRST_STEP,))]
            for name in names:
                tx.db.execute("DELETE FROM step WHERE name=?", (name,))
        return names
    finally:
        if own:
            store.close()


if __name__ == "__main__":       # python3 -m bake.solve_pieces clear   (the store of MUME_BAKE_STORE, else the checkout's)
    import sys
    if sys.argv[1:] != ["clear"]:
        sys.exit("usage: python3 -m bake.solve_pieces clear")
    print("solve states forgotten: %s" % (", ".join(clear()) or "none"))
