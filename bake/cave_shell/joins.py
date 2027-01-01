from __future__ import annotations

import numpy as np

from bake.shared.noise import value_noise

RELIEF = 0.75
PROUD = 0.26
RELIEF_CLEAR = 0.15
RELIEF_LOOKS = (0.25, 0.5, 0.75, 1.0)
RELIEF_FADE = 0.9
FOOT_RISE = 0.8
HOOD_LEAST, HOOD_BELLY, HOOD_ROLL = 0.6, 2.6, 2.0
HOOD_RISE, HOOD_ENDS, HOOD_TOP = 4.0, 6.0, 4.0
LIP_STEP = 0.3
LIP_ROUND = 1.8
LIP_CLEAR_HALF, LIP_CLEAR_TOP = 1.32, 2.35
LIP_LEAST = 0.4
LIP_BACK = 1.3
LIP_MARCH, LIP_MARCH_STEP = 2.4, 0.2
LIP_FOOT = 0.4
LIP_PAST = 0.5
LIP_CROWN = 0.4
COLLAR_LEAST, COLLAR_MOST, COLLAR_SUNK = 0.35, 1.1, 0.08
SILL_STEP, SILL_IN, SILL_OUT, SILL_UNDER, SILL_LAP = 0.5, 1.4, 0.12, 0.02, 0.4
SILL_LEVEL = 0.4
SILL_RISE = 0.3
SILL_DROP = 0.6
SILL_CLEAR = 0.3
SILL_LEAST = 0.06
CORNER_LOOK, CORNER_MOST = 0.1, 4.0
CUT_LAP = 0.05


class Side:
    def __init__(self, side, step):
        self.x0, self.y0, self.x1, self.y1 = side
        self.step = step
        self.length = max(float(np.hypot(self.x1 - self.x0, self.y1 - self.y0)), 1e-9)
        self.ux, self.uy = (self.x1 - self.x0) / self.length, (self.y1 - self.y0) / self.length

    def at(self, along, deep):
        return self.x0 + self.ux * along + self.step[0] * deep, self.y0 + self.uy * along + self.step[1] * deep


def solid_depth(f, line, along):
    depth = np.zeros(np.shape(along))
    open_yet = np.ones(np.shape(along), bool)
    for look in RELIEF_LOOKS:
        x, y = line.at(along, look)
        open_yet &= f(x, y) > 0.0
        depth = np.where(open_yet, look, depth)
    return np.maximum(depth - RELIEF_CLEAR, 0.0)


def relief(line, along, height, seed, depth, proud=PROUD):
    x, y = line.at(along, 0.0)
    across = x + y
    rough = 0.65 * value_noise(across / 2.9 + seed, height / 2.3) + 0.35 * value_noise(across / 1.1 + 5.3, height / 0.9 + seed)
    out = RELIEF * np.clip(rough * 1.5 - 0.25, 0.0, 1.0)
    keep = np.clip(np.minimum(along, line.length - along) / RELIEF_FADE, 0.0, 1.0)
    lump = 0.6 * value_noise(across / 1.7 - seed, height / 1.3 + 9.0) + 0.4 * value_noise(across / 0.7 + 2.0, height / 0.6 - seed)
    return (np.minimum(out, depth) - proud * np.clip(lump * 1.8 - 0.4, 0.0, 1.0)) * keep


def footed(deep, over):
    """A face's set-back `deep` with none left at the floor `over` is measured from: the rock stands on a built room's side there, over what is
    laid behind it, and steps back above."""
    return np.where(deep > 0.0, deep * np.clip(over / FOOT_RISE, 0.0, 1.0), deep)


def hood(line, along, height, over, crown, seed):
    """How far the rock over a mouth of a hall stands out into it: nothing at `over`, then a belly of uneven rock that rolls further in toward
    `crown`, falling to nothing at the side's ends and, in the dark under it, at `crown` itself."""
    x, y = line.at(along, 0.0)
    across = x + y
    rise = np.clip((height - over) / HOOD_RISE, 0.0, 1.0)
    ends = np.clip(np.minimum(along, line.length - along) / HOOD_ENDS, 0.0, 1.0)
    top = np.clip((crown - height) / HOOD_TOP, 0.0, 1.0)
    lump = 0.65 * value_noise(across / 9.0 + seed, height / 8.0) + 0.35 * value_noise(across / 3.5 - seed, height / 3.0 + 4.0)
    out = HOOD_LEAST + HOOD_BELLY * np.clip(lump * 1.8 - 0.4, 0.0, 1.0) + HOOD_ROLL * np.clip((height - over) / (crown - over), 0.0, 1.0) ** 2
    return out * rise * rise * (3.0 - 2.0 * rise) * ends * ends * (3.0 - 2.0 * ends) * top * top * (3.0 - 2.0 * top)


