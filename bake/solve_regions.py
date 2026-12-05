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


def _solve_block(block):
    """In a forked worker: the window's solve on a copy of what the stage reads and changes, its own output silenced."""
    solve_one, ctx = _TASK["solve_one"], _TASK["ctx"]
    with open(os.devnull, "w") as quiet, contextlib.redirect_stdout(quiet):
        mine = copy.copy(ctx)
        for name in ("rooms", "spaces", "spaces_source", "recipe"):
            setattr(mine, name, copy.deepcopy(getattr(ctx, name)))
        return block, solve_one(mine, block)


class Regions:
    """The windows' solves, started in forked workers before the stage changes anything (start()), collected with take()."""

    def __init__(self, solve_one, ctx, rooms, body, workers):
        self.blocks = blocks(rooms, body)
        _TASK.update(solve_one=solve_one, ctx=ctx)
        import multiprocessing as mp
        self.pool = mp.get_context("fork").Pool(max(1, min(workers, len(self.blocks))))
        self.pending = self.pool.map_async(_solve_block, self.blocks, chunksize=1)

    def take(self):
        """{block: the window's result}, in block order."""
        try:
            results = dict(self.pending.get())
        finally:
            self.pool.close()
            self.pool.join()
            _TASK.clear()
        return {block: results[block] for block in self.blocks}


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
