"""Writing land through a point mask: the one way a surface pass puts its new heights into the land over some of its points (FEAT.517,
the user: "would be great to find what leads to the needles. This points to some mistake or issue with calculation").

The class of bug: a pass (the water's reaches, the drain, the borders' relief, the ledges' notches) worked out new heights and wrote them
point by point through a mask with hard edges. A one-point island of the mask, a one-point hole in it, or the mask's jagged edge beside
steep old land left a point standing more than NEEDLE over (or under) all eight points round it: a needle (a pit) one point wide
(bake/needles.py owns the word). Measured on the kept inputs (storage bake-model PC-MASKS.md): the shape of the mask alone explains a
few of them; most stand where the mask's edge meets old land that was already steep, so the write reads the heights too.

write() is the one way: the mask is cleaned (clean(): a point whose 8 neighbours are all in it joins, a point of it with none of its 4
neighbours in it leaves), the new heights go in, and then no point the write turned into a needle or a pit stays one (settle(): such a
point comes to SETTLE over the highest / under the lowest point round it; a point the pass holds (`keep`) does not move, the write's
change beside it gives way instead). tests/test_land_mask.py forbids writing the land through a raw mask anywhere else."""
from __future__ import annotations

import numpy as np

from bake.needles import NEEDLE, spikes

SETTLE = 0.5 * NEEDLE       # a settled point stands this far over the highest (under the lowest) point round it: the land's own crest
ROUNDS = 6                  # settle passes (a point settled can leave a neighbour standing; each pass reads the last)
BAND = 256                  # rows a pass reads at once (the whole map's 8 neighbours at once took gigabytes)


def _count(mask, offsets):
    """Per point the number of `offsets` neighbours in `mask` (outside the array: not in it)."""
    m = np.pad(mask, 1, constant_values=False)
    rows, cols = mask.shape
    return sum(m[1 + dj:1 + dj + rows, 1 + di:1 + di + cols].astype(np.int8) for dj, di in offsets)


N4 = ((-1, 0), (1, 0), (0, -1), (0, 1))
N8 = N4 + ((-1, -1), (-1, 1), (1, -1), (1, 1))


def clean(mask, keep=None):
    """The mask closed and opened by one point: a point outside it whose 8 neighbours are all in it joins it; a point of it none of whose
    4 neighbours is in it leaves it. A `keep` point (one the pass holds) neither joins nor leaves. A pass that spreads a change over its mask (the drain's let down) cleans
    the mask before it shares the change out."""
    m = np.asarray(mask, bool)
    join = ~m & (_count(m, N8) == 8)
    leave = m & (_count(m, N4) == 0)
    if keep is not None:
        k = np.asarray(keep, bool)
        join &= ~k
        leave &= ~k
    return (m | join) & ~leave


def write(h, new, mask=None, win=None, keep=None, floor=None, ceiling=None):
    """h[win] takes `new` (win's shape) where clean(mask, keep) holds (mask None: everywhere), in place; then settle(). win (j0, j1, i0, i1),
    None: all of h. keep: points settle() never moves; floor / ceiling: the least / most a settled point may take (NaN: no bound), all
    win's shape. Returns {"written", "settled", "gave_way", "held"} (points)."""
    rows, cols = h.shape
    j0, j1, i0, i1 = win if win is not None else (0, rows, 0, cols)
    new = np.asarray(new, h.dtype)
    m = np.ones(new.shape, bool) if mask is None else clean(mask, keep)
    m &= np.isfinite(new)                   # (a point joined by clean() where the pass worked out no height keeps its own)
    J0, J1, I0, I1 = max(j0 - 1, 0), min(j1 + 1, rows), max(i0 - 1, 0), min(i1 + 1, cols)
    before = h[J0:J1, I0:I1].copy()
    block = h[j0:j1, i0:i1]
    block[m] = new[m]
    stats = settle(h, before, (J0, J1, I0, I1), (j0, j1, i0, i1), keep, floor, ceiling)
    stats["written"] = int(m.sum())
    return stats


