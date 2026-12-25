#!/usr/bin/env python3
"""Turns the faces of a wall panel that are wound inside out.

A wall panel is built of separate blocks (plinth, courses, stones) and of the open sheets of its front and back. A face wound
the wrong way has its side to the inside of the stone: with back faces culled the panel shows a slit where the camera looks
along it at a slant, though it is shut seen square on. A closed block is inside out when its signed volume is negative; a face
of an open sheet is when it can be seen from outside on its back only (a ray along its own normal, from far away on either
side, is not stopped before it on the back side and is on the front side). Such a triangle swaps two indices and its points
change the sign of their normals; the points, the texture places and the triangle count stay as they are. A point that a
turned and a kept face share takes the turned face's normal. A file is written whole beside the old one and renamed over it,
so a file other folders link to (hard links) keeps its old content there.

  tools/meshy_kit/turn_blocks.py FILE.glb [FILE.glb ...]          list the inside-out blocks and triangles of each
  tools/meshy_kit/turn_blocks.py --write FILE.glb [FILE.glb ...]  turn them in the file itself
"""
import json
import os
import struct
import sys

import numpy as np


def read(path):
    with open(path, 'rb') as file:
        data = bytearray(file.read())
    jl = struct.unpack('<I', data[12:16])[0]
    return data, json.loads(bytes(data[20:20 + jl])), 28 + jl


def view(data, doc, base, index, count, dtype):
    acc = doc['accessors'][index]
    bv = doc['bufferViews'][acc['bufferView']]
    return np.frombuffer(data, dtype, acc['count'] * count, base + bv.get('byteOffset', 0) + acc.get('byteOffset', 0))


def blocks(pos, tri):
    """A block label per triangle: triangles that share a point (by position) are one block."""
    ids = np.unique(pos.round(5), axis=0, return_inverse=True)[1].reshape(-1)
    parent = list(range(ids.max() + 1))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for a, b, c in ids[tri]:
        parent[find(a)] = find(b)
        parent[find(b)] = find(c)
    return np.array([find(ids[t[0]]) for t in tri])


def closed(pos, tri):
    """True when every edge of the triangles has its twin: they are a closed solid."""
    ids = np.unique(pos[tri].reshape(-1, 3).round(5), axis=0, return_inverse=True)[1].reshape(-1, 3)
    edges = np.concatenate([ids[:, [0, 1]], ids[:, [1, 2]], ids[:, [2, 0]]])
    twin = set(map(tuple, edges[:, ::-1]))
    return all((a, b) in twin for a, b in edges)


def seen_from(a, b, c, points, directions):
    """Per point: True when a ray from 10 units away, travelling along its direction, reaches it with no triangle in front."""
    e1, e2 = b - a, c - a
    clear = np.ones(len(points), bool)
    for lo in range(0, len(points), 100):
        d = directions[lo:lo + 100, None, :]
        h = np.cross(d, e2[None])
        det = (e1[None] * h).sum(2)
        flat = np.abs(det) < 1e-12
        det[flat] = 1
        s = points[lo:lo + 100, None, :] - 10 * d - a[None]
        u = (s * h).sum(2) / det
        q = np.cross(s, e1[None])
        v = (q * d).sum(2) / det
        t = (q * e2[None]).sum(2) / det
        hit = ~flat & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 1e-4) & (t < 10 - 1e-4)
        clear[lo:lo + 100] = ~hit.any(1)
    return clear


def sheet_turns(a, b, c, normal, rows):
    """Per row of the open triangles: True when it is seen from outside on its back only (not on its front)."""
    centre = (a + b + c) / 3
    spots = np.concatenate([centre[rows]] + [(centre[rows] + v[rows]) / 2 for v in (a, b, c)])
    along = np.tile(normal[rows], (4, 1))
    front = seen_from(a, b, c, spots, -along).reshape(4, -1).any(0)
    back = seen_from(a, b, c, spots, along).reshape(4, -1).any(0)
    return back & ~front


def turn(path, write):
    data, doc, base = read(path)
    parts = []
    for prim in doc['meshes'][0]['primitives']:
        att = prim['attributes']
        wide = doc['accessors'][prim['indices']]['componentType'] == 5125
        idx = view(data, doc, base, prim['indices'], 1, np.uint32 if wide else np.uint16)
        pos = view(data, doc, base, att['POSITION'], 3, np.float32).reshape(-1, 3)
        parts.append((idx, pos, view(data, doc, base, att['NORMAL'], 3, np.float32).reshape(-1, 3)))
    offsets = np.cumsum([0] + [len(pos) for _, pos, _ in parts])
    pos = np.concatenate([pos for _, pos, _ in parts]).astype(float)
    tri = np.concatenate([idx.reshape(-1, 3).astype(int) + offsets[i] for i, (idx, _, _) in enumerate(parts)])
    label = blocks(pos[tri].reshape(-1, 3), np.arange(len(tri) * 3).reshape(-1, 3))
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    volume = (a * np.cross(b, c)).sum(1) / 6
    inside_out = np.zeros(len(tri), bool)
    for lab in np.unique(label):
        if volume[label == lab].sum() < -1e-9:
            inside_out[label == lab] = True
    shut = {lab: closed(pos, tri[label == lab]) for lab in np.unique(label)}
    whole = np.array([shut[lab] for lab in label])
    normal = np.cross(b - a, c - a)
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-12)[:, None]
    inside_out &= whole
    rows = np.nonzero(~whole)[0]
    inside_out[rows] = sheet_turns(a, b, c, normal, rows)
    turned = int(inside_out.sum())
    if turned and write:
        used = np.unique(tri[inside_out])
        tri[inside_out] = tri[inside_out][:, [0, 2, 1]]
        first = 0
        for i, (idx, _, nrm) in enumerate(parts):
            idx[:] = (tri[first:first + len(idx) // 3] - offsets[i]).reshape(-1).astype(idx.dtype)
            first += len(idx) // 3
            mine = used[(used >= offsets[i]) & (used < offsets[i + 1])] - offsets[i]
            nrm[mine] = -nrm[mine]
        with open(path + '.new', 'wb') as file:
            file.write(data)
        os.replace(path + '.new', path)
    return turned, len(tri), len(np.unique(label[inside_out]))


def main(argv):
    write = '--write' in argv
    for path in [a for a in argv if not a.startswith('--')]:
        found = turn(path, write)
        if found and found[0]:
            print('%s: %d of %d triangles in %d blocks inside out%s' % (path, found[0], found[1], found[2], ', turned' if write else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
