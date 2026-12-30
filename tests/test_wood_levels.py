from __future__ import annotations

import math
import unittest

import numpy as np

from tools import level_error, wood_levels

AROUND = 16
UP = 24
HIGH = 4.0
LEADER = 0.8
REACH = 2


def trunk():
    """A bent trunk that tapers, its bark one sheet with a seam, and a flat twig drawn on both sides."""
    points, normals, uv, faces = [], [], [], []
    for row in range(UP + 1):
        for step in range(AROUND + 1):
            share, turn = row / UP, 2 * math.pi * step / AROUND
            wide = 0.4 - 0.3 * share
            points.append((wide * math.cos(turn) + 0.3 * share ** 2, HIGH * share, wide * math.sin(turn)))
            normals.append((math.cos(turn), 0.0, math.sin(turn)))
            uv.append((step / AROUND * 0.5, share))
    for row in range(UP):
        for step in range(AROUND):
            at = row * (AROUND + 1) + step
            faces += [(at, at + AROUND + 1, at + 1), (at + 1, at + AROUND + 1, at + AROUND + 2)]
    for side in (1.0, -1.0):
        start = len(points)
        points += [(0.3, 2.0, 0.0), (0.3, 2.1, 0.0), (1.5, 2.6, 0.0)]
        normals += [(0.0, 0.0, side)] * 3
        uv += [(0.8, 0.1), (0.9, 0.1), (0.85, 0.6)]
        faces.append((start, start + 1, start + 2) if side < 0 else (start, start + 2, start + 1))
    return np.array(points), np.array(normals), np.array(uv), np.array(faces)


def with_leader(near):
    """The same trunk with a leader on top, long and far too thin to count in the area."""
    points, normals, uv, faces = near
    foot, rows, wide = np.array((0.3, HIGH - 0.05, 0.0)), 8, 0.004
    turns = [(math.cos(2 * math.pi * step / 3), 0.0, math.sin(2 * math.pi * step / 3)) for step in range(3)]
    more = [foot + (0.0, LEADER * row / rows, 0.0) + wide * (1 - row / rows) * np.array(turn) for row in range(rows) for turn in turns]
    more.append(foot + (0.0, LEADER, 0.0))
    first, sides = len(points), []
    for row in range(rows - 1):
        for step in range(3):
            at, other = first + row * 3 + step, first + row * 3 + (step + 1) % 3
            sides += [(at, at + 3, other), (other, at + 3, other + 3)]
    sides += [(first + (rows - 1) * 3 + step, first + rows * 3, first + (rows - 1) * 3 + (step + 1) % 3) for step in range(3)]
    return (np.concatenate((points, more)), np.concatenate((normals, turns * rows, [(0.0, 1.0, 0.0)])),
            np.concatenate((uv, [(0.6 + 0.01 * (at % 3), 0.1 * (at // 3)) for at in range(len(more))])), np.concatenate((faces, sides)))


class WoodLevels(unittest.TestCase):
    def setUp(self):
        self.near = trunk()

    def drawn(self, most):
        part, error = wood_levels.middle(*self.near, most, REACH * most)
        return {key: np.array(part[key]).reshape(-1, width) for key, width in (("p", 3), ("n", 3), ("uv", 2), ("i", 3))}, error

    def test_the_error_decides_the_count(self):
        points, _, _, faces = self.near
        counts = []
        for most in (0.01, 0.05):
            part, error = self.drawn(most)
            corners = part["p"][part["i"]]
            self.assertLessEqual(error, most)
            self.assertAlmostEqual(level_error.between(points[faces], corners, points[faces], corners), error, places=4)
            counts.append(len(corners))
        self.assertLess(counts[1], counts[0])
        self.assertLess(counts[0], len(faces))

    def test_a_flat_twig_keeps_its_length(self):
        part, _ = self.drawn(0.02)
        self.assertGreater(part["p"][:, 0].max(), 1.4)

    def test_a_thin_leader_keeps_its_height(self):
        self.near = with_leader(self.near)
        points, _, _, faces = self.near
        for most in (0.01, 0.05):
            part, error = self.drawn(most)
            corners = part["p"][part["i"]]
            self.assertLessEqual(error, most)
            self.assertLess(len(corners), len(faces) / 2)
            self.assertGreaterEqual(corners[..., 1].max(), points[:, 1].max() - REACH * most - 1e-5)
            self.assertLessEqual(level_error.farthest(points[faces], corners), REACH * most + 1e-5)

    def test_bark_and_normals_follow_the_near_wood(self):
        points, normals, uv, faces = self.near
        part, _ = self.drawn(0.02)
        corners, sheet = part["p"][part["i"]], part["uv"][part["i"]]
        across = np.ptp(sheet[..., 0], axis=1)
        self.assertLess(across.max(), 0.3, "no triangle runs back over the sheet from one side of the seam to the other")
        far, shares = wood_levels.nearest(corners.mean(axis=1), points[faces])
        at = far.argmin(axis=1)
        shares = shares[np.arange(len(at)), at]
        meant = np.einsum("pc,pci->pi", shares, uv[faces][at])
        aside = np.abs(sheet.mean(axis=1) - meant)
        aside[:, 0] = np.minimum(aside[:, 0], np.abs(aside[:, 0] - 0.5))
        self.assertLess(np.median(aside), 0.02)
        flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        first = np.cross(points[faces[0, 1]] - points[faces[0, 0]], points[faces[0, 2]] - points[faces[0, 0]]) @ normals[faces[0, 0]]
        self.assertTrue((np.einsum("ti,ti->t", flat, part["n"][part["i"]].mean(axis=1)) * first > 0).mean() > 0.95)

    def test_the_same_wood_gives_the_same_level(self):
        self.assertEqual(wood_levels.middle(*self.near, 0.02, 0.04), wood_levels.middle(*self.near, 0.02, 0.04))

    def test_no_level_without_a_match(self):
        self.assertEqual(wood_levels.middle(*self.near, 0.0, 0.0)[0], None)


if __name__ == "__main__":
    unittest.main()
