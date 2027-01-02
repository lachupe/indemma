#!/usr/bin/env python3
"""FIX.2451: faces of one door leaf that lie over each other in one plane, counted in every model with leaf nodes.

    python3 tools/leaf_planes.py [GLB ...] [--check]

A pair counts where two triangles of one leaf node lie in the same plane and share area there: the renderer has no
front one to choose, so they flicker. `caps` are pairs on the leaf's two broad sides, `rims` pairs across its
thickness. `--check` exits 1 where any pair is left."""
from __future__ import annotations

import argparse
import glob
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)

from tools import doorway_openings, gem_spec  # noqa: E402

PATTERNS = ("assets/props/*/*.glb", "assets/town/*/*.glb", "assets/nature/*/*.glb")
PLANE = 1e-4
AREA = 1e-6


def clipped(subject, clip):
    turn = np.sign(cross2(clip[1] - clip[0], clip[2] - clip[0]))
    out = list(subject)
    for i in range(3):
        a, b = clip[i], clip[(i + 1) % 3]
        side = [turn * cross2(b - a, p - a) for p in out]
        kept = []
        for j, p in enumerate(out):
            q, sp, sq = out[(j + 1) % len(out)], side[j], side[(j + 1) % len(out)]
            if sp >= 0:
                kept.append(p)
            if (sp >= 0) != (sq >= 0):
                kept.append(p + (q - p) * (sp / (sp - sq)))
        out = kept
        if len(out) < 3:
            return []
    return out


def cross2(a, b):
    return a[0] * b[1] - a[1] * b[0]


def area2(points):
    return abs(sum(cross2(points[i], points[(i + 1) % len(points)]) for i in range(len(points)))) / 2


def overlaps(tris):
    """(caps, rims, area): the pairs of `tris` (n x 3 x 3) that share area in one plane, and that area over the leaf's face."""
    if not len(tris):
        return 0, 0, 0.0
    spread = tris.reshape(-1, 3).max(0) - tris.reshape(-1, 3).min(0)
    diag, thin = float(np.linalg.norm(spread)), int(np.argmin(spread))
    normals = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    length = np.linalg.norm(normals, axis=1)
    real = length > AREA * diag * diag
    normals[real] /= length[real, None]
    lo, hi = tris.min(1), tris.max(1)
    order = np.argsort(lo[:, 0])
    order = order[real[order]]
    caps = rims = 0
    shared = 0.0
    for k, i in enumerate(order):
        rest = order[k + 1:]
        rest = rest[lo[rest, 0] <= hi[i, 0] + PLANE * diag]
        near = np.all((lo[rest] <= hi[i] + PLANE * diag) & (hi[rest] >= lo[i] - PLANE * diag), axis=1)
        rest = rest[near]
        rest = rest[np.abs(normals[rest] @ normals[i]) > 0.9999]
        if not len(rest):
            continue
        rest = rest[np.abs((tris[rest] - tris[i, 0]) @ normals[i]).max(1) < PLANE * diag]
        axes = [c for c in range(3) if c != int(np.argmax(np.abs(normals[i])))]
        for j in rest:
            part = clipped(tris[i][:, axes], tris[j][:, axes])
            if part:
                area = area2(part) / abs(normals[i][int(np.argmax(np.abs(normals[i])))])
                if area > AREA * diag * diag:
                    cap = abs(normals[i][thin]) > 0.7
                    caps += cap
                    rims += not cap
                    shared += area if cap else 0.0
    broad = np.prod(np.delete(spread, thin))
    return int(caps), int(rims), float(shared / broad) if broad else 0.0


def leaf_triangles(path):
    """{leaf node: n x 3 x 3 positions of its mesh} of a GLB."""
    doc, accessor, _local = doorway_openings.reader(path)
    found = {}
    for node in doc.get("nodes", []):
        if not node.get("name", "").startswith(gem_spec.LEAF_PREFIX) or "mesh" not in node:
            continue
        parts = []
        for primitive in doc["meshes"][node["mesh"]]["primitives"]:
            points = accessor(primitive["attributes"]["POSITION"], 3).astype(float)
            index = accessor(primitive["indices"], 1).ravel() if "indices" in primitive else np.arange(len(points))
            parts.append(points[index].reshape(-1, 3, 3))
        found[node["name"]] = np.concatenate(parts)
    return found


def models():
    return sorted({p for pattern in PATTERNS for p in glob.glob(os.path.join(HERE, pattern)) if leaf_triangles(p)})


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("glb", nargs="*")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    total = leaves = bad = 0
    paths = args.glb or models()
    for path in paths:
        for name, tris in sorted(leaf_triangles(path).items()):
            caps, rims, share = overlaps(tris)
            leaves += 1
            bad += bool(caps or rims)
            total += caps + rims
            print("%-46s %-22s tris %5d caps %5d rims %5d area %.2f" % (os.path.basename(path), name, len(tris), caps, rims, share))
    print("leaf_planes: %d models, %d leaf nodes, %d with faces over each other, %d pairs" % (len(paths), leaves, bad, total))
    return 1 if args.check and bad else 0


if __name__ == "__main__":
    sys.exit(main())
