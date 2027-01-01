"""FEAT.920: the rock of natural caves is carved into bays, cracks and slabs (bake/cave_shell/worn.py, worn_mesh.py).

    python3 -m unittest tests.test_cave_worn
"""
import itertools
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, step, worn, worn_mesh  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))


def row_of(x, y, count=3, **given):
    rooms = [room(k + 1, x + k, y, **given) for k in range(count)]
    return place(rooms, list(itertools.pairwise(r.id for r in rooms)))


def carved(p):
    f = StoreyField(p, 0)
    return f, mesh.build(f), step.built_parts(StoreyField(p, 0), p, 0)


class Worn(unittest.TestCase):
    def test_the_words_decide_which_rock_is_carved(self):
        for desc, owner, is_carved in (("A dark cave.", "natural", True), ("The walls are smooth.", "natural", False), ("A round tunnel.", "natural", False),
                                       ("The walls of the round cave are rough and uneven.", "natural", True), ("The floor is smooth.", "natural", True),
                                       ("The walls have been smoothed by the water.", "natural", False), ("A dark cave.", "rough", False)):
            r = room(1, 10, 10, owner=owner)
            r.desc = desc
            self.assertEqual(worn.share(r) > 0.0, is_carved, (desc, owner))

    def test_a_room_told_uncarved_and_cut_rock_keep_their_mesh(self):
        for p in (row_of(10, 10, owner="rough"), row_of(10, 10)):
            p.uncarved = frozenset(p.rooms)
            f = StoreyField(p, 0)
            parts = mesh.build(f)
            self.assertIs(worn_mesh.carve(f, parts), parts)

    def test_the_carved_rock_stays_closed_and_out_of_a_figures_way(self):
        for x, y in SPOTS:
            f, before, after = carved(row_of(x, y))
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, after)], [0, 0], (x, y))
            into = [f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]).max() for parts in (before, after)]
            self.assertGreater(into[1], into[0] + 0.5, "the walls go back into the rock")
            np.testing.assert_array_equal(np.unique(after["floor"][0], axis=0), np.unique(before["floor"][0], axis=0))
            for name in ("walls", "walls_high", "ceiling"):
                v = after[name][0]
                over = v[:, 1] - mesh.heights(f, v[:, 0], -v[:, 2])[0]
                low = (over > 0.3) & (over < worn_mesh.HEAD)
                was = before["walls"][0]
                deepest = f(was[:, 0], -was[:, 2]).min()
                self.assertTrue((f(v[low, 0], -v[low, 2]) >= deepest - 0.05).all(), (x, y, name))

    def test_neighbouring_hollows_keep_rock_between_them(self):
        p = place([room(1, 10, 10), room(2, 11, 10)], [])
        f, _before, after = carved(p)
        side = p.rooms["1"].centre[0] + p.rooms["1"].half[0]
        for name in ("walls", "walls_high"):
            v, _n, tri = after[name]
            x, own = v[:, 0], f.apart(v[:, 0], -v[:, 2]).argmin(axis=0)
            self.assertTrue((x[own == 0] < side + 0.05).all() and (x[own == 1] > side - 0.05).all(), name)

    def test_what_hangs_stands_at_the_carved_roof(self):
        for x, y in SPOTS:
            f, _before, after = carved(row_of(x, y))
            v, _n, tri = after["ceiling"]
            middle = v[tri].mean(axis=1)
            px, py = middle[:, 0], -middle[:, 2]
            F = f(px, py)
            deep = F < -3.0
            roof = mesh.roof_field(f, px[deep], py[deep], F[deep], mesh.heights(f, px[deep], py[deep])[1], mesh.SEED)
            self.assertGreater(np.abs(mesh.risen(f, px[deep], py[deep])).max(), 0.5)
            self.assertLess(np.median(np.abs(middle[deep, 1] - roof)), 0.25, (x, y))


if __name__ == "__main__":
    unittest.main()
