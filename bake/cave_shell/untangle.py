"""Turns the floor's and the roof's cells the right way round again in plan, after their points were moved after the walls."""
from __future__ import annotations

import numpy as np

RING = 6
SWEEPS = 20
SOFTNESS_FIRST, SOFTNESS_LAST, SOFTENING_SWEEPS = 1.0, 0.01, 15
AREA_SHARE = 0.9
LEAST_CURVE = 1e-3
HALVINGS = 8
SLIVER = 0.05
EQUILATERAL = np.array([[0.0, 0.0], [1.0, 0.0], [0.5, 3 ** 0.5 / 2]])


def areas(x, y):
    """Twice the signed plan area of each triangle of corners (x, y) [(triangles, 3)]: none or under, turned over."""
    return (x[:, 1] - x[:, 0]) * (y[:, 2] - y[:, 0]) - (x[:, 2] - x[:, 0]) * (y[:, 1] - y[:, 0])


def untangled(plan, triangles, movable, x, y, first):
    """(x, y) with the movable points near the turned cells placed so that each cell keeps as near its plan shape as it can while staying
    the right way round: the distortion of Garanzha et al., "Foldover-free maps in 50 lines of code", whose determinant barrier is
    softened at first and hardened sweep by sweep, minimised one independent set of points at a time; the points past the `first` were cut into
    the mesh later and take their turn after them, so a cut in one place leaves the turns everywhere else as they were. Where the outline itself crosses no
    place for the points turns every cell back, and the cells there stay turned."""
    turned = areas(x[triangles], y[triangles]) <= 0
    if not turned.any():
        return x, y
    near = np.zeros(len(plan), bool)
    near[triangles[turned]] = True
    for _ in range(RING):
        near[triangles[near[triangles].any(axis=1)]] = True
    free = near & movable
    cells = triangles[free[triangles].any(axis=1)]
    to_reference, weight = reference(plan[cells])
    gradients = np.stack([-to_reference[:, 0] - to_reference[:, 1], to_reference[:, 0], to_reference[:, 1]], axis=1)
    at = np.stack([x, y], axis=1)
    groups = []
    for points in independent_sets(cells, free, first):
        member = np.zeros(len(plan), bool)
        member[points] = True
        cell, corner = np.nonzero(member[cells])
        slot = np.searchsorted(points, cells[cell, corner])
        groups.append((points, slot, cells[cell], gradients[cell], gradients[cell, corner], weight[cell]))
    for sweep in range(SWEEPS):
        softness = SOFTNESS_FIRST * (SOFTNESS_LAST / SOFTNESS_FIRST) ** min(sweep / SOFTENING_SWEEPS, 1.0)
        for group in groups:
            improve(at, softness, *group)
        if (areas(at[triangles, 0], at[triangles, 1]) > 0).all():
            break
    return at[:, 0].copy(), at[:, 1].copy()


def reference(shapes):
    """(inverse edge matrices, areas) of the shapes the cells are measured against: their plan corners [(cells, 3, 2)], an equilateral
    triangle of the same area (SLIVER at least) for a plan cell that is itself a sliver or turned."""
    twice = areas(shapes[:, :, 0], shapes[:, :, 1])
    scale = np.sqrt(np.maximum(twice, SLIVER) / (3 ** 0.5 / 2))
    shapes = np.where((twice > SLIVER)[:, None, None], shapes, EQUILATERAL[None] * scale[:, None, None])
    edges = np.stack([shapes[:, 1] - shapes[:, 0], shapes[:, 2] - shapes[:, 0]], axis=2)
    return np.linalg.inv(edges), np.abs(np.linalg.det(edges)) / 2


