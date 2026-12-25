#!/usr/bin/env python3
"""Closes the holes Meshy leaves in a roof, with the piece's own triangles.

A hole shows where the first face a line of sight from above meets is the back of one. Most are tiles that are there but
look inwards: a face seen from above mostly from behind, and hardly hidden, is turned round. Where a tile is truly
missing, its like is taken from another side: a roof turned about its middle, or mirrored, lies on itself. The fewest
that close what is seen are laid in, each sunk a little under the tiles round it; none that would hide what stands there
(a flowering vine on the eave).
A catalogue asks for it with `"gaps": true` (tools/meshy_kit/install.py); tests/test_roof_pieces.py holds the installed
pieces to it.

  tools/meshy_kit/close_gaps.py IN.glb OUT.glb
"""
import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from split import read_glb, write_glb  # noqa: E402

VIEWS = [(yaw, pitch) for pitch in (35, 60) for yaw in range(0, 360, 45)] + [(0, 90)]
PIXELS = 500
SUNK = 0.002      # of the piece's longest side
ALIKE = 0.03      # how far a turned piece may lie from itself, of its longest side; what is seen nearer behind is no hole (a leaf)
MATCH = 0.9       # how much of it must lie that near for its triangles to be taken
BARE = 0.2        # how much of a face must be seen from behind for it to be one of the outside (a floor glimpsed through a hole is not)
SLIVER = 0.02     # the same once the holes are closed, when nothing inside is glimpsed any more
PROUD = 0.005     # what a taken triangle stands in front of by more than this it hides: one that hides more than it closes is left
LEAST = 3         # pixels a triangle must close to be worth taking
MIRRORS = [(1, 1), (-1, 1), (1, -1), (-1, -1)]   # as it is, mirrored in x, in z, turned half round


def view_of(yaw, pitch):
    y, p = np.radians(yaw), np.radians(pitch)
    return np.array([[1, 0, 0], [0, np.cos(p), -np.sin(p)], [0, np.sin(p), np.cos(p)]]) @ \
        np.array([[np.cos(y), 0, -np.sin(y)], [0, 1, 0], [np.sin(y), 0, np.cos(y)]])


def first_hits(points, faces, view, pixels=PIXELS, fronts_only=False, centre=None):
    """(the first face under each pixel or -1, its depth, which faces show their front) seen along `view`; the picture is laid
    about `centre`, the points of another copy of the piece, or its own."""
    frame = points if centre is None else centre
    scale = pixels_a_unit(frame, pixels)
    q = (points - frame.mean(0)) @ view.T * scale + [pixels / 2, pixels / 2, 0]
    corner = q[faces]
    a, b, c = corner[:, 0], corner[:, 1], corner[:, 2]
    twice = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    low = np.clip(np.ceil(corner[:, :, :2].min(1) - 0.5).astype(int), 0, pixels)
    high = np.clip(np.ceil(corner[:, :, :2].max(1) - 0.5).astype(int), 0, pixels)
    found, depth = np.full((pixels, pixels), -1), np.full((pixels, pixels), -np.inf)
    drawn = (np.abs(twice) > 1e-9) & (high > low).all(1) & ((twice > 0) | (not fronts_only))
    for t in np.where(drawn)[0]:
        xs, ys = np.arange(low[t, 0], high[t, 0]) + 0.5, np.arange(low[t, 1], high[t, 1])[:, None] + 0.5
        u = ((b[t, 0] - xs) * (c[t, 1] - ys) - (b[t, 1] - ys) * (c[t, 0] - xs)) / twice[t]
        v = ((c[t, 0] - xs) * (a[t, 1] - ys) - (c[t, 1] - ys) * (a[t, 0] - xs)) / twice[t]
        z = u * a[t, 2] + v * b[t, 2] + (1 - u - v) * c[t, 2]
        window = (slice(low[t, 1], high[t, 1]), slice(low[t, 0], high[t, 0]))
        nearer = (u >= 0) & (v >= 0) & (u + v <= 1) & (z > depth[window])
        depth[window][nearer] = z[nearer]
        found[window][nearer] = t
    return found, depth, twice > 0


def hole_share(points, faces, pixels=PIXELS, views=VIEWS):
    """The largest share of the piece, over the views, that is seen from behind."""
    worst = 0.0
    for at in views:
        found, _, fronts = first_hits(points, faces, view_of(*at), pixels)
        seen = found >= 0
        worst = max(worst, float((seen & ~fronts[found]).sum() / seen.sum()))
    return worst


def face_out(points, faces, bare=BARE, views=VIEWS):
    """The faces with those of the outside that look inwards turned round, and how many."""
    behind, before, whole = (np.zeros(len(faces)) for _ in range(3))
    for at in views:
        view = view_of(*at)
        found, _, fronts = first_hits(points, faces, view)
        seen = np.bincount(found[found >= 0], minlength=len(faces))
        corner = points[faces] * pixels_a_unit(points)
        size = np.abs(np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0]) @ view[2]) / 2
        behind += seen * ~fronts; before += seen * fronts; whole += size * ~fronts
    inward = (behind > before) & (behind > bare * whole)
    return np.where(inward[:, None], faces[:, ::-1], faces), int(inward.sum())


