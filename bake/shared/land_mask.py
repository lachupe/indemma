"""Writing land through a point mask: the one way a surface or water pass puts its new heights into the land over some of its points
(FEAT.517, the user: "would be great to find what leads to the needles. This points to some mistake or issue with calculation").

The class of bug: a pass worked out new heights and wrote them point by point through a mask with hard edges. A one-point island of the
mask, a one-point hole in it, or the mask's jagged edge beside steep old land left a point standing more than NEEDLE over (or under) all
eight points round it: a needle (a pit) one point wide (bake/shared/needles.py owns the word).

write() is the one way: the mask is cleaned (clean(): a point whose 8 neighbours are all in it joins, a point of it with none of its 4
neighbours in it leaves), the new heights go in where they are finite, and then no point the write turned into a needle or a pit stays one
(_settle(): such a point comes to SETTLE over the highest / under the lowest point round it; a point the pass holds (`keep`) does not move,
the write's change beside it gives way instead). tests/test_land_mask.py forbids writing the land through a raw mask anywhere else."""
from __future__ import annotations

import contextlib

import numpy as np

from bake.shared.needles import NEEDLE, spikes_at

SETTLE = 0.5 * NEEDLE
ROUNDS = 6

N4 = ((-1, 0), (1, 0), (0, -1), (0, 1))
N8 = N4 + ((-1, -1), (-1, 1), (1, -1), (1, 1))


def _beside(mask, offsets, join):
    """Per point its `offsets` neighbours in `mask` joined: np.logical_and, all of them; np.logical_or, any (outside the array: not in it)."""
    m = np.pad(mask, 1, constant_values=False)
    rows, cols = mask.shape
    sides = [m[1 + dj:1 + dj + rows, 1 + di:1 + di + cols] for dj, di in offsets]
    out = sides[0].copy()
    for side in sides[1:]:
        join(out, side, out=out)
    return out


def clean(mask, keep=None):
    """The mask closed and opened by one point: a point outside it whose 8 neighbours are all in it joins it; a point of it none of whose
    4 neighbours is in it leaves it. A `keep` point (one the pass holds) neither joins nor leaves."""
    m = np.asarray(mask, bool)
    if not m.any():
        return m.copy()
    join = ~m & _beside(m, N8, np.logical_and)
    leave = m & ~_beside(m, N4, np.logical_or)
    if keep is not None:
        k = np.asarray(keep, bool)
        join &= ~k
        leave &= ~k
    return (m | join) & ~leave


def write(h, new, mask=None, win=None, keep=None, floor=None, ceiling=None):
    """h[win] takes `new` (win's shape) where clean(mask, keep) holds and `new` is finite (mask None: everywhere), in place; then
    _settle(). win (j0, j1, i0, i1), None: all of h. keep: points _settle() never moves; floor / ceiling: the least / most a settled point
    may take (NaN: no bound), all win's shape. A point clean() joins where the pass worked out no height keeps its own: write() never puts
    a non-finite height. Returns {"written", "settled", "gave_way", "held"} (points). The settling looks at the points this write changed and
    those beside them, never at the whole window: most writes of a pass change a few points of a band, or none."""
    stats = {"settled": 0, "gave_way": 0, "held": 0, "written": 0}
    rows, cols = h.shape
    j0, j1, i0, i1 = win if win is not None else (0, rows, 0, cols)
    new = np.asarray(new, h.dtype)
    m = np.ones(new.shape, bool) if mask is None else clean(mask, keep)
    m &= np.isfinite(new)
    stats["written"] = int(np.count_nonzero(m))
    if not stats["written"]:
        return stats
    block = h[j0:j1, i0:i1]
    moved = m & (new != block)
    ring = max(j0 - 1, 0), min(j1 + 1, rows), max(i0 - 1, 0), min(i1 + 1, cols)
    before = h[ring[0]:ring[1], ring[2]:ring[3]].copy() if moved.any() else None
    np.copyto(block, new, where=m)
    if before is not None:
        _settle(h, before, ring, (j0, j1, i0, i1), moved, keep, floor, ceiling, stats)
    return stats


@contextlib.contextmanager
def put_back(h, win):
    """Land tried in the window `win` (j0, j1, i0, i1) of `h` and taken back: what the block writes there is gone when it ends, by an error too.
    No new height is written, so nothing is cleaned or settled."""
    j0, j1, i0, i1 = win
    before = h[j0:j1, i0:i1].copy()
    try:
        yield
    finally:
        h[j0:j1, i0:i1] = before


def _settle(h, before, ring, win, moved, keep, floor, ceiling, stats):
    """After a write into h[win] that changed the points `moved` (`before`: h[ring] before it, ring = win and one point round it, clipped): no
    point of win is left a needle or a pit it was not before. A free point comes to SETTLE over the highest (under the lowest) point round it,
    within floor / ceiling; a held point (keep, or a bound it cannot pass) stays and the write's change beside it gives way: the changed
    neighbour whose old height is nearest the point's goes back towards its old height (as far as SETTLE under, over, the point; never past its
    old height), within its bounds, until the point is no needle (pit). In place; counts into `stats`."""
    (J0, J1, I0, I1), (j0, j1, i0, i1) = ring, win
    sub = h[J0:J1, I0:I1]
    inner = slice(j0 - J0, j1 - J0), slice(i0 - I0, i1 - I0)
    changed, held = np.zeros(sub.shape, bool), np.zeros(sub.shape, bool)
    changed[inner] = moved
    if keep is not None:
        held[inner] = keep

    def bound(values, q, none):
        j, i = q[0] - (j0 - J0), q[1] - (i0 - I0)
        if values is None or not (0 <= j < j1 - j0 and 0 <= i < i1 - i0):
            return none
        value = float(values[j, i])
        return none if value != value else value
    near = np.zeros(sub.shape, bool)
    near[inner] = _beside(moved, ((0, 0),) + N8, np.logical_or)
    near[[0, -1], :] = near[:, [0, -1]] = False
    J, I = np.nonzero(near)
    needles, pits = spikes_at(before, J, I)

    def new_spikes():
        nn, pp = spikes_at(sub, J, I)
        return nn & ~needles, pp & ~pits
    for _ in range(ROUNDS):
        nn, pp = new_spikes()
        if not (nn.any() or pp.any()):
            return
        for spike, sign in ((nn, 1.0), (pp, -1.0)):
            for j, i in zip(J[spike].tolist(), I[spike].tolist()):
                around = [(j + dj, i + di) for dj, di in N8]
                c = float(sub[j, i])
                vals = [float(sub[q]) for q in around]
                edge = max(vals) if sign > 0 else min(vals)
                want = min(max(edge + sign * SETTLE, bound(floor, (j, i), -np.inf)), bound(ceiling, (j, i), np.inf))
                if not held[j, i] and sign * (want - edge) <= NEEDLE:
                    sub[j, i] = want
                    stats["settled"] += 1
                    continue
                back = c - sign * SETTLE
                for q in sorted((q for q in around if changed[q] and not held[q]), key=lambda q: (abs(float(before[q]) - c), q)):
                    now, old = float(sub[q]), float(before[q])
                    v = max(now, min(back, old)) if sign > 0 else min(now, max(back, old))
                    v = min(max(v, bound(floor, q, -np.inf)), bound(ceiling, q, np.inf))
                    if v != now:
                        sub[q] = v
                        stats["gave_way"] += 1
                        break
    nn, pp = new_spikes()
    stats["held"] = int(nn.sum() + pp.sum())
