import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import blocks, mesh, step  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SMOOTH = "The walls of this tunnel are perfectly smooth."


def row_of(*owners, **texts):
    rooms = [room(k + 1, 10 + k, 10, owner=owner) for k, owner in enumerate(owners)]
    for r in rooms:
        r.desc = texts.get("r" + r.id, "")
    shell = [r.id for r in rooms if r.shell]
    return place(rooms, [(a, b) for a, b in zip(shell, shell[1:], strict=False)])


def built(p):
    was = {}

    def keep(f, parts):
        was["f"], was["parts"] = f, parts
        return parts
    with mock.patch.object(blocks, "cut", keep):
        step.storey_parts(StoreyField(p, 0), p, 0)
    return was["f"], was["parts"], blocks.cut(was["f"], was["parts"])


def moved(before, after, name):
    old = {tuple(row) for row in np.rint(before[name][0] * 64).astype(int).tolist()}
    v = after[name][0]
    return v[[tuple(row) not in old for row in np.rint(v * 64).astype(int).tolist()]]


def off_surface(points, parts):
    corner = np.concatenate([parts[name][0][np.asarray(parts[name][2])] for name in blocks.WALLS])
    a, u, w = corner[:, 0], corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0]
    normal = np.cross(u, w)
    size = np.maximum((normal ** 2).sum(axis=1), 1e-12)
    out = []
    for p in points:
        r = p - a
        s, t = (np.cross(r, w) * normal).sum(axis=1) / size, (np.cross(u, r) * normal).sum(axis=1) / size
        on = (s > -0.02) & (t > -0.02) & (s + t < 1.02)
        out.append(np.min(np.where(on, np.abs((r * normal).sum(axis=1)) / np.sqrt(size), np.inf)))
    return np.array(out)


class Blocks(unittest.TestCase):
    def test_natural_and_smooth_rooms_keep_their_mesh(self):
        for p in (row_of("natural", "natural"), row_of("rough", "finished", r1=SMOOTH, r2=SMOOTH)):
            _f, before, after = built(p)
            self.assertIs(after, before)

    def test_cut_walls_stay_closed_and_go_back_into_the_rock_only(self):
        f, before, after = built(row_of("rough", "rough", "finished"))
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, after)], [0, 0])
        back = np.concatenate([moved(before, after, name) for name in blocks.WALLS])
        self.assertGreater(len(back), 100)
        inner = [float(np.min(f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]))) for parts in (before, after)]
        self.assertGreaterEqual(inner[1], inner[0] - 0.05)
        deep = [float(np.mean(f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]))) for parts in (before, after)]
        self.assertGreater(deep[1], deep[0] + 0.05)

    def test_the_floor_stays(self):
        _f, before, after = built(row_of("rough", "rough"))
        self.assertTrue(set(map(tuple, before["floor"][0].round(4).tolist())) <= set(map(tuple, after["floor"][0].round(4).tolist())))

    def test_a_smooth_room_beside_a_rough_one_keeps_its_walls(self):
        p = row_of("rough", "rough", "finished", r3=SMOOTH)
        f, before, after = built(p)
        far = np.concatenate([moved(before, after, name) for name in blocks.WALLS])
        apart = f.apart(far[:, 0], -far[:, 2])
        own = [r.id for r in f.members].index("3")
        nearer = apart[own] < np.min(np.delete(apart, own, axis=0), axis=0) - 0.6
        self.assertLess(float(np.max(off_surface(far[nearer], before), initial=0.0)), 0.03)
        self.assertGreater(float(np.max(off_surface(far[apart[own] > 8.0], before))), 0.2)

    def test_nothing_goes_into_a_built_room_beside_it(self):
        f, before, after = built(row_of("rough", "rough", "built"))
        self.assertTrue(f.built)
        for name in blocks.WALLS:
            v = moved(before, after, name)
            self.assertFalse(mesh.in_built(f, v[:, 0], -v[:, 2]).any())

    def test_thin_rock_is_not_broken_through(self):
        def hollow(x, y):
            return np.minimum(np.abs(x - 0.0), np.abs(x - 0.5))
        hollow.built = False
        way = np.array([[1.0, 0.0]])
        self.assertLessEqual(float(blocks.solid(hollow, np.array([0.0]), np.array([0.0]), way)[0]), 0.25)

    def test_faces_are_the_same_whatever_is_asked_with_them(self):
        at = np.random.default_rng(3).uniform(0.0, 20.0, (400, 3))
        whole = blocks.Blocks(at).faces(at)[1]
        np.testing.assert_allclose(blocks.Blocks(at[:50]).faces(at[:50])[1], whole[:50])


if __name__ == "__main__":
    unittest.main()
