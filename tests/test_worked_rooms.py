"""Rooms of worked stone in the cave shell (bake/cave_shell/worked.py) on made-up maps: they keep their size, their walls stand straight and
their corners true, and every way and every leaf keeps its width whatever the room across is.

    python3 -m unittest tests/test_worked_rooms.py
"""
import unittest

import numpy as np

from bake.cave_shell import checks, mesh, worked
from bake.cave_shell import rooms as R
from bake.cave_shell.field import StoreyField
from tests.test_cave_shell import place, room

OWNERS = ("worked", "natural", "rough", "finished")
BACK = {"north": "south", "south": "north", "east": "west", "west": "east"}
SOLID = ("floor", "walls", "walls_high", "ceiling")
FACED = ("walls", "walls_high")


def made(k, x, y, owner="worked", floor=0.0, size=None, **more):
    r = room(k, x, y, owner=owner, **more)
    r.floor = floor
    if size:
        r.width, r.height = size
    return r


def door(p, a, b, side, width=2.75, height=3.4, depth=0.15, upright=False):
    window = {"at": [0.0, 0.0], "width": width, "height": height, "depth": depth}
    if upright:
        window["upright"] = True
    p.windows = [*getattr(p, "windows", []), (a, side, window, b), (b, BACK[side], window, a)]
    return p


def built(p):
    f = StoreyField(p, 0)
    return f, mesh.build(f)


def faces(parts, names=SOLID):
    return np.concatenate([parts[n][0][parts[n][-1]] for n in names if len(parts[n][-1])])


def reach(tri, start, way):
    """How far a look goes from `start` along `way` before it meets a triangle."""
    a, one, two = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    start, way = np.asarray(start, float), np.asarray(way, float)
    h = np.cross(way, two)
    det = (one * h).sum(axis=1)
    inv = np.where(np.abs(det) > 1e-12, 1.0 / np.where(np.abs(det) > 1e-12, det, 1.0), 0.0)
    q = np.cross(start - a, one)
    u, v, t = ((start - a) * h).sum(axis=1) * inv, (q @ way) * inv, (two * q).sum(axis=1) * inv
    hit = (inv != 0.0) & (u >= -1e-7) & (v >= -1e-7) & (u + v <= 1.0 + 1e-7) & (t > 1e-6)
    return float(t[hit].min()) if hit.any() else np.inf


