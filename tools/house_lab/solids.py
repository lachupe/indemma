"""Closed solids for worn and broken things: stones chipped by planes, lofts with ragged ends, normals that stay smooth up to a crease."""
from __future__ import annotations

import math
from itertools import pairwise

import numpy as np

from tools.house_lab.ring_parts import unit

CREASE = math.cos(math.radians(52.0))
BOX_SIDES = ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))


def turn(yaw=0.0, pitch=0.0, roll=0.0):
    """The turn by degrees about X (pitch), then Z (roll), then the upright (yaw)."""
    (cy, sy), (cp, sp), (cr, sr) = ((math.cos(math.radians(a)), math.sin(math.radians(a))) for a in (yaw, pitch, roll))
    return np.array(((cy, 0, sy), (0, 1, 0), (-sy, 0, cy))) @ np.array(((cr, -sr, 0), (sr, cr, 0), (0, 0, 1))) @ np.array(((1, 0, 0), (0, cp, -sp), (0, sp, cp)))


def noise(rng, size, waves=5):
    """A smooth field over space with steps of about `size`, between -1 and 1."""
    rows = [(np.array([rng.gauss(0.0, 1.0) for _ in range(3)]) * math.tau / size / 1.7, rng.uniform(0.0, math.tau)) for _ in range(waves)]
    return lambda p: sum(math.sin(float(way @ np.asarray(p, float)) + start) for way, start in rows) / waves ** 0.5 / 1.5


def box_of(long, high, deep):
    """The sides of a box that stands on y 0 about the middle of its floor."""
    x, z = long / 2, deep / 2
    c = [np.array(p, float) for p in ((-x, 0, z), (x, 0, z), (x, 0, -z), (-x, 0, -z), (-x, high, z), (x, high, z), (x, high, -z), (-x, high, -z))]
    return [[c[i] for i in side] for side in BOX_SIDES]


def prism(outline, low, high):
    """The convex `outline` [(x, z)] drawn up from `low` to `high`."""
    ring = [np.array((x, 0.0, z)) for x, z in outline]
    area = sum(a[0] * b[2] - b[0] * a[2] for a, b in pairwise([*ring, ring[0]]))
    ring = ring if area < 0 else ring[::-1]
    under, over = np.array((0.0, low, 0.0)), np.array((0.0, high, 0.0))
    sides = [[a + under, b + under, b + over, a + over] for a, b in pairwise([*ring, ring[0]])]
    return [[p + under for p in ring[::-1]], [p + over for p in ring], *sides]


def normal_of(side):
    return unit(sum((np.cross(a - side[0], b - side[0]) for a, b in pairwise(side[1:])), np.zeros(3)))


def cut(sides, way, reach):
    """The convex solid left on the near side of the plane `way` . p = `reach`."""
    way, left, edge = unit(way), [], []
    for side in sides:
        over = [float(way @ p) - reach for p in side]
        kept = []
        for i, p in enumerate(side):
            k = (i + 1) % len(side)
            if over[i] <= 1e-7:
                kept.append(p)
            if (over[i] > 1e-7) != (over[k] > 1e-7):
                first, second = (i, k) if tuple(side[i]) < tuple(side[k]) else (k, i)
                at = np.round(side[first] + (side[second] - side[first]) * over[first] / (over[first] - over[second]), 6)
                kept.append(at)
                edge.append(at)
        if len({tuple(np.round(p, 5)) for p in kept}) > 2:
            left.append(kept)
    spots = list({tuple(np.round(p, 5)): p for p in edge}.values())
    if len(spots) > 2:
        middle = sum(spots) / len(spots)
        first = unit(np.cross(way, (0.31, 0.83, 0.47)))
        second = np.cross(way, first)
        left.append(sorted(spots, key=lambda p: math.atan2(float((p - middle) @ second), float((p - middle) @ first))))
    return left


