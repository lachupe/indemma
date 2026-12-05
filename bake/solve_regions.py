"""The room heights solved by fixed regions (R2-C; the user: "All 3 steps should be fully reproducible, at least with the height effect.
Unless you touch a warp point or move a river or something - all 3 should produce the same result every time").

The map's cells are cut into fixed blocks of REGION_CELLS (aligned at cell 0, by where a room is drawn: rect_points.drawn_cell()). Each
block's rooms take their heights from one solve of the whole solve stage (the first solve, the readings, the rivers, the clamps, the areas,
the story's solve) over the rooms of its window only: the block grown by HALO_CELLS on every side. A room outside the window is in none
of the window's equations: the window's seam stands on its own rooms' clean inputs (the heightmap's prior, the readings, the exits), never
on another window's result nor on an earlier bake. So a block's heights are a function of its window's inputs alone: an edit changes at
most the blocks whose windows hold the edited room (its own and the neighbours within HALO_CELLS), every other room keeps its bytes.

Measured on the kept release snapshot (storage bake-model/R2-C.md): blocks of 128 cells with windows 64 cells wider come out as the
whole-map solve gives them to within one grid step (1/1024; 182 rooms one step off); a halo of 32 or 48 cells cut rivers and long
walks at the seam (rooms up to 0.52 off).
"""
from __future__ import annotations

import contextlib
import copy
import hashlib
import json
import math
import os
import sys

from bake.rect_points import drawn_cell

REGION_CELLS = 128      # a block's side, in cells
HALO_CELLS = 64         # how far a block's window reaches past it on every side, in cells


def block_of(room):
    """The block (bx, by) a room belongs to: where it is drawn, in blocks of REGION_CELLS."""
    x, y = drawn_cell(room)
    return (math.floor(x / REGION_CELLS), math.floor(y / REGION_CELLS))


def in_window(room, block):
    """Whether a room is drawn inside the window of `block` (the block grown by HALO_CELLS)."""
    x, y = drawn_cell(room)
    bx, by = block
    return (bx * REGION_CELLS - HALO_CELLS <= x < (bx + 1) * REGION_CELLS + HALO_CELLS
            and by * REGION_CELLS - HALO_CELLS <= y < (by + 1) * REGION_CELLS + HALO_CELLS)


def blocks(rooms, body):
    """The blocks holding a room of `body`, sorted."""
    return sorted({block_of(rooms[i]) for i in body if i in rooms})


def window_body(rooms, body, block):
    """The rooms of `body` the window of `block` solves."""
    return {i for i in body if i in rooms and in_window(rooms[i], block)}


_TASK = {}

KIND = "solve_regions.window"     # a window's piece: {"inputs": the sha256 of what the window reads, "result": its heights}
STEP = "solve_regions"            # the one writer of KIND


