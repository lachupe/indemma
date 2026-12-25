#!/usr/bin/env python3
"""Reads the captures of tools/floor_layers_probe.gd: for one room, the top surface drawn at points of its rectangle with everything shown
(all), the land hidden (no_land: the room's floor and walls) and the room grounds hidden (no_floor: the land and walls), so that the height
of the floor as drawn and of the land as drawn are read side by side at the same points.

    python3 tools/floor_layers.py DIR/ROOM [--step=0.5] [--margin=1.0]
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.shared import grid  # noqa: E402

CELL = grid.CELL_UNITS


def parse_rect(text):
    numbers = [float(n) for n in re.findall(r"-?\d+\.?\d*(?:e-?\d+)?", text.replace("Rect2", ""))]
    return numbers[:4]


def world_points(info, image):
    wide, deep = info["size"]
    c = info["projection"]
    m = np.array([[c[0], c[4], c[8], c[12]], [c[1], c[5], c[9], c[13]], [c[2], c[6], c[10], c[14]], [c[3], c[7], c[11], c[15]]], dtype=np.float64)
    inv = np.linalg.inv(m)
    uu, vv = np.meshgrid(np.arange(wide), np.arange(deep))
    ndc_x = (uu + 0.5) / wide * 2.0 - 1.0
    ndc_y = 1.0 - (vv + 0.5) / deep * 2.0
    p = np.stack([ndc_x.ravel(), ndc_y.ravel(), np.zeros(ndc_x.size), np.ones(ndc_x.size)])
    v = inv @ p
    v = (v[:3] / v[3]).T
    rgb = np.asarray(image.convert("RGB")).astype(np.int64)
    depth = ((rgb[:, :, 0] << 16) | (rgb[:, :, 1] << 8) | rgb[:, :, 2]).astype(np.float64).ravel() / float(info["scale"])
    b = info["basis"]
    basis = np.array([b[0:3], b[3:6], b[6:9]]).T
    o = np.array(info["origin_xyz"])
    along = np.stack([v[:, 0], v[:, 1], -depth], axis=1) if info.get("ortho") else v * (depth / np.maximum(-v[:, 2], 1e-9))[:, None]
    local = along
    return local @ basis.T + o, depth


def top_heights(points, depth, west, east, north, south, step):
    nx = int(round((east - west) / step))
    nz = int(round((south - north) / step))
    grid = np.full((nz, nx), np.nan)
    ix = np.floor((points[:, 0] - west) / step).astype(int)
    iz = np.floor((points[:, 2] - north) / step).astype(int)
    ok = (ix >= 0) & (ix < nx) & (iz >= 0) & (iz < nz) & (depth > 0.5) & (depth < 4000)
    for k in np.nonzero(ok)[0]:
        y = points[k, 1]
        cur = grid[iz[k], ix[k]]
        if np.isnan(cur) or y > cur:
            grid[iz[k], ix[k]] = y
    return grid


def main():
    folder = Path(sys.argv[1])
    step = 0.5
    margin = 1.0
    for arg in sys.argv[2:]:
        if arg.startswith("--step="):
            step = float(arg[7:])
        if arg.startswith("--margin="):
            margin = float(arg[9:])
    meta = json.loads((folder / "meta.json").read_text())
    ox, oy = meta["origin"]
    rx, ry, rw, rh = parse_rect(meta["rect"])
    west = (rx - ox) * CELL + margin
    east = (rx + rw - ox) * CELL - margin
    north = -(ry + rh - oy) * CELL + margin
    south = -(ry - oy) * CELL - margin
    print("room %s rect cells %.4f,%.4f %.4f x %.4f; world x %.2f..%.2f z %.2f..%.2f (margin %.1f)" % (meta["room"], rx, ry, rw, rh, west, east, north, south, margin))
    by_pose = {}
    for info in meta["poses"]:
        name = info["name"]
        pose = name.rsplit("_", 1)[0] if info["state"] == "all" else name[: -(len(info["state"]) + 1)]
        by_pose.setdefault(pose, {})[info["state"]] = info
    for pose, states in sorted(by_pose.items()):
        grids = {}
        for state, info in states.items():
            image = Image.open(folder / ("%s.d.png" % info["name"]))
            points, depth = world_points(info, image)
            grids[state] = top_heights(points, depth, west, east, north, south, step)
        a, nl, nf = grids["all"], grids["no_land"], grids["no_floor"]
        both = ~np.isnan(a) & ~np.isnan(nl) & ~np.isnan(nf)
        if not both.any():
            print(pose, "no samples", "ortho", states["all"].get("ortho"))
            continue
        floor_h = nl[both]
        land_h = nf[both]
        seen = a[both]
        print("%s samples %d ortho %s" % (pose, both.sum(), states["all"].get("ortho")))
        print("  floor as drawn (land hidden): min %.3f max %.3f mean %.3f" % (floor_h.min(), floor_h.max(), floor_h.mean()))
        print("  land as drawn (floor hidden): min %.3f max %.3f mean %.3f" % (land_h.min(), land_h.max(), land_h.mean()))
        diff = land_h - floor_h
        print("  land minus floor: min %.3f max %.3f; land above floor by >0.02 at %d of %d samples, by >0.1 at %d" % (
            diff.min(), diff.max(), int((diff > 0.02).sum()), both.sum(), int((diff > 0.1).sum())))
        shows_land = both.copy()
        shows_land[both] = (np.abs(seen - land_h) < 0.03) & (np.abs(seen - floor_h) >= 0.03)
        print("  everything shown agrees with the land (not the floor) at %d samples" % int(shows_land.sum()))
        nz, nx = a.shape
        for j in range(nz):
            row = []
            for i in range(nx):
                if not both[j, i]:
                    row.append("   .  ")
                else:
                    row.append("%+5.2f%s" % (nf[j, i] - nl[j, i], "L" if shows_land[j, i] else " "))
            print("  z%02d " % j + "".join(row))


if __name__ == "__main__":
    main()
