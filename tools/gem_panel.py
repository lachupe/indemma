#!/usr/bin/env python3
"""FIX.1682: the wall a hidden gem leaf stands in, measured from the cut model, so that the game can close the opening with a patch of the model's own wall
while the exit is secret and unfound (GemLeaves, the one owner; DiscoveryPolicy.face_hidden(), the one rule).

    python3 tools/gem_panel.py [--dry] [PIECE ...]       every cut piece with a swinging leaf, or the ones named

For each opening of a piece's gem block `leaves` that has a leaf which turns (a stone block that slides is the wall's own faces: no panel) it writes
`panel` {axis, sign, plane, rect, from, band}, in the model file's own frame (glTF metres, before any centring):
  axis   the wall's normal axis, "x" or "z", and `sign` its outward direction (+1 or -1),
  plane  where the outer face of the wall stands on that axis (a high quarter of the wall faces beside the opening, so the patch never sinks behind it),
  rect   [lateral from, lateral to, bottom, top]: the opening's own box, taken from the leaf nodes of the cut,
  from   [lateral from, lateral to]: where on the same wall the game lifts the patch from (the clearest stretch of wall beside the opening),
  band   [near, far]: how far behind and before `plane` a wall face may stand to count as that wall.
The game cuts the patch out of the model's body mesh at that place (GemLeaves.panel_mesh()), so it has the body's material and texture. A piece
whose wall beside the opening is too broken to lift a clean patch (under COVER of the patch's area) gets no panel and is listed.
Reads and writes no model file and needs no Blender: only the registry's one-line `gem` of the piece changes (tools/gem_leaves.py write_piece())."""
from __future__ import annotations

import argparse
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]

import gem_leaves  # noqa: E402
import gem_spec  # noqa: E402

COVER = 0.9
STEP = 0.05
FACING = 0.6
BAND = (-0.3, 0.12)
SIDE_REACH = 1.6
GAPS = [0.02 * k for k in range(0, 61, 3)] + [0.04 * k for k in range(31, 60)]