def rounded(half, top, foot):
    r = min(LIP_ROUND, half * 0.92, max(top - foot, 0.1) * 0.75)
    turn = np.linspace(0.0, np.pi / 2.0, max(3, int(np.ceil(r * np.pi / 2.0 / LIP_STEP)) + 1))
    up = np.linspace(foot, top - r, max(2, int(np.ceil((top - r - foot) / LIP_STEP)) + 1))
    left = np.concatenate([np.stack([np.full(len(up), -half), up], axis=1),
                           np.stack([-half + r - r * np.cos(turn[1:]), top - r + r * np.sin(turn[1:])], axis=1)])
    flat = np.linspace(-half + r, half - r, max(2, int(np.ceil(2.0 * (half - r) / LIP_STEP)) + 1))[1:-1]
    across = np.stack([flat, np.full(len(flat), top)], axis=1)
    return np.concatenate([left, across, left[::-1] * [-1.0, 1.0]]), r


def framed_out(points, half, top, r):
    out = points.copy()
    cx = np.clip(points[:, 0], -half + r, half - r)
    ch = np.minimum(points[:, 1], top - r)
    dx, dh = points[:, 0] - cx, points[:, 1] - ch
    reach = r / np.maximum(np.maximum(np.abs(dx), np.abs(dh)), 1e-6)
    turned = (np.abs(dx) > 1e-6) & (np.abs(dh) > 1e-6)
    out[turned, 0] = cx[turned] + dx[turned] * reach[turned]
    out[turned, 1] = ch[turned] + dh[turned] * reach[turned]
    return out


def lip(f, line, gap, ways, foot, level, roof_at, seed, off, over, proud=PROUD):
    a, b = gap
    middle, half = (a + b) / 2.0, (b - a) / 2.0
    along = np.linspace(a, b, max(3, int(np.ceil((b - a) / 0.25)) + 1))
    edge = roof_at(*line.at(along, off))
    top = float(edge.min())
    if half < LIP_LEAST or top - foot < 1.0:
        return None
    points, r = rounded(half, top, foot)
    outer = framed_out(points, half, top, r)
    on_top = outer[:, 1] > top - 1e-6
    run = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(points, axis=0).T))])
    here = line.at(middle, 0.0)
    phase = seed + here[0] * 0.37 + here[1] * 0.53
    walked = np.array(ways if len(ways) else [middle]) - middle
    most_side = np.maximum(np.abs(points[:, :1] - walked[None, :]).min(axis=1) - LIP_CLEAR_HALF, 0.05)
    most_top = max(top - level - LIP_CLEAR_TOP, 0.05)

    rough = 0.6 * value_noise(run / 1.3 + phase + 4.9, np.full(len(run), 4.9)) + 0.4 * value_noise(run / 0.45 - phase, np.full(len(run), 8.0))
    by = 0.1 + 1.0 * np.clip(rough * 1.4 - 0.2, 0.0, 1.0)
    inward = np.stack([-np.sign(points[:, 0]) * np.minimum(by, most_side) * np.clip(np.abs(points[:, 0]) / (half * 0.6), 0.0, 1.0),
                       -np.minimum(by * LIP_CROWN, most_top) * np.clip((points[:, 1] - (top - r)) / r, 0.0, 1.0)], axis=1)

    def drawn_in(share, shift):
        return points + inward * (share * (0.7 + 0.3 * value_noise(run / 0.8 + shift, np.full(len(run), shift))))[:, None]

    def deep(least, most, shift):
        return least + (most - least) * value_noise(run / 0.9 + shift, np.full(len(run), phase))

    def placed(at, back):
        x, y = line.at(middle + at[:, 0], back)
        return np.stack([x, at[:, 1], -y], axis=1)

    wide = COLLAR_LEAST + (COLLAR_MOST - COLLAR_LEAST) * value_noise(run / 1.1 + 13.0, np.full(len(run), phase))
    first = outer.copy()
    first[:, 0] += np.sign(outer[:, 0]) * np.where(np.abs(outer[:, 0]) > half - 1e-6, wide, 0.0)
    first[on_top, 1] = np.interp(middle + outer[on_top, 0], along, edge) + wide[on_top]
    first[:, 1] = np.minimum(first[:, 1], over)
    first[:, 0] = np.clip(middle + first[:, 0], 0.0, line.length) - middle
    set_in = relief(line, middle + first[:, 0], first[:, 1], seed, solid_depth(f, line, middle + first[:, 0]), proud) + COLLAR_SUNK
    beyond = outer.copy()
    marched = np.zeros(len(outer))
    live = ~on_top
    for _ in range(int(LIP_MARCH / LIP_MARCH_STEP)):
        x, y = line.at(middle + outer[:, 0] + np.sign(outer[:, 0]) * marched, LIP_BACK)
        live &= f(x, y) < 0.1
        marched = np.where(live, marched + LIP_MARCH_STEP, marched)
    beyond[:, 0] = np.clip(middle + outer[:, 0] + np.sign(outer[:, 0]) * marched, -LIP_PAST, line.length + LIP_PAST) - middle
    x, y = line.at(middle + beyond[:, 0], LIP_BACK)
    over = roof_at(x, y) + 0.3
    beyond[:, 1] = np.where(on_top | (points[:, 1] > top - r), over, beyond[:, 1])
    rings = [placed(first, off + set_in), placed(drawn_in(0.45, 1.7), off + deep(-proud, 0.12, 2.0)), placed(points + inward, off + deep(0.3, 0.65, 7.0)),
             placed(drawn_in(0.75, 8.3), off + deep(0.75, 1.0, 11.0)), placed(beyond, LIP_BACK)]
    n = len(points)
    k = np.arange(n - 1)
    tri = np.concatenate([np.stack([p, p + 1, p + n, p + 1, p + n + 1, p + n], axis=1).reshape(-1, 3) for p in (k + n * ring for ring in range(len(rings) - 1))])
    v = np.concatenate(rings)
    cx, cy = line.at(middle, off + 0.4)
    centre = np.array([cx, (foot + top) / 2.0, -cy])
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    if float((front * (centre - v[tri].mean(axis=1))).sum()) < 0.0:
        tri = tri[:, ::-1]
    return v, tri


