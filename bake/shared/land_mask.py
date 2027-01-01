"""Writing land through a point mask: the one way a surface or water pass puts its new heights into the land over some of its points
(FEAT.517, the user: "would be great to find what leads to the needles. This points to some mistake or issue with calculation").

The class of bug: a pass worked out new heights and wrote them point by point through a mask with hard edges. A one-point island of the
mask, a one-point hole in it, or the mask's jagged edge beside steep old land left a point standing more than NEEDLE over (or under) all
eight points round it: a needle (a pit) one point wide (bake/shared/needles.py owns the word).

write() is the one way: the mask is cleaned (clean(): a point whose 8 neighbours are all in it joins, a point of it with none of its 4
neighbours in it leaves), the new heights go in where they are finite, and then no point the write turned into a needle or a pit stays one
(_settle(): such a point comes to SETTLE over the highest / under the lowest point round it; a point the pass holds (`keep`) does not move,
the write's change beside it gives way instead). Where the land is cut (`cuts`) a point is judged against the points it is joined to
(bake/shared/needles.py joined_at()). The same write for points spread over the whole grid is write_points(); a window already finished is
copied by lay_window(). tests/test_land_mask.py forbids writing the land raw anywhere else."""
from __future__ import annotations

import contextlib

import numpy as np

from bake.shared.needles import NEEDLE, joined_at, spikes_at

SETTLE = 0.5 * NEEDLE
ROUNDS = 6
BLOCK = 128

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


def grown(mask, points):
    """The mask with every point within `points` of it, rows, columns and diagonals alike."""
    out = np.array(mask, bool)
    for _ in range(points):
        out = _beside(out, ((0, 0),) + N8, np.logical_or)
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


def _copy_round(h, win):
    """(copy, ring): the land of win and two points round it (clipped to h) as it stands, and that window."""
    j0, j1, i0, i1 = win
    ring = max(j0 - 2, 0), min(j1 + 2, h.shape[0]), max(i0 - 2, 0), min(i1 + 2, h.shape[1])
    return h[ring[0]:ring[1], ring[2]:ring[3]].copy(), ring


def write(h, new, mask=None, win=None, keep=None, floor=None, ceiling=None, cuts=None, own_only=False, still=None):
    """h[win] takes `new` (win's shape) where clean(mask, keep) holds and `new` is finite (mask None: everywhere), in place; then
    _settle(). win (j0, j1, i0, i1), None: all of h. keep: points _settle() never moves; floor / ceiling: the least / most a settled point
    may take (NaN: no bound), all win's shape. own_only: no point moves that the write itself leaves as it was (for a pass that does not know
    every bed, floor and shore beside its own points). still (bool, h's shape; for a pass that does): the land that may not move; the rest beside
    the write settles, just outside the window too. cuts: the land's cut bits, h's shape, as they stand after the write (None: no cut). A point
    clean() joins where the pass worked out no height keeps its own: write() never puts a non-finite height. Returns {"written", "settled",
    "gave_way", "held"} (points). The settling looks at the points this write changed and those beside them, never at the whole window: most
    writes of a pass change a few points of a band, or none. A point just outside the window is judged too and, without `still`, held."""
    stats = {"settled": 0, "gave_way": 0, "held": 0, "written": 0}
    j0, j1, i0, i1 = win if win is not None else (0, h.shape[0], 0, h.shape[1])
    new = np.asarray(new, h.dtype)
    m = np.ones(new.shape, bool) if mask is None else clean(mask, keep)
    m &= np.isfinite(new)
    stats["written"] = int(np.count_nonzero(m))
    if not stats["written"]:
        return stats
    block = h[j0:j1, i0:i1]
    moved = m & (new != block)
    before, ring = _copy_round(h, (j0, j1, i0, i1)) if moved.any() else (None, None)
    np.copyto(block, new, where=m)
    if before is not None:
        beside = None if still is None else still[ring[0]:ring[1], ring[2]:ring[3]]
        if beside is not None:
            keep = still[j0:j1, i0:i1] if keep is None else still[j0:j1, i0:i1] | keep
        elif own_only:
            keep = ~moved if keep is None else ~moved | keep
        _settle(h, before, ring, (j0, j1, i0, i1), moved, keep, floor, ceiling, cuts, stats, beside)
    return stats


