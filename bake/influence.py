#!/usr/bin/env python3
"""How far does an edit reach? Two bake folders A (before) and B (after) and the room the edit was made at (FEAT.163 step 3).

    python3 bake/influence.py A B --room=ID [--json] [--worst=N]

Per output raster (height_fine, height, classes, ground, faces, cuts, rock, paint*, the water's level) and per room floor
(heights.json), the difference |B - A| as a function of the distance from the edited room's centre, in map cells (one room = one cell;
height_fine has 8 points a cell, the coarse rasters 2):
  * the rings 0-1, 1-2, 2-4, 4-8, 8-16, 16-32 and >32 cells: how many points differ and the largest |difference| in each;
  * the reach: the largest distance of a point whose |difference| is at or over each tolerance. Heights and water levels are in
    world units (tolerances 0.01 and 0.001; height files are float16, whose step at 32 units and over is 0.0156, so any change there
    is at least that); the 8-bit rasters (classes, ground, faces, cuts, rock, paint) in raw steps (16 and 1).
A water point wet in one bake and dry in the other counts as an infinite difference (`wet/dry`).
`reach` is None when nothing differs at that tolerance. Output: a text table, or JSON with --json.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402
from bake import world_io  # noqa: E402
from bake.grid import FINE  # noqa: E402

RINGS = [(0, 1), (1, 2), (2, 4), (4, 8), (8, 16), (16, 32), (32, None)]
FLOAT_TOLERANCES = (0.01, 0.001)
BYTE_TOLERANCES = (16, 1)
FAR = 5                                 # farthest changed points listed a raster
# name: (file, how it is read, channels, points a cell, origin (west, north) in cells or None for the world box)
RASTERS = {
    "height_fine": ("height_fine.bin", "f16zstd", 1, 8, None),
    "height": ("height.bin", "f16deflate", 1, 2, None),
    "classes": ("classes.bin", "u8", 4, 2, None),
    "ground": ("ground.bin", "u8", 3, 2, None),
    "faces": ("faces.bin", "u8", 2, 2, None),
    "rock": ("rock.bin", "u8", 2, 2, None),
    "cuts": ("cuts.bin", "u8", 1, 8, None),
    "paint": ("paint.bin", "u8", 4, 8, "paint"),
    "paint_ways": ("paint_ways.bin", "u8", 4, 8, "paint"),
    "paint_classes": ("paint_classes.bin", "u8", 4, 2, "paint"),
}


def json_of(folder, name):
    return store_paths.read_json(os.path.join(folder, name))


def decode(path, how, channels, width, height):
    """The raster's array (rows, columns[, channels]) or None where the file or its size does not fit."""
    if not os.path.exists(path):
        return None
    folder, file = os.path.split(path)
    try:
        if how == "f16zstd":
            spec = {"file": file, "codec": "zstd", "width": width, "height": height}
            return world_io.read_fine_grid(folder, {"height_fine": spec})
        spec = {"file": file, "width": width, "height": height}
        return world_io.read_raster(folder, spec, "<f2" if how.startswith("f16") else np.uint8, channels if channels > 1 else None)
    except ValueError:
        return None


def world_origin(folder):
    """(west, north, width cells, height cells) of the world box and the paint's cells (west, south, east, north)."""
    world = json_of(folder, "world.json")
    box = world["box"]
    paint = world.get("surface", {}).get("paint", {}).get("cells")
    return box, paint


def water_levels(folder, width, height):
    """water.bin's runs as a level raster over the fine points (NaN dry), or None."""
    runs = world_io.read_runs(folder)
    if runs is None or not os.path.exists(os.path.join(folder, "water.json")):
        return None
    level = {r["id"]: r["level"] for r in json_of(folder, "water.json")["reaches"]}
    out = np.full((height, width), np.nan, np.float32)
    for row, first, length, reach in runs:
        out[row, first:first + length] = level.get(int(reach), np.nan)
    return out


