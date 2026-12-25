#!/usr/bin/env python3
"""FIX.1682: the wall a hidden gem leaf's opening is closed with while its exit is secret and unfound, cut from the cut model's own body so that it has
the body's material and texture (GemLeaves, the one owner; DiscoveryPolicy.face_hidden(), the one rule).

    python3 tools/gem_panel.py [--dry] [PIECE ...]       the pieces named, or every cut piece (it rewrites each one's `gem` line)

For each opening of a piece's gem block `leaves` with a leaf that turns (a stone block that slides is the wall's own faces: no panel) that a gem row hangs on an exit the baked ways hide (secret and covered) it measures, in
the model file's own frame (glTF metres):
  the wall    its normal axis and outward `sign` (the leaf is thin across it), its `plane` (the median depth of the log or stone faces beside the opening);
  the hole    the connected stretch of wall with no outer face (or one set back over 0.15 m) round the leaf, widened to the leaf's own box;
  the frame   timbers that stand proud of the wall (over PROUD) and touch the hole, posts and lintel: the cover `rect` [lateral from, lateral to,
              bottom, top] is the hole and the frame together, and `front` is how far the patch stands out so that it lies just in front of the posts;
  the shift   where the game centres the body (the piece's `centre`): the patch is written in that frame, like the leaves GemLeaves.parts() reads;
  the source  the widest stretch of plain wall (nothing proud, no set-back) beside the cover, `from` [lateral from, lateral to]; it is repeated across
              the cover when it is narrower, so the logs run on.
It writes the patch itself, the source faces clipped to the cover, repeated, and eased from the wall's depth at its left, right and top edges
(`ramp`) to `front` inside, so that it ends in the wall and does not hang as a board, into the sidecar data/props/gem_panels.json (positions float32,
normals float32, uvs float32, base64 under the opening's `key`); the piece's `panel` carries the numbers and `key`. A piece whose wall beside the opening
has no plain stretch gets no panel and is listed. No Blender and no model file is written: only the registry's one-line `gem` of the piece changes
(tools/gem_leaves.py write_piece())."""
from __future__ import annotations

import argparse
import base64
import gzip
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

WAYS = os.path.join(ROOT, "data", "world", "ways.json.gz")
SIDECAR = os.path.join(ROOT, "data", "props", "gem_panels.json")
FACING = 0.6
CELL = 0.04
PROUD = 0.10
FRAME_MAX = 0.45
HOLE_REACH = 0.4
FRAMED = 0.9
SET_BACK = 0.15
PLAIN_UP = 0.12
PLAIN_SHARE = 0.85
RAMP = 0.12
FLATTEN = 0.5
MARGIN = 0.03
REACH = 3.2
BAND = (-0.3, 0.25)
MIN_STRETCH = 0.5
GAP = 0.16
TRIES = 4
PLAIN_DEV = 0.04
PLAIN_ABOVE = 0.96
FRAME_TOP = 0.4
STEPS = 0.5
MIN_BAND = 0.35


