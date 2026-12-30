#!/usr/bin/env python3
"""Measure the cave-mouth frame models once (FEAT.224) and write their openings to data/props/mouth_frames.json.

Each model is one mesh in a GLB, its foot on y = 0 (the game loads the first mesh as it stands: CaveKit.loaded()). For the model's
front (`turn`: quarter turns about y that bring its mouth to face -z, the way the game's inset faces the room) a depth map is drawn
from the front: per point of a 5 cm grid over x and y, how far behind the model's front plane the rock first stands (none: open right
through). The opening is the run of points up from the middle of the foot whose rock stands RECESS or more behind the front (or none),
row by row, never a row whose run reaches the model's edge (the rays went round it, not through it). Its floor (the sill) is where the
opening's lowest open row starts; its depth is how far the rays go into it (the model's depth where it is open right through).

    python3 tools/mouth_frames_measure.py            # measure, print, write data/props/mouth_frames.json (keeps the rows' rules)
    python3 tools/mouth_frames_measure.py --maps DIR # also write each model's depth map as a picture into DIR

Pure Python and numpy; no Godot, no Blender. The rules of each row (kinds, pocket sizes) are kept from the file as it stands."""
from __future__ import annotations

import json
import math
import os
import struct
import sys

import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared.paths import ROOT  # noqa: E402

OUT = os.path.join(ROOT, "data", "props", "mouth_frames.json")
STEP = 0.05                 # units: the grid of the depth map
RECESS = 0.6                # share of the model's depth (or at least RECESS_LEAST units) a point's rock must stand behind the front to be open
RECESS_LEAST = 0.9

# id -> (asset path, quarter turns about +y that bring the mouth to face -z). The turns were read off the depth maps (--maps).
MODELS = {
    "urgent_cave_mouth_overhang_rock": ("res://assets/props/meshy-urgent/Cave_Mouth_Overhang_Rock.glb", None),
    "opening_rockface_cleft_mouth": ("res://assets/props/meshy-openings/Rockface_Cleft_Mouth.glb", None),
    "next_cave_mouth_rock_shoulder": ("res://assets/props/meshy-next/Cave_Mouth_Rock_Shoulder.glb", None),
    "p1_natural_rock_arch": ("res://assets/props/meshy-p1/Natural_Rock_Arch.glb", None),
    "way_cave_mouth_narrow": ("res://assets/props/meshy-ways/Way_Cave_Mouth_Narrow.glb", None),
    "way_cave_mouth_wide": ("res://assets/props/meshy-ways/Way_Cave_Mouth_Wide.glb", None),
    "way_cave_cleft_tall": ("res://assets/props/meshy-ways/Way_Cave_Cleft_Tall.glb", None),
    "opening_rockface_doorway_hewn": ("res://assets/props/meshy-openings/Rockface_Doorway_Hewn.glb", None),
    # the dressed-granite portal is open right through both ways: its stepped front (the relief round the opening) is turn 2, its flat back 0
    "urgent_dwarven_tunnel_portal": ("res://assets/props/meshy-urgent/Dwarven_Tunnel_Portal.glb", 2),
    # the carved dwarven doorway in its rock block: the knotwork lintel and pilasters are turn 2, the plain back 0
    "opening_rockface_doorway_dwarven": ("res://assets/props/meshy-openings/Rockface_Doorway_Dwarven.glb", 2),
    # the dwarven house's wide hewn gate, open right through, the same both ways: a great archway in a hill's face (MAPEDIT.1812)
    "dwarven_great_arch": ("res://assets/house_parts/dwarven/gate-wide.glb", 0),
}