def chipped(rng, sides, worn=0.025, chips=2, deep=0.08, edges=None):
    """A stone: the convex `sides` with their edges worn off (only those between sides that `edges(normal, normal)` takes) and `chips` corners struck off."""
    faces = [(normal_of(side), side) for side in sides]
    corners = {tuple(np.round(p, 5)): p for side in sides for p in side}
    held = {spot: [n for n, side in faces if any(tuple(np.round(p, 5)) == spot for p in side)] for spot in corners}
    planes = []
    for i, (n, side) in enumerate(faces):
        for m, other in faces[i + 1:]:
            shared = {tuple(np.round(p, 5)) for p in side} & {tuple(np.round(p, 5)) for p in other}
            if len(shared) == 2 and n @ m < 0.8 and (edges is None or edges(n, m)):
                wide = worn * rng.uniform(0.6, 1.5)
                lean = rng.uniform(0.75, 1.3)
                way = unit(n + m * lean)
                planes.append((way, max(float(way @ corners[spot]) for spot in shared) - wide * 0.7))
    for spot in rng.sample(sorted(corners), min(chips, len(corners))):
        way = unit(sum(held[spot]) + np.array([rng.uniform(-0.7, 0.7) for _ in range(3)]))
        planes.append((way, float(way @ corners[spot]) - deep * rng.uniform(0.5, 1.4)))
    for way, reach in planes:
        sides = cut(sides, way, reach)
    return sides


def moved(sides, by, at):
    return [[by @ p + np.asarray(at, float) for p in side] for side in sides]


def faces_of(sides):
    return [(side[0], a, b) for side in sides for a, b in pairwise(side[1:])]


def loft(rings, open_ring=False, hollow=(0.0, 0.0)):
    """A closed solid through `rings`, each the same number of points; its ends drawn in by `hollow` along the way through."""
    rings = [[np.asarray(p, float) for p in ring] for ring in rings]
    count, out = len(rings[0]), []
    for low, high in pairwise(rings):
        for k in range(count):
            j = (k + 1) % count
            flat = np.linalg.norm(low[k] - high[j]) <= np.linalg.norm(low[j] - high[k])
            out += [(low[k], low[j], high[j]), (low[k], high[j], high[k])] if flat else [(low[k], low[j], high[k]), (low[j], high[j], high[k])]
    if open_ring:
        for k in range(count):
            j = (k + 1) % count
            out += [(rings[-1][k], rings[-1][j], rings[0][j]), (rings[-1][k], rings[0][j], rings[0][k])]
    else:
        first, last = sum(rings[0]) / count, sum(rings[-1]) / count
        ahead = unit(sum(rings[1]) / count - first), unit(last - sum(rings[-2]) / count)
        first, last = first + ahead[0] * hollow[0], last - ahead[1] * hollow[1]
        for k in range(count):
            j = (k + 1) % count
            out += [(first, rings[0][j], rings[0][k]), (last, rings[-1][k], rings[-1][j])]
    volume = sum(float(np.cross(a, b) @ c) for a, b, c in out)
    return out if volume > 0 else [(a, c, b) for a, b, c in out]


def set_in(part, faces, tone, slot, seed, soil=0.0, crease=CREASE, warp=None):
    """The closed `faces` laid into `part`, their normals shared over every edge flatter than `crease`; `tone` and `soil` may be fields over (point, normal)."""
    solid = [tuple(np.round(np.asarray(p, float), 5) for p in face) for face in faces]
    solid = [face for face in solid if len({tuple(p) for p in face}) == 3]
    if warp is not None:
        solid = [tuple(np.round(p + warp(p), 5) for p in face) for face in solid]
    areas = [np.cross(b - a, c - a) for a, b, c in solid]
    ways = [unit(area) for area in areas]
    meet = {}
    for i, face in enumerate(solid):
        for p in face:
            meet.setdefault(tuple(p), []).append(i)
    for i, face in enumerate(solid):
        ids = []
        for p in face:
            way = unit(sum((areas[k] for k in meet[tuple(p)] if ways[k] @ ways[i] > crease), np.zeros(3)) + areas[i] * 1e-6)
            said = tone(p, way) if callable(tone) else tone
            dirt = soil(p, way) if callable(soil) else soil
            ids.append(part.vertex(p, way, said, slot, seed, dirt))
        part.faces.append(tuple(ids))
    return solid