def read(path):
    """The model's primitives with the node transform applied: [{node, prim, pos (n, 3), normal (n, 3), uv (n, 2), index (m, 3)}]; glTF: +Y up."""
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
            for k, prim in enumerate(doc["meshes"][node["mesh"]]["primitives"]):
                pos = acc(prim["attributes"]["POSITION"]).astype(float)
                attrs = prim["attributes"]
                nor = acc(attrs["NORMAL"]).astype(float) @ np.linalg.inv(m[:3, :3]) if "NORMAL" in attrs else np.zeros_like(pos)
                uv = acc(attrs["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in attrs else np.zeros((len(pos), 2))
                idx = acc(prim["indices"]).reshape(-1, 3) if "indices" in prim else np.arange(len(pos)).reshape(-1, 3)
                out.append({"node": str(node.get("name", "")), "prim": k, "pos": pos @ m[:3, :3].T + m[:3, 3], "normal": nor, "uv": uv, "index": idx})
        for c in node.get("children", ()):
            walk(c, m)

    for i in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(i, np.eye(4))
    return out


def faces_out(prims, axis_i, sign):
    """The body's triangles facing out of the wall: corner positions (n, 3, 3), vertex normals (n, 3, 3), uvs (n, 3, 2), the primitive of each."""
    pos, nor, uv, which = [], [], [], []
    for number, prim in enumerate(prims):
        corners = prim["pos"][prim["index"]]
        edge = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        length = np.linalg.norm(edge, axis=1)
        keep = length > 1e-12
        facing = edge[keep, axis_i] / length[keep] * sign > FACING
        index = prim["index"][keep][facing]
        pos.append(prim["pos"][index])
        nor.append(prim["normal"][index])
        uv.append(prim["uv"][index])
        which.append(np.full(len(index), number))
    return np.concatenate(pos), np.concatenate(nor), np.concatenate(uv), np.concatenate(which)


def depth_map(tris, sign, axis_i, lateral_i, l0, l1, y0, y1):
    """The outermost wall face's depth (sign * coordinate on the wall's axis) at every cell, NaN where there is none: (laterals, ups, grid)."""
    xs = np.arange(l0 + CELL / 2, l1, CELL)
    ys = np.arange(y0 + CELL / 2, y1, CELL)
    grid = np.full((len(xs), len(ys)), np.nan)
    low = tris[:, :, [lateral_i, 1]].min(1)
    high = tris[:, :, [lateral_i, 1]].max(1)
    near = np.where((high[:, 0] >= l0) & (low[:, 0] <= l1) & (high[:, 1] >= y0) & (low[:, 1] <= y1))[0]
    for n in near:
        t = tris[n]
        ix = np.where((xs >= low[n, 0]) & (xs <= high[n, 0]))[0]
        iy = np.where((ys >= low[n, 1]) & (ys <= high[n, 1]))[0]
        if not len(ix) or not len(iy):
            continue
        a, b, c = (t[k][[lateral_i, 1]] for k in range(3))
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        px, py = np.meshgrid(xs[ix], ys[iy], indexing="ij")
        u = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / d
        v = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / d
        inside = (u >= -1e-9) & (v >= -1e-9) & (u + v <= 1 + 1e-9)
        z = (u * t[0, axis_i] + v * t[1, axis_i] + (1 - u - v) * t[2, axis_i]) * sign
        sub = grid[np.ix_(ix, iy)]
        grid[np.ix_(ix, iy)] = np.where(inside & (np.isnan(sub) | (z > sub)), z, sub)
    return xs, ys, grid


def component(mask, seed):
    """The 4-connected cells of `mask` that touch `seed` (a boolean grid): a boolean grid."""
    got = np.zeros_like(mask)
    stack = [tuple(c) for c in np.argwhere(seed & mask)]
    for c in stack:
        got[c] = True
    while stack:
        i, j = stack.pop()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if 0 <= a < mask.shape[0] and 0 <= b < mask.shape[1] and mask[a, b] and not got[a, b]:
                got[a, b] = True
                stack.append((a, b))
    return got


def extent(xs, ys, grid_mask):
    """[lateral from, lateral to, bottom, top] of the cells set in `grid_mask`."""
    cells = np.argwhere(grid_mask)
    return [float(xs[cells[:, 0].min()] - CELL / 2), float(xs[cells[:, 0].max()] + CELL / 2), float(ys[cells[:, 1].min()] - CELL / 2),
            float(ys[cells[:, 1].max()] + CELL / 2)]


def framed(frame, xs, ys, hole):
    """Whether `frame` is a doorframe round the hole [from, to, bottom, top]: posts on both sides over FRAMED of its height and a lintel over FRAMED of its width."""
    rows = (ys > hole[2] + 0.1) & (ys < hole[3] - 0.1)
    cols = (xs > hole[0] + 0.1) & (xs < hole[1] - 0.1)
    left = frame[(xs >= hole[0] - FRAME_MAX) & (xs <= hole[0] + CELL)][:, rows].any(0).mean()
    right = frame[(xs >= hole[1] - CELL) & (xs <= hole[1] + FRAME_MAX)][:, rows].any(0).mean()
    above = frame[:, (ys >= hole[3] - CELL) & (ys <= hole[3] + FRAME_MAX)][cols].any(1).mean()
    return min(left, right, above) >= FRAMED


def clip(poly, comp, bound, keep_above):
    """Sutherland-Hodgman on a polygon of (position, normal, uv) rows (n, 8) against one coordinate."""
    out = []
    flip = 1.0 if keep_above else -1.0
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        da, db = (a[comp] - bound) * flip, (b[comp] - bound) * flip
        if da >= 0:
            out.append(a)
        if (da >= 0) != (db >= 0):
            out.append(a + (b - a) * (da / (da - db)))
    return out


def bridged(plain):
    """`plain` (a boolean per column) with every run of non-plain columns narrower than GAP set, where plain columns lie on both sides (the gap between two stakes)."""
    out = np.array(plain, dtype=bool)
    limit = int(GAP / CELL)
    i = 0
    while i < len(out):
        if out[i]:
            i += 1
            continue
        j = i
        while j < len(out) and not out[j]:
            j += 1
        if i > 0 and j < len(out) and j - i <= limit:
            out[i:j] = True
        i = j
    return out


def stretches_of(plain, xs, cover):
    """The runs of plain columns outside `cover` (lateral from, to), widest first: [[from, to], ...]."""
    found = []
    run = None
    plain = bridged(plain)
    for i, ok in enumerate(list(plain) + [False]):
        if ok and run is None:
            run = i
        if not ok and run is not None:
            lo, hi = float(xs[run] - CELL / 2), float(xs[i - 1] + CELL / 2)
            for piece in ([lo, min(hi, cover[0] - 0.05)], [max(lo, cover[1] + 0.05), hi]):
                if piece[1] - piece[0] >= MIN_STRETCH:
                    found.append(piece)
            run = None
    return sorted(found, key=lambda piece: piece[0] - piece[1])[:TRIES]


def wall_profile(grid, xs, ys, top):
    """The wall's own depth at every lateral cell, read from the rows over `top` (NaN where the wall does not continue there): (n,)."""
    rows = (ys > top + 0.1) & (ys < top + 1.9)
    sub = grid[:, rows]
    seen = (~np.isnan(sub)).mean(1) >= 0.6
    ref = np.full(len(xs), np.nan)
    if seen.any():
        ref[seen] = np.nanmedian(sub[seen], axis=1)
    return ref


def plain_rows(grid, ys, ref, cols, above):
    """The longest run of rows over `above` where the wall keeps its own profile across `cols`: [bottom, top] or None."""
    deviation = np.abs(grid[cols] - ref[cols][:, None])
    plain = (deviation < PLAIN_DEV).mean(0) >= PLAIN_ABOVE
    best = None
    run = None
    for j, ok in enumerate(list(plain) + [False]):
        live = ok and ys[j] > above if j < len(ys) else False
        if live and run is None:
            run = j
        if not live and run is not None:
            piece = [float(ys[run] - CELL / 2), float(ys[j - 1] + CELL / 2)]
            if piece[1] - piece[0] >= MIN_BAND and (best is None or piece[1] - piece[0] > best[1] - best[0]):
                best = piece
            run = None
    return best


def measure_above(tris, normals, uvs, which, axis_i, lateral_i, sign, xs, ys, grid, box):
    """The patch of an opening in a wall that goes on over it (a tower's door): the wall's own faces from the rows above, moved down in tiles, at the
    depth the wall has beside them. `box` [lateral from, to, bottom, top] of the leaf. (panel numbers, arrays, share, note) or None."""
    l0, l1, y0, y1 = box
    ref = wall_profile(grid, xs, ys, y1)
    valid = ~np.isnan(ref)
    leaf_cols = (xs >= l0) & (xs <= l1)
    if not valid[leaf_cols].any() or valid[leaf_cols].mean() < 0.5:
        return None
    bad = (np.isnan(grid) | (np.abs(grid - ref[:, None]) > PLAIN_DEV)) & valid[:, None]
    inside = leaf_cols[:, None] & (ys[None, :] >= y0) & (ys[None, :] <= y1)
    reach = (xs[:, None] >= l0 - FRAME_MAX) & (xs[:, None] <= l1 + FRAME_MAX) & (ys[None, :] <= y1 + FRAME_TOP)
    disturbed = component(bad & reach, bad & inside)
    if not disturbed.any():
        return None
    cover = extent(xs, ys, disturbed)
    cover = [max(cover[0], float(xs[valid].min())), min(cover[1], float(xs[valid].max())), min(cover[2], y0), max(cover[3], y1)]
    cols = valid & (xs >= cover[0]) & (xs <= cover[1])
    band = plain_rows(grid, ys, ref, cols, cover[3] + 0.05)
    if band is None:
        return None
    raised = disturbed & (ys[None, :] > cover[2] + STEPS)
    swell = grid[raised] - np.broadcast_to(ref[:, None], grid.shape)[raised]
    swell = swell[~np.isnan(swell) & (swell > 0)]
    front = (float(np.percentile(swell, 90)) if len(swell) else 0.0) + MARGIN
    ramp = RAMP
    centre = tris.mean(1)
    at = np.interp(centre[:, lateral_i], xs[valid], ref[valid])
    near = (np.abs(centre[:, axis_i] * sign - at) < 0.3) & (tris[:, :, lateral_i].max(1) >= cover[0]) & (tris[:, :, lateral_i].min(1) <= cover[1]) \
        & (tris[:, :, 1].max(1) >= band[0]) & (tris[:, :, 1].min(1) <= band[1])
    if not near.any():
        return None
    pick = int(np.argmax(np.bincount(which[near])))
    near &= which == pick
    height = band[1] - band[0]
    out_pos, out_nor, out_uv = [], [], []
    for k in range(int(np.ceil((cover[3] - cover[2]) / height))):
        shift = cover[2] + k * height - band[0]
        for n in np.where(near)[0]:
            poly = [np.concatenate([tris[n][c], normals[n][c], uvs[n][c]]) for c in range(3)]
            for comp, bound, keep in ((lateral_i, cover[0], True), (lateral_i, cover[1], False), (1, band[0], True), (1, band[1], False)):
                poly = clip(poly, comp, bound, keep) if poly else poly
            if len(poly) < 3:
                continue
            poly = [p.copy() for p in poly]
            for p in poly:
                p[1] += shift
            poly = clip(poly, 1, cover[3], False)
            for i in range(1, len(poly) - 1) if len(poly) >= 3 else ():
                for p in (poly[0], poly[i], poly[i + 1]):
                    out_pos.append(p[0:3].copy())
                    out_nor.append(p[3:6])
                    out_uv.append(p[6:8])
    if not out_pos:
        return None
    pos, nor, uv = np.array(out_pos), np.array(out_nor), np.array(out_uv)
    along = np.minimum(pos[:, lateral_i] - cover[0], cover[1] - pos[:, lateral_i])
    ease = np.clip(np.minimum(along, cover[3] - pos[:, 1]) / ramp, 0.0, 1.0)
    pos[:, axis_i] = (pos[:, axis_i] * sign + front * ease) * sign
    share = covered_share(pos, lateral_i, cover)
    unit = np.linalg.norm(nor, axis=1)
    nor = nor / np.where(unit > 1e-9, unit, 1.0)[:, None]
    arrays = {"pos": pos.astype("<f4").reshape(-1), "nrm": nor.astype("<f4").reshape(-1), "uv": uv.astype("<f4").reshape(-1)}
    numbers = {"rect": cover, "ramp": ramp, "front": front, "from": band, "plane": float(np.nanmedian(ref[cols]))}
    return numbers, arrays, pick, share


def measure(path, names, centred=False):
    """(panel, mesh arrays, note) of the opening whose leaf nodes are `names` in the model file `path`; panel None and the reason when there is none."""
    prims = read(path)
    leaves = [p for p in prims if p["node"] in names]
    body = [p for p in prims if not p["node"].startswith(gem_spec.LEAF_PREFIX)]
    if not leaves or not body:
        return None, None, "no leaf node or no body in %s" % os.path.basename(path)
    box = np.concatenate([p["pos"] for p in leaves])
    lo, hi = box.min(0), box.max(0)
    whole = np.concatenate([p["pos"] for p in body])
    axis_i = 0 if (hi[0] - lo[0]) < (hi[2] - lo[2]) else 2
    lateral_i = 2 - axis_i
    sign = 1 if (lo[axis_i] + hi[axis_i]) * 0.5 > (whole.min(0)[axis_i] + whole.max(0)[axis_i]) * 0.5 else -1
    l0, l1, y0, y1 = float(lo[lateral_i]), float(hi[lateral_i]), float(lo[1]), float(hi[1])
    tris, normals, uvs, which = faces_out(body, axis_i, sign)
    leaf_out = float(hi[axis_i] if sign > 0 else lo[axis_i]) * sign
    centre = tris.mean(1)
    outer = (centre[:, axis_i] * sign > leaf_out - 0.6) & (centre[:, axis_i] * sign < leaf_out + 0.9)
    tris, normals, uvs, which = tris[outer], normals[outer], uvs[outer], which[outer]
    mid = (l0 + l1) * 0.5
    xs, ys, grid = depth_map(tris, sign, axis_i, lateral_i, mid - REACH, mid + REACH, max(y0 - 0.3, float(whole.min(0)[1])), y1 + 2.2)
    above = measure_above(tris, normals, uvs, which, axis_i, lateral_i, sign, xs, ys, grid, [l0, l1, y0, y1])
    if above is not None:
        numbers, arrays, pick, share = above
        shift = np.array([-(whole.min(0)[0] + whole.max(0)[0]) / 2, -whole.min(0)[1], -(whole.min(0)[2] + whole.max(0)[2]) / 2]) if centred else np.zeros(3)
        arrays["pos"] = (arrays["pos"].reshape(-1, 3) + shift).astype("<f4").reshape(-1)
        panel = {"node": body[pick]["node"], "surface": body[pick]["prim"], "axis": "x" if axis_i == 0 else "z", "sign": sign,
                 "plane": round(numbers["plane"], 3), "rect": [round(v, 3) for v in numbers["rect"]], "ramp": numbers["ramp"],
                 "front": round(numbers["front"], 3), "from": [round(v, 3) for v in numbers["from"]], "shift": [round(float(v), 4) for v in shift]}
        return panel, arrays, "from the rows above: covered %.0f%%, %d triangles" % (share * 100, len(arrays["pos"]) // 3)
    aside = (np.abs(xs - mid) > (l1 - l0) * 0.5 + 0.6)[:, None] & ((ys > y0 + 0.2) & (ys < y1 - 0.2))[None, :]
    aside_columns = aside.any(1)
    seen = grid[aside & ~np.isnan(grid)]
    if len(seen) < 50:
        return None, None, "no outer wall faces beside the opening"
    plane = float(np.median(seen))
    hole = (np.isnan(grid) | (grid < plane - SET_BACK)) & (ys[None, :] >= y0 - CELL) & (ys[None, :] <= y1 + 0.3) \
        & (xs[:, None] >= l0 - HOLE_REACH) & (xs[:, None] <= l1 + HOLE_REACH)
    inside = (np.abs(xs[:, None] - mid) <= (l1 - l0) * 0.5 - CELL) & ((ys[None, :] > y0 + CELL) & (ys[None, :] < y1 - CELL))
    hole = component(hole, inside)
    proud = grid > plane + PROUD
    grown = np.zeros_like(hole)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            grown |= np.roll(np.roll(hole, di, 0), dj, 1)
    frame = component(proud, grown)
    spread = extent(xs, ys, hole)
    reach = (xs[:, None] >= spread[0] - FRAME_MAX) & (xs[:, None] <= spread[1] + FRAME_MAX) & (ys[None, :] <= spread[3] + FRAME_MAX)
    frame &= reach
    if frame.any() and not framed(frame, xs, ys, extent(xs, ys, hole)):
        frame[:] = False
    cover = extent(xs, ys, hole | frame)
    cover = [min(cover[0], l0), max(cover[1], l1), min(cover[2], y0), max(cover[3], y1)]
    front = 0.0
    ramp = 0.0
    if frame.any():
        front = float(np.percentile(grid[frame], 90)) - plane + MARGIN
        ramp = RAMP
    standing = ~np.isnan(grid) & aside_columns[:, None]
    tops = [float(ys[np.where(standing[i])[0].max()]) for i in np.where(standing.any(1))[0]]
    height = float(np.median(tops)) if tops else cover[3]
    span = (ys >= cover[2]) & (ys <= min(cover[3], height))
    column = grid[:, span]
    plain = (~np.isnan(column) & (column >= plane - 2 * SET_BACK) & (column <= plane + PLAIN_UP)).mean(1) >= PLAIN_SHARE
    best = None
    for source in stretches_of(plain, xs, [cover[0] - ramp, cover[1] + ramp]):
        patch = build(tris, normals, uvs, which, axis_i, lateral_i, sign, plane, cover, ramp, front, source)
        if patch is not None and (best is None or patch[2] > best[0][2]):
            best = (patch, source)
    if best is None:
        return None, None, "no plain stretch of wall beside the opening, or none with faces to lift"
    patch, source = best
    arrays, pick, share = patch
    shift = np.array([-(whole.min(0)[0] + whole.max(0)[0]) / 2, -whole.min(0)[1], -(whole.min(0)[2] + whole.max(0)[2]) / 2]) if centred else np.zeros(3)
    arrays["pos"] = (arrays["pos"].reshape(-1, 3) + shift).astype("<f4").reshape(-1)
    panel = {"node": body[pick]["node"], "surface": body[pick]["prim"], "axis": "x" if axis_i == 0 else "z",
             "sign": sign, "plane": round(plane, 3), "rect": [round(v, 3) for v in cover], "ramp": ramp, "front": round(front, 3),
             "from": [round(v, 3) for v in source], "shift": [round(float(v), 4) for v in shift]}
    return panel, arrays, "covered %.0f%%, source %.2f m wide, %d triangles" % (share * 100, source[1] - source[0], len(arrays["pos"]) // 3)


def covered_share(pos, lateral_i, cover):
    """The share of `cover` (lateral from, to, bottom, top) the triangles of `pos` (corner positions, three to a triangle) fill, on a CELL grid."""
    cells = np.zeros((int((cover[1] - cover[0]) / CELL) + 1, int((cover[3] - cover[2]) / CELL) + 1), bool)
    for t in range(0, len(pos), 3):
        a = pos[t:t + 3]
        i0 = max(int((a[:, lateral_i].min() - cover[0]) / CELL), 0)
        i1 = min(int((a[:, lateral_i].max() - cover[0]) / CELL) + 1, cells.shape[0])
        j0 = max(int((a[:, 1].min() - cover[2]) / CELL), 0)
        j1 = min(int((a[:, 1].max() - cover[2]) / CELL) + 1, cells.shape[1])
        cells[i0:i1, j0:j1] = True
    return float(cells.mean())


def build(tris, normals, uvs, which, axis_i, lateral_i, sign, plane, cover, ramp, front, source):
    """The patch: source faces repeated across the cover, eased in depth; ({pos, nrm, uv}, index of the primitive in `which`, share of the cover) or None."""
    centre = tris.mean(1)[:, axis_i] * sign
    near = (centre > plane + BAND[0]) & (centre < plane + BAND[1])
    low = tris[:, :, lateral_i].min(1)
    high = tris[:, :, lateral_i].max(1)
    top = cover[3] + ramp
    near &= (high >= source[0]) & (low <= source[1]) & (tris[:, :, 1].max(1) >= cover[2]) & (tris[:, :, 1].min(1) <= top)
    if not near.any():
        return None
    counts = np.bincount(which[near])
    pick = int(np.argmax(counts))
    near &= which == pick
    width = source[1] - source[0]
    left, right = cover[0] - ramp, cover[1] + ramp
    tiles = int(np.ceil((right - left) / width))
    out_pos, out_nor, out_uv = [], [], []
    for k in range(tiles):
        shift = left + k * width - source[0]
        for n in np.where(near)[0]:
            poly = [np.concatenate([tris[n][c], normals[n][c], uvs[n][c]]) for c in range(3)]
            poly = clip(poly, lateral_i, source[0], True)
            poly = clip(poly, lateral_i, source[1], False) if poly else poly
            poly = clip(poly, 1, cover[2], True) if poly else poly
            poly = clip(poly, 1, top, False) if poly else poly
            if len(poly) < 3:
                continue
            poly = [p.copy() for p in poly]
            for p in poly:
                p[lateral_i] += shift
            poly = clip(poly, lateral_i, left, True)
            poly = clip(poly, lateral_i, right, False) if poly else poly
            for i in range(1, len(poly) - 1) if len(poly) >= 3 else ():
                for p in (poly[0], poly[i], poly[i + 1]):
                    out_pos.append(p[0:3].copy())
                    out_nor.append(p[3:6])
                    out_uv.append(p[6:8])
    if not out_pos:
        return None
    pos = np.array(out_pos)
    nor = np.array(out_nor)
    uv = np.array(out_uv)
    along = np.minimum(pos[:, lateral_i] - left, right - pos[:, lateral_i])
    over = top - pos[:, 1]
    ease = np.clip(np.minimum(along, over) / ramp, 0.0, 1.0) if ramp > 0 else np.ones(len(pos))
    depth = pos[:, axis_i] * sign
    pos[:, axis_i] = (plane + (depth - plane) * (1.0 - FLATTEN * ease) + front * ease) * sign
    share = covered_share(pos, lateral_i, cover)
    unit = np.linalg.norm(nor, axis=1)
    nor = nor / np.where(unit > 1e-9, unit, 1.0)[:, None]
    arrays = {"pos": pos.astype("<f4").reshape(-1), "nrm": nor.astype("<f4").reshape(-1), "uv": uv.astype("<f4").reshape(-1)}
    return arrays, pick, share


def clockwise(values, width):
    """`values` (a flat float array, `width` numbers to a vertex) with each triangle's second and third vertex swapped: the glTF's counter
    clockwise front faces as Godot's ArrayMesh takes them (clockwise)."""
    tri = np.asarray(values, dtype="<f4").reshape(-1, 3, width).copy()
    tri[:, [1, 2]] = tri[:, [2, 1]]
    return tri.reshape(-1)


def encode(arrays):
    """The sidecar entry of `arrays` (pos, nrm, uv), its triangles wound the way Godot draws their front."""
    widths = {"pos": 3, "nrm": 3, "uv": 2}
    return {"n": len(arrays["pos"]) // 3, **{k: base64.b64encode(clockwise(v, widths[k]).tobytes()).decode("ascii") for k, v in arrays.items()}}


def concealed():
    """{(room, direction)} of the exits the baked ways hide (a face both secret and covered: WayRecords.conceals()), from data/world/ways.json.gz."""
    with gzip.open(WAYS, "rt", encoding="utf-8") as handle:
        rows = json.load(handle)["sides"]["rows"]
    return {(str(face["room"]), str(face["dir"])) for row in rows.values() for face in row["faces"].values() if face.get("secret") and face.get("covered")}


def gem_leaves_of_rows(registry):
    """[(leaf, piece name, opening key)] of every leaf the hand's gem rows hang, as the surface stage resolves them (socket_bed.resolve())."""
    from bake.inputs import hand_layers
    from bake.shared import keys, mapxml
    from bake.sockets import socket_bed
    id_of = keys.room_index({r.id: {"server": r.server} for r in mapxml.rooms_of(mapxml.default_map())})
    rows, _refused = socket_bed.resolve(hand_layers.gems(), id_of, socket_bed.gem_pieces())
    out = []
    for row in rows:
        for leaf in row.get("leaves") or ():
            names = [row.get("piece")] if not leaf.get("piece") else [leaf["piece"]]
            for name in names:
                for key, opening in (((registry.get(name) or {}).get("gem") or {}).get("leaves") or {}).get("openings", {}).items():
                    if [n["node"] for n in opening["nodes"]] == [n["node"] for n in leaf["nodes"]]:
                        out.append((leaf, name, key))
    return out


def hidden_openings(registry):
    """{(piece, opening key)} of the swinging openings whose leaf a gem row hangs on an exit the baked ways hide."""
    hidden = concealed()
    return {(name, key) for leaf, name, key in gem_leaves_of_rows(registry) if (leaf["room"], leaf["direction"]) in hidden}


def swinging(opening):
    return any("turn" in n for n in opening.get("nodes") or ())


def key_of(name, exit_key):
    return "%s %s" % (name, exit_key)


def load_sidecar():
    if not os.path.exists(SIDECAR):
        return {}
    with open(SIDECAR, encoding="utf-8") as handle:
        return json.load(handle)


def panels(name, piece, sidecar, wanted, dry=False):
    """Measures the panels of piece `name` into its gem block and `sidecar`; writes the registry line unless `dry`; [(exit key, line)]."""
    gem = piece.get("gem") or {}
    path = os.path.join(ROOT, piece["path"].replace("res://", ""))
    report = []
    for exit_key, opening in ((gem.get("leaves") or {}).get("openings") or {}).items():
        key = key_of(name, exit_key)
        sidecar.pop(key, None)
        opening.pop("panel", None)
        if not swinging(opening):
            report.append((exit_key, "slides: the wall's own faces, no panel"))
            continue
        if (name, exit_key) not in wanted:
            report.append((exit_key, "no gem row hangs it on a hidden exit: no panel"))
            continue
        got, arrays, why = measure(path, [n["node"] for n in opening["nodes"]], bool(piece.get("centre")))
        if got is not None:
            got["key"] = key
            opening["panel"] = got
            sidecar[key] = encode(arrays)
        report.append((exit_key, "%s: %s" % ({k: v for k, v in got.items() if k != "node"} if got else "none", why)))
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
    sidecar = load_sidecar()
    wanted = hidden_openings(registry)
    for name in names:
        for exit_key, line in panels(name, registry[name], sidecar, wanted, a.dry):
            print("%s %s: %s" % (name, exit_key, line))
    if not a.dry:
        with open(SIDECAR, "w", encoding="utf-8") as handle:
            json.dump(sidecar, handle, sort_keys=True, separators=(",", ":"))
            handle.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