def load_rasters(folder):
    """{name: (array, points a cell, (west, north))} for every raster the folder has."""
    box, paint = world_origin(folder)
    cells_w = box["east"] - box["west"] + 1
    cells_h = box["north"] - box["south"] + 1
    out = {}
    for name, (file, how, channels, per_cell, origin) in RASTERS.items():
        if origin == "paint":
            if not paint:
                continue
            west, north = paint[0], paint[3]
            width, height = (paint[2] - paint[0] + 1) * per_cell, (paint[3] - paint[1] + 1) * per_cell
        else:
            west, north = box["west"], box["north"]
            width, height = cells_w * per_cell, cells_h * per_cell
        array = decode(os.path.join(folder, file), how, channels, width, height)
        if array is not None:
            out[name] = (array, per_cell, (west, north))
    level = water_levels(folder, cells_w * FINE, cells_h * FINE)
    if level is not None:
        out["water_level"] = (level, FINE, (box["west"], box["north"]))
    return out


def delta_of(a, b):
    """|b - a| per point (the largest over the channels); a point wet in one and dry in the other (NaN in one) is inf."""
    a = np.asarray(a)
    b = np.asarray(b)
    if a.dtype == np.uint8:
        d = np.abs(a.astype(np.int16) - b.astype(np.int16))
    else:
        a = a.astype(np.float32)
        b = b.astype(np.float32)
        d = np.abs(b - a)
        d = np.where(np.isnan(a) & np.isnan(b), 0.0, np.where(np.isnan(a) | np.isnan(b), np.inf, d))
    return d.max(axis=-1) if d.ndim == 3 else d


def ring_of(distance):
    for index, (low, high) in enumerate(RINGS):
        if distance >= low and (high is None or distance < high):
            return index
    return len(RINGS) - 1


def ring_label(index):
    low, high = RINGS[index]
    return f">{low}" if high is None else f"{low}-{high}"


def ring_table(delta, per_cell, origin, center, tolerances):
    """The reach of a difference raster: {changed, max, rings: [{ring, changed, max}], reach: {tolerance: cells or None}}.
    `origin` is the (west, north) cell of the raster's first point, `center` the (x, y) cell position of the edit (a room's centre,
    in cells, y up); distances are in cells."""
    rows, cols = np.nonzero(delta > 0)
    out = {"changed": int(rows.size), "max": 0.0, "rings": [], "reach": {}}
    if rows.size == 0:
        out["rings"] = [{"ring": ring_label(i), "changed": 0, "max": 0.0} for i in range(len(RINGS))]
        out["reach"] = {t: None for t in tolerances}
        out["reach_99"] = {t: None for t in tolerances}
        out["beyond_32"] = {t: 0 for t in tolerances}
        out["far"] = []
        return out
    x = origin[0] + (cols + 0.5) / per_cell
    y = origin[1] - (rows + 0.5) / per_cell
    distance = np.hypot(x - center[0], y - center[1])
    values = delta[rows, cols].astype(np.float64)
    out["max"] = float(values.max())
    edges = [r[0] for r in RINGS]
    index = np.searchsorted(edges, distance, side="right") - 1
    for i in range(len(RINGS)):
        mask = index == i
        out["rings"].append({"ring": ring_label(i), "changed": int(mask.sum()), "max": float(values[mask].max()) if mask.any() else 0.0})
    for tolerance in tolerances:
        mask = values >= tolerance
        out["reach"][tolerance] = round(float(distance[mask].max()), 2) if mask.any() else None
        # the footprint without the stray points: where 99% of the points at the tolerance lie, and how many stand past 32 cells
        out.setdefault("reach_99", {})[tolerance] = round(float(np.percentile(distance[mask], 99)), 2) if mask.any() else None
        out.setdefault("beyond_32", {})[tolerance] = int((distance[mask] >= 32).sum())
    # the farthest changed points: where the far changes stand (cells, y up)
    far = np.argsort(-distance)[:FAR]
    out["far"] = [{"distance": round(float(distance[k]), 1), "x": round(float(x[k]), 2), "y": round(float(y[k]), 2),
                   "delta": float(values[k])} for k in far]
    return out


def room_centers(folder):
    """{room: (cx, cy)} in cells of the rooms heights.json holds, from each core (fine points, rows north to south)."""
    box = json_of(folder, "world.json")["box"]
    rooms = json_of(folder, "heights.json")["rooms"]
    out = {}
    for room, entry in rooms.items():
        if "core" not in entry:
            continue
        i0, i1, j0, j1 = entry["core"]
        out[room] = (box["west"] + (i0 + i1) / 2 / FINE, box["north"] - (j0 + j1) / 2 / FINE)
    return out


