from __future__ import annotations

from collections import Counter
from math import cos, pi
from pathlib import Path

import numpy as np
from PIL import Image

from tools.house_lab.small_form import placed

ROOT = Path(__file__).resolve().parents[2]
CLAY_PICTURE = ROOT / "assets/house_parts/bree/red-clay-ceiling.png"


def dome_grid(bounds, spring, rise, steps):
    x0, z0, x1, z1 = bounds
    points = []
    for i in range(steps + 1):
        u = 2 * i / steps - 1
        for j in range(steps + 1):
            v = 2 * j / steps - 1
            arch = (max(0.0, cos(u * pi / 2) * cos(v * pi / 2)) ** 0.55
                    if 0 < i < steps and 0 < j < steps else 0.0)
            points.append([x0 + (x1 - x0) * i / steps, spring + rise * arch,
                           z0 + (z1 - z0) * j / steps])
    at = lambda i, j: i * (steps + 1) + j
    faces = []
    for i in range(steps):
        for j in range(steps):
            a, b, c, d = at(i, j), at(i, j+1), at(i+1, j+1), at(i+1, j)
            faces.extend([[a, b, c], [a, c, d]])
    return points, faces


def shell_panels(bounds, spring, rise, steps, depth=0.16):
    points, faces = dome_grid(bounds, spring, rise, steps)
    outer = Counter(tuple(sorted((a, b))) for face in faces for a, b in zip(face, face[1:] + face[:1], strict=True))
    for face in faces:
        top = [points[i] for i in face]
        panel = top + [[x, y - depth, z] for x, y, z in top]
        held = [[0, 1, 2], [5, 4, 3]]
        for i in range(3):
            j = (i + 1) % 3
            if outer[tuple(sorted((face[i], face[j])))] == 1:
                held.append([j, i, 3 + i, 3 + j])
        yield panel, held


def roof_bounds(ground):
    points = []
    for row in ground:
        if row["part"] not in ("wall", "wall_half", "plain_end", "post_outside"):
            continue
        x, y, z = (s / 2 for s in row["size"])
        points.extend(placed(row, [[sx * x, sy * y, sz * z] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]))
    return [round(f(p[i] for p in points), 4) for f in (min, max) for i in (0, 2)]


def replace_roof(crown, spec):
    bounds = roof_bounds(crown["miniature_ground"])
    x0, z0, x1, z1 = bounds
    low = crown["wall_top"] - 0.05
    spring, rise = spec["spring"], spec["rise"]
    if low >= spring:
        raise ValueError(f"{crown['key']}: dome spring {spring} below wall top {low}")
    colour = spec.get("colour", "")
    material = spec["covering"]
    depth = 0.32
    spans = [(x0, z0, x1, z0 + depth), (x0, z1 - depth, x1, z1),
             (x0, z0 + depth, x0 + depth, z1 - depth), (x1 - depth, z0 + depth, x1, z1 - depth)]
    roof = []
    for i, (a, b, c, d) in enumerate(spans):
        roof.append({"key": f"dome/drum-{i}", "part": "roof_plane", "shape": "box", "role": "exterior", "layer": "roof",
                     "ground": False, "origin": [(a + c) / 2, (low + spring) / 2, (b + d) / 2],
                     "size": [c - a, spring - low, d - b], "yaw": 0.0, "pitch": 0.0,
                     "material": crown["finish"]["material"], "colour": crown["finish"]["colour"]})
    for index, (points, faces) in enumerate(shell_panels(bounds, spring, rise, 8)):
        points = [[round(v, 4) for v in p] for p in points]
        low_point = [min(p[k] for p in points) for k in range(3)]
        high_point = [max(p[k] for p in points) for k in range(3)]
        roof.append({"key": f"dome/cap-{index}", "part": "roof_plane", "shape": "hull", "role": "exterior", "layer": "roof",
                     "ground": False, "origin": [0.0, 0.0, 0.0],
                     "size": [round(b - a, 4) for a, b in zip(low_point, high_point, strict=True)],
                     "yaw": 0.0, "pitch": 0.0, "material": material, "colour": colour,
                     "points": points, "faces": faces})
    crown["placements"] = [p for p in crown["placements"] if p["layer"] != "roof"] + roof
    crown["dome"] = dict(bounds=bounds, spring=spring, rise=rise, material=material, colour=colour)
    if spec.get("hillside_crown"):
        crown["hillside_crown"] = True
    return crown


def make_clay_picture(path=CLAY_PICTURE):
    size = 256
    rng = np.random.default_rng(117696)
    grain = np.zeros((size, size), dtype=np.float64)
    for cells, scale in ((8, 7.0), (32, 3.0), (128, 1.6)):
        noise = Image.fromarray(rng.integers(0, 256, (cells, cells), dtype=np.uint8))
        grain += (np.asarray(noise.resize((size, size), Image.Resampling.BICUBIC), np.float64) / 127.5 - 1) * scale
    grain += rng.normal(0.0, 0.75, (size, size))
    rgb = np.array([202, 76, 49]) + grain[:, :, None] * np.array([1.0, 0.7, 0.55])
    Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).save(path)


if __name__ == "__main__":
    make_clay_picture()