def sill_reach(line, gap, shafts):
    reach = SILL_IN
    for x0, y0, x1, y1 in shafts:
        x, y = np.array([x0, x1, x0, x1]) - line.x0, np.array([y0, y0, y1, y1]) - line.y0
        along, deep = x * line.ux + y * line.uy, x * line.step[0] + y * line.step[1]
        if along.max() > gap[0] - SILL_LAP - SILL_CLEAR and along.min() < gap[1] + SILL_LAP + SILL_CLEAR and deep.max() > 0.0:
            reach = min(reach, float(deep.min()) - SILL_CLEAR)
    return max(reach, SILL_LEAST)


def corners(f, line, gap, shafts):
    """[((from, to) along, reach)] of the floor beyond either end of the sill of `gap`: as far as the hollow goes on behind the jamb there."""
    out = []
    for end, sign, room in ((max(0.0, gap[0] - SILL_LAP), -1.0, 0.0), (min(line.length, gap[1] + SILL_LAP), 1.0, line.length)):
        along = np.arange(0.0, min(abs(room - end), CORNER_MOST) + 1e-9, CORNER_LOOK)
        A, D = np.meshgrid(end + sign * along, np.arange(CORNER_LOOK, SILL_IN + CORNER_LOOK / 2.0, CORNER_LOOK), indexing="ij")
        hollow = (f(*line.at(A.reshape(-1), D.reshape(-1))).reshape(A.shape) < 0.0).any(axis=1)
        if not hollow[0]:
            continue
        far = float(np.clip(end + sign * (along[len(hollow) - 1 if hollow.all() else int(np.argmin(hollow))] + SILL_LAP), 0.0, line.length))
        if abs(far - end) > 1e-3:
            span = (min(end, far), max(end, far))
            out.append((span, sill_reach(line, (span[0] + SILL_LAP, span[1] - SILL_LAP), shafts)))
    return out


def turned_in(line, column, to, first):
    """(points, rows, 2) of the strip that carries the cut end `column` of the cave's wall (its points from foot to head) straight to the side, as
    deep as `to` at each height: beside the column's own points those on the side, before them (`first`) or after, so that it winds as the wall does."""
    along = (column[:, 0] - line.x0) * line.ux + (-column[:, 2] - line.y0) * line.uy
    deep = (column[:, 0] - line.x0) * line.step[0] + (-column[:, 2] - line.y0) * line.step[1]
    x, y = line.at(along, np.minimum(to, deep))
    met = np.stack([x, column[:, 1], -y], axis=1)
    return np.stack([met, column] if first else [column, met], axis=1).reshape(-1, 3)


def sill(line, gap, ground_at, level, reach=SILL_IN, lap=SILL_LAP):
    a, b = max(0.0, gap[0] - lap), min(line.length, gap[1] + lap)
    along = np.linspace(a, b, max(2, int(np.ceil((b - a) / SILL_STEP)) + 1))
    deep = np.array([-SILL_OUT, 0.0, reach / 3.0, reach * 2.0 / 3.0, reach])
    A, D = np.meshgrid(along, deep)
    x, y = line.at(A.reshape(-1), np.maximum(D.reshape(-1), 0.02))
    h = ground_at(x, y) - SILL_UNDER
    x, y = line.at(A.reshape(-1), D.reshape(-1))
    n = len(along)
    outside_level = (D.reshape(-1) < 0.0) & (np.abs(h - level) < SILL_LEVEL)
    h = np.where(outside_level, np.minimum(h, level - SILL_UNDER), h)
    inside = (A.reshape(-1) >= gap[0]) & (A.reshape(-1) <= gap[1]) & (D.reshape(-1) >= 0.0)
    kept = h[inside] if inside.any() else h
    h = np.clip(h, float(kept.min()) - SILL_DROP, float(kept.max()) + SILL_RISE)
    k = (np.arange(len(deep) - 1)[:, None] * n + np.arange(n - 1)[None, :]).reshape(-1)
    tri = np.stack([k, k + 1, k + n, k + 1, k + n + 1, k + n], axis=1).reshape(-1, 3)
    v = np.stack([x, h, -y], axis=1)
    front = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    if float(front[:, 1].sum()) < 0.0:
        tri = tri[:, ::-1]
    return v, tri
