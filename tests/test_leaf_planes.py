"""FIX.2451: a leaf laid flat from a wall's faces holds no two of them over each other (tools/blender/leaf_faces.py), as tools/leaf_planes.py
counts them."""
import unittest

import numpy as np

from tools import leaf_planes
from tools.blender import leaf_faces


def square(a0, z0, a1, z1, depth):
    return [(a0, z0, depth, a0, depth), (a1, z0, depth, a1, depth), (a1, z1, depth, a1, depth), (a0, z1, depth, a0, depth)]


def laid(pieces):
    return [[(p[0], p[1], 0.0) for p in (piece[0], piece[i], piece[i + 1])] for piece in pieces for i in range(1, len(piece) - 1)]


def pairs(faces):
    return leaf_planes.overlaps(np.array(laid(faces)))[0]


class LeafPlanes(unittest.TestCase):
    def test_faces_one_behind_another_keep_the_front_one(self):
        faces = [square(0, 0, 2, 2, 0.3), square(1, 0, 3, 2, 0.1)]
        self.assertGreater(pairs(faces), 0)
        pieces = leaf_faces.front_only(faces)
        self.assertEqual(pairs(pieces), 0)
        self.assertAlmostEqual(sum(leaf_faces.area(p) for p in pieces), 6.0)
        behind = [p for p in pieces if abs(p[0][4] - 0.3) < 1e-9]
        self.assertAlmostEqual(sum(leaf_faces.area(p) for p in behind), 2.0)

    def test_a_face_twice_at_one_depth_is_kept_once(self):
        pieces = leaf_faces.front_only([square(0, 0, 1, 1, 0.0), square(0, 0, 1, 1, 0.0)])
        self.assertAlmostEqual(sum(leaf_faces.area(p) for p in pieces), 1.0)

    def test_the_thickness_is_closed_along_the_outline_alone(self):
        for gap in (0.0, 1e-4):
            rim = leaf_faces.rim([square(0, 0, 1, 1, 0.0), square(1 + gap, 0, 2, 1, 0.0)])
            length = sum(((q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2) ** 0.5 for p, q in rim)
            self.assertAlmostEqual(length, 6.0, places=2, msg="gap %s" % gap)


if __name__ == "__main__":
    unittest.main()