def independent_sets(cells, free, first):
    """The free points in sets (sorted indices) of which no two share a cell, so that a set's points move at once, each as if alone:
    drawn by lot among the `first` points, those after them in their own order."""
    edges = np.concatenate([cells[:, [0, 1]], cells[:, [1, 2]], cells[:, [2, 0]]])
    a, b = np.concatenate([edges[:, 0], edges[:, 1]]), np.concatenate([edges[:, 1], edges[:, 0]])
    rank = np.concatenate([np.random.RandomState(1).permutation(first), np.arange(first, len(free))])
    left = free.copy()
    while left.any():
        highest = np.full(len(free), -1)
        live = left[a] & left[b]
        np.maximum.at(highest, a[live], rank[b[live]])
        chosen = left & (rank > highest)
        left &= ~chosen
        yield np.flatnonzero(chosen)


def distortion(corners, gradients, weight, softness):
    """(energy, jacobian, determinant, softened determinant's root, softened determinant, numerator) of each cell."""
    jacobian = np.einsum("tci,tcj->tij", corners, gradients)
    det = jacobian[:, 0, 0] * jacobian[:, 1, 1] - jacobian[:, 0, 1] * jacobian[:, 1, 0]
    root = np.sqrt(softness * softness + det * det)
    softened = np.where(det > 0, (det + root) / 2, softness * softness / (2 * (root + np.abs(det))))
    numerator = (1 - AREA_SHARE) * (jacobian * jacobian).sum(axis=(1, 2)) + AREA_SHARE * (det * det + 1)
    return weight * numerator / softened, jacobian, det, root, softened, numerator


def improve(at, softness, points, slot, cells, gradients, own, weight):
    """One Newton step of each of `points` on the energy of the cells round it, halved until it lowers it, in place; `slot`, `cells`,
    `gradients`, `own` and `weight` run over the (point, cell) pairs: the point's place in `points`, the cell's corners and their
    gradients, the point's own gradient, the cell's reference area."""
    count = len(points)
    value, jacobian, det, root, softened, numerator = distortion(at[cells], gradients, weight, softness)
    cofactor = np.stack([jacobian[:, 1, 1] * own[:, 0] - jacobian[:, 1, 0] * own[:, 1],
                         -jacobian[:, 0, 1] * own[:, 0] + jacobian[:, 0, 0] * own[:, 1]], axis=1)
    rise = (1 - AREA_SHARE) * 2 * np.einsum("tij,tj->ti", jacobian, own) + AREA_SHARE * 2 * det[:, None] * cofactor
    first = (1 + det / root) / 2
    second = softness * softness / (2 * root ** 3)
    slope = rise / softened[:, None] - (numerator * first / softened ** 2)[:, None] * cofactor
    mixed = rise[:, :, None] * cofactor[:, None, :] * (first / softened ** 2)[:, None, None]
    along = 2 * AREA_SHARE / softened - numerator * second / softened ** 2 + 2 * numerator * first ** 2 / softened ** 3
    curve = along[:, None, None] * cofactor[:, :, None] * cofactor[:, None, :] - mixed - mixed.transpose(0, 2, 1)
    curve += ((1 - AREA_SHARE) * 2 * (own * own).sum(axis=1) / softened)[:, None, None] * np.eye(2)
    slope *= weight[:, None]
    curve *= weight[:, None, None]
    gx, gy = (np.bincount(slot, slope[:, p], count) for p in range(2))
    xx, xy, yy = (np.bincount(slot, curve[:, p, q], count) for p, q in ((0, 0), (0, 1), (1, 1)))
    low = (xx + yy) / 2 - np.hypot((xx - yy) / 2, xy)
    high = xx + yy - low
    lift = np.maximum(np.maximum(LEAST_CURVE * np.abs(high), 1e-9) - low, 0.0)
    xx, yy = xx + lift, yy + lift
    step = -np.stack([yy * gx - xy * gy, xx * gy - xy * gx], axis=1) / (xx * yy - xy * xy)[:, None]
    before = np.bincount(slot, value, count)
    start = at[points]
    placed = start.copy()
    pending = np.ones(count, bool)
    for halving in range(HALVINGS):
        at[points] = np.where(pending[:, None], start + step * 0.5 ** halving, placed)
        lower = pending & (np.bincount(slot, distortion(at[cells], gradients, weight, softness)[0], count) < before)
        placed[lower] = at[points[lower]]
        pending &= ~lower
        if not pending.any():
            break
    at[points] = placed
