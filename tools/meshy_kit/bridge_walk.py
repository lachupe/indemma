#!/usr/bin/env python3
"""The roadway of a bridge model (FEAT.672): the walkable width between its parapets and the height of its roadway along
its length, measured from the model's own upward faces and recorded as the piece's `walk` in data/props/imported_pieces.json.

BridgeModel stands the room's people on that width and the model's roadway at the walk; a model named by
data/props/bridges.json `model` without a `walk` is not stood as a deck (BridgeModel.stands()).

  tools/meshy_kit/bridge_walk.py            measure every piece data/props/bridges.json names and record it
  tools/meshy_kit/bridge_walk.py --check    print the measures, write nothing

install.py records it for a piece bridges.json names when it registers it; run this after naming a new model there.

The record, in the model's installed frame and units, its long side `along`:
  width    the roadway's width across, between whatever rises over it (a parapet, a banister, a root plate) or falls
           away from it (the trunk's round sides, the edge of the slabs), the median of the stations
  across   the roadway's middle across, from the middle of the model's box (+ toward the box's larger x or z across)
  top      the roadway's height at the middle station over the bottom of the box
  level    where along the roadway stands within LEVEL of `top`, from and to, from the middle of the box: the part of an
           arch the people stand on at the walk's one height
  under    how far the model hangs under its roadway at the middle: `top` less the lowest point of any triangle whose box comes
           within FIGURE_HALF of the roadway's middle, from the middle of the box (a person on the room below stands there)
  profile  the roadway's height over the bottom of the box at STATIONS stations evenly from end to end (an arch's curve)
  outer    the model's width across its outer faces at the roadway's height (the mesh cut across at each station from
           OUTER_BELOW under the roadway to OUTER_ABOVE over it, the median of the stations), never less than `width`;
           centred on `across` like the roadway: whatever stands beside the deck stands outside half of it
"""
import argparse, json, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake.land.settle import FIGURE_HALF  # noqa: E402
from bake.shared.paths import ROOT  # noqa: E402
from split import read_glb  # noqa: E402

PIECES_FILE = os.path.join(ROOT, 'data/props/imported_pieces.json')
BRIDGES_FILE = os.path.join(ROOT, 'data/props/bridges.json')
STATIONS = 9
END_SHARE = 0.06
ACROSS_STEP = 0.04
UP_FACING = 0.8
STEP_UP = 0.2
STEP_DOWN = 0.3
GAP = 0.25
MIDDLE_SEARCH = 0.25
LEVEL = 0.3
OUTER_BELOW = 0.1
OUTER_ABOVE = 0.2


def triangles_of(path):
    j, _, acc = read_glb(path)
    points, faces, base = [], [], 0
    for mesh in j['meshes']:
        for prim in mesh['primitives']:
            p = acc(prim['attributes']['POSITION']).astype(float)
            i = acc(prim['indices']).astype(np.int64).reshape(-1, 3) if 'indices' in prim else np.arange(len(p)).reshape(-1, 3)
            points.append(p)
            faces.append(i + base)
            base += len(p)
    return np.concatenate(points), np.concatenate(faces)


def heights(P, F, xs, zs):
    A, B, C = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    n = np.cross(B - A, C - A)
    length = np.linalg.norm(n, axis=1)
    up = (length > 1e-12) & (n[:, 1] > UP_FACING * np.maximum(length, 1e-12))
    A, B, C = A[up], B[up], C[up]
    out = np.full((len(xs), len(zs)), np.nan)
    gx, gz = np.meshgrid(xs, zs, indexing='ij')
    qx, qz = gx.ravel(), gz.ravel()
    best = np.full(qx.shape, -np.inf)
    lo = np.minimum(np.minimum(A, B), C)
    hi = np.maximum(np.maximum(A, B), C)
    for t in range(len(A)):
        inside = (qx >= lo[t, 0]) & (qx <= hi[t, 0]) & (qz >= lo[t, 2]) & (qz <= hi[t, 2])
        if not inside.any():
            continue
        k = np.nonzero(inside)[0]
        a, b, c = A[t], B[t], C[t]
        d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
        if abs(d) < 1e-12:
            continue
        w1 = ((b[2] - c[2]) * (qx[k] - c[0]) + (c[0] - b[0]) * (qz[k] - c[2])) / d
        w2 = ((c[2] - a[2]) * (qx[k] - c[0]) + (a[0] - c[0]) * (qz[k] - c[2])) / d
        w3 = 1.0 - w1 - w2
        hit = (w1 >= -1e-6) & (w2 >= -1e-6) & (w3 >= -1e-6)
        y = w1 * a[1] + w2 * b[1] + w3 * c[1]
        k, y = k[hit], y[hit]
        best[k] = np.maximum(best[k], y)
    best[best == -np.inf] = np.nan
    out[:] = best.reshape(out.shape)
    return out


def run_around(row, cs, start):
    ends = []
    for way in (-1, 1):
        last, edge, missing, k = row[start], start, 0.0, start
        while 0 <= k + way < len(row):
            k += way
            y = row[k]
            if np.isnan(y) or y > last + STEP_UP or y < last - STEP_DOWN:
                missing += ACROSS_STEP
                if missing > GAP:
                    break
                continue
            missing, last, edge = 0.0, y, k
        ends.append(cs[edge])
    return ends[0], ends[1]


