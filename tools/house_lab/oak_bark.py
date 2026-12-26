from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 1024
WRAP = 704
RADIUS = 144
CAP_Y = 864
CENTRES = (272, 752)


def mapping(section, radius, length, offset):
    ends = [[[round((centre + RADIUS * z / radius) / SIZE, 6), round((CAP_Y - RADIUS * y / radius) / SIZE, 6)]
             for z, y in section] for centre in CENTRES]
    levels = [round((8 + (WRAP - 16) * i / len(section)) / SIZE, 6) for i in range(len(section) + 1)]
    span = min(0.984, length / (9.12 * radius))
    start = round(0.008 + offset * (0.984 - span), 6)
    stop = round(start + span, 6)
    return ends + [[[start, a], [start, b], [stop, b], [stop, a]] for a, b in pairwise(levels)]


def surface():
    rng = np.random.default_rng(9705)
    y, x = np.indices((SIZE, SIZE), dtype=np.float32)

    def noise(w, h):
        values = rng.standard_normal((h, w), dtype=np.float32)
        return np.asarray(Image.fromarray(values).resize((SIZE, SIZE), Image.Resampling.BICUBIC))

    drift = 5 * noise(8, 14) + 2.2 * noise(23, 33) + noise(64, 105) + 0.6 * noise(190, 335)
    along = x + 7 * noise(19, 62) + 2 * noise(70, 190)
    across = y + drift
    relief = np.zeros_like(y)
    for length, width, strength in ((92, 15, 1.0), (38, 6, 0.53), (12, 2.5, 0.29)):
        u, v = along / length, across / width
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        points = rng.uniform(0.06, 0.94, (2, int(v.max()) + 4, int(u.max()) + 4)).astype(np.float32)
        first = np.full_like(u, 10)
        second = first.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                a, b = i + dx, j + dy
                d = np.hypot(u - a - points[0, b, a], v - b - points[1, b, a])
                second = np.minimum(second, np.maximum(first, d))
                first = np.minimum(first, d)
        relief += strength * np.minimum(1, (second - first) * 3.4) ** 0.55
    grain = noise(228, 860) * 6 + noise(810, 950) * 5
    light = 39 * relief - 45 - 39 * np.gradient(relief, axis=0) + grain + 10 * noise(17, 25)
    bark = np.array([80, 65, 51]) + light[..., None] + noise(14, 29)[..., None] * [1, 3, 5]
    for centre in CENTRES:
        a, b = x - centre, y - CAP_Y
        radius = np.hypot(a, b)
        r = np.hypot(a + rng.uniform(-12, 12), b + rng.uniform(-9, 9)) + 1.8 * noise(19, 19) + noise(89, 83) * 0.45
        angle = np.arctan2(b, a)
        rings = (0.5 + 0.5 * np.sin(1.47 * r + 2.9 * np.sin(r / 12))) ** 4
        tone = 13 - 32 * rings + 23 * (radius > 114) + grain + noise(30, 30) * 6
        for direction in rng.uniform(-np.pi, np.pi, 10):
            depth = rng.uniform(42, 127)
            crack = (angle - direction) * radius + drift * 0.34
            tone -= 90 * np.clip((radius - depth) * 0.035 - abs(crack), 0, 1)
        wood = np.array([152, 108, 68]) + tone[..., None]
        edge = np.clip((radius + 1.4 * noise(75, 96) - 131) / 2, 0, 1)[..., None]
        bark = bark * edge + wood * (1 - edge)
    return Image.fromarray(np.clip(bark, 9, 245).astype(np.uint8))


if __name__ == "__main__":
    surface().save(Path(__file__).resolve().parents[2] / "assets/house_parts/oak-bark.webp", quality=94, method=6)
