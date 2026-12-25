"""The roof pieces whose catalogue asks for closed gaps (`"gaps": true`, tools/meshy_kit/close_gaps.py) look out all over:
no tile is seen from behind, and no corner's normal faces away from its tile, which draws dark wedges on a sunny roof.

    python3 -m unittest tests.test_roof_pieces
"""
# guards: tools/meshy_kit/close_gaps.py tools/meshy_kit/install.py data/props/meshy_kits/*.json
import glob
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy_kit"))

import close_gaps  # noqa: E402

OPEN = 0.01    # the largest share of a piece seen from behind: slits between tiles and the backs of a vine's leaves
AWAY = 0.001   # the largest share of its surface with a corner that faces away
PIXELS = 300
MISSING = 60    # a tile in the middle of one of pyramid()'s sides


def pieces():
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, "data/props/meshy_kits/*.json"))):
        with open(path, encoding="utf-8") as file:
            catalogue = json.load(file)
        found += [os.path.join(ROOT, catalogue["dest"], item["name"] + ".glb") for item in catalogue.get("items", {}).values()
                  if item.get("gaps", catalogue.get("gaps", False))]
    return found


def away_share(points, normals, faces):
    corner = points[faces]
    out = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
    size = np.linalg.norm(out, axis=1)
    return size[(np.einsum("nck,nk->nc", normals[faces], out) < 0).any(1)].sum() / size.sum()


def quartered(tiles):
    a, b, c = tiles[:, 0], tiles[:, 1], tiles[:, 2]
    ab, bc, ca = (a + b) / 2, (b + c) / 2, (c + a) / 2
    return np.concatenate([np.stack(part, 1) for part in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])


def pyramid():
    """A roof of four sides on a square, each of sixteen tiles with their own points, over a ceiling that looks down."""
    foot = np.array([[-1, 0, 1], [1, 0, 1], [1, 0, -1], [-1, 0, -1]], float)
    sides = quartered(quartered(np.array([[foot[n], foot[(n + 1) % 4], [0, 1, 0]] for n in range(4)])))
    tiles = np.concatenate([sides, [foot[[0, 2, 1]], foot[[0, 3, 2]]]])
    out = np.cross(tiles[:, 1] - tiles[:, 0], tiles[:, 2] - tiles[:, 0])
    normals = np.repeat(out / np.linalg.norm(out, axis=1)[:, None], 3, axis=0)
    count = len(tiles) * 3
    return tiles.reshape(-1, 3), normals, np.zeros((count, 2)), np.arange(count).reshape(-1, 3)


class InstalledPieces(unittest.TestCase):
    def test_every_tile_looks_out(self):
        there = [path for path in pieces() if os.path.exists(path)]
        if not there:
            self.skipTest("the props pack is not here")
        for path in there:
            with self.subTest(os.path.basename(path)):
                points, normals, _, faces, _, _ = close_gaps.arrays(path)
                self.assertLess(away_share(points, normals, faces), AWAY, "corners that face away from their tile")
                self.assertLess(close_gaps.hole_share(points, faces, PIXELS), OPEN, "tiles seen from behind")


class Closing(unittest.TestCase):
    def test_a_side_that_looks_inwards_is_turned_round(self):
        points, _, _, faces = pyramid()
        wrong = faces.copy()
        wrong[2] = wrong[2, ::-1]
        out, count = close_gaps.face_out(points, wrong)
        self.assertEqual(count, 1)
        np.testing.assert_array_equal(out, faces)

    def test_a_missing_tile_is_laid_from_another_side(self):
        points, normals, uvs, faces = pyramid()
        self.assertEqual(close_gaps.close(points, normals, uvs, faces)[4], 0, "a whole roof takes nothing")
        open_roof = np.delete(faces, MISSING, axis=0)
        self.assertGreater(close_gaps.hole_share(points, open_roof, PIXELS), OPEN)
        closed, _, _, closed_faces, added = close_gaps.close(points, normals, uvs, open_roof)
        self.assertEqual(added, 1)
        self.assertLess(close_gaps.hole_share(closed, closed_faces, PIXELS), OPEN)

    def test_a_tile_that_would_hide_what_stands_there_is_left(self):
        points, normals, uvs, faces = pyramid()
        near = points[faces[MISSING]] - normals[faces[MISSING]] * 0.03
        leaf = near * 0.9 + near.mean(0) * 0.1
        last = len(points)
        closed = close_gaps.close(np.vstack([points, leaf]), np.vstack([normals, normals[faces[MISSING]]]), np.vstack([uvs, uvs[:3]]),
                                  np.vstack([np.delete(faces, MISSING, axis=0), [[last, last + 1, last + 2]]]))
        self.assertEqual(closed[4], 0)


if __name__ == "__main__":
    unittest.main()
