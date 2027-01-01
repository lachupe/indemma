"""A needle or a pit of land: the one owner of the word (FEAT.517; the coordinator, 2026-12-05, on the user's "The needles got to be fixed
though"). A point of the land standing more than NEEDLE units over all the land within `reach` points round it is a needle; under all of
it, a pit. A correct land has none: a smooth peak a grid can carry (its finest wave 8 points or more) stands well under a unit over its
neighbours. Where a cut lies between two points (bake/shared/land_codecs.py cuts.bin) they are two heights side by side on purpose: a
point is judged against the points it is joined to, and one cut off all round is neither. The rule tests (tests/test_surface_blend.py NoNeedles, tests/test_constraint_pieces.py) and the ground census
(bake/tools/ground_census.py, two points round) read it here."""
from __future__ import annotations

import numpy as np

from bake.shared.grid import FINE
from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH

NEEDLE = 1.0
POINTS = 1 << 16


def _apart(c, around, rise):
    """(needles, pits) of the points `c` against the arrays `around`, one for each point round them."""
    hi = next(around).copy()
    lo = hi.copy()
    for side in around:
        np.maximum(hi, side, out=hi)
        np.minimum(lo, side, out=lo)
    return c - hi > rise, lo - c > rise


def _offsets(reach):
    return [(dj, di) for dj in range(-reach, reach + 1) for di in range(-reach, reach + 1) if dj or di]


def spikes(h, reach=1, rise=NEEDLE):
    """(needles, pits): boolean maps of the points more than `rise` over / under every point within `reach` points round them (the box's
    rim excluded)."""
    H = np.asarray(h, np.float64)
    r = reach
    rows, cols = H.shape
    needles = np.zeros(H.shape, bool)
    pits = np.zeros(H.shape, bool)
    around = (H[r + dj:rows - r + dj, r + di:cols - r + di] for dj, di in _offsets(r))
    needles[r:-r, r:-r], pits[r:-r, r:-r] = _apart(H[r:-r, r:-r], around, rise)
    return needles, pits


def joined_at(cuts, j, i):
    """{(dj, di): bool per point}: whether the points (j, i), none of them on the box's rim, are joined to that one of the eight round them:
    no cut on the edge between them; cornerwise, none on one of the two ways round the corner. `cuts`: the cut bits over the same land."""
    def east(a, b):
        return (cuts[a, b] & CUT_EAST) == 0

    def south(a, b):
        return (cuts[a, b] & CUT_SOUTH) == 0
    beside = {(0, 1): east(j, i), (0, -1): east(j, i - 1), (1, 0): south(j, i), (-1, 0): south(j - 1, i)}
    for dj in (-1, 1):
        for di in (-1, 1):
            by_row = beside[(dj, 0)] & east(j + dj, i + min(di, 0))
            by_column = beside[(0, di)] & south(j + min(dj, 0), i + di)
            beside[(dj, di)] = by_row | by_column
    return beside


def spikes_at(h, j, i, reach=1, rise=NEEDLE, cuts=None):
    """spikes(h)[j, i] at those points alone, none of them on the box's rim. `cuts` (reach 1): only the points joined to each count."""
    if cuts is not None:
        return _joined_spikes(h, j, i, rise, cuts)
    needles, pits = np.zeros(len(j), bool), np.zeros(len(j), bool)
    for a in range(0, len(j), POINTS):
        J, I = j[a:a + POINTS], i[a:a + POINTS]
        around = (h[J + dj, I + di].astype(np.float64) for dj, di in _offsets(reach))
        needles[a:a + POINTS], pits[a:a + POINTS] = _apart(h[J, I].astype(np.float64), around, rise)
    return needles, pits


def _joined_spikes(h, j, i, rise, cuts):
    c = h[j, i].astype(np.float64)
    hi, lo, any_joined = np.full(len(j), -np.inf), np.full(len(j), np.inf), np.zeros(len(j), bool)
    for (dj, di), joined in joined_at(cuts, j, i).items():
        side = h[j + dj, i + di].astype(np.float64)
        hi = np.where(joined, np.maximum(hi, side), hi)
        lo = np.where(joined, np.minimum(lo, side), lo)
        any_joined |= joined
    return any_joined & (c - hi > rise), any_joined & (lo - c > rise)


class Added:
    """The needles and pits each step of a pass over the land `h` adds beside the rooms (FEAT.643): a step's own fault is told by its name, not
    sought in the finished land. step(name, h) after each step compares the land with the one the step before left, and judges only the points
    that changed and the eight round each. A spike counts once, at the step it is new after; one that was there and grew is no new one.
    `cores`: the rooms' (i0, i1, j0, j1); beside a room is in its cells or the cells round them, so a wild mountain's peaks are not counted.
    `cuts`: the cut bits of the land as it stands now; the pass sets it again where a step changes them."""

    def __init__(self, h, cores, cuts=None):
        rows, cols = h.shape
        self.was, self.cuts, self.steps = h.copy(), cuts, {}
        self.cells = np.zeros((rows // FINE + 1, cols // FINE + 1), bool)
        for i0, i1, j0, j1 in cores:
            self.cells[max(j0 // FINE - 1, 0):(j1 - 1) // FINE + 2, max(i0 // FINE - 1, 0):(i1 - 1) // FINE + 2] = True

    def _beside(self, moved):
        """(j, i) of the points at `moved` (flat) and the eight round each, each once, off the rim and beside a room."""
        rows, cols = self.was.shape
        touched = np.zeros(self.was.shape, bool)
        j, i = np.divmod(moved, cols)
        for dj, di in _offsets(1) + [(0, 0)]:
            touched[np.clip(j + dj, 0, rows - 1), np.clip(i + di, 0, cols - 1)] = True
        j, i = np.divmod(np.flatnonzero(touched), cols)
        kept = self.cells[j // FINE, i // FINE] & (j > 0) & (j < rows - 1) & (i > 0) & (i < cols - 1)
        return j[kept], i[kept]

    def step(self, name, h):
        """The step `name` done, the land now `h`: [needles, pits] it added beside the rooms, kept in `steps` (a name told twice adds up)."""
        moved = np.flatnonzero(h != self.was)
        told = self.steps.setdefault(name, [0, 0])
        if len(moved):
            j, i = self._beside(moved)
            for k, (now, before) in enumerate(zip(spikes_at(h, j, i, cuts=self.cuts), spikes_at(self.was, j, i, cuts=self.cuts), strict=True)):
                told[k] += int((now & ~before).sum())
            self.was.ravel()[moved] = h.ravel()[moved]
        return told

    def line(self):
        """The steps that added any, in words."""
        told = ["%s %d needles %d pits" % (name, *n) for name, n in self.steps.items() if any(n)]
        return ", ".join(told) or "none"