def load(path):
    """The first mesh's vertices and triangles of a GLB (all its primitives), as the game takes it."""
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    base = 20 + n + 8

    def acc(i):
        a = j["accessors"][i]
        bv = j["bufferViews"][a["bufferView"]]
        o = base + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        dt = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(b[o:o + a["count"] * k * np.dtype(dt).itemsize], dt).reshape(-1, k)

    verts, tris, off = [], [], 0
    for prim in j["meshes"][0]["primitives"]:
        v = acc(prim["attributes"]["POSITION"]).astype(float)
        t = acc(prim["indices"]).reshape(-1, 3).astype(int) if "indices" in prim else np.arange(len(v)).reshape(-1, 3)
        verts.append(v)
        tris.append(t + off)
        off += len(v)
    return np.vstack(verts), np.vstack(tris)


def turned(v, turn):
    """Vertices turned `turn` quarter turns about +y (Godot's Basis(Vector3.UP, turn * PI / 2))."""
    a = turn * math.pi / 2.0
    c, s = math.cos(a), math.sin(a)
    x, y, z = v[:, 0], v[:, 1], v[:, 2]
    return np.stack([c * x + s * z, y, -s * x + c * z], 1)


def depth_map(v, t):
    """Per grid point (row from the foot up, column from -x): the least z of the mesh over it (inf: nothing), and the grid's origin."""
    lo, hi = v.min(0), v.max(0)
    cols = int(math.ceil((hi[0] - lo[0]) / STEP))
    rows = int(math.ceil((hi[1] - lo[1]) / STEP))
    zmap = np.full((rows, cols), np.inf)
    px = lo[0] + (np.arange(cols) + 0.5) * STEP
    py = lo[1] + (np.arange(rows) + 0.5) * STEP
    for tri in t:
        a, b, c = v[tri[0]], v[tri[1]], v[tri[2]]
        x0, x1 = min(a[0], b[0], c[0]), max(a[0], b[0], c[0])
        y0, y1 = min(a[1], b[1], c[1]), max(a[1], b[1], c[1])
        i0, i1 = max(int((x0 - lo[0]) / STEP - 0.5), 0), min(int((x1 - lo[0]) / STEP + 0.5) + 1, cols)
        j0, j1 = max(int((y0 - lo[1]) / STEP - 0.5), 0), min(int((y1 - lo[1]) / STEP + 0.5) + 1, rows)
        if i0 >= i1 or j0 >= j1:
            continue
        gx, gy = np.meshgrid(px[i0:i1], py[j0:j1])
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-12:
            continue
        l1 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / det
        l2 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / det
        l3 = 1.0 - l1 - l2
        inside = (l1 >= -1e-9) & (l2 >= -1e-9) & (l3 >= -1e-9)
        z = l1 * a[2] + l2 * b[2] + l3 * c[2]
        block = zmap[j0:j1, i0:i1]
        zmap[j0:j1, i0:i1] = np.where(inside & (z < block), z, block)
    return zmap, lo, hi