def read(path):
    """The model's primitives with the node transform applied: [{node, pos (n, 3), index (m, 3)}]; glTF: +Y up."""
    with open(path, "rb") as handle:
        raw = handle.read()
    doc, length = gem_spec._document(raw)
    off = 20 + length
    blob = raw[off + 8:off + 8 + struct.unpack("<I", raw[off:off + 4])[0]]
    kinds = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "<u1"}
    sizes = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def acc(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        n = sizes[a["type"]]
        arr = np.frombuffer(blob, dtype=kinds[a["componentType"]], count=a["count"] * n, offset=v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return arr.reshape(-1, n) if n > 1 else arr

    out = []

    def walk(i, parent):
        node = doc["nodes"][i]
        m = parent @ gem_spec._matrix(node)
        if "mesh" in node:
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                pos = acc(prim["attributes"]["POSITION"]).astype(float)
                idx = acc(prim["indices"]).reshape(-1, 3) if "indices" in prim else np.arange(len(pos)).reshape(-1, 3)
                out.append({"node": str(node.get("name", "")), "pos": pos @ m[:3, :3].T + m[:3, 3], "index": idx})
        for c in node.get("children", ()):
            walk(c, m)

    for i in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(i, np.eye(4))
    return out


def wall_faces(body, axis, sign):
    """The body's triangles that face out of the wall: (n, 3, 3) corner positions, (n,) faces' outward share of their vertex normals."""
    tris, outward = [], []
    for prim in body:
        corners = prim["pos"][prim["index"]]
        edge = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        length = np.linalg.norm(edge, axis=1)
        keep = length > 1e-12
        edge = edge[keep] / length[keep][:, None]
        tris.append(corners[keep])
        outward.append(edge[:, axis] * sign)
    return np.concatenate(tris), np.concatenate(outward)


def covered(tris, y0, y1, l0, l1, axis_i, lateral_i):
    """How much of the window [l0, l1] x [y0, y1] the faces `tris` (n, 3, 3) cover, sampled every STEP, and the depths they stand at there."""
    xs = np.arange(l0 + STEP / 2, l1, STEP)
    ys = np.arange(y0 + STEP / 2, y1, STEP)
    grid = np.array([(a, b) for a in xs for b in ys])
    hit = np.zeros(len(grid), bool)
    depths = np.full(len(grid), np.nan)
    for t in tris:
        lo = np.minimum.reduce([t[0, [lateral_i, 1]], t[1, [lateral_i, 1]], t[2, [lateral_i, 1]]])
        hi = np.maximum.reduce([t[0, [lateral_i, 1]], t[1, [lateral_i, 1]], t[2, [lateral_i, 1]]])
        if hi[0] < l0 or lo[0] > l1 or hi[1] < y0 or lo[1] > y1:
            continue
        near = np.where((grid[:, 0] >= lo[0]) & (grid[:, 0] <= hi[0]) & (grid[:, 1] >= lo[1]) & (grid[:, 1] <= hi[1]))[0]
        if not len(near):
            continue
        a, b, c = (t[k][[lateral_i, 1]] for k in range(3))
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        p = grid[near]
        u = ((b[1] - c[1]) * (p[:, 0] - c[0]) + (c[0] - b[0]) * (p[:, 1] - c[1])) / d
        v = ((c[1] - a[1]) * (p[:, 0] - c[0]) + (a[0] - c[0]) * (p[:, 1] - c[1])) / d
        inside = (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9)
        got = near[inside]
        hit[got] = True
        depths[got] = (u[inside] * t[0, axis_i] + v[inside] * t[1, axis_i] + (1 - u[inside] - v[inside]) * t[2, axis_i])
    return hit.mean() if len(grid) else 0.0, depths[hit]


def measure(path, names):
    """The panel of the opening whose leaf nodes are `names` in the model file `path`: its wall is the one the leaf is thin across and stands on the
    outer side of; (panel or None, a line saying why not)."""
    prims = read(path)
    leaves = [p for p in prims if p["node"] in names]
    body = [p for p in prims if not p["node"].startswith(gem_spec.LEAF_PREFIX)]
    if not leaves or not body:
        return None, "no leaf node or no body in %s" % os.path.basename(path)
    box = np.concatenate([p["pos"] for p in leaves])
    lo, hi = box.min(0), box.max(0)
    whole = np.concatenate([p["pos"] for p in body])
    axis_i = 0 if (hi[0] - lo[0]) < (hi[2] - lo[2]) else 2
    axis = "x" if axis_i == 0 else "z"
    lateral_i = 2 if axis_i == 0 else 0
    sign = 1 if (lo[axis_i] + hi[axis_i]) * 0.5 > (whole.min(0)[axis_i] + whole.max(0)[axis_i]) * 0.5 else -1
    l0, l1, y0, y1 = float(lo[lateral_i]), float(hi[lateral_i]), float(lo[1]), float(hi[1])
    width = l1 - l0
    tris, outward = wall_faces(body, axis_i, sign)
    tris = tris[outward > FACING]
    leaf_out = float(hi[axis_i] if sign > 0 else lo[axis_i])
    centre = tris.mean(1)
    plane_band = (centre[:, axis_i] * sign > leaf_out * sign - 0.05) & (centre[:, axis_i] * sign < leaf_out * sign + 0.8) \
        & (centre[:, 1] > y0 + 0.2) & (centre[:, 1] < y1 - 0.2)
    beside = plane_band & (((centre[:, lateral_i] > l1) & (centre[:, lateral_i] < l1 + SIDE_REACH))
                           | ((centre[:, lateral_i] < l0) & (centre[:, lateral_i] > l0 - SIDE_REACH)))
    if beside.sum() < 6:
        return None, "no outer wall faces beside the opening"
    plane = float(np.percentile(tris[beside][:, :, axis_i].reshape(-1) * sign, 75)) * sign
    near = (centre[:, axis_i] * sign > plane * sign + BAND[0]) & (centre[:, axis_i] * sign < plane * sign + BAND[1])
    wall = tris[near]
    best = None
    for gap in GAPS:
        for left in (True, False):
            f0 = l0 - gap - width if left else l1 + gap
            share, depths = covered(wall, y0, y1, f0, f0 + width, axis_i, lateral_i)
            if share >= COVER:
                spread = float(np.std(depths * sign)) if len(depths) else 9.0
                key = (round(abs(f0 - l0), 2), spread)
                if best is None or key < best[0]:
                    best = (key, f0, share)
        if best is not None:
            break
    if best is None:
        return None, "no stretch of wall beside the opening is covered %.0f%% by faces at the wall's plane" % (COVER * 100)
    return {"axis": axis, "sign": sign, "plane": round(plane, 3), "rect": [round(l0, 3), round(l1, 3), round(y0, 3), round(y1, 3)],
            "from": [round(best[1], 3), round(best[1] + width, 3)], "band": list(BAND)}, "covered %.0f%%" % (best[2] * 100)


def swinging(opening):
    return any("turn" in n for n in opening.get("nodes") or ())


def panels(name, piece, dry=False):
    """Writes (unless `dry`) the panels of piece `name`; [(exit key, line)] saying what each opening got."""
    gem = piece.get("gem") or {}
    leaves = gem.get("leaves") or {}
    path = os.path.join(ROOT, piece["path"].replace("res://", ""))
    report = []
    for key, opening in (leaves.get("openings") or {}).items():
        if not swinging(opening):
            opening.pop("panel", None)
            report.append((key, "slides: the wall's own faces, no panel"))
            continue
        names = [n["node"] for n in opening["nodes"]]
        got, why = measure(path, names)
        if got is None:
            opening.pop("panel", None)
        else:
            opening["panel"] = got
        report.append((key, "%s: %s" % (got if got else "none", why)))
    if not dry:
        gem_leaves.write_piece(name, piece["path"], gem)
    return report


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("piece", nargs="*")
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args(argv)
    with open(gem_leaves.PIECES, encoding="utf-8") as handle:
        registry = json.load(handle)["pieces"]
    names = a.piece or [k for k, v in registry.items() if ((v.get("gem") or {}).get("leaves") or {}).get("openings")]
    for name in names:
        for key, line in panels(name, registry[name], a.dry):
            print("%s %s: %s" % (name, key, line))
    return 0


if __name__ == "__main__":
    sys.exit(main())
