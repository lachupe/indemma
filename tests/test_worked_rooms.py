"""Rooms of worked stone in the cave shell (bake/cave_shell/worked.py) on made-up maps: they keep their size, their walls stand straight and
their corners true, and every way and every leaf keeps its width whatever the room across is.

    python3 -m unittest tests/test_worked_rooms.py
"""
import itertools
import os
import unittest
from unittest import mock

import numpy as np

from bake.cave_shell import blocks, brickwork, checks, isles, laid_floors, mesh, packing, secrets, step, tone, ways, worked, worked_doors, worked_leaves, worked_slabs, worked_vaults, worked_walls
from bake.cave_shell import rooms as R
from bake.cave_shell.field import StoreyField
from bake.tools import cave_shell_census
from bake.ways import way_records
from tests.test_cave_shell import place, room
from tests.test_cave_shell_blocks import way_end
from tools import doorway_openings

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


def door(p, a, b, side, width=2.75, height=3.4, depth=0.15, upright=False, head=""):
    window = {"at": [0.0, 0.0], "width": width, "height": height, "depth": depth}
    if upright:
        window["upright"] = True
    if head:
        window["head"] = head
    p.windows = [*getattr(p, "windows", []), (a, side, window, b), (b, BACK[side], window, a)]
    return p


def slabbed(p, a, b, side, shape="open", width=4.0, height=4.15, frame="", hinge="a", kind="slab"):
    """The place with a moving slab, or a leaf of another `kind`, in its way between `a` and `b`, as the way records tell one."""
    def face(k, to, far):
        return {"room": k, "dir": to, "far": far, "window": {"at": [0.0, 0.0], "width": width, "height": height, "depth": 0.15}}
    size = {"shape": shape, "width": width, "height": height}
    row = {"key": "k", "kind": "door", "drawer": "way_object", "opening": dict(size), "frame": {"file": frame},
           "leaf": {"kind": kind, "hinge": hinge, "size": [width, height], "opening": dict(size)}, "faces": {"a": face(a, side, b), "b": face(b, BACK[side], a)}}
    doc = {"sides": {"rows": {"k": row}}}
    p.windows, p.framed = way_records.framed_windows(doc, [a, b]), way_records.framed_faces(doc, [a, b])
    worked_slabs.throats(p)
    return doc


def prism(slab, side, turn=0.0):
    """The triangles of a slab before the wall across the east side of a room, `turn` radians open."""
    rim = [(x, h) for x, h in slab.rim if x or not h]
    rim = np.array([*[(-x, h) for x, h in rim], *rim[::-1]])
    out = []
    for deep in (0.0, worked_slabs.THICK):
        off = (rim[:, 0] - slab.hinge) * np.cos(turn) + deep * np.sin(turn) + slab.hinge
        away = deep * np.cos(turn) - (rim[:, 0] - slab.hinge) * np.sin(turn)
        out.append(np.stack([slab.line - away, rim[:, 1], -(slab.door.at + worked_slabs.hand(side) * off)], axis=1))
    count, (back, front) = len(rim), out
    fans = [(row[0], row[k], row[k + 1]) for row in out for k in range(1, count - 1)]
    sides = [tri for k in range(count) for tri in ((back[k], front[k], front[(k + 1) % count]), (back[k], front[(k + 1) % count], back[(k + 1) % count]))]
    return np.array(fans + sides)


def looks_past(lap, moved, sunk, stopped):
    """How many straight looks pass between the stone beside an opening and the slab shut before it, in the plane across the opening's edge: (how far
    outside the opening, how far out of the stone). `moved` and `sunk`: how far the file's grid puts the stone's edge and its face."""
    gap, deep = worked_slabs.GAP, worked_slabs.GAP + worked_slabs.GROOVE_DEEP
    far, (a, b), (c, d) = gap + worked_slabs.THICK, worked_slabs.GROOVE, worked_slabs.STOP
    leaf = [(-3.0, gap, a, deep), (-3.0, deep, lap, far), (b, gap, lap, deep)] if stopped else [(-3.0, gap, lap, far)]
    stop = [(c, -worked_slabs.STOP_FOOT, d, gap + worked_slabs.STOP_IN)] if stopped else []
    solid = np.array([(moved, -3.0, 3.0, sunk), *leaf, *stop])
    corners = np.array([(x, z) for x0, z0, x1, z1 in solid for x in (x0, x1) for z in (z0, z1) if abs(x) < 1.0 and z > -1.0])
    steps = np.array([(x, z) for x in (-2e-4, 2e-4) for z in (-2e-4, 2e-4)])
    points = (corners[:, None] + steps[None]).reshape(-1, 2)
    one, two = (points[k.ravel()] for k in np.meshgrid(np.arange(len(points)), np.arange(len(points)), indexing="ij"))
    way = two - one
    long = np.hypot(*way.T)
    one, way = one[long > 1e-3], (way[long > 1e-3].T / long[long > 1e-3]).T
    way = np.where(way[:, :1] < 0.0, -way, way)
    with np.errstate(divide="ignore", invalid="ignore"):
        low, high = (solid[:, None, :2] - one[None]) / way[None], (solid[:, None, 2:] - one[None]) / way[None]
    first, last = np.minimum(low, high).max(axis=2), np.maximum(low, high).min(axis=2)
    free = ~(first < last - 1e-9).any(axis=0)
    past = one + way * ((1.0 - one[:, 0]) / np.where(way[:, 0] == 0.0, 1.0, way[:, 0]))[:, None]
    before = one + way * ((-0.5 - one[:, 0]) / np.where(way[:, 0] == 0.0, 1.0, way[:, 0]))[:, None]
    return int((free & (way[:, 0] > 1e-6) & (past[:, 1] > sunk) & (before[:, 1] < gap)).sum())


def built(p):
    f = StoreyField(p, 0)
    return f, mesh.build(f)


def faces(parts, names=SOLID):
    return np.concatenate([parts[n][0][parts[n][-1]] for n in names if len(parts[n][-1])])


