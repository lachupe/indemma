"""The surface's fork context: `_C` (everything the tiles read, set once, then inherited by the forked workers), the tile
size, point/cell conversions and the fork pool. Only this module names `_C`: fork_context() hands it to the build and to the pool jobs,
and every other function is given the SurfaceContext as its `C` argument (BAKE.9).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

from bake.shared.grid import FINE, east_cells, north_cells
from bake.shared.surface_recipe import OVERLAP_CELLS, TILE_CELLS


# =============================================================================================================================
# The context and the rooms
# =============================================================================================================================
class SurfaceContext:
    """Everything the tiles read (set once, then inherited by the forked workers). Its attributes are the surface's own named state
    (surface_bake.build_constraints() sets them); the one way to take the whole of it or put a whole one back is snapshot() and
    install(): a resume (surface_resume) and the planes stage's windows (planes_faces_stage) keep it between processes (BAKE.9)."""

    def snapshot(self):
        """A copy of every attribute, as a dict a pickle keeps."""
        return dict(vars(self))

    def install(self, state):
        """Replace every attribute with `state`'s (a snapshot()'s)."""
        vars(self).clear()
        vars(self).update(state)


_C = SurfaceContext()


def fork_context():
    """The surface's one context: what the forked pool workers inherit. Pool jobs (functions a pool maps, which can take no argument but their
    item) and the build that fills it take it from here; every other function is handed it as its `C` argument."""
    return _C


def pt_of(x, y):
    """A place in cells (x east, y north) as fractional global point indices (i = column, j = row)."""
    b = _C.box
    return (x - b["west"] + 0.5) * FINE - 0.5, (b["north"] + 0.5 - y) * FINE - 0.5


def point_cell(i, j):
    """A fine point's place in cells (east, north), from its global indices (i = column, j = row): pt_of()'s inverse. Not a room's cell
    (rect_points.drawn_at() is that)."""
    b = _C.box
    return east_cells(b, i), north_cells(b, j)


CORE = TILE_CELLS * FINE
OVERLAP = OVERLAP_CELLS * FINE


def configured_workers():
    """BAKE_WORKERS of machine.conf (tools/machine.sh) as an int, else None: the one place the setting is read."""
    from bake.shared import paths as store_paths
    value = store_paths.machine("BAKE_WORKERS", "")
    return int(value) if value.isdigit() else None


def machine_workers():
    """The processes of the surface's whole-map passes: configured_workers() (at least 1), else all cores. The one resolver."""
    import os
    configured = configured_workers()
    return max(1, configured) if configured is not None else (os.cpu_count() or 1)


def machine_jobs():
    """BAKE_JOBS of machine.conf (tools/machine.sh): the processes of the bake's one-core passes run side by side (the planes tiles, the side
    pieces' frames); default all cores, at least 1."""
    import os
    from bake.shared import paths as store_paths
    value = store_paths.machine("BAKE_JOBS", "")
    return max(1, int(value)) if value.isdigit() else (os.cpu_count() or 1)


def chunks(items, n):
    size = max(1, len(items) // (n * 4) + 1)
    return [items[k:k + size] for k in range(0, len(items), size)]


def pmap(fn, items, workers):
    """fn over `items` in parts (fn takes a list, returns a list), in order: the bake's one fork pool (bake/shared/piece_runner.py map_ordered();
    sequential for one worker, few items or inside a pool's worker)."""
    from bake.shared import piece_runner
    if workers <= 1 or len(items) < 8 or piece_runner.in_worker():
        return [r for part in [fn(items)] for r in part]
    return [r for part in piece_runner.map_ordered(fn, chunks(items, workers), workers) for r in part]


_SHARED = {}


def _shared_chunk(fn, items):
    return [fn(_C, _SHARED, item) for item in items]


def pmap_shared(fn, items, workers, shared=None):
    """[fn(C, shared, item) for item in items] over the workers, in order: a pure function of the context and of `shared` (set before the pool
    forks, so the workers inherit it), the jobs independent of one another. `fn` is a module-level function. The same values as the loop."""
    import functools
    _SHARED.clear()
    _SHARED.update(shared or {})
    try:
        return pmap(functools.partial(_shared_chunk, fn), list(items), workers)
    finally:
        _SHARED.clear()


def tiles_of(bbox, margin):
    x0, y0, x1, y1 = bbox
    return (int(math.floor((x0 - margin) / CORE)), int(math.floor((x1 + margin) / CORE)), int(math.floor((y0 - margin) / CORE)), int(math.floor((y1 + margin) / CORE)))
