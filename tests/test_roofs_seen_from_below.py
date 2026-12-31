# tier: python
# guards: tools/house_lab/lorien_parts.py assets/house_parts/lorien
from __future__ import annotations

import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import part_mesh  # noqa: E402

LORIEN = ROOT / "assets" / "house_parts" / "lorien"
ROOFED = {"hall-forge": 3.4, "hall-pavilion": 4.6, "hall-celeborn": 5.0, "tower": 3.6}
EYE = 1.6


def crossings(surfaces: list[dict], x: float, z: float) -> list[tuple[float, float]]:
    found = []
    for each in surfaces:
        a, b, c = np.moveaxis(each["vertices"][each["triangles"]].astype(float), 1, 0)
        flat = np.cross(b - a, c - a)
        level = np.abs(flat[:, 1]) > 1e-9
        a, b, c, flat = a[level], b[level], c[level], flat[level]
        inside = np.ones(len(a), bool)
        for p, q in ((a, b), (b, c), (c, a)):
            turn = (q[:, 2] - p[:, 2]) * (x - p[:, 0]) - (q[:, 0] - p[:, 0]) * (z - p[:, 2])
            inside &= turn * np.sign(flat[:, 1]) >= 0.0
        high = a[:, 1] - (flat[:, 0] * (x - a[:, 0]) + flat[:, 2] * (z - a[:, 2])) / flat[:, 1]
        found += [(float(y), float(way)) for y, way in zip(high[inside], flat[inside, 1], strict=True)]
    return sorted(found)


def spots(reach: float, count: int = 40) -> list[tuple[float, float]]:
    turn = np.arange(count) * 2.399963
    far = reach * np.sqrt((np.arange(count) + 0.5) / count)
    return [(float(r * np.cos(t)), float(r * np.sin(t))) for r, t in zip(far, turn, strict=True)]


class SeenFromInside(unittest.TestCase):
    def test_a_roof_shows_its_underside_to_whoever_stands_under_it(self) -> None:
        for name, reach in ROOFED.items():
            surfaces = part_mesh.read(LORIEN / (name + ".glb"))
            for x, z in spots(reach):
                over = [way for y, way in crossings(surfaces, x, z) if y > EYE]
                self.assertTrue(over, (name, x, z))
                self.assertLess(over[0], 0.0, (name, x, z))

    def test_the_seams_of_a_deck_show_wood_and_never_the_ground(self) -> None:
        surfaces = part_mesh.read(LORIEN / "flet-deck.glb")
        for x, z in spots(6.0, 90):
            bed = [y for y, way in crossings(surfaces, x, z) if way > 0.0 and -0.05 < y < -0.02]
            self.assertTrue(bed, (x, z))


if __name__ == "__main__":
    unittest.main()