def outer_width(P, F, along, across, stations, profile):
    corners = P[F]
    offsets = corners[:, :, along]
    found = []
    for station, height in zip(stations, profile, strict=True):
        d = offsets - station
        reached = []
        for t in np.nonzero((d.min(1) <= 0) & (d.max(1) >= 0))[0]:
            cut = []
            for i, j in ((0, 1), (1, 2), (2, 0)):
                a, b = d[t, i], d[t, j]
                if a != b and min(a, b) <= 0 <= max(a, b):
                    cut.append(corners[t, i] + (corners[t, j] - corners[t, i]) * (a / (a - b)))
            if len(cut) >= 2:
                reached += _band(cut[0], cut[-1], across, height - OUTER_BELOW, height + OUTER_ABOVE)
        if reached:
            found.append((min(reached), max(reached)))
    if not found:
        return 0.0
    low, high = np.median(np.array(found), axis=0)
    return float(high - low)


def _band(start, end, across, low, high):
    y0, y1 = start[1], end[1]
    if y0 == y1:
        return [start[across], end[across]] if low <= y0 <= high else []
    first, last = sorted(((low - y0) / (y1 - y0), (high - y0) / (y1 - y0)))
    first, last = max(first, 0.0), min(last, 1.0)
    if first > last:
        return []
    return [start[across] + (end[across] - start[across]) * first, start[across] + (end[across] - start[across]) * last]


def measure(path):
    return measure_mesh(*triangles_of(path))


def _within(P, F, middle, along, across, offset):
    corners = P[F]
    gap = []
    for axis, centre in ((along, middle[along]), (across, middle[across] + offset)):
        low, high = corners[:, :, axis].min(1), corners[:, :, axis].max(1)
        gap.append(np.maximum(np.maximum(low - centre, centre - high), 0.0))
    return (gap[0] < FIGURE_HALF) & (gap[1] < FIGURE_HALF)


def measure_mesh(P, F):
    lo, hi = P.min(0), P.max(0)
    along = 2 if hi[2] - lo[2] > hi[0] - lo[0] else 0
    across = 2 - along
    long = hi[along] - lo[along]
    middle = (lo + hi) / 2
    stations = np.linspace(lo[along] + long * END_SHARE, hi[along] - long * END_SHARE, STATIONS)
    cs = np.arange(lo[across], hi[across] + ACROSS_STEP / 2, ACROSS_STEP)
    grid = heights(P, F, stations, cs) if along == 0 else heights(P, F, cs, stations).T
    widths, mids, tops = [], [], []
    for row in grid:
        near = np.nonzero((np.abs(cs - middle[across]) <= (hi[across] - lo[across]) * MIDDLE_SEARCH) & ~np.isnan(row))[0]
        if len(near) == 0:
            tops.append(np.nan)
            continue
        start = near[np.argmin(np.abs(cs[near] - middle[across]))]
        low, high = run_around(row, cs, start)
        widths.append(high - low + ACROSS_STEP)
        mids.append((low + high) / 2 - middle[across])
        span = (cs >= low) & (cs <= high) & ~np.isnan(row)
        tops.append(float(np.median(row[span])))
    if not widths:
        raise ValueError('no roadway found near the middle')
    profile = np.array(tops)
    known = ~np.isnan(profile)
    profile = np.interp(np.arange(STATIONS), np.nonzero(known)[0], profile[known])
    first = last = STATIONS // 2
    while first > 0 and abs(profile[first - 1] - profile[STATIONS // 2]) <= LEVEL:
        first -= 1
    while last < STATIONS - 1 and abs(profile[last + 1] - profile[STATIONS // 2]) <= LEVEL:
        last += 1
    half = (stations[1] - stations[0]) / 2
    level = [max(stations[first] - half, lo[along]) - middle[along], min(stations[last] + half, hi[along]) - middle[along]]
    near = np.nonzero(_within(P, F, middle, along, across, float(np.median(mids))))[0]
    low = float(P[F[near]][:, :, 1].min()) if len(near) else float(lo[1])
    return {'width': round(float(np.median(widths)), 3), 'across': round(float(np.median(mids)), 3),
            'top': round(float(profile[STATIONS // 2] - lo[1]), 3),
            'under': round(float(profile[STATIONS // 2] - low), 3),
            'level': [round(float(x), 3) for x in level],
            'outer': round(max(outer_width(P, F, along, across, stations, profile), float(np.median(widths))), 3),
            'profile': [round(float(y - lo[1]), 3) for y in profile]}


def bridge_pieces():
    found = set()

    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if k == 'model' and isinstance(v, str):
                    found.add(v)
                walk(v)
        elif isinstance(o, list):
            for x in o:
                walk(x)
    walk(json.load(open(BRIDGES_FILE, encoding='utf-8')))
    return found


def record(entry):
    entry['walk'] = measure(os.path.join(ROOT, entry['path'].removeprefix('res://')))
    return entry['walk']


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--check', action='store_true', help='print the measures, write nothing')
    args = parser.parse_args()
    reg = json.load(open(PIECES_FILE, encoding='utf-8'))
    missing = []
    for piece in sorted(bridge_pieces()):
        entry = reg['pieces'].get(piece)
        if entry is None:
            missing.append(piece)
            continue
        walk = record(entry)
        print(f"{piece}: width {walk['width']} of {entry['depth']}, across {walk['across']}, top {walk['top']} of {entry['height']}, "
              f"profile {walk['profile']}")
    if missing:
        print('not installed: ' + ', '.join(missing), file=sys.stderr)
    if not args.check:
        write(reg)


def write(reg):
    text = json.dumps(reg, indent='\t', ensure_ascii=False) + '\n'
    for entry in reg['pieces'].values():
        if 'walk' in entry:
            spread = json.dumps({'walk': entry['walk']}, indent='\t', ensure_ascii=False)[3:-2].replace('\n', '\n\t\t')
            text = text.replace(spread, '"walk": ' + json.dumps(entry['walk'], ensure_ascii=False), 1)
    with open(PIECES_FILE, 'w', encoding='utf-8') as o:
        o.write(text)


if __name__ == '__main__':
    main()
