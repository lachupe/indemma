#!/usr/bin/env python3
"""Turns the faces of a wall panel that are wound inside out.

A wall panel is built of separate blocks (plinth, courses, stones) and of the open sheets of its front and back. A face wound
the wrong way has its side to the inside of the stone: with back faces culled the panel shows a slit where the camera looks
along it at a slant, though it is shut seen square on. A closed block is inside out when its signed volume is negative; a face
of an open sheet, facing along the thin axis, is when it looks to the panel's middle. Such a triangle swaps two indices and its
vertices change the sign of their normals; the points, the texture places and the triangle count stay as they are.

  tools/meshy_kit/turn_blocks.py FILE.glb [FILE.glb ...]          list the inside-out blocks and triangles of each
  tools/meshy_kit/turn_blocks.py --write FILE.glb [FILE.glb ...]  turn them in the file itself
"""
import json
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


def turn(path, write):
    data, doc, base = read(path)
    prims = doc['meshes'][0]['primitives']
    if len(prims) != 1:
        return None
    att = prims[0]['attributes']
    idx = view(data, doc, base, prims[0]['indices'], 1, np.uint16 if doc['accessors'][prims[0]['indices']]['componentType'] == 5123 else np.uint32)
    pos = view(data, doc, base, att['POSITION'], 3, np.float32).reshape(-1, 3).astype(float)
    nrm = view(data, doc, base, att['NORMAL'], 3, np.float32).reshape(-1, 3)
    tri = idx.reshape(-1, 3).astype(int)
    label = blocks(pos[tri].reshape(-1, 3), np.arange(len(tri) * 3).reshape(-1, 3))
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    volume = (a * np.cross(b, c)).sum(1) / 6
    inside_out = np.zeros(len(tri), bool)
    for lab in np.unique(label):
        if volume[label == lab].sum() < -1e-9:
            inside_out[label == lab] = True
    shut = {lab: closed(pos, tri[label == lab]) for lab in np.unique(label)}
    whole = np.array([shut[lab] for lab in label])
    thin = 0 if np.ptp(pos[:, 0]) < np.ptp(pos[:, 2]) else 2
    normal = np.cross(b - a, c - a)
    normal /= np.maximum(np.linalg.norm(normal, axis=1), 1e-12)[:, None]
    middle = (pos[:, thin].min() + pos[:, thin].max()) / 2
    inside_out &= whole
    inside_out |= ~whole & (np.abs(normal[:, thin]) > 0.9) & (normal[:, thin] * ((a + b + c)[:, thin] / 3 - middle) < 0)
    turned = int(inside_out.sum())
    if turned and write:
        used = np.unique(tri[inside_out])
        if np.isin(used, np.unique(tri[~inside_out])).any():
            print(path + ': a turned face shares a point with a face kept, left as it is')
            return None
        tri[inside_out] = tri[inside_out][:, [0, 2, 1]]
        idx[:] = tri.reshape(-1).astype(idx.dtype)
        nrm[used] = -nrm[used]
        with open(path, 'wb') as file:
            file.write(data)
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
