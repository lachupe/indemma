from __future__ import annotations

import json
import math
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy_kit"))
import bridge_walk  # noqa: E402


def box(lo, hi):
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    points = [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]
    faces = [(4, 7, 6), (4, 6, 5), (0, 1, 2), (0, 2, 3), (0, 4, 5), (0, 5, 1), (2, 6, 7), (2, 7, 3), (1, 5, 6), (1, 6, 2), (0, 3, 7), (0, 7, 4)]
    return np.array(points, float), np.array(faces, np.int64)


def joined(*parts):
    points, faces, base = [], [], 0
    for p, f in parts:
        points.append(p)
        faces.append(f + base)
        base += len(p)
    return np.concatenate(points), np.concatenate(faces)


def trunk(length, radius, sides=48):
    points, faces = [], []
    for k in range(sides):
        a = 2 * math.pi * k / sides
        points += [(-length / 2, radius + radius * math.sin(a), radius * math.cos(a)), (length / 2, radius + radius * math.sin(a), radius * math.cos(a))]
    for k in range(sides):
        i, j = 2 * k, 2 * ((k + 1) % sides)
        faces += [(i, j + 1, j), (i, i + 1, j + 1)]
    return np.array(points, float), np.array(faces, np.int64)


class BridgeWalkMeasure(unittest.TestCase):
    def test_parapets_bound_the_roadway(self):
        deck = box((-8, 0, -1.5), (8, 0.5, 1.5))
        left = box((-8, 0.5, -1.5), (8, 1.4, -1.2))
        right = box((-8, 0.5, 1.2), (8, 1.4, 1.5))
        walk = bridge_walk.measure_mesh(*joined(deck, left, right))
        self.assertLessEqual(walk["width"], 2.4 + 2 * bridge_walk.ACROSS_STEP)
        self.assertGreaterEqual(walk["width"], 2.4 - 2 * bridge_walk.ACROSS_STEP)
        self.assertAlmostEqual(walk["top"], 0.5, places=2)
        self.assertLess(abs(walk["across"]), bridge_walk.ACROSS_STEP * 2)

    def test_a_round_trunk_is_walked_on_its_top_only(self):
        walk = bridge_walk.measure_mesh(*trunk(16.0, 1.8))
        self.assertLess(walk["width"], 2 * 1.8 * math.sin(math.acos(bridge_walk.UP_FACING)) + 2 * bridge_walk.ACROSS_STEP)
        self.assertAlmostEqual(walk["top"], 3.6, delta=0.15)

    def test_an_arch_is_level_only_near_its_crown(self):
        parts = []
        for k in range(32):
            x0 = -8 + k * 0.5
            rise = 3.0 * math.sin(math.pi * (x0 + 0.25 + 8) / 16)
            parts.append(box((x0, 0, -1), (x0 + 0.5, rise, 1)))
        walk = bridge_walk.measure_mesh(*joined(*parts))
        self.assertLess(walk["level"][1] - walk["level"][0], 16.0 * 0.6)
        self.assertLessEqual(max(walk["profile"]) - min(walk["profile"]), 3.0)
        self.assertGreater(walk["top"], walk["profile"][0])


class BridgeWalkRecords(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(bridge_walk.PIECES_FILE, encoding="utf-8") as handle:
            cls.pieces = json.load(handle)["pieces"]

    def test_every_bridge_model_has_a_walk_from_its_own_model(self):
        for piece in sorted(bridge_walk.bridge_pieces()):
            entry = self.pieces.get(piece)
            if entry is None:
                continue
            with self.subTest(piece=piece):
                self.assertIn("walk", entry, f"{piece}: run tools/meshy_kit/bridge_walk.py")
                path = os.path.join(ROOT, entry["path"].removeprefix("res://"))
                if os.path.exists(path):
                    self.assertEqual(entry["walk"], bridge_walk.measure(path), f"{piece}: its walk is not its model's: run tools/meshy_kit/bridge_walk.py")

    def test_a_walk_stands_inside_its_model(self):
        for piece, entry in sorted(self.pieces.items()):
            walk = entry.get("walk")
            if walk is None:
                continue
            with self.subTest(piece=piece):
                self.assertGreater(walk["width"], 0.0)
                self.assertLessEqual(walk["level"][0], 0.0)
                self.assertGreaterEqual(walk["level"][1], 0.0)
                self.assertEqual(len(walk["profile"]), bridge_walk.STATIONS)
                self.assertTrue(0.0 <= walk["top"] <= max(entry["height"], walk["top"]))


if __name__ == "__main__":
    unittest.main()
