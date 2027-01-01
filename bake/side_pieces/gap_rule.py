import numpy as np

from bake.side_pieces.walk_step import WALK_STEP

GAP_MOST = 0.9
WALL_SLOT_MIN = 0.1
HEAP_CREST = {"scree": 0.6, "rubble": 0.6, "rapids": 0.7, "rock": 0.75, "thicket": 0.75, "garden_hedge": 1.0}
CLOSE_H = 1.7


def merge(spans):
    """Sorted, merged (a, b) spans."""
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1]:
            if b > out[-1][1]:
                out[-1][1] = b
        else:
            out.append([a, b])
    return out


def gaps(blocking, lo, hi, closed_by_land=(), exempt=()):
    """The free spans [(a, b)] of [lo, hi] that no blocking span (a, b) covers, no `closed_by_land` span covers, and no `exempt` span (an exit's own
    way, an entrance) covers. The ends count: a free span touching lo or hi is a gap (the neighbouring side may be open)."""
    cover = merge([(max(a, lo), min(b, hi)) for a, b in list(blocking) + list(closed_by_land) + list(exempt) if b > lo and a < hi])
    out, at = [], lo
    for a, b in cover:
        if a - at > 1e-6:
            out.append((at, a))
        at = max(at, b)
    if hi - at > 1e-6:
        out.append((at, hi))
    return out


def widest(free):
    return max([b - a for a, b in free] or [0.0])


def climbs(D, cut):
    """The height each step of `D` (differences along axis 1) belongs to: the sum of the unbroken run of steep steps of its own sign round it, 0 for
    a step a man walks (WALK_STEP or less, and no `cut` at it)."""
    out = np.zeros(D.shape)
    for sign in (1.0, -1.0):
        up = np.where((np.abs(D) > WALK_STEP) | cut, np.maximum(D * sign, 0.0), 0.0)
        there, back = up.copy(), up.copy()
        for i in range(1, D.shape[1]):
            there[:, i] += np.where(up[:, i] > 0, there[:, i - 1], 0.0)
            j = D.shape[1] - 1 - i
            back[:, j] += np.where(up[:, j] > 0, back[:, j + 1], 0.0)
        out = np.maximum(out, there + back - up)
    return out


def sheer(ground, X, Y, least=CLOSE_H):
    """Whether a planned cut `least` high or more splits the ground under (X, Y): drawn as one upright face, whatever slope the grid reads between
    its points. The one test both of what cannot carry a piece (side_pieces.stand()) and of what needs none (land_closed())."""
    if not hasattr(ground, "cut_span"):
        return np.zeros(np.shape(X), bool)
    low, high = ground.cut_span(X, Y)
    return np.nan_to_num(high - low, nan=0.0) >= least


def land_closed(ground, E_points, steps_u, steps_v, least=CLOSE_H):
    """Spans along the side where the land itself reads closed: an unbroken steep face (climbs()) of `least` or more, up or down, across the band, or
    over the whole band along the side (a cliff's end running into the side), or a sheer() cut anywhere across it. A steep step lower than that is a kerb, not a side (FIX.375).
    `E_points(u, v)` maps arrays to world (X, Y). Returns [(a, b)] merged in u."""
    U, V = np.meshgrid(steps_u, steps_v, indexing="ij")
    X, Y = E_points(U, V)
    H = ground.at(X, Y)
    cut = ground.cut_at(X, Y) if hasattr(ground, "cut_at") else np.zeros(H.shape, bool)
    bad = (climbs(np.diff(H, axis=1), cut[:, 1:] | cut[:, :-1]) >= least).any(axis=1) if H.shape[1] > 1 else np.zeros(len(steps_u), bool)
    along = least <= climbs(np.diff(H, axis=0).T, (cut[1:] | cut[:-1]).T).T if H.shape[0] > 1 else np.zeros((0, H.shape[1]), bool)
    bad |= sheer(ground, X, Y, least).any(axis=1)
    bad |= (np.pad(along, ((0, 1), (0, 0))) | np.pad(along, ((1, 0), (0, 0)))).all(axis=1) if len(along) else False
    half = (steps_u[1] - steps_u[0]) / 2.0 if len(steps_u) > 1 else 0.25
    return merge([(float(u - half), float(u + half)) for u, b in zip(steps_u, bad) if b])


def covered(spans, lo, hi):
    """Share of lo..hi the union of intervals `spans` covers."""
    if hi <= lo:
        return 0.0
    got = sum(b - a for a, b in merge([(max(a, lo), min(b, hi)) for a, b in spans if b > lo and a < hi]))
    return got / (hi - lo)
