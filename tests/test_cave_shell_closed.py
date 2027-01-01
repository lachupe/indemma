"""FIX.796 step 3 (MAPEDIT.1261, REQ-69, 118902 Lofty Cavern: "Still exactly the same tearing"): the cave's hollow is one closed surface.
Every edge of a storey's welded hollow mesh (floor + walls + ceiling + dark) is used by exactly two triangles, except edges on a declared
opening (a way's side into a built room, a void's column, a built room). Ratchet 0, on the made-up caves of tests/test_cave_shell.py.

    python3 -m pytest -q tests/test_cave_shell_closed.py
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake.cave_shell import mesh, outline, rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from test_cave_shell import place, room, water_room  # noqa: E402

LOOSE_MOST = 0      # the ratchet: loose edges of the hollow on all the caves below together


def caves():
    """[(name, place, storey)]: the made-up caves of tests/test_cave_shell.py, each finish at three spots of the noise."""
    out = []
    for owner in ("natural", "rough", "finished"):
        for x, y in ((10, 10), (23, 7), (41, 30)):
            out.append(("four %s at %s" % (owner, (x, y)), place(
                [room(1, x, y, owner=owner), room(2, x + 1, y, owner=owner), room(3, x + 1, y + 1, owner=owner), room(4, x, y + 1, owner=owner)],
                [("1", "2"), ("2", "3"), ("3", "4")]), 0))
    out.append(("half lost in darkness", place([room(1, 10, 10, unseen=True), room(2, 11, 10), room(3, 12, 10, unseen=True)],
                                               [("1", "2"), ("2", "3")]), 0))
    out.append(("high and told", place([room(1, 23, 7, name="High Cavern"), room(2, 24, 7, name="Lofty Cavern", ceiling=9.0), room(3, 24, 8)],
                                       [("1", "2"), ("2", "3")]), 0))
    out.append(("vast", place([room(1, 10, 10, hall="h", reach={"e": 40.0, "s": 40.0}), room(2, 13, 10)]), 0))
    wet = room(1, 10, 10)
    wet.terrain = "WATER"
    out.append(("water", place([wet, room(2, 11, 10)], [("1", "2")]), 0))
    for x, y in ((10, 10), (23, 7), (41, 30)):
        out.append(("columnar basalt at %s" % ((x, y),), place(
            [room(1, x, y, rock="basalt"), room(2, x + 1, y, owner="rough", rock="basalt"), room(3, x + 1, y + 1), room(4, x, y + 1, rock="basalt")],
            [("1", "2"), ("2", "3"), ("3", "4")]), 0))
    out.append(("troll hold", place([room(1, 41, 30, folk="troll"), room(2, 42, 30, folk="troll", chamber=False), room(3, 42, 31, folk="troll")],
                                    [("1", "2"), ("2", "3")]), 0))
    for owner in ("natural", "rough", "finished"):
        cave, hall = room(1, 23, 7, owner=owner), room(2, 24, 7, name="Hewn Halls", owner="built")
        p = place([cave, hall])
        p.stubs.append(("1", R.STEP["east"], "open", "2"))       # into the built room beside it
        p.stubs.append(("1", R.STEP["south"], "open", "99"))     # out, to a room of another frame
        out.append(("a way into a built room, %s" % owner, p, 0))
    cave, hall = room(1, 10, 10), room(2, 10, 11, name="Hewn Halls", owner="built")
    p = place([cave, hall])
    p.secrets.append(("1", R.STEP["north"], "north", "2"))
    out.append(("a hidden way into a built room", p, 0))
    cave, hall = room(1, 10, 10), room(2, 11, 10, name="Storage Room", owner="built")
    deep = R.Room("3", "Underground Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, -2, 0.0, "", "natural", True)
    deep.unseen = True
    over = R.Room("4", "Granite Chamber", "INDOORS", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "built", False)
    p = place([cave, hall, deep, over])
    p.stubs.append(("1", R.STEP["east"], "open", "2"))
    out.append(("under a built room", p, -2))
    out.append(("beside a built room over", p, 0))
    p = place([room(1, 10, 10), room(2, 11, 10), room(3, 12, 10)], [("1", "2"), ("2", "3")])
    p.voids = [p.rooms["3"]]
    out.append(("by a void", p, 0))
    return out


def half_bridge(x, y):
    """A bridge whose cell lies half over a channel's water and half over the rock of a grotto beside it."""
    water, grotto = water_room(1, x, y), room(2, x, y)
    water.width = grotto.width = 0.5
    grotto.west += 0.5
    bridge = R.Room("3", "Hall", "CITY", x - 0.5, y - 0.5, 1.0, 1.0, 1, 0.0, "dwarven", "built", False, bridge=True, sky="roofed")
    return place([water, grotto, bridge])


def built(p, storey):
    f = StoreyField(p, storey)
    return f, mesh.open_voids(mesh.build(f), f)


