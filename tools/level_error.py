"""How far a coarser level of a mesh lies from a finer one, in metres."""

from __future__ import annotations

import math

import numpy as np

SPOT = 0.05
CELL = 1.0
WITHIN = 0.95
STEPS = np.array((0.7548776662466927, 0.5698402909980532))


def places(corners):
    """Points spread over triangles (n, 3, 3) by a fixed sequence, each with its triangle."""
    return spread(corners)[:2]


def spots(corners):
    """Points spread over triangles (n, 3, 3) by a fixed sequence, each with the area it stands for."""
    points, owner, shares = spread(corners)
    return points, shares[owner]


def farthest(fine, coarse):
    """The distance that no corner and no spot of the fine triangles exceeds from the coarse ones."""
    return float(distances(np.concatenate((fine.reshape(-1, 3), places(fine)[0])), coarse).max())


def spread(corners):
    area = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1) / 2
    count = np.maximum(1, np.ceil(area / SPOT)).astype(int)
    owner = np.repeat(np.arange(len(corners)), count)
    u, v = ((np.arange(len(owner))[:, None] + 1) * STEPS % 1.0).T
    over = u + v > 1.0
    u, v = np.where(over, 1.0 - u, u)[:, None], np.where(over, 1.0 - v, v)[:, None]
    a, b, c = corners[owner].transpose(1, 0, 2)
    return a + (b - a) * u + (c - a) * v, owner, area / count


def squared(way):
    return np.einsum("...i,...i->...", way, way)


def to_triangles(points, corners):
    """The distance from each point to the nearest of the triangles."""
    a, b, c = corners.transpose(1, 0, 2)
    flat = np.cross(b - a, c - a)
    size = np.maximum(squared(flat), 1e-18)
    best, inside = np.full((len(points), len(corners)), math.inf), np.ones((len(points), len(corners)), bool)
    for start, end in ((a, b), (b, c), (c, a)):
        along, way = end - start, points[:, None] - start
        share = np.clip(np.einsum("pti,ti->pt", way, along) / np.maximum(squared(along), 1e-18), 0.0, 1.0)
        best = np.minimum(best, squared(way - share[..., None] * along))
        inside &= np.einsum("pti,ti->pt", way, np.cross(flat, along)) >= 0.0
    over = np.einsum("pti,ti->pt", points[:, None] - a, flat) ** 2 / size
    return np.sqrt(np.where(inside, np.minimum(best, over), best).min(axis=1))


def distances(points, corners):
    """`to_triangles`, cell by cell, over those triangles alone that can be the nearest to a cell's points."""
    low, high = corners.min(axis=1), corners.max(axis=1)
    cells, owner = np.unique(np.floor(points / CELL).astype(int), axis=0, return_inverse=True)
    order, found = np.argsort(owner.reshape(-1), kind="stable"), np.empty(len(points))
    for held in np.split(order, np.flatnonzero(np.diff(owner.reshape(-1)[order])) + 1):
        first, last = points[held].min(axis=0), points[held].max(axis=0)
        middle, reach = (first + last) / 2, np.linalg.norm(last - first) / 2
        most = np.sqrt(squared(corners[:, 0] - middle).min()) + reach
        gap = np.maximum(0.0, np.maximum(low - last, first - high))
        found[held] = to_triangles(points[held], corners[squared(gap) <= most ** 2 + 1e-9])
    return found


def corners_of(surfaces):
    return np.concatenate([np.empty((0, 3, 3)), *(each["vertices"][each["triangles"]] for each in surfaces)]).astype(float)


def of_part(fine, coarse, fine_whole, coarse_whole):
    """The error of a coarser level of a part: that of its worst surface, since all its surfaces change level together."""
    wholes = corners_of(fine_whole), corners_of(coarse_whole)
    names = sorted({each["surface"] for each in [*fine, *coarse]})
    return max(between(*(corners_of([each for each in level if each["surface"] == name]) for level in (fine, coarse)), *wholes) for name in names)


def between(fine, coarse, fine_whole, coarse_whole):
    """The distance that `WITHIN` of the surface stays within, the larger of both ways: what the coarse level leaves out, and what it adds."""
    found = 0.0
    for own, other in ((fine, coarse_whole), (coarse, fine_whole)):
        if len(own):
            points, area = spots(own)
            far = distances(points, other)
            order = np.argsort(far, kind="stable")
            found = max(found, float(far[order][np.searchsorted(np.cumsum(area[order]), WITHIN * area.sum())]))
    return found
