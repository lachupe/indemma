import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, space, step  # noqa: E402
from bake.cave_shell.field import CELL, StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

HEIGHT, BOWL = 4.0, 0.8
ROOMS = 4


def tunnel(width, bowl=BOWL, form="rough"):
    rooms = [room(k, 10 + k, 10, owner=form) for k in range(1, ROOMS + 1)]
    p = place(rooms, [(str(k), str(k + 1)) for k in range(1, ROOMS)])
    told = {"tunnel": {"rooms": [r.id for r in rooms], "width": width, "height": HEIGHT, "bowl": bowl}}
    space.tunnels_of(p.rooms, told)
    return p, told


def across(p, f, width):
    x, y = (p.rooms["2"].centre[0] + p.rooms["3"].centre[0]) / 2, p.rooms["2"].centre[1]
    ys = y + np.linspace(-width, width, int(width * 40) + 1)
    xs = np.full(ys.shape, x)
    field = f(xs, ys)
    return xs, ys, ys - y, field


class Tunnels(unittest.TestCase):
    def test_a_tunnel_is_as_wide_as_its_row_says(self):
        for width in (6.0, 8.0):
            p, _told = tunnel(width)
            _xs, _ys, off, field = across(p, StoreyField(p, 0), width)
            inside = off[field < 0]
            self.assertAlmostEqual(float(inside.max() - inside.min()), width, delta=0.6)

    def test_its_walls_curve_in_to_its_roof_and_its_floor_bowls_up_to_them(self):
        p, _told = tunnel(6.0)
        f = StoreyField(p, 0)
        parts = step.storey_parts(f, p, 0)
        x, y = (p.rooms["2"].centre[0] + p.rooms["3"].centre[0]) / 2, p.rooms["2"].centre[1]

        def half_width(height):
            floor = float(mesh.blended(f, np.array([x]), np.array([y]))[0][0])
            v, _n, tri = parts["walls" if height < 2.6 else "walls_high"]
            hit = [d for d in np.arange(0.0, 5.0, 0.05) if C.segment_hits((x, floor + height, -y), (x, floor + height, -y - d), v, tri).any()]
            return hit[0]
        self.assertAlmostEqual(half_width(1.2), 3.0, delta=0.5)
        self.assertLess(half_width(HEIGHT - 0.3), half_width(1.2) - 0.8)

        xs, ys, off, field = across(p, f, 6.0)
        side = (field < 0) & (off >= 0)
        ground = mesh.floor_field(f, xs, ys, field, f.seed)
        self.assertGreater(float(ground[side][-1] - ground[side][0]), BOWL * 0.7)
        self.assertTrue((np.diff(ground[side]) > -1e-6).all())

    def test_the_built_tunnel_is_closed(self):
        p, _told = tunnel(6.0)
        f = StoreyField(p, 0)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, p, 0))], [0, 0])

    def test_a_tunnel_runs_only_through_cave_rooms_with_rock_left_beside_it(self):
        p, told = tunnel(6.0)
        p.rooms["2"].owner = "built"
        self.assertRaises(ValueError, space.tunnels_of, p.rooms, told)
        p, told = tunnel(6.0)
        told["tunnel"]["rooms"].append("99")
        self.assertRaises(ValueError, space.tunnels_of, p.rooms, told)
        p, told = tunnel(6.0)
        told["tunnel"]["width"] = CELL
        self.assertRaises(ValueError, space.tunnels_of, p.rooms, told)


if __name__ == "__main__":
    unittest.main()