def _bands(n):
    for a in range(0, n, BAND):
        yield a, min(a + BAND, n)


def _new_spikes(sub, old, inside):
    """(needles, pits) of `sub` that `old` did not have, within `inside` (bool, sub's shape), by bands of rows."""
    nn = np.zeros(sub.shape, bool)
    pp = np.zeros(sub.shape, bool)
    rows = sub.shape[0]
    for a, b in _bands(rows):
        A, B = max(a - 1, 0), min(b + 1, rows)
        n1, p1 = spikes(sub[A:B])
        n0, p0 = spikes(old[A:B])
        nn[a:b] = (n1 & ~n0)[a - A:a - A + b - a]
        pp[a:b] = (p1 & ~p0)[a - A:a - A + b - a]
    return nn & inside, pp & inside


class _Unbounded:
    """No bound: every point reads `value`."""

    def __init__(self, value):
        self.value = value

    def __getitem__(self, _key):
        return self.value


def settle(h, before, ring, win, keep=None, floor=None, ceiling=None):
    """After a write into h[win] (`before`: h[ring] before it, ring = win and one point round it, clipped): no point of win is left a needle
    or a pit it was not before. A free point comes to SETTLE over the highest (under the lowest) point round it, within floor / ceiling;
    a held point (keep, or a bound it cannot pass) stays and the write's change beside it gives way: the changed neighbour nearest its
    height goes back towards its old height until the point is no needle (pit). In place; returns the counts."""
    J0, J1, I0, I1 = ring
    j0, j1, i0, i1 = win
    sub = h[J0:J1, I0:I1]
    inside = np.zeros(sub.shape, bool)
    inside[j0 - J0:j1 - J0, i0 - I0:i1 - I0] = True

    def full(a, fill):
        out = np.full(sub.shape, fill, np.float64 if fill is not False else bool)
        if a is not None:
            out[j0 - J0:j1 - J0, i0 - I0:i1 - I0] = a
        return out
    held = full(keep, False)
    lo_b = _Unbounded(-np.inf) if floor is None else np.nan_to_num(full(floor, np.nan), nan=-np.inf, neginf=-np.inf)
    hi_b = _Unbounded(np.inf) if ceiling is None else np.nan_to_num(full(ceiling, np.nan), nan=np.inf, posinf=np.inf)
    changed = sub != before
    near = changed | (_count(changed, N8) > 0)
    stats = {"settled": 0, "gave_way": 0, "held": 0}
    for _ in range(ROUNDS):
        nn, pp = _new_spikes(sub, before, inside & near)
        if not (nn.any() or pp.any()):
            break
        for spike, sign in ((nn, 1.0), (pp, -1.0)):
            for j, i in zip(*np.nonzero(spike)):
                around = [(j + dj, i + di) for dj, di in N8 if 0 <= j + dj < sub.shape[0] and 0 <= i + di < sub.shape[1]]
                c = float(sub[j, i])
                vals = [float(sub[q]) for q in around]
                edge = max(vals) if sign > 0 else min(vals)
                want = min(max(edge + sign * SETTLE, lo_b[j, i]), hi_b[j, i])
                if not held[j, i] and sign * (want - edge) <= NEEDLE:
                    sub[j, i] = want
                    stats["settled"] += 1
                    continue
                # the point holds: the write's change beside it gives way, the changed neighbour whose old height is nearest the point's
                # first, back towards its old height (as far as SETTLE under, over, the point; never past its old height), within its bounds
                back = c - sign * SETTLE
                for q in sorted((q for q in around if inside[q] and not held[q] and changed[q]), key=lambda q: (abs(float(before[q]) - c), q)):
                    now, old = float(sub[q]), float(before[q])
                    v = max(now, min(back, old)) if sign > 0 else min(now, max(back, old))
                    v = min(max(v, lo_b[q]), hi_b[q])
                    if v != now:
                        sub[q] = v
                        stats["gave_way"] += 1
                        break
    nn, pp = _new_spikes(sub, before, inside & near)
    stats["held"] = int(nn.sum() + pp.sum())
    return stats
