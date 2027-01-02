import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, space, step  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.cave_whole import WHOLE, broken  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SIDE = 4
HEIGHT, HOLE = 30.0, 4.0


def number(i, j):
    return str(1 + i + SIDE * j)


def hall(beside=()):
    rooms = [room(int(number(i, j)), 10 + i, 10 + j) for i in range(SIDE) for j in range(SIDE)]
    links = [(number(i, j), number(i + 1, j)) for i in range(SIDE - 1) for j in range(SIDE)]
    links += [(number(i, j), number(i, j + 1)) for i in range(SIDE) for j in range(SIDE - 1)]
    p = place(rooms + list(beside), links)
    told = {"hall": {"rooms": [r.id for r in rooms], "height": HEIGHT, "hole": HOLE}}
    p.domes = space.domes_of(p.rooms, p.links, told)
    return p, told


class Domes(unittest.TestCase):
    def test_a_vault_swells_from_the_halls_walls_to_its_top(self):
        p, _told = hall()
        f, dome = StoreyField(p, 0), p.domes[0]
        x0, y0, x1, y1 = dome.box
        xs = np.linspace(x0, (x0 + x1) / 2, 60)
        ys = np.full(60, (y0 + y1) / 2)
        floor, ceiling = mesh.heights(f, xs, ys)
        plain = mesh.graded(f, xs, ys, *mesh.blended(f, xs, ys))[1]
        self.assertAlmostEqual(float(ceiling[0]), float(plain[0]), places=6)
        self.assertAlmostEqual(float(ceiling[-1] - floor[-1]), HEIGHT, places=1)
        self.assertTrue((np.diff(ceiling) > -1e-6).all())

    def test_the_smoke_hole_is_open_and_the_rock_whole_round_it(self):
        p, _told = hall()
        f, dome = StoreyField(p, 0), p.domes[0]
        parts = step.storey_parts(f, p, 0)
        x, y = (dome.box[0] + dome.box[2]) / 2, (dome.box[1] + dome.box[3]) / 2

        def hit(px, py):
            return any(C.segment_hits((px, 5.0, -py), (px, HEIGHT + 4.0, -py), parts[name][0], parts[name][2]).any() for name in ("ceiling", "walls", "walls_high"))
        self.assertFalse(hit(x, y))
        self.assertTrue(hit(x + HOLE * 1.5, y))
        self.assertTrue(hit(x, y - HOLE * 1.5))
        self.assertEqual(broken(f, p), WHOLE)

    def test_a_vault_stands_only_over_one_whole_hall(self):
        p, told = hall()
        p.rooms["1"].floor = 2.0
        self.assertRaises(ValueError, space.domes_of, p.rooms, p.links, told)
        p, told = hall()
        told["hall"]["rooms"] = told["hall"]["rooms"][:-1]
        self.assertRaises(ValueError, space.domes_of, p.rooms, p.links, told)

        p, told = hall()
        self.assertRaises(ValueError, space.domes_of, p.rooms, p.links[1:], told)

    def test_no_rock_stands_on_a_vaulted_halls_floor(self):
        p, _told = hall()
        f, (x0, y0, x1, y1) = StoreyField(p, 0), p.domes[0].box
        x, y = np.meshgrid(np.arange(x0 + 6, x1 - 5.9, 0.5), np.arange(y0 + 6, y1 - 5.9, 0.5))
        self.assertTrue((f(x, y) < 0).all())

    def test_a_vault_never_rises_into_a_room_above(self):
        above = room(99, 11, 11)
        above.storey = 2
        self.assertRaises(ValueError, hall, [above])
        above.storey = 8
        self.assertEqual(len(hall([above])[0].domes), 1)


if __name__ == "__main__":
    unittest.main()
