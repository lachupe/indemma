"""No wall quad is turned over: every wall triangle faces into the cave, on made-up rooms (FEAT.754).

    python3 -m pytest -q tests/test_cave_wall_folds.py
"""
import itertools
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_cave_shell import place, room  # noqa: E402

from bake.cave_shell import mesh  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402

CORRIDORS = {"straight": [(10, 10), (11, 10), (12, 10), (13, 10)],
             "winding": [(10, 10), (11, 10), (11, 11), (12, 11), (12, 12), (13, 12)]}


def turned_wall_triangles(parts):
    """Wall and upper-wall triangles whose own face points against the wall's normals, by name."""
    out = {}
    for name in ("walls", "walls_high"):
        v, normals, tri = parts[name]
        if not len(tri):
            continue
        face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
        against = np.einsum("ij,ij->i", face, normals[tri[:, 0]] + normals[tri[:, 1]] + normals[tri[:, 2]])
        area = np.linalg.norm(face, axis=1) / 2.0
        count = int(((against > 0.0) & (area > 1e-9)).sum())
        if count:
            out[name] = count
    return out


def cases():
    """[(name, place)]: made-up corridors and single caves of every finish at several noise positions."""
    out = []
    for name, spots in CORRIDORS.items():
        for owner in ("natural", "rough", "finished"):
            rooms = [room(i + 1, x, y, owner=owner, chamber=False) for i, (x, y) in enumerate(spots)]
            ways = [(a.id, b.id) for a, b in itertools.pairwise(rooms)]
            out.append(("corridor %s, %s" % (name, owner), place(rooms, ways)))
    for owner in ("natural", "rough", "finished"):
        for x, y in ((10, 10), (23, 7), (41, 30)):
            out.append(("single %s at %s" % (owner, (x, y)), place([room(1, x, y, owner=owner)])))
    return out


class WallFolds(unittest.TestCase):
    def test_no_wall_quad_turns_over_on_made_up_caves(self):
        bad = {}
        for name, p in cases():
            parts = mesh.build(StoreyField(p, 0))
            turned = turned_wall_triangles(parts)
            if turned:
                bad[name] = turned
        self.assertEqual(bad, {})

    def test_a_loop_that_holds_a_point_twice_stops_the_bake(self):
        square = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]])
        for loop in (np.insert(square, 1, square[0], axis=0), np.vstack([square, [[2.0, 2.0]], square[1:2]])):
            out = np.tile([1.0, 0.0], (len(loop), 1))
            with self.assertRaises(ValueError):
                mesh.column_bounds(loop[:, 0], loop[:, 1], out[:, 0], out[:, 1])


if __name__ == "__main__":
    unittest.main()