class Closed(unittest.TestCase):
    def test_the_hollow_is_closed_but_at_its_declared_openings(self):
        loose = {}
        for name, p, storey in caves():
            f, parts = built(p, storey)
            got = np.concatenate(mesh.loose_edges(f, parts))
            if len(got):
                loose[name] = [tuple(round(float(c), 2) for c in m) for m in got[:4]]
        total = sum(len(v) for v in loose.values())
        self.assertLessEqual(total, LOOSE_MOST, "loose edges of the hollow (a hole or a fold): %s" % loose)

    def test_the_rock_round_a_bridge_that_is_half_over_the_rock_is_no_hole(self):
        for x, y in ((10, 10), (23, 7), (41, 30)):
            p = half_bridge(x, y)
            f, parts = built(p, 0)
            holes, folds = mesh.loose_edges(f, parts)
            self.assertEqual((len(holes), len(folds)), (0, 0), (x, y, holes[:4].tolist(), folds[:4].tolist()))

    def test_a_hole_under_the_dry_half_of_a_bridge_is_found(self):
        p = half_bridge(10, 10)
        f, parts = built(p, 0)
        v, n, tri = parts["floor"]
        middle, (cx, cy) = v[tri].mean(axis=1), p.rooms["2"].centre
        lost = np.argmin(np.hypot(middle[:, 0] - cx, -middle[:, 2] - cy))
        holes, _folds = mesh.loose_edges(f, dict(parts, floor=(v, n, np.delete(tri, lost, axis=0))))
        self.assertEqual(len(holes), 3)

    def test_a_hole_beside_the_side_of_a_bridge_is_found_in_every_part_of_the_cave(self):
        for x, y in ((10, 10), (23, 7)):
            p = half_bridge(x, y)
            f, parts = built(p, 0)
            (cx, cy), (hx, hy) = p.rooms["3"].centre, p.rooms["3"].half
            sides = [side for _step, side, _beside in mesh.sides_of(p, p.rooms["3"])]
            for name in ("floor", "ceiling"):
                with self.subTest(at=(x, y), part=name):
                    v, n, tri = parts[name]
                    middle = v[tri].mean(axis=1)
                    px, py = middle[:, 0], -middle[:, 2]
                    beside = f.near_lines(px, py, sides) < mesh.DECLARED_NEAR
                    dry = (px > cx + mesh.DECLARED_NEAR + 1.0) & (np.abs(px - cx) < hx) & (np.abs(py - cy) < hy)
                    spots = np.flatnonzero(beside & dry)
                    self.assertGreater(len(spots), 0)
                    for lost in spots[::max(1, len(spots) // 4)]:
                        holes, _folds = mesh.loose_edges(f, dict(parts, **{name: (v, n, np.delete(tri, lost, axis=0))}))
                        self.assertEqual(len(holes), 3, middle[lost].round(2).tolist())

    def test_the_walls_foot_and_head_are_the_floors_and_the_ceilings_edge(self):
        # one point, not two that lie close: the floor's edge is the wall's first row and the ceiling's its last (walls(), hollow())
        p = place([room(1, 10, 10), room(2, 11, 10)], [("1", "2")])
        f = StoreyField(p, 0)
        parts = mesh.build(f)
        walls = np.round(parts["walls"][0] * 64).astype(np.int64)
        high = np.round(parts["walls_high"][0] * 64).astype(np.int64)
        for name, against in (("floor", walls), ("ceiling", high)):
            v = np.round(parts[name][0] * 64).astype(np.int64)
            t = parts[name][2]
            e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
            u, count = np.unique(e, axis=0, return_counts=True)
            edge = np.unique(u[count == 1].reshape(-1))
            self.assertTrue(len(edge), name)
            on_wall = {tuple(x) for x in against}
            self.assertTrue(all(tuple(x) in on_wall for x in v[edge]), "%s's edge is not the wall's" % name)

    def test_a_hollow_is_cut_to_its_outline_on_the_grid(self):
        # outline.cells(): the triangles' edge is the loops, wound with the hollow on their left, and no cell turns over
        xs = ys = np.arange(-6.0, 6.01, 1.0)
        X, Y = np.meshgrid(xs, ys)
        F = np.minimum(np.hypot(X - 1.2, Y) - 3.1, np.hypot(X + 2.4, Y + 2.0) - 1.6)
        F = np.maximum(F, 0.8 - np.hypot(X - 1.4, Y - 0.3))          # a pillar
        F[5, 5] = 0.0                                                   # a point right on the line
        pts, tri, cells, loops = outline.cells(xs, ys, F)
        e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
        u, count = np.unique(e, axis=0, return_counts=True)
        self.assertEqual(set(count), {1, 2})
        rim = {tuple(sorted((int(a), int(b)))) for lp in loops for a, b in zip(lp, np.roll(lp, -1))}
        self.assertEqual({tuple(x) for x in u[count == 1]}, rim)
        a = pts[tri]
        area = (a[:, 1, 0] - a[:, 0, 0]) * (a[:, 2, 1] - a[:, 0, 1]) - (a[:, 2, 0] - a[:, 0, 0]) * (a[:, 1, 1] - a[:, 0, 1])
        self.assertGreater(float(area.min()), 0.0)
        self.assertGreaterEqual(len(loops), 2)                          # the outer line and the pillar's
        self.assertEqual(len(cells), len(tri))

    def test_an_open_strip_of_two_columns_keeps_its_quads(self):
        # a jamb's lintel two columns wide lost its only quad (open_quads() read the wrap off the corners), and jambs() failed on the empty
        # strip (the Last Bridge Fortress, storey -3, in FIX.796's world dry run)
        for n in (2, 3, 7):
            tri = mesh.open_quads(10, 3, n)
            self.assertEqual(len(tri), 3 * (n - 1) * 2)
            self.assertLess(int(((tri - 10) % n).max(axis=1).min()), n)       # no quad from the last column back to the first
            self.assertTrue((((tri - 10) % n).max(axis=1) - ((tri - 10) % n).min(axis=1) <= 1).all())


if __name__ == "__main__":
    unittest.main()
