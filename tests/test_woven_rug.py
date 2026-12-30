"""The Bree rug must have only one visible top as the camera turns."""

import unittest
from pathlib import Path

import numpy as np

from tools.meshy_kit.drop_floaters import read_accessor, read_glb

RUG = Path(__file__).resolve().parents[1] / "assets/props/meshy-visuals-b1/Woven_Rug_Floor.glb"


def top_samples(path):
    doc, binary = read_glb(path)
    triangles = []
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            points = np.asarray(read_accessor(doc, binary, primitive["attributes"]["POSITION"]), float)
            indices = np.asarray(read_accessor(doc, binary, primitive["indices"]), int).reshape(-1, 3)
            triangles.extend(points[indices])
    corners = np.asarray(triangles)
    bounds = corners.reshape(-1, 3)
    length = np.ptp(bounds, axis=0).max()
    x, z = np.mgrid[0:48, 0:48].reshape(2, -1)
    x, z = bounds.min(axis=0)[[0, 2], None] + np.ptp(bounds, axis=0)[[0, 2], None] * (
        np.array([x + 0.37, z + 0.61]) / 48
    )
    hits = [[] for _ in x]
    for a, b, c in corners:
        u, v = b - a, c - a
        area = u[2] * v[0] - u[0] * v[2]
        if area <= 0:
            continue
        s = ((z - a[2]) * v[0] - (x - a[0]) * v[2]) / area
        t = ((x - a[0]) * u[2] - (z - a[2]) * u[0]) / area
        for i in np.flatnonzero((s > 0) & (t > 0) & (s + t < 1)):
            hits[i].append((a[1] + s[i] * u[1] + t[i] * v[1]) / length)
    return [sorted(sample) for sample in hits if sample]


class WovenRug(unittest.TestCase):
    def test_no_close_upward_sheets(self):
        samples = top_samples(RUG)
        self.assertGreater(len(samples), 48 * 48 // 2)
        self.assertEqual(sum(any(b - a < 0.002 for a, b in zip(row, row[1:])) for row in samples), 0)
