from __future__ import annotations

import argparse
import json
import math
import os
import sys
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import itertools

from tools.house_lab import leaf_parts as F  # noqa: E402
from tools.house_lab import lorien_parts as L  # noqa: E402
from tools.house_lab import ring_parts as R  # noqa: E402

LONG, HIGH, DEEP = 4.0, 4.15, 0.56
FACE = -0.04
BACK = FACE - DEEP
SLIT_HALF, SLIT_LOW, SLIT_HIGH = 0.24, 1.15, 2.55
GATE_HALF_LONG, GATE_HIGH, GATE_DEEP = 2.2, 4.4, 0.7
CLEAR_HALF, CLEAR_TOP = 1.4, 3.41


def _planks(made: R.Part, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> None:
    span = x1 - x0
    count = max(1, round(span / 0.36))
    step = span / count
    for i in range(count):
        a = x0 + i * step + 0.006
        b = x0 + (i + 1) * step - 0.006
        if b - a < 0.05:
            continue
        made.box((a, y0, z0), (b, y1, z1), L.pale(made.rng, 0.94, 0.05), R.BASE, made.rng.uniform(0.0, 8.0), 0.014)


def _rails(made: R.Part, x0: float, x1: float, z0: float, z1: float) -> None:
    for y0, y1 in ((0.0, 0.26), (HIGH - 0.26, HIGH)):
        made.box((x0, y0, z0 - 0.03), (x1, y1, z1 + 0.03), L.pale(made.rng, 0.88, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.015)
    made.box((x0, HIGH - 0.32, z0 - 0.04), (x1, HIGH - 0.24, z1 + 0.04), L.silver(made.rng), R.OUTER, 0.5, 0.008)


def wall(name: str, half: float = LONG / 2) -> R.Part:
    made = R.Part(name)
    _planks(made, -half, half, 0.26, HIGH - 0.26, BACK, FACE)
    _rails(made, -half, half, BACK, FACE)
    for x in (-half + 0.12, half - 0.12):
        made.box((x - 0.12, 0.0, BACK - 0.04), (x + 0.12, HIGH, FACE + 0.04), L.pale(made.rng, 0.86, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.016)
    return made


def half_wall(name: str) -> R.Part:
    return wall(name, 1.0)


def slit(name: str) -> R.Part:
    made = R.Part(name)
    half = LONG / 2
    _planks(made, -half, -SLIT_HALF, 0.26, HIGH - 0.26, BACK, FACE)
    _planks(made, SLIT_HALF, half, 0.26, HIGH - 0.26, BACK, FACE)
    _planks(made, -SLIT_HALF, SLIT_HALF, 0.26, SLIT_LOW, BACK, FACE)
    _planks(made, -SLIT_HALF, SLIT_HALF, SLIT_HIGH, HIGH - 0.26, BACK, FACE)
    _rails(made, -half, half, BACK, FACE)
    for x in (-half + 0.12, half - 0.12):
        made.box((x - 0.12, 0.0, BACK - 0.04), (x + 0.12, HIGH, FACE + 0.04), L.pale(made.rng, 0.86, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.016)
    for x in (-SLIT_HALF - 0.06, SLIT_HALF + 0.06):
        made.box((x - 0.06, SLIT_LOW - 0.08, BACK - 0.03), (x + 0.06, SLIT_HIGH + 0.08, FACE + 0.03), L.silver(made.rng), R.OUTER, 1.2, 0.01)
    for y in (SLIT_LOW - 0.05, SLIT_HIGH + 0.05):
        made.box((-SLIT_HALF - 0.12, y - 0.05, BACK - 0.04), (SLIT_HALF + 0.12, y + 0.05, FACE + 0.04), L.silver(made.rng), R.OUTER, 1.5, 0.01)
    for x0, x1 in ((-half, -SLIT_HALF), (SLIT_HALF, half)):
        made.box((x0, 0.26, BACK + 0.06), (x1, HIGH - 0.26, FACE - 0.06), L.pale(made.rng, 0.7, 0.02), R.BASE, made.rng.uniform(0.0, 8.0), 0.0)
    return made


def corner(name: str) -> R.Part:
    made = R.Part(name)
    half = 0.31
    made.box((-half, 0.0, -half), (half, HIGH, half), L.pale(made.rng, 0.88, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.02)
    for y0, y1 in ((0.2, 0.34), (HIGH - 0.34, HIGH - 0.2)):
        made.box((-half - 0.03, y0, -half - 0.03), (half + 0.03, y1, half + 0.03), L.silver(made.rng), R.OUTER, 0.8, 0.01)
    return made


def gate(name: str) -> R.Part:
    made = R.Part(name)
    z0, z1 = -GATE_DEEP / 2, GATE_DEEP / 2
    for side in (-1, 1):
        a, b = sorted((side * CLEAR_HALF, side * GATE_HALF_LONG))
        _planks(made, a, b, 0.0, GATE_HIGH, z0, z1)
        jamb = side * (CLEAR_HALF + 0.14)
        made.box((jamb - 0.14, 0.0, z0 - 0.05), (jamb + 0.14, CLEAR_TOP + 0.24, z1 + 0.05), L.pale(made.rng, 0.85, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.02)
    _planks(made, -CLEAR_HALF, CLEAR_HALF, CLEAR_TOP + 0.22, GATE_HIGH, z0, z1)
    made.box((-CLEAR_HALF - 0.28, CLEAR_TOP, z0 - 0.06), (CLEAR_HALF + 0.28, CLEAR_TOP + 0.24, z1 + 0.06), L.pale(made.rng, 0.84, 0.03), R.BASE, 2.3, 0.02)
    made.box((-CLEAR_HALF - 0.28, CLEAR_TOP + 0.24, z0 - 0.07), (CLEAR_HALF + 0.28, CLEAR_TOP + 0.32, z1 + 0.07), L.silver(made.rng), R.OUTER, 2.7, 0.01)
    for a, b, low in ((-GATE_HALF_LONG + 0.008, -CLEAR_HALF, 0.0), (CLEAR_HALF, GATE_HALF_LONG - 0.008, 0.0), (-CLEAR_HALF, CLEAR_HALF, CLEAR_TOP + 0.22)):
        made.box((a, low, -0.02), (b, GATE_HIGH, 0.02), L.pale(made.rng, 0.62, 0.02), R.BASE, 3.1, 0.0)
    return made


def _almond(x: float, y: float, turn: float, long: float, wide: float) -> list:
    ahead = np.array((math.sin(turn), math.cos(turn)))
    side = np.array((ahead[1], -ahead[0]))
    start = np.array((x, y))
    shape = ((0.0, 0.0), (0.3, 0.8), (0.55, 1.0), (1.0, 0.0), (0.55, -1.0), (0.3, -0.8))
    return [tuple(start + ahead * long * u + side * wide * v) for u, v in shape]


def _raised(made: R.Part, outline: list, way: float, proud: float, tone: tuple) -> None:
    points = [np.array((x, y)) for x, y in outline]
    middle = sum(points) / len(points)
    z = way * proud
    inner = [middle + (p - middle) * 0.55 for p in points]
    ids = [made.vertex((*p, z), (0.0, 0.0, way), tone, R.OUTER, 1.3) for p in inner]
    for i in range(1, len(ids) - 1):
        made.turned([ids[0], ids[i], ids[i + 1]], np.array((0.0, 0.0, way)))
    for i, low in enumerate(points):
        k = (i + 1) % len(points)
        out = R.unit((*((low + points[k]) / 2 - middle), 0.0)) + (0.0, 0.0, way)
        corners = ((*low, way * 0.032), (*points[k], way * 0.032), (*inner[k], z), (*inner[i], z))
        made.turned([made.vertex(q, out, [c * 0.82 for c in tone], R.OUTER, 1.3) for q in corners], out)


def door_leaf(name: str) -> R.Part:
    made = R.Part(name)
    made.dirt = R.foot_dirt(0.35, 0.05, 0.4)
    half, top = 0.7, CLEAR_TOP
    boards = 5
    step = 2 * (half - 0.1) / boards
    for k in range(boards):
        a = -half + 0.1 + step * k
        made.box((a + 0.004, 0.08, -0.034), (a + step - 0.004, top - 0.08, 0.034), L.pale(made.rng, 0.9, 0.06), R.BASE, made.rng.uniform(0.0, 8.0), 0.012)
    for x0, x1 in ((-half, -half + 0.13), (half - 0.13, half)):
        made.box((x0, 0.0, -0.054), (x1, top, 0.054), L.pale(made.rng, 0.82, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.018)
    for y0, y1 in ((0.0, 0.3), (1.16, 1.34), (top - 0.2, top)):
        made.box((-half + 0.13, y0, -0.05), (half - 0.13, y1, 0.05), L.pale(made.rng, 0.82, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.016)
    for way in (1.0, -1.0):
        for y in (0.305, 1.135, 1.345, top - 0.225):
            made.box((-half + 0.135, y, min(way * 0.04, way * 0.058)), (half - 0.135, y + 0.022, max(way * 0.04, way * 0.058)),
                     L.silver(made.rng), R.OUTER, 0.6, 0.006)
        stem = [(0.11 * math.sin(k * 0.8), 1.45 + k * 0.158, way * 0.042) for k in range(11)]
        for a, b in itertools.pairwise(stem):
            _raised(made, [(a[0] - 0.018, a[1]), (a[0] + 0.018, a[1]), (b[0] + 0.018, b[1]), (b[0] - 0.018, b[1])], way, 0.048, L.silver(made.rng))
        for k in range(1, 10):
            x, y, _ = stem[k]
            side = 1.0 if k % 2 else -1.0
            _raised(made, _almond(x, y, side * 0.85, 0.3 - 0.008 * k, 0.062), way, 0.052, L.silver(made.rng))
        x, y, _ = stem[-1]
        _raised(made, _almond(x, y, 0.0, 0.34, 0.075), way, 0.056, L.silver(made.rng))
        for turn in (-0.95, 0.0, 0.95):
            _raised(made, _almond(0.0, 0.52, turn, 0.46 if turn == 0.0 else 0.38, 0.085), way, 0.052, L.silver(made.rng))
        for x in (-half + 0.065, half - 0.065):
            for y in (0.15, 1.25, top - 0.1):
                F.stud(made, x, y, way * 0.054, way, 0.022)
        F.pull(made, -half + 0.2, 1.62, way * 0.034, way, L.silver(made.rng))
    return made


def rail(name: str) -> R.Part:
    made = R.Part(name)
    half, top = 1.0, 1.0
    for x in (-half + 0.08, half - 0.08):
        made.box((x - 0.08, 0.0, -0.09), (x + 0.08, top, 0.09), L.pale(made.rng, 0.90, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.015)
        made.box((x - 0.09, top - 0.14, -0.10), (x + 0.09, top - 0.08, 0.10), L.silver(made.rng), R.OUTER, 0.7, 0.008)
    for x in (-0.5, 0.0, 0.5):
        made.box((x - 0.045, 0.0, -0.055), (x + 0.045, top - 0.06, 0.055), L.pale(made.rng, 0.93, 0.03), R.BASE, made.rng.uniform(0.0, 8.0), 0.012)
    made.box((-half, 0.0, -0.07), (half, 0.12, 0.07), L.pale(made.rng, 0.88, 0.03), R.BASE, 1.1, 0.012)
    made.box((-half, top - 0.10, -0.08), (half, top, 0.08), L.pale(made.rng, 0.90, 0.03), R.BASE, 1.7, 0.012)
    made.box((-half, top - 0.14, -0.085), (half, top - 0.10, 0.085), L.silver(made.rng), R.OUTER, 1.9, 0.008)
    return made


PARTS = {
    "guard-wall": wall,
    "guard-wall-half": half_wall,
    "guard-wall-slit": slit,
    "guard-corner": corner,
    "guard-gate": gate,
    "guard-rail": rail,
    "door-leaf": door_leaf,
}


def tower_roof_crown() -> dict:
    placements = [
        {
            "key": "eave/bed",
            "part": "roof_plane",
            "shape": "box",
            "role": "cutaway",
            "layer": "roof",
            "material": "carved_wood",
            "colour": "e4dfd2",
            "origin": [0.0, 4.35, 0.0],
            "size": [16.8, 0.4, 16.8],
            "yaw": 0.0,
            "pitch": 0.0,
        },
    ]
    tiers = [
        (4.55, 5.75, 8.6, 6.9),
        (5.75, 6.95, 6.9, 4.9),
        (6.95, 8.05, 4.9, 2.7),
        (8.05, 8.95, 2.7, 0.7),
    ]
    sides = 8
    for idx, (y0, y1, r0, r1) in enumerate(tiers):
        ym = round((y0 + y1) / 2.0, 4)
        dy = round((y1 - y0) / 2.0, 4)
        for k in range(sides):
            a0 = math.tau * k / sides
            a1 = math.tau * (k + 1) / sides
            pts = [
                [round(r0 * math.cos(a0), 4), -dy, round(r0 * math.sin(a0), 4)],
                [round(r0 * math.cos(a1), 4), -dy, round(r0 * math.sin(a1), 4)],
                [round(r1 * math.cos(a1), 4), dy, round(r1 * math.sin(a1), 4)],
                [round(r1 * math.cos(a0), 4), dy, round(r1 * math.sin(a0), 4)],
                [round((r0 - 0.25) * math.cos(a0), 4), -dy, round((r0 - 0.25) * math.sin(a0), 4)],
                [round((r0 - 0.25) * math.cos(a1), 4), -dy, round((r0 - 0.25) * math.sin(a1), 4)],
                [round(max(0.2, r1 - 0.25) * math.cos(a1), 4), dy, round(max(0.2, r1 - 0.25) * math.sin(a1), 4)],
                [round(max(0.2, r1 - 0.25) * math.cos(a0), 4), dy, round(max(0.2, r1 - 0.25) * math.sin(a0), 4)],
            ]
            xs = [p[0] for p in pts]
            zs = [p[2] for p in pts]
            placements.append({
                "key": "dome/tier-%d-%d" % (idx, k),
                "part": "roof_plane",
                "shape": "hull",
                "role": "cutaway",
                "layer": "roof",
                "material": "shingle",
                "colour": "d8dde2",
                "origin": [0.0, ym, 0.0],
                "size": [round(max(xs) - min(xs), 4), round(y1 - y0, 4), round(max(zs) - min(zs), 4)],
                "yaw": 0.0,
                "pitch": 0.0,
                "points": pts,
                "faces": [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]],
            })
    cap_r = 0.95
    cap_pts = []
    for y_off in (-0.1, 0.1):
        for k in range(sides):
            a = math.tau * k / sides
            cap_pts.append([round(cap_r * math.cos(a), 4), y_off, round(cap_r * math.sin(a), 4)])
    cap_faces = [list(range(sides)), list(range(2 * sides - 1, sides - 1, -1))]
    for k in range(sides):
        kn = (k + 1) % sides
        cap_faces.append([k, kn, sides + kn, sides + k])
    placements.append({
        "key": "dome/cap",
        "part": "roof_plane",
        "shape": "hull",
        "role": "cutaway",
        "layer": "roof",
        "material": "carved_wood",
        "colour": "e4dfd2",
        "origin": [0.0, 8.95, 0.0],
        "size": [round(2.0 * cap_r, 4), 0.2, round(2.0 * cap_r, 4)],
        "yaw": 0.0,
        "pitch": 0.0,
        "points": cap_pts,
        "faces": cap_faces,
    })
    placements.append({
        "key": "spire/finial",
        "part": "spire",
        "shape": "box",
        "role": "cutaway",
        "layer": "roof",
        "material": "carved_wood",
        "colour": "e6eaee",
        "origin": [0.0, 9.6, 0.0],
        "size": [0.42, 1.3, 0.42],
        "yaw": 0.0,
        "pitch": 0.0,
    })
    return {
        "key": "lorien-gate-tower",
        "family": "elven",
        "rooms": ["22046"],
        "size": [1, 1],
        "wall_top": HIGH,
        "frame": "space:lorien",
        "tall": 1.0,
        "placements": placements,
    }


def write_tower_crown(path: Path) -> None:
    doc = json.loads(path.read_text(encoding="utf-8"))
    doc["crowns"]["22046"] = tower_roof_crown()
    lines = ['{"schema":"%s","crowns":{' % doc["schema"]]
    keys = list(doc["crowns"])
    for i, key in enumerate(keys):
        comma = "," if i + 1 < len(keys) else ""
        lines.append('"%s":%s%s' % (key, json.dumps(doc["crowns"][key], separators=(",", ":")), comma))
    lines.append("}}")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Lorien mallorn-timber guard platform and watchtower wall kit pieces")
    parser.add_argument("--out", default=str(Path(__file__).resolve().parents[2] / "assets/house_parts/lorien"))
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in PARTS.items():
        rows, order = make(name).arrays()
        out_path = os.path.join(args.out, name + ".glb")
        with open(out_path, "wb") as handle:
            handle.write(R.glb(name, L.FLET, rows, order))
        print("lorien_guard_parts: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