def opening(zmap, lo, hi):
    """The opening of a depth map (see the module's words): None, or its box and measures in the model's (turned) units."""
    rows, cols = zmap.shape
    depth = hi[2] - lo[2]
    behind = zmap - lo[2]
    is_open = behind >= max(RECESS * depth, RECESS_LEAST)
    # the column to climb: of the middle half's columns, the one whose open run from the foot (within the lowest quarter) is tallest
    best, start_col, start_row = 0, None, None
    for c in range(cols // 4, cols - cols // 4):
        r = 0
        while r < max(rows // 4, 1) and not is_open[r, c]:
            r += 1
        n = 0
        while r + n < rows and is_open[r + n, c]:
            n += 1
        if n > best:
            best, start_col, start_row = n, c, r
    if start_col is None or best * STEP < 0.8:
        return None
    runs = []
    for r in range(start_row, start_row + best):
        left = right = start_col
        while left - 1 >= 0 and is_open[r, left - 1]:
            left -= 1
        while right + 1 < cols and is_open[r, right + 1]:
            right += 1
        if left == 0 or right == cols - 1:
            if runs:
                break           # the run went round the model: the opening's crown is below
            continue
        runs.append((r, left, right))
    if not runs:
        return None
    x0 = lo[0] + min(left for _r, left, _x in runs) * STEP
    x1 = lo[0] + (max(right for _r, _x, right in runs) + 1) * STEP
    sill = lo[1] + runs[0][0] * STEP
    top = lo[1] + (runs[-1][0] + 1) * STEP
    height = top - sill
    # the clear width the way walks through: the narrowest run between a fifth and three fifths of the height
    walk = [(right - left + 1) * STEP for r, left, right in runs if 0.2 <= (lo[1] + r * STEP - sill) / max(height, 1e-6) <= 0.6]
    clear = min(walk) if walk else (x1 - x0)
    mid = [(lo[0] + (left + right + 1) * STEP / 2.0) for r, left, right in runs
           if 0.2 <= (lo[1] + r * STEP - sill) / max(height, 1e-6) <= 0.6] or [(x0 + x1) / 2.0]
    cells = np.zeros_like(is_open)
    for r, left, right in runs:
        cells[r, left:right + 1] = True
    inner = behind[cells]
    through = bool(np.isinf(inner).mean() > 0.5)
    deep = float(depth if through else np.median(inner[np.isfinite(inner)]))
    return {"x": [round(x0, 3), round(x1, 3)], "clear": round(clear, 3), "centre": round(float(np.median(mid)), 3),
            "sill": round(sill, 3), "top": round(top, 3), "depth": round(deep, 3), "through": through}, cells


def measure(path, turn):
    v, t = load(path)
    v = turned(v, turn)
    zmap, lo, hi = depth_map(v, t)
    found = opening(zmap, lo, hi)
    return v, zmap, lo, hi, found


def picture(zmap, lo, hi, cells, path):
    from PIL import Image
    depth = hi[2] - lo[2]
    d = np.where(np.isinf(zmap), depth, zmap - lo[2]) / max(depth, 1e-6)
    rgb = np.stack([d * 255, d * 255, d * 255], -1).astype(np.uint8)
    if cells is not None:
        rgb[cells] = (rgb[cells] * 0.5 + np.array([200, 40, 40]) * 0.5).astype(np.uint8)
    Image.fromarray(rgb[::-1]).resize((zmap.shape[1] * 3, zmap.shape[0] * 3), Image.NEAREST).save(path)


def best_turn(path):
    """The quarter turn whose front holds the tallest opening (the model's mouth)."""
    best = None
    for turn in range(4):
        _v, _z, _lo, _hi, found = measure(path, turn)
        if found is None:
            continue
        o = found[0]
        score = (o["top"] - o["sill"]) * (o["x"][1] - o["x"][0])
        if best is None or score > best[1]:
            best = (turn, score)
    return best[0] if best else 0


def main():
    maps = sys.argv[sys.argv.index("--maps") + 1] if "--maps" in sys.argv else ""
    old = {}
    if os.path.exists(OUT):
        old = {r["id"]: r for r in json.load(open(OUT)).get("frames", [])}
    rows = []
    for mid, (res, turn) in MODELS.items():
        path = os.path.join(ROOT, res[len("res://"):])
        if turn is None:
            turn = best_turn(path)
        v, zmap, lo, hi, found = measure(path, turn)
        o, cells = found if found else (None, None)
        row = dict(old.get(mid, {}))
        row.update({"id": mid, "path": res, "turn": turn,
                    "bounds": {"x": [round(lo[0], 3), round(hi[0], 3)], "y": [round(lo[1], 3), round(hi[1], 3)],
                               "z": [round(lo[2], 3), round(hi[2], 3)]},
                    "opening": o})
        rows.append(row)
        print(mid, "turn", turn, json.dumps(o))
        if maps:
            os.makedirs(maps, exist_ok=True)
            picture(zmap, lo, hi, cells, os.path.join(maps, mid + ".png"))
    doc = json.load(open(OUT)) if os.path.exists(OUT) else {}
    doc["frames"] = rows
    with open(OUT, "w") as handle:
        json.dump(doc, handle, indent="\t", ensure_ascii=False)
        handle.write("\n")


if __name__ == "__main__":
    main()