def _stable(o):
    """A value as plain JSON for a key: sets sorted, tuples as lists, anything else by repr()."""
    if isinstance(o, dict):
        return {str(k): _stable(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [_stable(v) for v in o]
    if isinstance(o, (set, frozenset)):
        return sorted((_stable(v) for v in o), key=lambda v: json.dumps(v, sort_keys=True))
    if o is None or isinstance(o, (str, int, float, bool)):
        return o
    return repr(o)


def _sha(value):
    return hashlib.sha256(json.dumps(_stable(value), sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def _ids_of(item):
    """The room ids a landform object names (members, summits, ridge, floors, line, its rooms, a saddle's top and crossing)."""
    out = set()
    for name in ("members", "summits", "ridge", "floors", "line", "rooms", "top", "crossing"):
        value = item.get(name)
        if isinstance(value, dict):
            out.update(str(v) for v in value)
        elif isinstance(value, (list, tuple, set)):
            out.update(str(v) for v in value if isinstance(v, (str, int)))
        elif isinstance(value, str):
            out.add(value)
    return out


def window_keys(blocks_, rooms, body, land, shared):
    """{block: the sha256 of what its window's solve reads}: `shared` (what every window reads whole: the code key, the recipe, the
    hand's and the layer's files, the spaces, Arda's key), the records of the rooms drawn in the window, the main body's rooms there, the
    landform objects that name one of them, and the earlier pass's floor shifts of those rooms (inside `shared` as {room: shift})."""
    shifts = shared.get("story_shifts") or {}
    common = _sha({k: v for k, v in shared.items() if k != "story_shifts"})
    keys, cells = {}, {i: drawn_cell(r) for i, r in rooms.items()}
    for block in blocks_:
        (bx, by), lo, hi = block, -HALO_CELLS, REGION_CELLS + HALO_CELLS
        inside = {i for i, (x, y) in cells.items() if lo <= x - bx * REGION_CELLS < hi and lo <= y - by * REGION_CELLS < hi}
        objects = [item for name in ("hills", "canyons", "crests", "saddles") for item in (getattr(land, name, None) or []) if _ids_of(item) & inside]
        keys[block] = _sha({"shared": common, "block": list(block), "rooms": {i: rooms[i] for i in sorted(inside)},
                            "body": sorted(inside & set(body)), "land_rows": {i: land.rows[i] for i in sorted(inside) if i in land.rows},
                            "land_objects": objects, "shifts": {i: shifts[i] for i in sorted(inside) if i in shifts}})
    return keys


def _solve_block(block):
    """In a forked worker: the window's solve on a copy of what the stage reads and changes, its own output silenced."""
    solve_one, ctx = _TASK["solve_one"], _TASK["ctx"]
    with open(os.devnull, "w") as quiet, contextlib.redirect_stdout(quiet):
        mine = copy.copy(ctx)
        for name in ("rooms", "spaces", "spaces_source", "recipe"):
            setattr(mine, name, copy.deepcopy(getattr(ctx, name)))
        return block, solve_one(mine, block)


class Regions:
    """The windows' solves, started in forked workers before the stage changes anything (start()), collected with take(). With `keys`
    ({block: inputs sha}) and `store` (bake/store.py Store), a window whose stored piece was made from the same inputs is read back and
    not solved (the same bytes: its solve is a function of those inputs alone); the others are solved and put."""

    def __init__(self, solve_one, ctx, rooms, body, workers, keys=None, store=None):
        self.blocks = blocks(rooms, body)
        self.keys, self.store, self.reused = keys, store, {}
        if keys is not None and store is not None:
            with store.tx() as tx:
                for block in self.blocks:
                    piece = tx.get(KIND, _name(block))
                    if piece is not None and piece.get("inputs") == keys[block]:
                        self.reused[block] = piece["result"]
        self.solving = [b for b in self.blocks if b not in self.reused]
        _TASK.update(solve_one=solve_one, ctx=ctx)
        self.pool, self.pending = None, None
        if self.solving:
            import multiprocessing as mp
            self.pool = mp.get_context("fork").Pool(max(1, min(workers, len(self.solving))))
            self.pending = self.pool.map_async(_solve_block, self.solving, chunksize=1)

    def take(self):
        """{block: the window's result}, in block order; the solved ones put in the store."""
        results = dict(self.reused)
        try:
            if self.pending is not None:
                results.update(dict(self.pending.get()))
        finally:
            if self.pool is not None:
                self.pool.close()
                self.pool.join()
            _TASK.clear()
        if self.keys is not None and self.store is not None and self.solving:
            with self.store.tx() as tx:
                for block in self.solving:
                    tx.put(KIND, _name(block), {"inputs": self.keys[block], "result": results[block]}, STEP)
        return {block: results[block] for block in self.blocks}


def _name(block):
    return "%d,%d" % block


def core_of(rooms, block, values):
    """The entries of `values` ({room: value}) whose room is drawn in `block` itself."""
    return {i: v for i, v in values.items() if i in rooms and block_of(rooms[i]) == block}


def merge(rooms, results, targets):
    """Each block's own rooms' values from its window into the stage's dicts: `targets` {name: dict} by the result's names. Returns
    {name: (rooms set, rooms whose value differs from what the dict held)}."""
    said = {}
    for name, target in targets.items():
        if target is None:
            continue
        put, moved = 0, []
        for block, result in results.items():
            for i, v in core_of(rooms, block, result.get(name) or {}).items():
                if i in target:
                    if target[i] != v:
                        moved.append(abs(target[i] - v))
                    target[i] = v
                    put += 1
        said[name] = (put, len(moved), max(moved) if moved else 0.0)
    return said


def say(message):
    print(message, file=sys.stdout, flush=True)
