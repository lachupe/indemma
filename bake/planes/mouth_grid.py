"""Rasters of a cave mouth's window (beside bake/planes/mouth_land.py, which re-exports these): the rock texels the laid land gives (rock.bin)
and the points of the corridors' walks (corridors.bin). Pure."""
from __future__ import annotations

import numpy as np

from bake.planes.mouth_held import stored
from bake.shared.grid import FINE, UNIT, east_cells, north_cells


def rock_texels(fine, rock, win):
    """rock.bin over a window (the share of steep points and the largest step, four points a texel; as tools/massifs.py rock_texels())."""
    j0, j1, i0, i1 = win
    a = fine[j0:j1, i0:i1]
    dx = np.zeros_like(a)
    dy = np.zeros_like(a)
    dx[:, 1:] = np.abs(a[:, 1:] - a[:, :-1])
    dx[:, 0] = dx[:, 1]
    dy[1:, :] = np.abs(a[1:, :] - a[:-1, :])
    dy[0, :] = dy[1, :]
    d_e = np.zeros_like(a)
    d_e[:, :-1] = dx[:, 1:]
    d_e[:, -1] = dx[:, -1]
    d_s = np.zeros_like(a)
    d_s[:-1, :] = dy[1:, :]
    d_s[-1, :] = dy[-1, :]
    worst = np.maximum(np.maximum(dx, dy), np.maximum(d_e, d_s))
    steep = (worst / UNIT > 1.0).astype(np.float32)
    t0, t1, u0, u1 = (j0 + 3) // 4, j1 // 4, (i0 + 3) // 4, i1 // 4
    if t1 <= t0 or u1 <= u0:
        return
    sl = (slice(t0 * 4 - j0, t1 * 4 - j0), slice(u0 * 4 - i0, u1 * 4 - i0))
    rock[t0:t1, u0:u1, 0] = np.clip(np.round(steep[sl].reshape(t1 - t0, 4, u1 - u0, 4).mean(axis=(1, 3)) * 255.0), 0, 255).astype(np.uint8)
    rock[t0:t1, u0:u1, 1] = np.clip(np.round(worst[sl].reshape(t1 - t0, 4, u1 - u0, 4).max(axis=(1, 3)) * 8.0), 0, 255).astype(np.uint8)


def off_line(land, before, out, along, seat, free, half):
    """`land` (a mouth's window as laid over `before`) with no face on the side's cell line a cell's side long: the side is a cell line
    (out 0), and a face there (a crease: bake/planes/face_crease.py's SHEER and KINK, between the points either side of the line) of RUN_FAIL
    points is the straight cliff the user's rule forbids (the release verify of m1118f: 12 lips of framed band mouths at seat 0, a frame
    a cell wide, their pocket no longer a notch in the face; one joined to the land's own creases at its ends). While a run on the line
    holds RUN_FAIL points, its point farthest from the seat's middle that the mouth moved (`free`, `half` or more from it: never the
    opening and its rims) is set halfway between the points before and behind it: a slope over two steps, the run broken. The creases are
    judged on the land as stored(), which the release verify reads. Pure."""
    from bake.planes.face_crease import KINK, RUN_FAIL, SHEER
    eased = np.asarray(land, np.float64).copy()
    was = np.asarray(before, np.float64)
    axis = 0 if out.shape[0] > 1 and abs(float(out[1, 0] - out[0, 0])) > 1e-6 else 1
    sign = 1 if float(np.take(out, 1, axis).flat[0] - np.take(out, 0, axis).flat[0]) > 0 else -1
    k = np.arange(eased.shape[axis])

    def inside(shift):
        ok = (k + shift * sign >= 0) & (k + shift * sign < k.size)
        return np.broadcast_to(ok[:, None] if axis == 0 else ok[None, :], eased.shape)
    line = inside(-1) & (out > 0.0) & (out <= UNIT * 1.0001)
    at = float(seat[1]) if isinstance(seat, (list, tuple)) and len(seat) > 1 else 0.0
    points = sorted(zip(*np.nonzero(line)), key=lambda q: float(along[q]))

    def beside(values):
        front, back, front2 = (np.roll(values, n * sign, axis) for n in (1, -1, 2))
        return front, np.where(inside(1), back, values), np.where(inside(-2), front2, front)
    for _ in range(len(points)):
        kept = stored(eased).astype(np.float64)
        before_it, behind_it, further = beside(kept)
        step = np.abs(kept - before_it)
        crease = line & (step >= SHEER) & (step - np.maximum(np.abs(before_it - further), np.abs(behind_it - kept)) >= KINK)
        front, back, _front2 = beside(eased)
        moved = free & ((np.abs(eased - was) > 0.05) | (np.abs(front - np.roll(was, sign, axis)) > 0.05)) & (np.abs(along - at) >= half)
        run, worst = [], None
        for q in points + [None]:
            if q is not None and crease[q] and (not run or abs(float(along[q] - along[run[-1]])) <= UNIT * 1.0001):
                run.append(q)
                continue
            if len(run) >= RUN_FAIL:
                mine = [r for r in run if moved[r]]
                worst = max(mine, key=lambda r: abs(float(along[r]) - at)) if mine else worst
            run = [q] if q is not None and crease[q] else []
            if worst is not None:
                break
        if worst is None:
            break
        eased[worst] = (front[worst] + back[worst]) / 2.0
    return eased


def corridor_lines(corridors, win, box, reach_least=1.5):
    """The points of the window within the corridors' half width (and a point) of their centre lines (corridors.bin; as word_cliffs')."""
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex, ny = east_cells(box, ii), north_cells(box, jj)
    x_lo, x_hi, y_lo, y_hi = ex.min() - 1, ex.max() + 1, ny.min() - 1, ny.max() + 1
    out = np.zeros(ex.shape, bool)
    for row in corridors:
        width, flat = row[2], row[8]
        xs, ys = flat[0::3], flat[1::3]
        if not xs or max(xs) < x_lo or min(xs) > x_hi or max(ys) < y_lo or min(ys) > y_hi:
            continue
        reach = max(reach_least, float(width) / 2.0 / UNIT + 1.0) / FINE
        for (ax, ay), (bx, by) in zip(zip(xs[:-1], ys[:-1]), zip(xs[1:], ys[1:])):
            if max(ax, bx) < x_lo or min(ax, bx) > x_hi or max(ay, by) < y_lo or min(ay, by) > y_hi:
                continue
            vx, vy = bx - ax, by - ay
            n2 = vx * vx + vy * vy
            t = np.clip(((ex - ax) * vx + (ny - ay) * vy) / n2, 0.0, 1.0) if n2 > 0 else 0.0
            out |= np.hypot(ex - ax - t * vx, ny - ay - t * vy) <= reach
    return out
