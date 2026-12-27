import sys
import unittest
from collections import Counter
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import leaf_sheets

BARK, LEAF = (0.37, 0.35, 0.23), (0.43, 0.47, 0.19)
PICTURE = np.array([[BARK, LEAF]])
TRUNK = [(x, y, z) for y in (0, 10) for x, z in ((0, 0), (1, 0), (1, 1), (0, 1))]
TRUNK_FACES = [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6)] + [
    face for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)) for face in ((a, a + 4, b + 4), (a, b + 4, b))]
BLADE = [(1, 10, 1), (3, 10, 1), (2, 10.02, 3)]
BLADE_FACES = [(0, 1, 2), (0, 2, 1)]


def shape(*pieces):
    part = {key: [] for key in ("p", "n", "uv", "i")}
    for points, faces, spot in pieces:
        first = len(part["p"]) // 3
        for point in points:
            part["p"] += point
            part["n"] += (0, 1, 0)
            part["uv"] += (spot, 0.5)
        part["i"] += [first + corner for face in faces for corner in face]
    return part


def bent(points):
    return [points[0], points[1], (points[2][0], points[2][1] + 0.02, points[2][2])]


def packet(spot):
    wood = [(TRUNK, TRUNK_FACES, 0.25), (BLADE, BLADE_FACES[:1], spot), (bent(BLADE), BLADE_FACES[1:], spot)]
    loose = ([(5, 8, 5), (6, 8, 5), (5, 8, 6)], [(0, 1, 2)], 0.75)
    return dict(wood=shape(*wood), before=shape(*wood, loose), leaves=dict(shape(loose), c=[1.0] * 12))


def triangles(part):
    points = np.array(part["p"], dtype=float).reshape(-1, 3)
    return Counter(tuple(map(tuple, face)) for face in points[np.array(part["i"]).reshape(-1, 3)].tolist())


class LeafSheets(unittest.TestCase):
    def test_a_sheet_welded_to_the_wood_goes_to_the_leaves_where_it_was(self):
        for spot in (0.75, 0.25):
            with self.subTest(spot=spot):
                tree = packet(spot)
                moved = leaf_sheets.move_sheets(tree, PICTURE, 1.0)
                self.assertEqual(triangles(moved["wood"]), triangles(shape((TRUNK, TRUNK_FACES, 0.25))))
                self.assertEqual(triangles(moved["wood"]) + triangles(moved["leaves"]),
                                 triangles(tree["wood"]) + triangles(tree["leaves"]))
                self.assertEqual(moved["before"], tree["before"])
                self.assertFalse(leaf_sheets.sheets(moved, PICTURE).any())

    def test_a_moved_sheet_keeps_its_colour_as_the_country_mutes_it(self):
        moved = leaf_sheets.move_sheets(packet(0.75), PICTURE, 0.5)
        leaves, faces = leaf_sheets.unpacked(moved["leaves"])
        grey = np.array(LEAF) @ leaf_sheets.LUMINANCE
        for corner in faces[1:].ravel():
            np.testing.assert_allclose(leaves["c"][corner], [*(grey + (np.array(LEAF) - grey) * 0.5), 1])
            np.testing.assert_allclose(leaves["uv"][corner], leaf_sheets.SWATCH)

    def test_a_thick_bough_painted_green_stays_wood(self):
        tree = packet(0.75)
        tree["wood"]["uv"][8:16] = [0.75, 0.5] * 4
        gone = leaf_sheets.sheets(tree, PICTURE)
        self.assertEqual(np.flatnonzero(gone).tolist(), [len(TRUNK_FACES), len(TRUNK_FACES) + 1])


if __name__ == "__main__":
    unittest.main()
