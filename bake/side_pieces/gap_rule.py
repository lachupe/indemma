import numpy as np

from bake.side_pieces.walk_step import WALK_STEP

GAP_MOST = 0.9
HEAP_CREST = {"scree": 0.6, "rubble": 0.6, "rapids": 0.7, "rock": 0.75, "thicket": 0.75}
CLOSE_H = 1.0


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


def land_closed(ground, E_points, steps_u, steps_v):
    """Spans along the side where the land across the band is not walkable (a step over WALK_STEP between two samples 0.5 apart), or where the whole
    band is a face too steep to stand on along the side (a cliff's end running into the side). `E_points(u, v)` maps arrays to world (X, Y).
    Returns [(a, b)] merged in u."""
    U, V = np.meshgrid(steps_u, steps_v, indexing="ij")
    X, Y = E_points(U, V)
    H = ground.at(X, Y)
    bad = (np.abs(np.diff(H, axis=1)) > WALK_STEP).any(axis=1) if H.shape[1] > 1 else np.zeros(len(steps_u), bool)
    along = np.abs(np.diff(H, axis=0)) > WALK_STEP if H.shape[0] > 1 else np.zeros((0, H.shape[1]), bool)
    bad |= (np.pad(along, ((0, 1), (0, 0))) | np.pad(along, ((1, 0), (0, 0)))).all(axis=1) if len(along) else False
    bad |= ground.cut_at(X, Y).any(axis=1) if hasattr(ground, "cut_at") else False
    half = (steps_u[1] - steps_u[0]) / 2.0 if len(steps_u) > 1 else 0.25
    return merge([(float(u - half), float(u + half)) for u, b in zip(steps_u, bad) if b])


def covered(spans, lo, hi):
    """Share of lo..hi the union of intervals `spans` covers."""
    if hi <= lo:
        return 0.0
    got = sum(b - a for a, b in merge([(max(a, lo), min(b, hi)) for a, b in spans if b > lo and a < hi]))
    return got / (hi - lo)
