"""The floor's and the roof's cells stay the right way round in plan when their points follow the walls, on made-up maps.

    python3 -m unittest tests/test_cave_untangle.py
"""
import itertools
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, untangle  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

CORRIDORS = {"straight": [(10, 10), (11, 10), (12, 10), (13, 10)],
             "winding": [(10, 10), (11, 10), (11, 11), (12, 11), (12, 12), (13, 12)]}


def turned(part):
    v, _normals, tri = part
    area = untangle.areas(v[tri, 0], -v[tri, 2])
    return int((area <= 0).sum() if area.sum() > 0 else (area >= 0).sum())


class Untangling(unittest.TestCase):
    def test_a_corridor_whose_walls_lean_in_keeps_every_cell_the_right_way_round(self):
        for name, spots in CORRIDORS.items():
            rooms = [room(i + 1, x, y, owner="rough", chamber=False) for i, (x, y) in enumerate(spots)]
            ways = [(a.id, b.id) for a, b in itertools.pairwise(rooms)]
            parts = mesh.build(StoreyField(place(rooms, ways), 0))
            for part in ("floor", "ceiling"):
                self.assertEqual(turned(parts[part]), 0, (name, part))

    def test_points_stay_untouched_where_no_cell_is_turned(self):
        x, y = (a.ravel().astype(float) for a in np.meshgrid(np.arange(4), np.arange(4)))
        plan = np.stack([x, y], axis=1)
        at = np.arange(16).reshape(4, 4)
        a, b, c, d = at[:-1, :-1].ravel(), at[:-1, 1:].ravel(), at[1:, 1:].ravel(), at[1:, :-1].ravel()
        triangles = np.concatenate([np.stack([a, b, c], axis=1), np.stack([a, c, d], axis=1)])
        inner = (x > 0) & (x < 3) & (y > 0) & (y < 3)
        leant = np.where(inner, x + 0.4 * y / 3, x)
        moved_x, moved_y = untangle.untangled(plan, triangles, inner, leant, y, len(plan))
        np.testing.assert_array_equal(moved_x, leant)
        np.testing.assert_array_equal(moved_y, y)

    def test_points_cut_in_elsewhere_leave_a_tangle_as_it_was(self):
        x, y = (a.ravel().astype(float) for a in np.meshgrid(np.arange(7), np.arange(7)))
        plan = np.stack([x, y], axis=1)
        at = np.arange(49).reshape(7, 7)
        a, b, c, d = at[:-1, :-1].ravel(), at[:-1, 1:].ravel(), at[1:, 1:].ravel(), at[1:, :-1].ravel()
        triangles = np.concatenate([np.stack([a, b, c], axis=1), np.stack([a, c, d], axis=1)])
        inner = (x > 0) & (x < 6) & (y > 0) & (y < 6)
        pushed = np.where(inner & (np.hypot(x - 2, y - 3) < 1.5), x + 1.7, x)
        plain = np.stack(untangle.untangled(plan, triangles, inner, pushed, y, 49), axis=1)
        self.assertGreater(np.abs(plain - np.stack([pushed, y], axis=1)).max(), 0.1)
        for more in range(1, 6):
            far = np.stack([20.0 + np.arange(3 * more) % 3 % 2, np.arange(3 * more) / 3.0], axis=1)
            cut = np.arange(3 * more).reshape(-1, 3) + 49
            got = untangle.untangled(np.concatenate([plan, far]), np.concatenate([triangles, cut]), np.append(inner, np.zeros(len(far), bool)),
                                     np.append(pushed, far[:, 0]), np.append(y, far[:, 1]), 49)
            np.testing.assert_array_equal(np.stack(got, axis=1)[:49], plain)


if __name__ == "__main__":
    unittest.main()