def floor_table(folder_a, folder_b, center):
    """Every room's floor in heights.json (and the `fixed` floors): the difference by the room's distance from `center`."""
    ha, hb = json_of(folder_a, "heights.json"), json_of(folder_b, "heights.json")
    centers = room_centers(folder_b)
    rows = []
    for room, entry in hb["rooms"].items():
        other = ha["rooms"].get(room)
        if other is None or room not in centers:
            continue
        d = abs(entry["floor"] - other["floor"])
        distance = float(np.hypot(centers[room][0] - center[0], centers[room][1] - center[1]))
        rows.append((room, d, distance))
    delta = np.array([r[1] for r in rows], np.float64)
    dist = np.array([r[2] for r in rows])
    out = {"rooms": len(rows), "changed": int((delta > 0).sum()), "max": float(delta.max()) if rows else 0.0, "rings": [], "reach": {}}
    index = np.searchsorted([r[0] for r in RINGS], dist, side="right") - 1
    for i in range(len(RINGS)):
        mask = index == i
        out["rings"].append({"ring": ring_label(i), "rooms": int(mask.sum()), "changed": int((delta[mask] > 0).sum()),
                             "max": float(delta[mask].max()) if mask.any() else 0.0})
    for tolerance in FLOAT_TOLERANCES:
        mask = delta >= tolerance
        out["reach"][tolerance] = round(float(dist[mask].max()), 2) if mask.any() else None
    far = sorted(((r[2], r[0], r[1]) for r in rows if r[1] >= FLOAT_TOLERANCES[0]), reverse=True)
    out["farthest"] = [{"room": r, "distance": round(d, 1), "delta": round(v, 4)} for d, r, v in far[:10]]
    return out


def measure(folder_a, folder_b, room, worst=0):
    """The whole study as one dict: {room, center, rasters: {name: table}, floors: table}."""
    centers = room_centers(folder_a)
    if room not in centers:
        raise SystemExit(f"influence: room {room} has no floor in {folder_a}/heights.json")
    center = centers[room]
    a, b = load_rasters(folder_a), load_rasters(folder_b)
    report = {"room": room, "center": center, "rasters": {}, "floors": floor_table(folder_a, folder_b, center)}
    for name in a:
        if name not in b:
            report["rasters"][name] = {"missing_in_B": True}
            continue
        tolerances = BYTE_TOLERANCES if a[name][0].dtype == np.uint8 else FLOAT_TOLERANCES
        table = ring_table(delta_of(a[name][0], b[name][0]), a[name][1], a[name][2], center, tolerances)
        table["tolerances"] = list(tolerances)
        report["rasters"][name] = table
    return report


def show(report):
    lines = [f"edit at room {report['room']}, centre cell ({report['center'][0]:.1f}, {report['center'][1]:.1f})"]
    for name, table in report["rasters"].items():
        if table.get("missing_in_B"):
            lines.append(f"{name}: missing in B")
            continue
        reach = ", ".join(f">={t}: {table['reach'][t]}" for t in table["tolerances"])
        lines.append(f"{name}: {table['changed']} points differ, max {table['max']:.4g}; reach (cells) {reach}; 99% within "
                     + ", ".join(f"{table['reach_99'][t]}" for t in table["tolerances"]) + "; past 32: "
                     + ", ".join(f"{table['beyond_32'][t]}" for t in table["tolerances"]))
        lines.append("    " + "  ".join(f"{r['ring']}:{r['max']:.4g}({r['changed']})" for r in table["rings"]))
        for far in table.get("far", [])[:3]:
            lines.append(f"    far: {far['distance']} cells at ({far['x']}, {far['y']}), {far['delta']:.4g}")
    f = report["floors"]
    reach = ", ".join(f">={t}: {f['reach'][t]}" for t in FLOAT_TOLERANCES)
    lines.append(f"room floors: {f['changed']} of {f['rooms']} differ, max {f['max']:.4g}; reach (cells) {reach}")
    lines.append("    " + "  ".join(f"{r['ring']}:{r['max']:.4g}({r['changed']}/{r['rooms']})" for r in f["rings"]))
    for far in f["farthest"]:
        lines.append(f"    far: room {far['room']} {far['distance']} cells, {far['delta']}")
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("a")
    parser.add_argument("b")
    parser.add_argument("--room", required=True)
    parser.add_argument("--json", action="store_true")
    arguments = parser.parse_args(argv)
    report = measure(arguments.a, arguments.b, arguments.room)
    print(json.dumps(report, indent=1) if arguments.json else show(report))
    return 0


if __name__ == "__main__":
    sys.exit(main())