def joint_depth(joints, u, h):
    """How deep a wall of brick is to lie at its points: 3/64 back on a bed's and a rise's line, out to the brick's face 2/64 either side of it."""
    lines = [(row[0], row[-1], bed, bed) for row in joints.rises[:1] for bed in joints.beds]
    lines += [(x, x, low, high) for row, low, high in zip(joints.rises, joints.beds, joints.beds[1:], strict=False) for x in row]
    off = np.min([np.maximum(np.abs(u - np.clip(u, a, b)), np.abs(h - np.clip(h, low, high))) for a, b, low, high in lines], axis=0)
    return -3 / 64 * np.maximum(1.0 - off * 64 / 2, 0.0)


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
            for height in (0.5, 1.5, 2.8, 4.0):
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
                for deep in (-0.5, -0.3, 0.0, 0.3, 0.5):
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

    def test_the_wall_stands_out_beside_its_opening_with_the_reveals_cut_in_it(self):
        p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east", upright=True)
        tri = faces(built(p)[1])
        x, y, half = 10.5 * R.CELL, 10.0 * R.CELL, 2.75 / 2.0
        rows = [(half + off, 0.8 - deep) for off, deep in ((0.06, 0.24), (0.28, 0.12), (0.52, 0.0))]
        for along, out in (*rows, (half + worked.RETURN + 0.05, worked.WALL), (6.0, worked.WALL)):
            for side in (-1.0, 1.0):
                for way in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(tri, (x - way * 4.0, 1.4, -(y + side * along)), (way, 0.0, 0.0)), 4.0 - out, places=2)

    def test_a_head_follows_the_outline_its_opening_is_told(self):
        for head, tall in (("arch", 3.4), ("stepped", 3.45), ("square", 3.4)):
            p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east", 2.8, tall, 1.1, head=head)
            tri = faces(built(p)[1])
            for share in (0.0, 0.3, 0.6, 0.8, 0.95):
                for deep in (-0.5, 0.0, 0.5):
                    under = tall - float(worked_doors.dropped(head, 1.4, share * 1.4))
                    self.assertAlmostEqual(reach(tri, (10.5 * R.CELL + deep, 1.0, -(10.0 * R.CELL + share * 1.4)), (0.0, 1.0, 0.0)) + 1.0, under, delta=0.03)

    def test_the_wall_lies_flat_under_the_edge_of_a_slab_hung_before_it(self):
        for head, tall in (("stepped", 3.45), ("square", 3.4)):
            p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east", 2.8, tall, 1.1, head=head)
            p.windows = [(k, side, {**window, "seated": k == "1"}, other) for k, side, window, other in p.windows]
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
            tri = faces(parts)
            x, y = 10.5 * R.CELL, 10.0 * R.CELL
            for way, rows in ((1.0, ((0.01, 0.0), (0.07, 0.0), (0.13, 0.0), (0.20, 0.24), (0.42, 0.12))), (-1.0, ((0.01, 0.24), (0.28, 0.12), (0.52, 0.0)))):
                for off, deep in rows:
                    for start in ((1.4, y + 1.4 + off), (1.4, y - 1.4 - off), (tall + off, y)):
                        self.assertAlmostEqual(reach(tri, (x - way * 4.0, start[0], -start[1]), (way, 0.0, 0.0)), 4.0 - 0.8 + deep, delta=0.02, msg=str((head, way, off)))
            for deep in np.linspace(-0.75, 0.5, 6):
                for side in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(tri, (x + deep, 1.4, -y), (0.0, 0.0, side)), 1.4, delta=0.01)

    def test_an_opening_has_the_head_of_its_own_frame(self):
        for name, points in worked_doors.OUTLINES.items():
            wide = points[-1][0]
            p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east", 2.0 * wide, 3.4, 1.1, head="arch")
            p.windows = [(k, side, {**window, "frame": name}, other) for k, side, window, other in p.windows]
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], name)
            tri = faces(parts)
            for off in np.array((0.0, 0.2, 0.5, 0.7, 0.9, 0.97)) * wide:
                low, high = (3.4 - float(np.interp(at, *np.array(points).T)) for at in (off + 0.03, off - 0.03))
                for deep in (-0.5, -0.25, 0.0, 0.25, 0.5):
                    crown = reach(tri, (10.5 * R.CELL + deep, 1.0, -(10.0 * R.CELL + off)), (0.0, 1.0, 0.0)) + 1.0
                    self.assertTrue(low - 0.03 < crown < high + 0.03, (name, off, deep, low, crown, high))
            self.assertFalse([row for row in worked_walls.unfit(f) if row[2] == "head"])

    def test_the_outlines_are_what_the_frames_models_measure(self):
        for name, points in worked_doors.OUTLINES.items():
            path = os.path.join(doorway_openings.HERE, "assets", name + ".glb")
            if not os.path.exists(path):
                continue
            (x, down), told = np.array(points).T, doorway_openings.measure(path)
            self.assertAlmostEqual(2.0 * x[-1], told["width"], delta=0.05, msg=name)
            across, up = np.arange(0.005, x[-1] + 0.1, 0.01), np.arange(told["height"] - down[-1] - 0.3, told["height"] - 0.02, 0.05)
            shut = doorway_openings.covered(doorway_openings.triangles(path), across, up)
            half = across[np.argmax(shut, axis=1)]
            for at, wide in zip(told["height"] - up, half, strict=True):
                near = [float(np.interp(at + off, down + 1e-6 * np.arange(len(down)), x)) for off in (-0.04, 0.04)]
                self.assertTrue(near[0] - 0.04 < wide < near[1] + 0.04, (name, at, wide, near))

    def test_what_hangs_in_an_opening_tells_the_wall_round_it(self):
        def row(shape, **more):
            face = {"window": {"at": [0.0, 8.0], "width": 2.8, "height": 3.45, "depth": 1.1}}
            return {"kind": "door", "opening": {"shape": shape}, "faces": {"a": {"room": "1", "dir": "north", "far": "2", **face}, "b": {"room": "2", "dir": "south", "far": "1", **face}}, **more}
        slab = {"kind": "slab", "hinge": "a"}
        for made_row, seated, heads in ((row("stepped", leaf=slab), [True, False], ["stepped"] * 2), (row("square", leaf=slab), [True, False], ["square"] * 2),
                                        (row("open", leaf=slab), [None, None], ["square"] * 2), (row("arch", leaf={"kind": "kit", "hinge": "a"}), [None, None], ["arch"] * 2)):
            windows = [window for _room, _side, window, _far in way_records.framed_windows({"sides": {"rows": {"1|2": made_row}}}, ["1", "2"])]
            self.assertEqual([window.get("seated") for window in windows], seated)
            self.assertEqual([worked_doors.head_of(window) for window in windows], heads)

    def test_a_moving_slab_shuts_a_square_throat_where_nothing_shapes_the_opening(self):
        for chamber, owner, lap in ((True, "worked", worked_doors.LAP), (True, "rough", worked_doors.LAP), (False, "worked", worked_slabs.LAP_LOW)):
            p = place([made(1, 10, 10, chamber=chamber), made(2, 11, 10, owner)], [("1", "2")])
            slabbed(p, "1", "2", "east")
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
            (slab,), amiss = worked_slabs.fits(f)
            self.assertEqual((amiss, slab.lap, slab.rim), ([], lap, [(0.0, 3.45 + lap), (1.46, 3.45 + lap), (1.46, 0.0)]))
            tri, shut = faces(parts), prism(slab, (1, 0))
            x, y = 10.5 * R.CELL, 10.0 * R.CELL
            for deep in (-0.7, -0.35, 0.0):
                for way in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(tri, (x + deep, 1.2, -y), (0.0, 0.0, way)), 1.40, places=2)
                self.assertAlmostEqual(reach(tri, (x + deep, 1.2, -y), (0.0, 1.0, 0.0)) + 1.2, 3.45, places=2)
            for off, height in ((1.39, 1.0), (-1.39, 3.0), (0.3, 3.44), (1.38, 3.43), (0.4, 0.035)):
                for start in ((-0.3, 0.0, 2.0), (0.7, 0.9, 2.5), (0.7, -0.9, 0.4)):
                    start = np.array([x + start[0], start[2], -(y + start[1])])
                    way = np.array([x - 0.8, height, -(y + off)]) - start
                    self.assertGreaterEqual(reach(tri, start, way), 1.0, (off, height))
                    self.assertLess(reach(np.concatenate([tri, shut]), start, way), 1.2, (off, height))

    def test_a_slab_is_told_and_not_hung_where_its_wall_is_too_low_or_its_turn_is_not_clear(self):
        low = place([made(1, 10, 10, chamber=False, ceiling=3.3), made(2, 11, 10)], [("1", "2")])
        slabbed(low, "1", "2", "east")
        f = StoreyField(low, 0)
        self.assertEqual((worked_slabs.fits(f)[0], [row[2] for row in worked_slabs.fits(f)[1]]), ([], ["slab"]))
        self.assertIn(worked_slabs.fits(f)[1][0], worked_walls.unfit(f))
        self.assertEqual({window["width"] for _k, _side, window, _far in low.windows}, {4.0})
        p = place([made(1, 10, 10, chamber=False), made(2, 11, 10)], [("1", "2")])
        slabbed(p, "1", "2", "east")
        f = StoreyField(p, 0)
        (slab,), _amiss = worked_slabs.fits(f)
        self.assertEqual(worked_slabs.checked(f, slab), "")
        self.assertIn("over it", worked_slabs.checked(f, slab._replace(lap=2.0)))
        self.assertIn("rock in its way", worked_slabs.checked(f, slab._replace(line=slab.line + 0.3)))
        p.rooms["2"].floor = p.rooms["1"].floor + 4.6
        self.assertEqual(worked_slabs.fits(StoreyField(p, 0)), ([], [("1", (1, 0), "slab", "the floor across lies 4.60 higher")]))

    def test_a_slab_refused_by_the_floors_or_the_room_across_leaves_its_opening_and_its_support(self):
        for change in ({"floor": 4.6}, {"floor": 0.0, "owner": "built"}):
            p = place([made(1, 10, 10), made(2, 11, 10, **change)], [("1", "2")])
            slabbed(p, "1", "2", "east")
            self.assertEqual(len(worked_slabs.hung(p)), 1)
            self.assertEqual(worked_slabs.standing(p), [])
            self.assertEqual({(window["width"], window.get("seated")) for _k, _side, window, _far in p.windows}, {(4.0, None)})
            self.assertEqual([row[2] for row in worked_slabs.fits(StoreyField(p, 0))[1]], ["slab"])
        apart, level = (place([made(1, 10, 10), made(2, 11, 10, floor=floor)], [("1", "2")]) for floor in (4.6, 0.0))
        for p in (apart, level):
            slabbed(p, "1", "2", "east")
        self.assertEqual((list(R.supports_of(apart)), list(R.supports_of(level))), (["k"], []))

    def test_a_worked_room_leaves_a_far_caves_rock_alone_under_a_hall_s_outline(self):
        x, y = (v.ravel() for v in np.meshgrid(np.arange(140.0, 260.0), np.arange(130.0, 190.0)))
        corners = [(144.0, 134.0), (256.0, 134.0), (256.0, 186.0), (144.0, 186.0)]
        outline = [(*a, *b) for a, b in zip(corners, corners[1:] + corners[:1], strict=True)]
        with mock.patch.object(isles, "outlines", return_value=[outline]):
            def read(owner):
                f = StoreyField(place([made(1, 10, 10, "natural"), made(2, 11, 10, "natural"), made(9, 30, 10, owner)], [("1", "2")]), 0)
                return f(x, y), f
            before, _ = read("natural")
            after, f = read("worked")
            self.assertEqual(len(f.shapes.halls_within), 1)
        self.assertGreater(int((before < 0.0).sum()), 100)
        self.assertLess(float(np.abs(after - before).max()), 0.05)

    def test_a_worked_room_lends_nothing_to_a_cave_far_from_it(self):
        caves = [made(1, 10, 10, "natural", ceiling=36.0), made(2, 11, 10, "rough", ceiling=12.0)]
        (cx, cy), (hx, hy) = caves[0].centre, caves[0].half
        x, y = (v.ravel() for v in np.meshgrid(np.arange(cx - hx, cx + 3 * hx + 0.1), np.arange(cy - hy, cy + hy + 0.1)))

        def read(*more):
            f = StoreyField(place([*caves, *more], [("1", "2")]), 0)
            return [f(x, y), *mesh.heights(f, x, y), f.blends(x, y, ("wander", "soft", "rise")), f.tunnelled(x, y), mesh.unseen_share(f, x, y),
                    tone.at(f, x, y), blocks.depth_at(f, x, y)]
        alone = read()
        for more in ([made(8, 8, 10)], [made(8, 8, 10), made(9, 10, 13)]):
            for before, after in zip(alone, read(*more), strict=True):
                np.testing.assert_allclose(after, before, rtol=0.0, atol=1e-9)

    def test_the_worked_room_nearest_a_point_always_has_its_whole_share(self):
        rooms = [made(1, 10, 10), made(2, 14, 11), made(3, 20, 10, "natural")]
        f = StoreyField(place(rooms, []), 0)
        x, y = (v.ravel() for v in np.meshgrid(np.arange(60.0, 420.0, 7.0), np.arange(60.0, 300.0, 7.0)))
        lent = f.lent(x, y)
        np.testing.assert_array_equal(lent[mesh.own_cell(f, x, y), np.arange(len(x))], 1.0)
        self.assertTrue(np.isfinite(np.stack(mesh.heights(f, x, y))).all())

    def test_the_census_counts_a_laid_floor_as_the_floor(self):
        p = place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")])
        p.rooms["1"].laid = "gravel"
        f, parts = built(p)
        laid = laid_floors.lay(f, parts)
        self.assertIn("floor gravel", laid)
        view, plain = cave_shell_census.from_parts(laid), cave_shell_census.from_parts(parts)
        self.assertEqual(sorted(view), sorted(plain))

        def size(held):
            v, tri = held[cave_shell_census.FLOOR]
            return float(np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1).sum())
        self.assertAlmostEqual(size(view), size(plain), places=3)

    def test_a_slab_hinged_on_a_wall_that_is_not_worked_leaves_the_opening_alone(self):
        p = place([made(1, 10, 10), made(2, 11, 10, "rough")], [("1", "2")])
        slabbed(p, "1", "2", "east", hinge="b")
        self.assertEqual({(window["width"], window.get("seated")) for _k, _side, window, _far in p.windows}, {(4.0, None)})
        self.assertEqual(worked_slabs.hung(p), [])
        p = place([made(1, 10, 10), made(2, 11, 10, "built")], [("1", "2")])
        slabbed(p, "1", "2", "east")
        self.assertEqual(worked_slabs.fits(StoreyField(p, 0))[0], [])

    def test_a_slabs_outline_follows_its_openings_own_head(self):
        for head in ("stepped", "house_parts/dwarven/gate-wide", "house_parts/dwarven/gate"):
            door_of = worked_doors.Doorway(0.0, 1.4, 3.45, head, 4.3, True)
            rim = np.array(worked_slabs.rim(door_of, worked_doors.LAP))
            self.assertAlmostEqual(float(rim[:, 0].max()), 1.46)
            np.testing.assert_allclose(door_of.out(rim[1:-1, 0], rim[1:-1, 1]), worked_doors.LAP, atol=1e-6)

    def test_no_look_passes_the_joint_behind_a_slab_from_either_side(self):
        for lap, moved, sunk in itertools.product((worked_doors.LAP, worked_slabs.LAP_LOW), (-1.0 / 128.0, 0.0, 1.0 / 128.0), (-1.0 / 128.0, 0.0, 1.0 / 128.0)):
            self.assertEqual(looks_past(lap, moved, sunk, True), 0, (lap, moved, sunk))
            self.assertGreater(looks_past(lap, moved, min(sunk, 0.0), False), 0, (lap, moved, sunk))

    def test_a_slab_turns_clear_of_the_stop_behind_it(self):
        for head, lap in itertools.product(("square", "stepped", "house_parts/dwarven/gate-wide"), (worked_doors.LAP, worked_slabs.LAP_LOW)):
            opening = worked_doors.Doorway(0.0, 1.4, 3.45, head, 4.3, True)
            slab = worked_slabs.Slab("k", "a", "1", (1, 0), 0.0, opening, lap)
            self.assertEqual({len(one) for one in slab.stop}, {len(slab.rim)})
            held = []
            for by in np.linspace(*worked_slabs.STOP, 5):
                (x, h), share = np.array(worked_slabs.rim(opening, by, by)).T, np.linspace(0.0, 1.0, 40)[:, None]
                held.append(np.stack([(x[:-1] * (1.0 - share) + x[1:] * share).ravel(), (h[:-1] * (1.0 - share) + h[1:] * share).ravel()], axis=1))
            off, high = np.concatenate([np.concatenate(held) * (1.0, 1.0), np.concatenate(held) * (-1.0, 1.0)]).T
            for turn, deep in itertools.product(np.radians(np.arange(0.0, 90.1, 0.25)), np.linspace(-0.01 - worked_slabs.STOP_FOOT, worked_slabs.STOP_IN, 6)):
                along, into = slab.hinge - off, deep
                across = slab.hinge - (along * np.cos(turn) + into * np.sin(turn))
                behind = into * np.cos(turn) - along * np.sin(turn)
                out = opening.out(across, high)
                met = (behind > 1e-9) & (behind < worked_slabs.THICK) & (np.abs(across) < slab.hinge) & (high < opening.top + lap)
                free = (behind < worked_slabs.GROOVE_DEEP) & (out > worked_slabs.GROOVE[0]) & (out < worked_slabs.GROOVE[1])
                self.assertFalse(bool((met & ~free).any()), (head, lap, float(np.degrees(turn)), deep))

    def test_no_reveal_is_cut_where_a_strip_of_stone_would_be_left_over_it(self):
        for top, cut in ((3.45, False), (3.40, False), (3.35, True)):
            p = door(place([made(1, 10, 10, chamber=False), made(2, 11, 10, chamber=False)], [("1", "2")]), "1", "2", "east", 2.8, top, 1.1, head="square")
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
            self.assertEqual("reveal" in {row[2] for row in worked_walls.unfit(f)}, not cut, top)
            tri, (x, y) = faces(parts), (10.5 * R.CELL, 10.0 * R.CELL)
            for off, height in itertools.product((-1.45, 1.45, -1.7, 1.7), (0.2, 1.8, 3.2)):
                self.assertAlmostEqual(reach(tri, (x - 4.0, height, -(y + off)), (1.0, 0.0, 0.0)), 3.2 + (0.0 if not cut else 0.24 if abs(off) < 1.5 else 0.12), delta=0.02, msg=str((top, off, height)))

    def test_an_arched_leaf_hangs_at_the_face_of_its_wall_or_is_held(self):
        for frame, width, material, hung, cut in (("house_parts/hewn/gate", 2.75, "timber", True, False), ("house_parts/dwarven/gate-hewn", 2.7, "rock", True, True),
                                                  ("house_parts/dwarven/gate-hewn", 2.7, "timber", False, False), ("house_parts/old_stone/gate", 2.8, "rock", False, False)):
            p = place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")])
            doc = slabbed(p, "1", "2", "east", "arch", width, 3.4, frame, kind="kit")
            row = doc["sides"]["rows"]["k"]
            row["leaf"]["material"] = material
            f = StoreyField(p, 0)
            way_records.set_shell_slabs(doc, worked_slabs.facts(f))
            self.assertEqual((row["leaf"].get("fixed", False), row["faces"]["a"]["window"].get("near"), "cut" in row["leaf"]), (hung, 0.8 if hung else None, cut), (frame, material))
            self.assertEqual([said[2] for said in worked_walls.unfit(f)], [] if hung else ["leaf"], (frame, material))
            way_records.set_shell_slabs(doc, {})
            self.assertNotIn("cut", row["leaf"])

    def test_a_leaf_cut_to_its_frame_shuts_its_arch_and_turns_clear_of_it(self):
        self.assertFalse(worked_leaves.CUT & worked_leaves.FITTING)
        for frame, width in sorted(worked_leaves.CUT):
            told, kept = worked_leaves.profile(frame, width, 3.4), worked_leaves.profile(frame, width, 3.4, 0.01)
            self.assertEqual([round(one.front[0][1] + worked_leaves.FRONT, 6) for one in (told, kept)], [218 / 64, round(218 / 64 - 0.01, 6)])
            self.assertEqual([h for _x, h in told.front[2:]], [h for _x, h in kept.front[2:]])
            top = 217 / 64
            cut, thick = worked_leaves.profile(frame, width, top), worked_leaves.THICK
            opening = worked_doors.Doorway(0.0, width / 2.0, top, frame, np.inf)
            (x, h), hinge = np.array(cut.front).T, cut.front[-1][0]
            self.assertTrue(np.allclose(opening.out(x[1:-1], h[1:-1]), -worked_leaves.FRONT))
            half = np.concatenate([np.linspace(0.0, hinge, 60), x])
            for share in np.linspace(0.0, 1.0, 6):
                wide = hinge + (cut.back[-1][0] - hinge) * share
                own = half * wide / hinge
                high = (1.0 - share) * np.interp(own, x[:-1], h[:-1]) + share * np.interp(own, *np.array(cut.back[:-1]).T)
                for side, turn in itertools.product((-1.0, 1.0), np.radians(np.arange(0.0, 80.1, 0.5))):
                    off, deep = side * own - hinge, thick * share
                    across = hinge + off * np.cos(turn) - deep * np.sin(turn)
                    within = deep * np.cos(turn) + off * np.sin(turn) > 1e-6
                    if within.any():
                        self.assertLess(float(opening.out(across[within], high[within]).max()), 1e-6, (frame, share, float(turn)))

    def test_the_way_records_carry_what_a_slab_hangs_by(self):
        p = place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")])
        doc = slabbed(p, "1", "2", "east")
        facts = worked_slabs.facts(StoreyField(p, 0))
        self.assertEqual(way_records.set_shell_slabs(doc, facts), None)
        row = doc["sides"]["rows"]["k"]
        self.assertEqual(row["leaf"]["seat"], {"face": "a", "rim": [[0.0, 3.51], [1.46, 3.51], [1.46, 0.0]], "out": 0.81, "thick": 0.48, "hinge": 1.46, "reach": 3.0392,
                                                  "stop": {"rims": [[[0.0, 3.45 + by], [1.4 + by, 3.45 + by], [1.4 + by, 0.0]] for by in (0.004, 0.01, 0.02, 0.026)],
                                                           "in": 0.02, "deep": 0.026, "foot": 0.03}})
        self.assertEqual((row["leaf"]["size"], row["opening"]["width"], row["faces"]["b"]["window"]["height"]), ([2.8, 3.45], 2.8, 3.45))
        with self.assertRaises(ValueError):
            way_records.set_shell_slabs(doc, {"k": {**facts["k"], "face": "b"}})
        way_records.set_shell_slabs(doc, {})
        self.assertNotIn("seat", row["leaf"])

    def test_one_wall_of_rock_stands_between_two_rooms_and_none_past_a_way(self):
        p = door(place([made(1, 10, 10), made(2, 11, 10)], [("1", "2")]), "1", "2", "east", upright=True)
        tri = faces(built(p)[1])
        x, y = 10.5 * R.CELL, 10.0 * R.CELL
        for along in (1.7, 3.0, 6.0):
            start, met = np.array([x - 4.0, 1.4, -(y + along)]), []
            while start[0] < x + 6.0:
                far = reach(tri, start, (1.0, 0.0, 0.0))
                if not np.isfinite(far):
                    break
                start = start + np.array([far, 0.0, 0.0])
                met.append(start[0] - x)
            near = [at for at in met if abs(at) < 6.0]
            self.assertEqual(len(near), 2, along)
            self.assertAlmostEqual(near[0], -near[1], places=2)
            self.assertGreaterEqual(near[1] - near[0], 0.4)
        self.assertGreater(reach(tri, (x - 4.0, 1.4, -y), (1.0, 0.0, 0.0)), 4.0 + 15.0)

    def test_the_wall_parts_level_at_the_height_the_map_is_cut_at(self):
        for work in ("", worked_walls.DECORATED):
            p = door(place([made(1, 10, 10, work=work), made(2, 11, 10, work=work)], [("1", "2")]), "1", "2", "east", upright=True)
            _f, parts = built(p)
            self.assertLessEqual(float(parts["walls"][0][:, 1].max()), p.top + 1e-5)
            low, high, rim = ({frozenset((a, b)) for tri in np.round(parts[name][0], 3)[parts[name][-1]].tolist()
                               for a, b in itertools.pairwise([*map(tuple, tri), tuple(tri[0])])} for name in ("walls", "walls_high", "rim"))
            self.assertGreater(len(low & high), 40)
            self.assertEqual(low & high, low & high & rim)

    def test_a_roof_springs_from_its_walls_and_keeps_under_what_lies_over_it(self):
        self.assertEqual(worked_vaults.sprung("chamber", None), (4.30, 5.60))
        self.assertEqual(worked_vaults.sprung("passage", None), (3.50, 4.20))
        for kind, told, cap, spring, crown in (("chamber", None, 4.3, 3.4, 4.3), ("chamber", 9.0, np.inf, 7.7, 9.0), ("chamber", 3.0, np.inf, 3.0, 3.0),
                                               ("passage", None, 4.0, 3.3, 4.0), ("passage", 2.4, np.inf, 2.4, 2.4)):
            np.testing.assert_allclose(worked_vaults.sprung(kind, told, cap), (spring, crown), err_msg="%s told %s under %s" % (kind, told, cap))

    def test_a_chambers_roof_is_the_lower_of_two_barrels_and_a_passages_one(self):
        p = place([made(1, 10, 10), made(2, 11, 10, chamber=False), made(3, 12, 10)], [("1", "2"), ("2", "3")])
        tri = faces(built(p)[1])

        def roof(k, east, north):
            x, y = p.rooms[k].centre
            return reach(tri, (x + east, 1.0, -(y + north)), (0.0, 1.0, 0.0)) + 1.0
        for east, north, over in ((0.0, 0.0, 1.0), (6.75, 0.0, 0.38), (0.0, 6.75, 0.38), (5.325, 2.0, 0.73), (5.325, 6.75, 0.38), (-2.85, 1.0, 0.94)):
            self.assertAlmostEqual(roof("1", east, north), 4.3 + 1.3 * over, places=2)
        for east in (-6.0, 0.0, 6.0):
            self.assertAlmostEqual(roof("2", east, 0.0), 4.2, places=2)
            self.assertAlmostEqual(roof("2", east, 6.75), 3.5 + 0.7 * 0.38, places=2)

    def test_the_roof_keeps_over_a_doorway_under_a_room_above(self):
        over = room(9, 10, 10, owner="built")
        over.storey = 1
        p = door(place([made(1, 10, 10), made(2, 11, 10), over], [("1", "2")]), "1", "2", "east", upright=True)
        f, parts = built(p)
        self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
        tri = faces(parts)
        x, y = p.rooms["1"].centre
        self.assertGreaterEqual(reach(tri, (x + 6.9, 1.0, -(y + 0.5)), (0.0, 1.0, 0.0)) + 1.0, 3.4 + worked_vaults.HEAD_OVER - 0.01)
        self.assertLessEqual(float(parts["ceiling"][0][np.abs(parts["ceiling"][0][:, 0] - x) < 7.0, 1].max()), 4.3 + 1e-6)
        self.assertAlmostEqual(reach(tri, (x, 1.0, -(y + 7.45)), (0.0, 1.0, 0.0)) + 1.0, 3.4, delta=0.1)

    def test_bays_stand_in_pairs_with_their_rib_and_leave_the_ways_free(self):
        for work in (worked_walls.BAYS, worked_walls.DECORATED):
            for upright in (True, False):
                p = door(place([made(1, 10, 10, work=work), made(2, 11, 10, work=work)], [("1", "2")]), "1", "2", "east", upright=upright)
                f, parts = built(p)
                self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])
                self.assertLess(sum(len(row[-1]) for row in parts.values()) / 2.0, 6000)
                _faces, ribs, _heads, _vaults, amiss = worked_walls.planned(f)
                self.assertEqual((len(ribs), [row for row in amiss if row[2] != "head"]), (4, []))
                tri, (x, y) = faces(parts), p.rooms["1"].centre
                rib = next(one for one in ribs if one.box[0] < x < one.box[2])
                for off in (-4.0, 4.0):
                    ends = [(x + off, y), (0.0, 0.0, -1.0), (0.0, 0.0, 1.0)] if rib.axis == 0 else [(x, y + off), (1.0, 0.0, 0.0), (-1.0, 0.0, 0.0)]
                    for way in ends[1:]:
                        self.assertAlmostEqual(reach(tri, (ends[0][0], 1.5, -ends[0][1]), way), 7.5 - 0.37, places=2)
                        self.assertAlmostEqual(reach(tri, (ends[0][0], 0.1, -ends[0][1]), way), 7.5 - 0.54, places=2)
                        self.assertAlmostEqual(reach(tri, (ends[0][0], 4.06, -ends[0][1]), way), 7.5 - 0.62, places=2)
                    self.assertAlmostEqual(reach(tri, (ends[0][0], 1.0, -ends[0][1]), (0.0, 1.0, 0.0)) + 1.0,
                                           4.3 + 1.3 * float(worked_vaults.curve(3.5 / 7.5)) - 0.22, places=2)

    def test_the_hollow_is_closed_behind_decorated_bays_of_any_neighbour(self):
        work = worked_walls.DECORATED
        for owner in OWNERS:
            p = place([made(1, 10, 10, size=(2.0, 2.0), work=work), made(2, 12, 10, owner), made(3, 12, 11, owner), made(4, 10, 9, owner, floor=1.0)],
                      [("1", "2"), ("1", "3")])
            self.assertEqual([len(found) for found in mesh.loose_edges(*built(p))], [0, 0], owner)

    def test_a_bay_that_does_not_fit_is_left_out_whole(self):
        half = place([made(1, 10, 10, size=(0.5, 0.5), work="bays"), made(2, 10, 11)], [("1", "2")])
        ribs, amiss = [worked_walls.planned(StoreyField(half, 0))[k] for k in (1, 4)]
        self.assertEqual((len(ribs), amiss), (1, []))
        for size, count in (((1.0, 1.0), 2), ((0.5, 0.5), 1), ((2.0, 1.0), 4)):
            f = StoreyField(place([made(1, 10, 10, size=size, work="bays")]), 0)
            self.assertEqual(len(worked_walls.planned(f)[1]), count, size)
        pictured = door(place([made(1, 10, 10, work="bays", art_sides=("north", "east")), made(2, 10, 11), made(3, 11, 10)], [("1", "2"), ("1", "3")]),
                        "1", "2", "north")
        f = StoreyField(door(pictured, "1", "3", "east"), 0)
        self.assertEqual(worked_walls.planned(f)[1], [])
        self.assertTrue(any("picture" in row[3] for row in worked_walls.unfit(f)))

    def test_the_joints_of_brick_are_cut_into_the_rock_and_keep_the_hollow_closed(self):
        for (x, y, size), chamber, floor in itertools.product(((10, 10, (1.0, 1.0)), (10, 10, (1.0, 2.0)), (3.1, -7.4, (1.0, 2.0))), (True, False), (0.0, 0.37)):
            p = door(place([made(1, x, y, work=worked_walls.BRICK, chamber=chamber, floor=floor, size=size), made(2, x + 1, y, floor=floor)], [("1", "2")]),
                     "1", "2", "east", 2.0, 3.4, 0.5, head="square")
            f, parts = built(p)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], (chamber, floor, size))
            walls = [(face, [one for one in face.profiles if isinstance(one, brickwork.Joints)]) for face in worked_walls.planned(f)[0]]
            walls = [(face, mine) for face, mine in walls if mine]
            self.assertEqual(len(walls), 4)
            tri = faces(parts, FACED)
            for face, mine in walls:
                u, h, off = face.read(tri.reshape(-1, 3))
                near = (np.abs(off) < 0.1).reshape(-1, 3).all(axis=1)
                for one in mine:
                    x0, y0, x1, y1 = one.box
                    inside = near & ((u > x0 - 0.01) & (u < x1 + 0.01) & (h > y0 - 0.01) & (h < y1 + 0.01)).reshape(-1, 3).all(axis=1)
                    self.assertLess(float(off.reshape(-1, 3)[inside].max()), 1e-3)
                    at = [v.reshape(-1, 3)[inside] for v in (u, h, off)]
                    corner, middle = [v.ravel() for v in at], [v.mean(axis=1) for v in at]
                    np.testing.assert_allclose(corner[2], joint_depth(one, corner[0], corner[1]), atol=2e-4)
                    np.testing.assert_allclose(middle[2], joint_depth(one, middle[0], middle[1]), atol=0.5 / 64)
                    for bed in one.beds:
                        on = np.abs(corner[1] - bed) < 2e-4
                        self.assertGreater(int(on.sum()), 4)
                        np.testing.assert_allclose(corner[2][on], -3 / 64, atol=2e-4)
                    for (row, low, high), k in itertools.product(zip(one.rises, one.beds, one.beds[1:], strict=False), range(2)):
                        on = (np.abs(corner[0] - row[k]) < 2e-4) & (corner[1] > low - 1e-4) & (corner[1] < high + 1e-4)
                        self.assertGreater(int(on.sum()), 1)
                        np.testing.assert_allclose(corner[2][on], -3 / 64, atol=2e-4)
                    np.testing.assert_allclose(np.diff(one.beds), 0.62, atol=0.11)
                    self.assertLessEqual(max(float(np.diff(row).max()) for row in one.rises), 1.6 + 1 / 64)
                    a, b, c = (np.stack([u, h], axis=1).reshape(-1, 3, 2)[inside][:, k] for k in range(3))
                    laid = np.abs((b - a)[:, 0] * (c - a)[:, 1] - (c - a)[:, 0] * (b - a)[:, 1]).sum() / 2.0
                    self.assertAlmostEqual(laid, (x1 - x0) * (y1 - y0), delta=0.05)

    def test_the_walls_of_brick_part_on_the_line_the_rim_has(self):
        p = place([made(1, 10, 10, work=worked_walls.BRICK), made(2, 11, 10)], [("1", "2")])
        _f, parts = built(p)
        self.assertLessEqual(float(parts["walls"][0][:, 1].max()), p.top + 1e-5)
        low, high, rim = ({frozenset((a, b)) for tri in np.round(parts[name][0], 3)[parts[name][-1]].tolist()
                           for a, b in itertools.pairwise([*map(tuple, tri), tuple(tri[0])])} for name in ("walls", "walls_high", "rim"))
        self.assertGreater(len(low & high), 40)
        self.assertEqual(low & high, low & high & rim)

    def test_a_brick_room_asks_for_no_bays(self):
        p = place([made(1, 10, 10, work=worked_walls.BRICK)])
        self.assertEqual(worked_walls.chosen_bays(StoreyField(p, 0)), {})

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

    def test_walls_are_lit_flat_and_their_corners_sharp(self):
        parts = built(place([made(1, 10, 10)]))[1]
        for name in FACED:
            v, normal, tri = parts[name]
            flat = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
            flat /= np.linalg.norm(flat, axis=1)[:, None]
            self.assertGreater(float((flat[:, None] * normal[tri]).sum(axis=2).min()), 0.8)

    def test_a_worked_room_stands_in_its_named_stone_or_cut_rock_without_a_tint(self):
        for more, wall, mark in (({}, "hewn", 0), ({"rock": "granite"}, "granite", 128), ({"rock": "granite", "desc": "The walls are smooth."}, "granite", 0)):
            r = made(1, 10, 10, tone="damp", **more)
            self.assertEqual((tone.surface_of(r), tone.mark_of(r)), (wall, mark))
            np.testing.assert_allclose(tone.at(StoreyField(place([r]), 0), np.array([160.0]), np.array([160.0])), 1.0)
        self.assertEqual([tone.floor_surface_of(made(1, 10, 10, laid=laid)) for laid in ("planks", "earth", "marble", "tiles", "")],
                         ["wood", "earth", "hewn", "hewn", "hewn"])

    def shut_ways(self):
        """(the case, the rooms with no way between the first two, the same with one that is not drawn)."""
        for work, chamber, framed, size, through, side in itertools.product(("", worked_walls.DECORATED), (True, False), (True, False), (None, (0.5, 0.5)), (True, False), ("east", "north")):
            owner = "worked" if framed else "rough"
            if (size and through) or (side == "north" and not size):
                continue

            def rooms(work=work, chamber=chamber, owner=owner, size=size, through=through, side=side):
                more = [made(3, 10, 9, "rough"), made(4, 10, 11, "rough")] if through else []
                return place([made(1, 10, 10, work=work, size=size, chamber=chamber), made(2, *((10, 10.75) if side == "north" else (10.75 if size else 11, 10)), owner), *more],
                             [("1", "3"), ("1", "4")] if through else [])
            p = rooms()
            if framed:
                door(p, "1", "2", side, 2.0, 3.4, 0.15, upright=True)
            p.secrets = [("1", R.STEP[side], side, "2"), ("2", R.STEP[BACK[side]], BACK[side], "1")]
            yield (work, chamber, framed, size, through, side), rooms(), p

    def seen(self, parts, room):
        """What looks meet in a room: its roof and floor over a grid of it and its four walls at five heights."""
        tri, (x, y), (hx, hy) = faces(parts), room.centre, room.half
        over, along = np.linspace(-1.0, 1.0, 9), np.linspace(-1.0, 1.0, 21)
        looks = [((x + 0.013 + u * (hx - 0.7), 1.0, -(y + 0.007 + v * (hy - 0.7))), (0.0, way, 0.0)) for u in over for v in over for way in (1.0, -1.0)]
        for height, at, side in itertools.product((0.1, 0.7, 1.9, 3.0, 3.37), along, (1.0, -1.0)):
            looks += [((x + at * (hx - 0.9), height, -y - side * (hy - 1.5)), (0.0, 0.0, -side)), ((x + side * (hx - 1.5), height, -(y + at * (hy - 0.9))), (side, 0.0, 0.0))]
        return np.minimum([reach(tri, *look) for look in looks], 2.0 * R.CELL)

    def test_the_tiles_of_a_worked_room_are_the_same_with_and_without_a_way_they_do_not_draw(self):
        for case, plain, p in self.shut_ways():
            (f, parts), (_without, bare) = built(p), built(plain)
            self.assertEqual(checks.check(f, mesh.plan_of(f)[7])[0]["rib"], [], case)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], case)
            if not case[2] or case[4]:
                np.testing.assert_allclose(self.seen(parts, p.rooms["1"]), self.seen(bare, p.rooms["1"]), rtol=0.0, atol=0.01, err_msg=str(case))
                continue
            for name in SOLID:
                for got, want in zip(parts[name], bare[name], strict=True):
                    np.testing.assert_allclose(got, want, rtol=0.0, atol=1e-6, err_msg=str((case, name)))

    def test_a_patch_has_its_way_open_and_meets_the_tiles_round_it(self):
        for case, _plain, p in self.shut_ways():
            if case[-1] != "east":
                continue
            main = StoreyField(p, 0)
            f, box, _far, _meets = secrets.field_of(p, "1", R.STEP["east"], "2", main)
            parts = mesh.build(f)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], case)
            old, new, room = faces(mesh.build(main)), faces(parts), p.rooms["1"]
            (x, y), (hx, hy) = room.centre, room.half
            if case[2]:
                for side in (-1.0, 1.0):
                    self.assertAlmostEqual(reach(new, (x + hx - 0.4, 1.5, -y), (0.0, 0.0, side)), 1.0, delta=0.05)
                self.assertAlmostEqual(reach(new, (x + hx - 0.4, 1.0, -y), (0.0, 1.0, 0.0)), 2.4, delta=0.05)
            west, south, north = max(box[0], x - hx + 0.7) + 0.05, max(box[1], y - hy + 0.7) + 0.05, min(box[3], y + hy - 0.7) - 0.05
            edge = [(west, along) for along in np.linspace(south, north, 9)] + [(through, along) for through in np.linspace(west, x + hx - 0.7, 7) for along in (south, north)
                                                                               if box[1] > y - hy]
            if box[0] > x - hx:
                for px, py in edge:
                    for way in ((0.0, 1.0, 0.0), (0.0, -1.0, 0.0)):
                        self.assertAlmostEqual(reach(new, (px, 1.0, -py), way), reach(old, (px, 1.0, -py), way), delta=0.02, msg=str((case, px, py)))
                for along in (south, north):
                    for height in (0.1, 1.5, 3.2):
                        start = (x + hx - 3.0, height, -along)
                        self.assertAlmostEqual(reach(new, start, (1.0, 0.0, 0.0)), reach(old, start, (1.0, 0.0, 0.0)), places=2, msg=str((case, along, height)))

    def test_a_framed_way_keeps_its_head_in_a_patch_it_shares_with_a_way_up(self):
        p = place([made(1, 10, 10, chamber=False), made(2, 11, 10)])
        p.secrets = [("1", R.STEP["east"], "east", "2"), ("2", R.STEP["west"], "west", "1")]
        R.spot_ways(p, {"schema": 1, "ends": {"1": {"up": way_end("up", 1.0, at=[0.0, 4.0])}}}, {("1", "up")})
        door(p, "1", "2", "east", 2.0, 3.4, 0.15, upright=True)
        p.way_spots[("1", "up")]["stays"] = True
        p.vertical.append(("1", "up", "98", "stairs"))
        ways.seat({0: StoreyField(p, 0)}, p)
        main, (x, y), (hx, _hy) = StoreyField(p, 0), p.rooms["1"].centre, p.rooms["1"].half
        for some in ((("1", "east"),), (("1", "up"), ("1", "east"))):
            f = secrets.field_with(p, some, main)[0]
            parts = mesh.build(f)
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], some)
            self.assertAlmostEqual(reach(faces(parts), (x + hx - 0.4, 1.0, -y), (0.0, 1.0, 0.0)), 2.4, delta=0.05, msg=str(some))

    def test_a_patch_meets_the_tiles_at_its_edge_beside_a_neighbour_half_a_cell_off(self):
        for work, chamber, off in itertools.product(("", worked_walls.BAYS), (True, False), (0.5, -0.5)):
            p = place([made(1, 10, 10, work=work, chamber=chamber), made(2, 10 + off, 11)])
            p.secrets = [("1", R.STEP["north"], "north", "2"), ("2", R.STEP["south"], "south", "1")]
            main = StoreyField(p, 0)
            f, box, _far, _meets = secrets.field_of(p, "1", R.STEP["north"], "2", main)
            parts, room = mesh.build(f), p.rooms["1"]
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], (work, chamber, off))
            old, new = faces(mesh.build(main)), faces(parts)
            (x, y), (hx, hy) = room.centre, room.half
            seen = [edge for edge in (box[0] + 0.03, box[2] - 0.03) if abs(edge - x) < hx - 0.65]
            self.assertTrue(seen)
            for edge, height in itertools.product(seen, (0.06, 0.3, 1.2, 3.0)):
                start = (edge, height, -(y + hy - 1.6))
                self.assertAlmostEqual(reach(new, start, (0.0, 0.0, -1.0)), reach(old, start, (0.0, 0.0, -1.0)), delta=0.02, msg=str((work, chamber, off, edge, height)))

    def test_every_patch_of_a_passage_with_three_ways_is_built(self):
        sides = (("2", "west", 8.5, 9.5), ("3", "north", 10, 11), ("4", "south", 10, 9))
        for owner in ("worked", "finished"):
            p = place([made(1, 10, 10, owner, size=(2.0, 1.0), chamber=False), *(made(int(k), x, y) for k, _side, x, y in sides)])
            door(door(p, "1", "2", "west", 2.0, 3.4, 0.5, head="square"), "1", "3", "north", 2.0, 3.4, 0.5, head="arch")
            p.secrets = [row for k, side, _x, _y in sides for row in (("1", R.STEP[side], side, k), (k, R.STEP[BACK[side]], BACK[side], "1"))]
            main = StoreyField(p, 0)
            for some in secrets.wanted(p, 0, main):
                f = secrets.field_with(p, some, main)[0]
                self.assertEqual([len(found) for found in mesh.loose_edges(f, mesh.build(f))], [0, 0], (owner, some))

    def test_a_patch_holds_the_whole_bay_its_way_goes_through(self):
        seen = 0
        for case, _plain, p in self.shut_ways():
            if case[0] and case[-1] == "north":
                main, room = StoreyField(p, 0), p.rooms["1"]
                f, box, _far, _meets = secrets.field_of(p, "1", R.STEP["north"], "2", main)
                self.assertEqual([len(worked_walls.planned(one)[1]) for one in (main, f)], [1, 0], case)
                self.assertLessEqual(box[1], room.centre[1] - room.half[1], case)
                self.assertGreaterEqual(box[3], room.centre[1] + room.half[1], case)
                parts = mesh.build(f)
                self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], case)
                x, y = room.centre
                self.assertAlmostEqual(reach(faces(parts), (x, 1.5, -y), (0.0, 0.0, 1.0)), room.half[1] - worked.WALL, places=2, msg=str(case))
                seen += 1
        self.assertEqual(seen, 4)

    def test_two_patches_of_a_room_whose_bay_gives_way_have_one_for_both(self):
        p = place([made(1, 10, 10, work=worked_walls.BAYS, size=(0.5, 0.5)), made(2, 10, 10.75, "rough"), made(3, 10, 9.25, "rough")])
        p.secrets = [("1", R.STEP["north"], "north", "2"), ("1", R.STEP["south"], "south", "3")]
        self.assertTrue(worked_walls.planned(StoreyField(p, 0))[1])
        self.assertIn((("1", "north"), ("1", "south")), secrets.wanted(p, 0))

    def test_a_worked_passage_with_bays_has_no_fold_beside_any_room(self):
        for owner, work in itertools.product(OWNERS, (worked_walls.BAYS, worked_walls.DECORATED)):
            f, parts = built(place([made(1, 10, 10, owner), made(3, 9, 10, chamber=False, work=work)], [("1", "3")]))
            self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], (owner, work))

    def test_a_head_over_a_rising_floor_has_no_fold(self):
        high = made(2, 10, 10.75, size=(2.0, 0.75), floor=0.4)
        p = door(place([made(1, 10, 10, size=(2.0, 0.5)), high], [("1", "2")]), "1", "2", "north", 2.0, 3.4, 1.2, head="stepped")
        f, parts = built(p)
        self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0])

    def test_the_step_tells_what_is_left_out_of_a_worked_room(self):
        p = place([made(1, 10, 10, work=worked_walls.BAYS, size=(0.5, 0.5)), made(2, 10.75, 10, "rough"), made(3, 10, 10.75, "rough")], [("1", "2"), ("1", "3")])
        rows = worked_walls.unfit(StoreyField(p, 0))
        self.assertIn(("1", "bay"), [(row[0], row[2]) for row in rows])
        self.assertIn("1 ", step.left_out(rows))
        self.assertEqual(step.left_out([]), "")

    def test_a_room_s_floor_is_the_one_the_game_lays_for_its_words(self):
        dwarven, grand, plain = ("dwarven", "common"), ("dwarven", "grand"), ("", "")
        for told, paving, want in (("gravel", dwarven, "gravel"), ("sand", plain, "sand"), ("rushes", plain, "rushes"), ("cobbles", grand, "setts"), ("tiles", dwarven, "flags"),
                                   ("broken", plain, "broken_flags"), ("marble", grand, "marble"), ("planks", plain, "planks"), ("earth", plain, "earth"),
                                   ("flagstones", plain, "paving"), ("flagstones", dwarven, "dwarven_tiles"), ("flagstones", ("dwarven", ""), "dwarven_tiles"),
                                   ("carpet", grand, "dwarven_grand"), ("flagstones", ("dwarven", "shrine"), "shrine"), ("carpet", ("dwarven", "homes"), "homes"), ("rock", dwarven, ""), ("", dwarven, "")):
            self.assertEqual(laid_floors.read_floor(made(1, 10, 10, laid=told, paving=paving)), (want, ""), (told, paving))
            self.assertEqual(laid_floors.read_floor(made(1, 10, 10, "finished", laid=told, paving=paving)), ("", ""), (told, paving))
        for told, paving in (("flagstones", ("elven", "")), ("ashes", plain)):
            laid, held = laid_floors.read_floor(made(1, 10, 10, laid=told, paving=paving))
            self.assertEqual(laid, "")
            self.assertIn(told, held)
            rows = worked_walls.unfit(StoreyField(place([made(1, 10, 10, laid=told, paving=paving)]), 0))
            self.assertIn(("1", "floor"), [(row[0], row[2]) for row in rows])

    def test_a_laid_floor_is_the_shell_s_own_cut_at_its_room_s_sides(self):
        for owner, side, size in itertools.product(("worked", "finished", "natural"), ("east", "north"), (None, (0.5, 0.5))):
            far = {"east": (11, 10), "north": (10, 11)}[side]
            p = place([made(1, 10, 10, laid="gravel"), made(2, *(far if not size else [10 + (v - 10) * 0.75 for v in far]), owner, size=size, laid="sand")], [("1", "2")])
            f, parts = built(p)
            laid, whole = laid_floors.lay(f, parts), parts["floor"]
            self.assertEqual(set(laid) - set(parts), {"floor gravel", *(["floor sand"] if owner == "worked" else [])})

            def sides(tri):
                return np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1).sum() / 2.0
            floors = [name for name in laid if name.startswith("floor") and len(laid[name][-1])]
            self.assertAlmostEqual(sum(sides(faces(laid, [name])) for name in floors), sides(faces(parts, ["floor"])), places=5)
            (cx, cy), (hx, hy) = p.rooms["1"].centre, p.rooms["1"].half
            for name in floors:
                v = laid[name][0]
                past = np.maximum(np.abs(v[:, 0] - cx) - hx, np.abs(-v[:, 2] - cy) - hy)
                self.assertTrue((past <= 1e-4).all() if name == "floor gravel" else (past >= -1e-4).all(), (owner, name))
                self.assertGreater(float(laid[name][1][:, 1].min()), 0.0)
            tri, old = faces(laid, floors), faces(parts, ["floor"])
            for x, y in itertools.product(np.linspace(-0.93, 0.93, 9) * hx + cx, np.linspace(-0.93, 0.93, 9) * hy + cy):
                self.assertAlmostEqual(reach(tri, (x, 1.0, -y), (0.0, -1.0, 0.0)), reach(old, (x, 1.0, -y), (0.0, -1.0, 0.0)), places=6)
            self.assertEqual(len(whole[0]), len(parts["floor"][0]))

    def test_a_laid_floor_keeps_an_opening_cut_in_it(self):
        ring = np.array([[150.0, 0.0, -150.0], [170.0, 0.0, -150.0], [170.0, 0.0, -170.0], [150.0, 0.0, -170.0], [158.0, 0.2, -158.0], [162.0, 0.2, -158.0], [162.0, 0.2, -162.0], [158.0, 0.2, -162.0]])
        tri = np.array([t for k in range(4) for t in ((k, (k + 1) % 4, 4 + (k + 1) % 4), (k, 4 + (k + 1) % 4, 4 + k))])
        f = StoreyField(place([made(1, 10, 10, laid="gravel")]), 0)
        parts = laid_floors.lay(f, {"floor": (ring, np.tile([0.0, 1.0, 0.0], (8, 1)), tri)})
        mine, rest = faces(parts, ["floor gravel"]), faces(parts, ["floor"])
        self.assertEqual(reach(mine, (160.0, 1.0, -160.0), (0.0, -1.0, 0.0)), np.inf)
        self.assertLess(reach(mine, (153.0, 1.0, -160.2), (0.0, -1.0, 0.0)), 1.1)
        self.assertEqual(reach(mine, (151.0, 1.0, -160.2), (0.0, -1.0, 0.0)), np.inf)
        self.assertLess(reach(rest, (151.0, 1.0, -160.2), (0.0, -1.0, 0.0)), 1.1)

    def test_laid_floors_go_to_the_tiles_and_the_patches_in_batches_of_their_own(self):
        p = place([made(1, 10, 10, laid="gravel"), made(2, 11, 10, "rough"), made(3, 10, 11, "rough")], [("1", "3")])
        p.secrets = [("1", R.STEP["east"], "east", "2")]
        f, parts = built(p)
        number = packing.LAID["floor gravel"]
        self.assertEqual(packing.materials(["floor gravel"])[number], "cave|floor gravel")
        self.assertEqual(packing.materials(), packing.MATERIALS)
        self.assertTrue(any(number in batches for batches in packing.tiles_of(laid_floors.lay(f, parts)).values()))
        [(_key, _row, raw)] = secrets.patches(p, 0, main=f)
        self.assertIn(number, packing.unpack_tile(raw))
        bare = place([made(1, 10, 10, "finished", laid="gravel")])
        g, own = built(bare)
        self.assertIs(laid_floors.lay(g, own), own)

    def test_no_room_is_worked_unless_it_is_given_the_form(self):
        for owner in ("natural", "rough", "finished"):
            f = StoreyField(place([room(1, 10, 10, owner=owner)]), 0)
            self.assertEqual((f.worked, f.whole, f.worked_corners), ([], [], []))

    def test_an_open_worked_mouth_on_a_model_floor_stays_flat_and_grows_no_cave_lip(self):
        p_model = place([made(1, 10, 10), room(2, 11, 10, owner="built")])
        p_model.stubs = [("1", R.STEP["east"], "open", "2")]
        p_model.model_floors = {"2"}
        f_model = StoreyField(p_model, 0)
        [(step, side, built_room, _ways)] = mesh.fields.closing_rows(f_model.place, 0)
        boundary = side[0]
        self.assertTrue(mesh.worked_side(f_model, side, step, built_room))
        low, high, sills = mesh.jambs(f_model)
        self.assertGreater(len(low[1]), 0)
        self.assertGreater(len(sills[1]), 0)
        max_x = max(float(part[0][:, 0].max()) for part in (low, high) if len(part[0]))
        self.assertLessEqual(max_x, boundary + 1e-4)

        p_plain = place([made(1, 10, 10), room(2, 11, 10, owner="built")])
        p_plain.stubs = [("1", R.STEP["east"], "open", "2")]
        f_plain = StoreyField(p_plain, 0)
        [(step_p, side_p, built_p, _ways_p)] = mesh.fields.closing_rows(f_plain.place, 0)
        self.assertFalse(mesh.worked_side(f_plain, side_p, step_p, built_p))
        low_p, high_p, _sills_p = mesh.jambs(f_plain)
        max_x_p = max(float(part[0][:, 0].max()) for part in (low_p, high_p) if len(part[0]))
        self.assertGreater(max_x_p, boundary + 0.05)

        p_nat = place([room(1, 10, 10, owner="natural"), room(2, 11, 10, owner="built")])
        p_nat.stubs = [("1", R.STEP["east"], "open", "2")]
        p_nat.model_floors = {"2"}
        f_nat = StoreyField(p_nat, 0)
        [(step_n, side_n, built_n, _ways_n)] = mesh.fields.closing_rows(f_nat.place, 0)
        self.assertFalse(mesh.worked_side(f_nat, side_n, step_n, built_n))
        low_n, high_n, _sills_n = mesh.jambs(f_nat)
        max_x_n = max(float(part[0][:, 0].max()) for part in (low_n, high_n) if len(part[0]))
        self.assertGreater(max_x_n, boundary + 0.05)

    def test_a_mouth_on_a_model_floor_stays_behind_its_rooms_line_on_every_side(self):
        for side, (dx, dy) in R.STEP.items():
            with self.subTest(side=side):
                p = place([made(1, 10, 10), room(2, 10 + dx, 10 + dy, owner="built")])
                p.stubs, p.model_floors = [("1", R.STEP[side], "open", "2")], {"2"}
                low, high, _sills = mesh.jambs(StoreyField(p, 0))
                v = np.concatenate([low[0], high[0]])
                (cx, cy), (hx, hy) = p.rooms["1"].centre, p.rooms["1"].half
                past = (v[:, 0] - cx) * dx + (-v[:, 2] - cy) * dy - (hx if dx else hy)
                self.assertGreater(len(v), 0)
                self.assertLessEqual(float(past.max()), 1e-4)

    def test_the_rooms_a_drawn_model_floors_are_read_from_the_floor_rows(self):
        row = lambda west: [west, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "", "", "CAVERN"]
        both = lambda value: {"1": value, "2": value}
        empty = {name: {} for name in ("doors", "art", "trunks", "tight", "spans", "ceilings", "envelopes", "halls")}
        inputs = {**empty, "frame": "space:test", "pilot": {"finish": {"built": ["2"]}}, "rows": {"1": row(0.0), "2": row(1.0)}, "mine": [], "names": both({"name": "Cavern", "desc": "", "exits": []}),
                  "forms": {"1": "natural", "2": ""}, "chambers": both(True), "shown": False, "open_land": [], "bridges": [], "records": None, "index": None}

        def floored(**more):
            floor = {"id": "gem.test", "rooms": {"2": "on"}, "floor_of": ["2", "9"], **more}
            return R.load_from({**inputs, "floor_rows": [floor]}).model_floors
        self.assertEqual(floored(drawn=True), {"2"})
        self.assertEqual(floored(drawn=False), set())


if __name__ == "__main__":
    unittest.main()