def turned(points, faces, quarter, mirror):
    """The piece laid on itself: a quarter turn or none, then mirrored; its faces keep looking out."""
    foot = np.array([(points[:, 0].min() + points[:, 0].max()) / 2, 0, (points[:, 2].min() + points[:, 2].max()) / 2])
    moved = points - foot
    if quarter:
        moved = moved[:, [2, 1, 0]] * [1, 1, -1]
    moved = moved * [mirror[0], 1, mirror[1]] + foot
    return moved, faces if mirror[0] * mirror[1] > 0 else faces[:, ::-1]


def pixels_a_unit(points, pixels=PIXELS):
    return pixels / (2.0 * np.linalg.norm(points - points.mean(0), axis=1).max())


def alike(points, faces):
    """The piece laid on itself every way in which it matches itself, seen from above."""
    found, depth, _ = first_hits(points, faces, view_of(0, 90))
    near = ALIKE * np.ptp(points, axis=0).max() * pixels_a_unit(points)
    copies = []
    for quarter in (False, True):
        for mirror in MIRRORS:
            if not quarter and mirror == (1, 1): continue
            moved, winding = turned(points, faces, quarter, mirror)
            other, deep, _ = first_hits(moved, winding, view_of(0, 90), centre=points)
            both, either = (found >= 0) & (other >= 0), (found >= 0) | (other >= 0)
            if (np.abs(depth[both] - deep[both]) < near).sum() >= MATCH * either.sum(): copies.append((moved, winding))
    return copies


def close(points, normals, uvs, faces, views=VIEWS):
    """The arrays with the missing triangles added at their end, and how many."""
    points = points.astype(float)
    holes = []
    for at in views:
        found, depth, fronts = first_hits(points, faces, view_of(*at))
        holes.append(((found >= 0) & ~fronts[found], depth))
    closes, hides = {}, {}
    copies = alike(points, faces)
    deep = ALIKE * np.ptp(points, axis=0).max() * pixels_a_unit(points)
    proud = deep * PROUD / ALIKE
    offsets = np.cumsum([0] + [int(hole.sum()) for hole, _ in holes])
    for n, at in enumerate(views):
        hole, depth = holes[n]
        if not hole.any(): continue
        for k, (moved, winding) in enumerate(copies):
            found, near, _ = first_hits(moved, winding, view_of(*at), fronts_only=True, centre=points)
            for t, much in zip(*np.unique(found[~hole & (depth > -np.inf) & (near > depth + proud)], return_counts=True), strict=True):
                hides[(k, int(t))] = hides.get((k, int(t)), 0) + int(much)
            hit = np.where(near[hole] > depth[hole] + deep, found[hole], -1)
            for t in np.unique(hit[hit >= 0]):
                closes.setdefault((k, int(t)), set()).update((np.where(hit == t)[0] + offsets[n]).tolist())
    closes = {key: shut for key, shut in closes.items() if len(shut) > hides.get(key, 0)}
    taken, sunk = [], SUNK * np.ptp(points, axis=0).max()
    new_points, new_normals, new_uvs = [points], [normals], [uvs]
    while closes:
        best = max(closes, key=lambda key: (len(closes[key]), key))
        done = closes.pop(best)
        if len(done) < LEAST: break
        for key in list(closes):
            closes[key] -= done
            if len(closes[key]) < LEAST: del closes[key]
        moved, winding = copies[best[0]]
        corner = moved[winding[best[1]]]
        out = np.cross(corner[1] - corner[0], corner[2] - corner[0])
        out /= max(np.linalg.norm(out), 1e-12)
        first = sum(len(p) for p in new_points)
        new_points.append(corner - out * sunk); new_normals.append(np.tile(out, (3, 1))); new_uvs.append(uvs[winding[best[1]]])
        taken.append([first, first + 1, first + 2])
    if not taken: return points, normals, uvs, faces, 0
    return np.vstack(new_points), np.vstack(new_normals), np.vstack(new_uvs), np.vstack([faces, taken]), len(taken)


def arrays(path):
    """(points, normals, uvs, faces) of a one-mesh GLB, with its document and views."""
    doc, view, accessor = read_glb(path)
    if len(doc['meshes']) != 1 or len(doc['meshes'][0]['primitives']) != 1: sys.exit(f'{path}: not one mesh of one material')
    part = doc['meshes'][0]['primitives'][0]; has = part['attributes']
    return (accessor(has['POSITION']).astype(float), accessor(has['NORMAL']).astype(float), accessor(has['TEXCOORD_0']).astype(float),
            accessor(part['indices']).astype(int).reshape(-1, 3), doc, view)


def close_file(source, output):
    points, normals, uvs, faces, doc, view = arrays(source)
    before = hole_share(points, faces)
    out, reversed_faces = face_out(points, faces)
    points, normals, uvs, closed, added = close(points, normals, uvs, out)
    closed, late = face_out(points, closed, SLIVER)
    images = [view(image['bufferView']) for image in doc['images']]
    write_glb(output, closed.ravel(), points, normals, uvs, images, doc['materials'][0])
    report = {'faces': len(faces), 'turned round': reversed_faces + late, 'added': added, 'open before': round(before, 5), 'open after': round(hole_share(points, closed), 5)}
    print('GAPS ' + json.dumps(report))
    return report


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('source'); ap.add_argument('output')
    a = ap.parse_args()
    if os.path.realpath(a.source) == os.path.realpath(a.output): sys.exit('the output would replace the source')
    close_file(a.source, a.output)