def write_points(h, rows, cols, values, keep=None, floor=None, cuts=None, own_only=True):
    """write() for points spread over all of h: the point (rows[k], cols[k]) takes values[k] where that is finite; no mask is cleaned. own_only
    as write()'s; False: a free point beside them may settle too (a put-back of held land, which the land beside gives way to). `keep` and `cuts`:
    h's shape; `floor`: the least each of them may take, one per point. All points go in first, then each block of the land they lie in is
    settled. Returns write()'s stats."""
    stats = {"settled": 0, "gave_way": 0, "held": 0, "written": 0}
    rows, cols, values = np.asarray(rows), np.asarray(cols), np.asarray(values, h.dtype)
    finite = np.isfinite(values)
    stats["written"] = int(np.count_nonzero(finite))
    put = finite & (values != h[rows, cols])
    rows, cols, values = rows[put], cols[put], values[put]
    least = None if floor is None else np.asarray(floor, np.float64)[put]
    if not len(rows):
        return stats
    blocks = (rows // BLOCK) * (h.shape[1] // BLOCK + 1) + cols // BLOCK
    order = np.argsort(blocks, kind="stable")
    wins = []
    for part in np.split(order, np.flatnonzero(np.diff(blocks[order])) + 1):
        j, i = rows[part], cols[part]
        win = max(int(j.min()) - 1, 0), min(int(j.max()) + 2, h.shape[0]), max(int(i.min()) - 1, 0), min(int(i.max()) + 2, h.shape[1])
        bound = None
        if least is not None:
            bound = np.full((win[1] - win[0], win[3] - win[2]), np.nan)
            bound[j - win[0], i - win[2]] = least[part]
        wins.append((win, bound, *_copy_round(h, win)))
    h[rows, cols] = values
    for (j0, j1, i0, i1), bound, before, ring in wins:
        moved = h[j0:j1, i0:i1] != before[j0 - ring[0]:j1 - ring[0], i0 - ring[2]:i1 - ring[2]]
        held = ~moved if own_only else np.zeros(moved.shape, bool)
        if keep is not None:
            held |= keep[j0:j1, i0:i1]
        _settle(h, before, ring, (j0, j1, i0, i1), moved, held, bound, None, cuts, stats)
    return stats


def hold_points(h, rows, cols, values, held, still=None):
    """Held land put back after another pass: write_points() of the points that moved, none of `held` (bool, h's shape) yielding. `still` (bool,
    h's shape): the land beside that stays too (rooms, doors, water and its shore), the rest settles; None: no point beside them is known to be
    free, so none moves."""
    return write_points(h, rows, cols, values, keep=held if still is None else held | still, own_only=still is None)


def lay_window(h, win, new):
    """h[win] becomes `new` as it is: a window of land finished elsewhere (a tile, a solved window), whose own passes wrote it through write().
    Nothing is cleaned or settled. win None: all of h, which may then be the coarse land's flat list: the coarse land is laid so by its own
    passes too (valleys.carve_sides(), horns.lay_flat()), for one of its points is a slope of the fine land, no needle, and its steps are meant."""
    if win is not None:
        j0, j1, i0, i1 = win
        h[j0:j1, i0:i1] = new
    elif isinstance(h, list):
        h[:] = np.asarray(new).reshape(-1).tolist()
    else:
        h[...] = np.reshape(new, h.shape)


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


def _settle(h, before, ring, win, moved, keep, floor, ceiling, cuts, stats, beside=None):
    """After a write into h[win] that changed the points `moved` (`before`, ring: _copy_round()): no point of
    win, or just outside it, is left a needle or a pit it was not before. A free point comes to SETTLE over the highest (under the lowest)
    point round it, within floor / ceiling; a held point (keep, or a bound it cannot pass) stays and the write's change beside it gives way: the changed
    neighbour whose old height is nearest the point's goes back towards its old height (as far as SETTLE under, over, the point; never past its
    old height), within its bounds, until the point is no needle (pit). `beside`: the points of `ring` held outside win (None: all). In place; counts
    into `stats`."""
    (J0, J1, I0, I1), (j0, j1, i0, i1) = ring, win
    sub = h[J0:J1, I0:I1]
    inner = slice(j0 - J0, j1 - J0), slice(i0 - I0, i1 - I0)
    changed, held = np.zeros(sub.shape, bool), np.ones(sub.shape, bool) if beside is None else beside.copy()
    changed[inner] = moved
    held[inner] = False if keep is None else keep

    def bound(values, q, none):
        j, i = q[0] - (j0 - J0), q[1] - (i0 - I0)
        if values is None or not (0 <= j < j1 - j0 and 0 <= i < i1 - i0):
            return none
        value = float(values[j, i])
        return none if value != value else value
    near = _beside(changed, ((0, 0),) + N8, np.logical_or)
    near[[0, -1], :] = near[:, [0, -1]] = False
    J, I = np.nonzero(near)
    bits = None if cuts is None else cuts[J0:J1, I0:I1]
    needles, pits = spikes_at(before, J, I, cuts=bits)

    def new_spikes():
        nn, pp = spikes_at(sub, J, I, cuts=bits)
        return nn & ~needles, pp & ~pits
    for _ in range(ROUNDS):
        nn, pp = new_spikes()
        if not (nn.any() or pp.any()):
            return
        for spike, sign in ((nn, 1.0), (pp, -1.0)):
            for j, i in zip(J[spike].tolist(), I[spike].tolist()):
                around = [(j + dj, i + di) for dj, di in N8] if bits is None else \
                    [(j + dj, i + di) for (dj, di), joined in joined_at(bits, j, i).items() if joined]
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
    stats["held"] += int(nn.sum() + pp.sum())