class WorkedRooms(unittest.TestCase):
    def places(self):
        for owner in OWNERS:
            yield owner, place([made(1, 10, 10), made(2, 11, 10, owner)], [("1", "2")])
            yield owner, place([made(1, 10, 10), made(2, 11, 10, owner)])
            yield owner, place([made(1, 10, 10), made(2, 11, 10, owner, size=(0.5, 0.5))], [("1", "2")])
            yield owner, place([made(1, 10, 10, size=(2.0, 2.0)), made(2, 12, 10, owner), made(3, 12, 11, owner), made(4, 10, 9, owner)],
                               [("1", "2"), ("1", "3"), ("1", "4")])
            yield owner, door(place([made(1, 10, 10), made(2, 11, 10, owner)], [("1", "2")]), "1", "2", "east")
            yield owner, door(place([made(1, 10, 10), made(2, 11, 10, owner)], [("1", "2")]), "1", "2", "east", 1.91, upright=True)
            yield owner, door(place([made(1, 10, 10), made(2, 11, 10, owner, chamber=False)], [("1", "2")]), "1", "2", "east", 2.0, 3.65, 1.2)

    def test_the_hollow_is_closed_and_every_way_and_rib_holds(self):
        for owner, p in self.places():
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], owner)
            self.assertEqual(checks.check(f, mesh.plan_of(f)[7])[0]["rib"], [], owner)

    def test_a_room_keeps_its_size_with_upright_walls_a_level_floor_and_true_corners(self):
        for owner, p in self.places():
            f, parts = built(p)
            tri, r = faces(parts), p.rooms["1"]
            (cx, cy), (hx, hy) = r.centre, r.half
            for height in (0.3, 1.5, 2.8, 4.0):
                for off in (-0.35, 0.35):
                    self.assertAlmostEqual(reach(tri, (cx + 2 * hx * off, height, -cy), (0.0, 0.0, -1.0)), hy - worked.WALL, places=2)
                    self.assertAlmostEqual(reach(tri, (cx, height, -(cy + 2 * hy * off)), (-1.0, 0.0, 0.0)), hx - worked.WALL, places=2)
            points = np.concatenate([parts[n][0] for n in FACED])
            for sx in (-1, 1):
                for sy in (-1, 1):
                    corner = np.array([cx + sx * (hx - worked.WALL), -(cy + sy * (hy - worked.WALL))])
                    self.assertLess(np.hypot(*(points[:, [0, 2]] - corner).T).min(), 1e-6, owner)
            ground = parts["floor"][0]
            mine = (np.abs(ground[:, 0] - cx) < hx) & (np.abs(-ground[:, 2] - cy) < hy)
            self.assertLess(float(np.ptp(ground[mine, 1])), 1e-6)

    def test_an_opening_is_as_wide_and_as_high_as_its_leaf_all_through_the_wall(self):
        for owner in OWNERS:
            for wide, tall, upright in ((1.91, 3.4, True), (2.75, 3.4, False), (2.0, 3.65, False), (4.0, 4.16, True)):
                p = door(place([made(1, 10, 10), made(2, 11, 10, owner)], [("1", "2")]), "1", "2", "east", wide, tall, 0.15, upright)
                tri = faces(built(p)[1])
                x, y = 10.5 * R.CELL, 10.0 * R.CELL
                for deep in (-0.7, -0.4, 0.0, 0.4, 0.7):
                    for height in (0.2, 1.2, 2.4):
                        for way in (-1.0, 1.0):
                            half = reach(tri, (x + deep, height, -y), (0.0, 0.0, way))
                            self.assertGreaterEqual(half, wide / 2.0 - 0.01)
                            if deep <= 0.0:
                                self.assertLess(half, wide / 2.0 + 0.05)
                    if deep > 0.0 and owner != "worked":
                        continue
                    self.assertAlmostEqual(reach(tri, (x + deep, 1.0, -y), (0.0, 1.0, 0.0)) + 1.0, tall, places=1)
                    if upright:
                        self.assertGreater(reach(tri, (x + deep, 1.0, -(y + 0.48 * wide)), (0.0, 1.0, 0.0)) + 1.0, tall - 0.05)

    def test_the_wall_stands_out_only_beside_its_opening(self):
        p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east")
        tri = faces(built(p)[1])
        x, y, half = 10.5 * R.CELL, 10.0 * R.CELL, 2.75 / 2.0
        for side, out in ((-1.0, 0.0), (1.0, 0.0)):
            for along, deep in ((half + 0.1, 0.8), (half + worked.RETURN - 0.05, 0.8), (half + worked.RETURN + 0.05, worked.WALL), (6.0, worked.WALL)):
                for way in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(tri, (x - way * 4.0, 1.4, -(y + side * along)), (way, 0.0, 0.0)), 4.0 - deep + out, places=2)

    def test_a_way_with_nothing_in_it_keeps_its_width_and_height(self):
        for owner in OWNERS:
            tri = faces(built(place([made(1, 10, 10), made(2, 11, 10, owner)], [("1", "2")]))[1])
            for deep in (-0.4, -0.2, 0.0):
                for way in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(tri, (10.5 * R.CELL + deep, 1.5, -10.0 * R.CELL), (0.0, 0.0, way)), 2.6, places=1)

    def test_a_floor_beside_rock_does_not_follow_the_room_behind_it(self):
        p = place([made(1, 10, 10), made(2, 11, 10, floor=2.0)])
        ground = built(p)[1]["floor"][0]
        mine = np.abs(ground[:, 0] - 10 * R.CELL) < 8.0
        self.assertLess(float(np.ptp(ground[mine, 1])), 1e-6)

    def test_corners_are_lit_sharp(self):
        parts = built(place([made(1, 10, 10)]))[1]
        for name in FACED:
            normal = np.abs(parts[name][1])
            self.assertGreater(float(normal.max(axis=1).min()), 0.999)

    def test_no_room_is_worked_unless_it_is_given_the_form(self):
        for owner in ("natural", "rough", "finished"):
            f = StoreyField(place([room(1, 10, 10, owner=owner)]), 0)
            self.assertEqual((f.worked, f.whole, f.worked_corners), ([], [], []))


if __name__ == "__main__":
    unittest.main()
