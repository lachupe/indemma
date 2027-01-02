"""FEAT.920: the rock of natural caves is carved into bays, cracks and slabs (bake/cave_shell/worn.py, carved.py).

    python3 -m unittest tests.test_cave_worn
"""
import itertools
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from unittest import mock

from bake.cave_shell import carved, carved_mesh, carved_volume, formations, mesh, step, worn, zones  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))


def row_of(x, y, count=3, **given):
    rooms = [room(k + 1, x + k, y, **given) for k in range(count)]
    return place(rooms, list(itertools.pairwise(r.id for r in rooms)))


def built(p):
    f = StoreyField(p, 0)
    plain = step.plain_parts(f, p, 0)
    return f, plain, carved.carve(f, plain)


def around(f, past=12.0):
    """The volume round all of a storey's rooms."""
    west, east = (pick(r.centre[0] + side * (r.half[0] + past) for r in f.members) for pick, side in ((min, -1), (max, 1)))
    south, north = (pick(r.centre[1] + side * (r.half[1] + past) for r in f.members) for pick, side in ((min, -1), (max, 1)))
    return carved_volume.volume_of(f, tuple(int(c // carved_volume.COARSE) for c in (west, south, east, north)))


def on_ground(f, x, y, *over):
    ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
    return np.concatenate([np.stack([x, y, ground + h], axis=1) for h in over])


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
            self.assertIs(carved.carve(f, parts), parts)

    def test_the_carved_rock_shows_no_way_out_and_goes_back_from_the_plain_wall(self):
        for x, y in SPOTS:
            f, plain, after = built(row_of(x, y))
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, plain)], [0, 0], (x, y))
            self.assertLessEqual(max([rays for _room, rays in carved_mesh.leaks(f, plain, after)], default=0), 30, (x, y))
            into = [f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]).max() for parts in (plain, after)]
            self.assertGreater(into[1], into[0] + 0.5, "the walls go back into the rock")
            kept = {tuple(p) for p in np.round(after["floor"][0], 3).tolist()}
            self.assertTrue(all(tuple(p) in kept for p in np.round(plain["floor"][0], 3).tolist()), "the plain floor stays")

    def test_a_hole_in_the_carved_rock_is_seen(self):
        f, plain, after = built(row_of(10, 10))
        v, n, tri = after["walls"]
        middle = f.members[1].centre
        near = np.hypot(v[tri][:, :, 0].mean(axis=1) - middle[0], -v[tri][:, :, 2].mean(axis=1) - middle[1]).argsort()[:200]
        self.assertGreater(sum(rays for _room, rays in carved_mesh.leaks(f, plain, {**after, "walls": (v, n, np.delete(tri, near, axis=0))})), step.LEAKS_MOST)

    def test_no_rock_stands_on_a_walking_line_or_in_the_middle_of_a_room(self):
        for x, y in SPOTS:
            f = StoreyField(row_of(x, y), 0)
            vol = around(f)
            t = np.linspace(0.0, 1.0, 40)
            line = np.concatenate([np.stack([a + (c - a) * t, b + (d - b) * t], axis=1) for a, b, c, d in f.lines])
            self.assertLess(vol.depth(on_ground(f, line[:, 0], line[:, 1], 0.5, 1.2, 2.0))[0].max(), -0.2, (x, y))
            for at, long, wide, way in carved_volume.dripstones(vol):
                if way > 0:
                    self.assertGreater(float(f.near_lines(at[:1], at[1:2], f.lines)[0]), wide, (x, y, long))

    def test_a_wall_dressed_for_what_is_painted_on_it_stays_flat(self):
        for x, y in SPOTS:
            p = row_of(x, y)
            p.rooms["2"].art_sides = ("north",)
            f = StoreyField(p, 0)
            x0, y0, x1, _y1 = f.prepared[0]
            at = np.array([(px, y0 + off) for px in np.linspace(x0, x1, 9) for off in (-1.0, 0.0, 1.0)])
            self.assertEqual(np.abs(worn.shares_at(f, at[:, 0], at[:, 1])).max(), 0.0)

    def test_what_runs_down_a_wall_stands_at_the_carved_one(self):
        kind = next(k for k in formations.KINDS if k.place == "wall")
        went, stood = [], []
        for x, y in SPOTS:
            p = row_of(x, y)
            f, r = StoreyField(p, 0), p.rooms["2"]
            g, vol = formations.RoomGrid(f, r), around(StoreyField(p, 0))
            for at in np.argwhere((g.depth > 0.4) & (g.depth < 1.0))[::9]:
                at = tuple(at)
                got = formations.piece(g, r, kind, at, 1.0, np.random.default_rng(1))
                stands = np.array([got["x"] + r.centre[0], r.centre[1] - got["z"]])
                went.append(float((np.array([g.X[at], g.Y[at]]) - stands) @ [g.fx[at], g.fy[at]]))
                rungs = np.linspace(formations.WALL_FOOT, max(kind.size, formations.WALL_FOOT), 5)
                stood.append(float(np.median(vol.depth(on_ground(f, stands[:1], stands[1:], *rungs))[0])))
        self.assertGreater(min(stood), -2.5, "none stands free of the carved rock")
        self.assertGreater(np.mean(np.array(stood) < 2.0), 0.8, "nearly all show before it")
        self.assertGreater(max(went), 0.5)
        self.assertGreaterEqual(min(went), -carved_volume.OUT_MOST - 0.01, "and none comes far into the room")

    def test_what_hangs_stands_at_the_carved_roof(self):
        for x, y in SPOTS:
            p = row_of(x, y)
            f = StoreyField(p, 0)
            g, vol = formations.RoomGrid(f, p.rooms["2"]), around(f)
            deep = g.depth > 3.0
            at = np.stack([g.X[deep], g.Y[deep], g.roof[deep] + p.rooms["2"].floor], axis=1)
            self.assertIs(bool((vol.depth(at + [0, 0, 0.05])[0] > -0.6).mean() > 0.97), True, (x, y))
            self.assertGreater(np.mean(vol.depth(at - [0, 0, 0.4])[0] < 0.0), 0.9, (x, y))

    def test_windows_cut_anywhere_give_the_same_rock(self):
        f = StoreyField(row_of(10, 10), 0)
        plain = step.plain_parts(f, f.place, 0)
        whole = carved.carve(f, plain)
        with mock.patch.object(carved, "CORE", 2 * carved_volume.SIDE):
            pieced = carved.carve(f, plain)
        self.assertLessEqual(max([rays for _room, rays in carved_mesh.leaks(f, plain, pieced)], default=0), 30)
        area = [sum(np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() for v, _n, t in (parts["walls"], parts["walls_high"]))
                for parts in (whole, pieced)]
        self.assertAlmostEqual(area[1] / area[0], 1.0, delta=0.01)

    def test_a_hidden_way_shows_nothing_in_the_tiles_rock(self):
        rooms = [room(k + 1, 10 + 2 * k, 10) for k in range(2)]
        p = place(rooms)
        f = StoreyField(p, 0)
        plain = step.plain_parts(f, p, 0)
        bare = carved.carve(f, plain)
        g = StoreyField(p, 0)
        r = g.members[0]
        g.secret_lines = [(*r.centre, r.centre[0], r.centre[1] + r.half[1] + 4.0)]
        told = carved.carve(g, plain)
        for name in bare:
            np.testing.assert_array_equal(bare[name][0], told[name][0], name)

    def test_nobody_stands_in_a_dripstone_that_is_drawn(self):
        met = 0
        for spot in (SPOTS[0], SPOTS[2]):
            f, _plain, after = built(row_of(*spot))
            drawn = np.concatenate([after[name][0] for name in ("walls", "walls_high") if name in after])
            for r in f.members:
                rock, (rows, _stand) = carved_volume.around(f, r), zones.floor_mask(f, r)
                for at, long, wide, way in rock.drips:
                    i, j = int(np.floor(at[0] - r.centre[0] + r.half[0])), int(np.floor(r.centre[1] - at[1] + r.half[1]))
                    if way < 0 or not (0 <= i < len(rows[0]) and 0 <= j < len(rows)):
                        continue
                    met += 1
                    near = np.hypot(drawn[:, 0] - at[0], -drawn[:, 2] - at[1]) < wide + 0.3
                    self.assertTrue((near & (np.abs(drawn[:, 1] - at[2] - long / 2) < long / 2)).any(), "the dripstone is drawn")
                    self.assertEqual(rows[j][i], "0", "a figure would stand in it")
                    self.assertLess(rock.room_left(at[:1], at[1:2], np.array([9.0]))[0], 0.0)
        self.assertGreater(met, 4)

    def test_what_reads_the_rock_reads_what_is_drawn(self):
        for x, y in SPOTS:
            p = row_of(x, y)
            f, plain, after = built(p)
            v = np.concatenate([after[n][0][np.unique(after[n][2])] for n in ("walls", "walls_high") if n in after])
            g = StoreyField(p, 0)
            r = g.members[1]
            at = np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)
            vol = carved_volume.around(g, r).vol
            near = (np.abs(at[:, :2] - r.centre) < np.array(r.half) - 1.0).all(axis=1)
            at = at[near]
            at = at[vol.read(vol.share, at) > worn.FORMS["natural"] * 0.9]
            self.assertGreater(len(at), 100)
            self.assertLess(float(np.median(np.abs(vol.depth(at)[0]))), 0.15, (x, y))

    def test_windows_of_a_storey_join_without_a_crack(self):
        f = StoreyField(row_of(10, 10, 4), 0)
        rock = carved_volume.rock_points(f)
        past, size = carved_volume.MARGIN, np.array([24, 24])
        middle = np.rint(np.array(f.members[2].centre) / carved_volume.COARSE).astype(int)
        a, b = (carved_volume.volume_of(f, (*(low - past), *(low + size + past)), rock) for low in (middle - size // 2, middle - size // 2 + [9, -7]))
        both = np.stack(np.meshgrid(*(np.arange(m - 2, m + 3) * carved_volume.COARSE for m in middle), np.arange(0.5, 6.0, 0.5), indexing="ij"), axis=-1).reshape(-1, 3)
        np.testing.assert_allclose(a.depth(both)[0], b.depth(both)[0], atol=0.02)

    def test_every_bake_is_the_same(self):
        f = StoreyField(row_of(10, 10), 0)
        before = step.plain_parts(f, f.place, 0)
        once, again = (carved.carve(f, before) for _ in range(2))
        for name in once:
            for a, b in zip(once[name], again[name], strict=True):
                np.testing.assert_array_equal(a, b)

    def test_neighbouring_hollows_keep_rock_between_them(self):
        p = place([room(1, 10, 10), room(2, 11, 10)], [])
        f, _plain, after = built(p)
        side = p.rooms["1"].centre[0] + p.rooms["1"].half[0]
        vol = around(f)
        y = np.linspace(p.rooms["1"].centre[1] - 6.0, p.rooms["1"].centre[1] + 6.0, 60)
        self.assertGreater(vol.depth(on_ground(f, np.full(60, side), y, 0.5, 1.5, 2.5))[0].min(), 0.0)

    def test_a_cut_keeps_the_surface_and_gives_each_side_its_own(self):
        rng = np.random.default_rng(1)
        v, tri = rng.random((300, 3)), rng.integers(0, 300, (500, 3))
        tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
        cut, _rows, below, above = carved_mesh.split_at(v, [], tri, v[:, 2] - 0.5)

        def area(at, some):
            return np.linalg.norm(np.cross(at[some[:, 1]] - at[some[:, 0]], at[some[:, 2]] - at[some[:, 0]]), axis=1).sum()
        self.assertAlmostEqual(area(v, tri), area(cut, below) + area(cut, above), places=9)
        self.assertLessEqual(cut[below][:, :, 2].max(), 0.5 + 1e-9)
        self.assertGreaterEqual(cut[above][:, :, 2].min(), 0.5 - 1e-9)


if __name__ == "__main__":
    unittest.main()
