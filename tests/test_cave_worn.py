"""FEAT.920: the rock of natural caves is carved into bays, cracks and slabs (bake/cave_shell/worn.py, worn_mesh.py).

    python3 -m unittest tests.test_cave_worn
"""
import itertools
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import formations, mesh, packing, step, worn, worn_mesh  # noqa: E402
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
                                       ("A round opening in the wall leads north.", "natural", True),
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

    def test_a_wall_dressed_for_what_is_painted_on_it_stays_flat(self):
        for x, y in SPOTS:
            p = row_of(x, y)
            p.rooms["2"].art_sides = ("north",)
            f = StoreyField(p, 0)
            x0, y0, x1, _y1 = f.prepared[0]
            across = np.linspace(x0, x1, 9)
            at = np.array([(px, y0 + off, high) for px in across for off in (-1.0, 0.0, 1.0) for high in (1.2, 2.4)])
            self.assertEqual(np.abs(worn_mesh.pushed(f, at)).max(), 0.0)

    def test_what_runs_down_a_wall_stands_at_the_carved_one(self):
        kind = next(k for k in formations.KINDS if k.place == "wall")
        went = []
        for x, y in SPOTS:
            p = row_of(x, y)
            f, r = StoreyField(p, 0), p.rooms["2"]
            g = formations.RoomGrid(f, r)
            for at in np.argwhere((g.depth > 0.4) & (g.depth < 1.0))[::9]:
                at = tuple(at)
                got = formations.piece(g, r, kind, at, 1.0, np.random.default_rng(1))
                stands = np.array([got["x"] + r.centre[0], r.centre[1] - got["z"]])
                into = np.array([g.fx[at], g.fy[at]])
                foot = np.array([g.X[at], g.Y[at]]) - into * g.depth[at]
                floor = mesh.heights(f, foot[:1], foot[1:])[0][0]
                rungs = np.linspace(formations.WALL_FOOT, max(kind.size, formations.WALL_FOOT), 7)
                back = -worn_mesh.pushed(f, np.array([(*foot, floor + high) for high in rungs])) @ into
                gap = (stands - foot) @ into + back
                self.assertLess(np.median(gap), g.depth[at] + 0.01, "no further off the carved wall than it stood off the plain one")
                went.append(g.depth[at] - (stands - foot) @ into)
        self.assertGreater(max(went), 0.5)

    def test_a_heavy_tile_is_moved_unsplit_and_closed_and_every_bake_is_the_same(self):
        f = StoreyField(row_of(10, 10), 0)
        before = mesh.build(f)
        whole = [(tile, batch) for tile, batches in packing.tiles_of(before).items() for batch in batches]
        light = worn_mesh.carved(f, before, {where: len(worn_mesh.COARSER) - 1 for where in whole})
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, light)], [0, 0])
        self.assertEqual(len(light["walls"][2]), len(before["walls"][2]))
        self.assertGreater(np.abs(light["walls"][0][:, 0].max() - before["walls"][0][:, 0].max()), 0.0)
        once, again = (worn_mesh.carve(f, before) for _ in range(2))
        for name in once:
            for a, b in zip(once[name], again[name], strict=True):
                np.testing.assert_array_equal(a, b)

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
