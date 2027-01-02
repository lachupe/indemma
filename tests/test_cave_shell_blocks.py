"""The cave shell's field read in blocks (BAKE.151, bake/cave_shell/field.py in_blocks()) on a made-up storey with every kind of shape: a point's
numbers are the same bits whatever block it is read in, a sum over the rooms runs in the rooms' order, what a field keeps never reaches its
place, and a task's record names the files the sizes of its hollows come from.

    python3 -m unittest tests.test_cave_shell_blocks
"""
import functools
import itertools
import os
import pickle
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import distinct, field, mesh, secrets, step, ways  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared import call_cache  # noqa: E402
from tests import cave_shell_table  # noqa: E402

FINISHES = ("wander", "fine", "soft", "rise", "lump", "slab", "notch", "column")


def room(k, x, y, owner="natural", chamber=True, **more):
    return R.Room(str(k), "Cavern", "CAVERN", x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.1 * int(k), "", owner, chamber, **more)


def other(k, x, y, sky):
    return R.Room(str(k), "Beyond", "INDOORS", x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "", "built", False, sky=sky)


def way_end(direction, half, **flags):
    box = [-half, -half, half, half]
    return dict({"at": [0.0, 1.0], "facing": 0.0 if direction == "down" else 180.0, "size": [2.0 * half, 2.0 * half], "way": "hole" if direction == "down" else "climb",
                 "placed_by": "shell", "shell_rule": True, "ground": False, "arrow": False, "footprint_off": box, "opening_off": box,
                 "arrow_off": [0.0, half]}, **flags)


def storey():
    """A place whose storey 0 holds every kind of shape the field reads."""
    shell = [room(1, 10, 10, shape="circle"), room(2, 11, 10), room(3, 11, 11), room(4, 10, 11), room(5, 12, 10, "rough", False, rock="basalt"),
             room(6, 12, 11, "finished", False), room(9, 9, 11, "rough", False), room(10, 10, 12, hall="h", reach={"n": 24.0, "w": 24.0})]
    p = R.Place("test", {r.id: r for r in shell})
    joined = (("1", "2"), ("2", "3"), ("3", "4"), ("4", "1"), ("2", "5"))
    p.links += [(a, b, "open", R.walking_path(p.rooms[a], p.rooms[b])) for a, b in joined]
    p.secrets += [("9", R.STEP["east"], "east", "4"), ("4", R.STEP["west"], "west", "9")]
    for i, a in enumerate(shell):
        for b in shell[i + 1:]:
            side = R.shared_side(a, b)
            if side and (a.id, b.id) not in joined and (b.id, a.id) not in joined:
                p.ribs.append((a.id, b.id, side))
    for beyond in (other(7, 9, 10, "roofed"), other(8, 13, 11, "open"), other(11, 11, 12, "roofed")):
        p.rooms[beyond.id] = beyond
    p.voids = [p.rooms["11"]]
    p.stubs += [("1", R.STEP["west"], "open", "7"), ("6", R.STEP["east"], "open", "8"), ("3", R.STEP["north"], "open", "11"),
                ("5", R.STEP["east"], "open", "99")]
    R.spot_ways(p, {"schema": 1, "ends": {"6": {"down": way_end("down", 1.0)}, "3": {"up": way_end("up", 1.1)}}}, set())
    p.way_spots[("6", "down")]["stays"] = True
    p.vertical += [("6", "down", "98", "hole"), ("3", "up", "97", "climb")]
    window = {"at": [8.0, 0.0], "width": 2.7, "height": 3.4, "depth": 1.2}
    p.windows = [("2", "east", window, "5"), ("5", "west", dict(window, at=[-8.0, 0.0]), "2")]
    p.passages = [("5", "6", (*p.rooms["5"].centre, 0.0), (*p.rooms["6"].centre, 0.7))]
    ways.seat({0: StoreyField(p, 0)}, p)
    return p


def patch_of(p):
    """The storey's field with its hidden way cut, as its patch reads it."""
    return secrets.field_of(p, "9", R.STEP["east"], "4", StoreyField(p, 0))[0]


def points(gap=6.1):
    return np.meshgrid(np.arange(8.0 * R.CELL, 14.0 * R.CELL, gap), np.arange(9.0 * R.CELL, 14.5 * R.CELL, gap))


def readings(p, X, Y):
    """{what is read: its bytes} of the storey's field and its patch's at plan points."""
    out = {}
    for name, f in (("tiles", StoreyField(p, 0)), ("patch", patch_of(p))):
        got = {"field": f(X, Y), "clearance": f.clearance(X, Y), "bent": f.bent(X, Y), "finishes": f.blends(X, Y, FINISHES),
               "lines": f.near_lines(X, Y, f.lines), "necks": f.neck_rock(X, Y), "heights": np.stack(mesh.heights(f, X, Y)), "massif": mesh.massif(f, X, Y),
               "floor": mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED)}
        for what, numbers in got.items():
            assert numbers.shape[-2:] == X.shape, what
            out[name + " " + what] = numbers.tobytes()
    return out


class Blocks(unittest.TestCase):
    def setUp(self):
        self.p = storey()

    def test_the_storey_holds_every_kind_of_shape(self):
        f, patch = StoreyField(self.p, 0), patch_of(self.p)
        for kind in ("links", "stubs", "ribs", "blocks", "kept_seats", "collars", "kept_collars", "passages", "necks", "prepared", "built", "open", "void_ledges",
                     "mouths", "openings", "way_ends", "reaching"):
            self.assertTrue(getattr(f, kind), kind)
        self.assertTrue(any(windows for _side, windows, _half in f.necks))
        self.assertTrue(self.p.open_over(0))
        self.assertTrue(f.guarded())
        self.assertTrue(patch.cuts and patch.cut_paths)
        self.assertEqual({f.shape(r)[0] for r in f.members}, {True, False})
        self.assertTrue(f.shapes.columnar)
        self.assertLess(len(patch.shapes.ribs_cut[0]), len(patch.shapes.ribs[0]))

    def test_a_point_reads_the_same_bits_in_every_block(self):
        X, Y = points()
        whole = readings(self.p, X, Y)
        for block, table in ((1, field.TABLE), (7, 21), (512, field.TABLE), (512, 700)):
            with mock.patch.multiple(field, BLOCK=block, TABLE=table):
                self.assertEqual({what for what, numbers in readings(self.p, X, Y).items() if numbers != whole[what]}, set(), (block, table))

    def test_a_block_asked_again_reads_what_a_fresh_field_reads(self):
        X, Y = points()
        f = StoreyField(self.p, 0)

        def asked(at):
            return [at(X, Y), at.blends(X, Y, ("wander",)), at.blends(X, Y, FINISHES), at.neck_rock(X, Y)]

        fresh = [numbers.tobytes() for numbers in asked(StoreyField(self.p, 0))]
        for _again in range(2):
            got = asked(f)
            self.assertEqual([numbers.tobytes() for numbers in got], fresh)
            for numbers in got:
                numbers += 1.0

    def test_the_wall_drags_each_point_as_its_nearest_outline_point_moved(self):
        draw = np.random.default_rng(3)
        pts = draw.uniform(-60.0, 60.0, (1500, 2))
        line = draw.permutation(len(pts))[:200]
        pts[line[:40]] = np.round(pts[line[:40]] / 8.0) * 8.0
        pts[line[40:60]] = pts[line[:20]]
        inner = np.ones(len(pts), bool)
        inner[line] = False
        move = draw.uniform(-2.0, 2.0, (len(line), 2))
        to = np.stack([pts[line, 0] + move[:, 0], np.zeros(len(line)), -(pts[line, 1] + move[:, 1])], axis=1)
        mx, my = to[:, 0] - pts[line, 0], -to[:, 2] - pts[line, 1]
        size = np.hypot(mx, my)
        expected = pts.copy()
        for k in np.flatnonzero(inner):
            d = np.hypot(pts[k, 0] - pts[line, 0], pts[k, 1] - pts[line, 1])
            near = int(np.argmin(d))
            share = np.clip(1.0 - d[near] / (2.0 * size[near] + mesh.DRAG), 0.0, 1.0)
            expected[k] += mx[near] * share, my[near] * share
        expected[line, 0], expected[line, 1] = to[:, 0], -to[:, 2]
        self.assertGreater(int((expected[inner] != pts[inner]).any(axis=1).sum()), 100)
        for chunk in (7, 4096):
            x, y = mesh.drawn_along(pts, inner, line, to, chunk)
            self.assertEqual(np.stack([x, y], axis=1).tobytes(), expected.tobytes(), chunk)

    def test_a_table_row_is_its_own_shape(self):
        X, Y = points()
        x, y = X.ravel(), Y.ravel()
        lines = [(150.0, 160.3, 190.0, 160.3), (170.0, 170.0, 170.0, 170.0), (201.7, 150.0, 160.1, 214.9)]
        boxes = [(160.0, 170.0, 8.0, 5.3, 2.0), (181.1, 175.0, 3.0, 9.0, 4.5), (170.0, 190.0, 6.0, 6.0, 0.01)]
        for row, line in zip(field.segment_rows(field.segments(lines), x, y), lines, strict=True):
            self.assertEqual(row.tobytes(), field.segment(x, y, *line).tobytes())
        for row, box in zip(field.rect_rows(field.rects(boxes), x, y), boxes, strict=True):
            self.assertEqual(row.tobytes(), field.rounded_rect(x, y, *box).tobytes())
        bend, end = [(160.0, 160.0), (176.0, 160.0), (180.0, 171.0)], (176.0, 160.0, 1, 0)
        tube, square, none = field.Hollows([(bend, 2.6, False, end), (bend, 3.0, True, None), (bend[:1], 2.6, False, None)])(x, y)
        first, second = (field.segment(x, y, *a, *b) for a, b in itertools.pairwise(bend))
        self.assertEqual(tube.tobytes(), np.maximum(np.minimum(first - 2.6, second - 2.6), (x - 176.0) * 1 + (y - 160.0) * 0 - field.STUB_PAST).tobytes())
        self.assertEqual(square.tobytes(), np.minimum(field.rounded_rect(x, y, 168.0, 160.0, 11.0, 3.0, 3.0 * 0.3), second - 3.0).tobytes())
        self.assertTrue((none == field.FAR).all())

    def test_a_built_room_limits_only_the_points_its_floor_covers(self):
        def above(k, x, y, storey, floor, owner="built"):
            return R.Room(str(k), "Hall", "INDOORS", x, y, 1.0, 1.0, storey, floor, "", owner, False)

        cell = R.CELL
        rooms = [above(21, 10, 10, 1, 0.3), above(22, 10.5, 10, 2, 0.0), above(23, 11, 11, 1, -0.4), above(24, 12, 12, 1, 0.0, "natural"), above(25, 13, 12, 1, 0.0),
                 above(26, 12, 10, 0, 0.0)]
        self.p.rooms.update({r.id: r for r in rooms})
        self.p.voids.append(self.p.rooms["25"])
        f = StoreyField(self.p, 0)
        f.passed = []
        edge = 10.0 * cell - 0.5
        spans = [np.meshgrid(np.linspace(a * cell, b * cell, 40), np.linspace(c * cell, d * cell, 40)) for a, b, c, d in
                 ((9.5, 13.5, 9.5, 13.5), (9.7, 10.2, 10.4, 10.6), (12.1, 12.9, 12.1, 12.9), (30, 31, 30, 31))]
        spans += [(np.array([edge, np.nextafter(edge, 1e9)]), np.full(2, 10.5 * cell)), (np.float64(10.7 * cell), np.float64(10.5 * cell)), (np.empty(0), np.empty(0))]
        for px, py in spans:
            expected = np.full(np.shape(px), np.inf)
            for o in rooms[:3]:
                (cx, cy), (hx, hy) = o.centre, o.half
                covered = (np.abs(px - cx) < hx + 0.5) & (np.abs(py - cy) < hy + 0.5)
                expected = np.where(covered, np.minimum(expected, mesh.under(o, 0)), expected)
            self.assertEqual(np.asarray(mesh.roof_limit(f, px, py)).tobytes(), np.asarray(expected).tobytes())
        f.lofts = [((9.6 * cell, 9.6 * cell, 10.4 * cell, 10.4 * cell), 90.0), ((11.0 * cell, 11.0 * cell, 11.5 * cell, 11.5 * cell), 3.0)]
        px, py = spans[0]
        raised = np.full(px.shape, 1.0)
        for (x0, y0, x1, y1), least in f.lofts:
            past = np.maximum(field.outline_rect(px, py, x0, y0, x1, y1), 0.0)
            raised = np.maximum(raised, np.minimum(least + mesh.LINTEL_LAP, mesh.roof_limit(f, px, py)) - past * mesh.LOFT_SLOPE)
        self.assertEqual(mesh.lofted(f, px, py, np.full(px.shape, 1.0)).tobytes(), raised.tobytes())
        self.assertLess(mesh.lofted(f, *(np.array([10.2 * cell]),) * 2, np.zeros(1))[0], 90.0)

    def test_a_built_room_keeps_the_cave_out_as_its_own_rectangle_does(self):
        f = StoreyField(self.p, 0)
        alone = next(row for row in f.beside_built if not row[2])
        far = R.Room("31", "Hall", "INDOORS", 9.2, 12.1, 1.0, 0.5, 0, 0.0, "", "built", False)
        rows = [*f.beside_built, (far, [], []), (alone[0], [self.p.rooms["1"]], [self.p.rooms["2"]]), (far, [], [self.p.rooms["3"]])]
        X, Y = points()
        for kept in (rows, rows[-2:], []):
            f._kept.clear()
            f.beside_built, f.passed = kept, [row for row in kept if row[2]]
            expected = np.full(X.shape, field.FAR)
            for row in kept:
                expected = np.minimum(expected, field.shut_by(X, Y, *row))
            self.assertEqual(field.in_blocks(f.shut, X, Y).tobytes(), expected.tobytes())

    def test_a_sum_adds_its_rows_one_after_the_other(self):
        draw = np.random.default_rng(1)
        for count, width, order in itertools.product((0, 1, 2, 9, 130, 215), (0, 1, 2, 7, 8, 129, 512), "CF"):
            rows = np.array(draw.normal(size=(count, width)) * 10.0 ** draw.integers(-12, 12, size=(count, width)), order=order)
            expected = np.zeros(width)
            for row in rows:
                expected = expected + row
            self.assertEqual(field.running(rows).tobytes(), expected.tobytes(), (count, width, order))

    def test_distinct_rows_are_numpys_own(self):
        draw = np.random.default_rng(2)
        wide = 2 ** 40
        for count, width, low, high in ((1, 2, 0, 5), (400, 2, 0, 12), (400, 3, -6, 5), (400, 3, -wide, wide), (50, 1, -3, 3), (0, 2, 0, 1), (0, 3, 0, 1)):
            rows = draw.integers(low, high, size=(count, width))
            rows = np.concatenate([rows, rows[::3]])
            expected = np.unique(rows, axis=0, return_index=True, return_inverse=True, return_counts=True)
            for got, want in zip(distinct.distinct(rows), expected, strict=True):
                self.assertEqual((got.dtype, got.tobytes()), (want.dtype, want.tobytes()), (count, width, low, high))
        least, most = np.iinfo(np.int64).min, np.iinfo(np.int64).max
        tables = [np.array([[-2 ** 31, 0], [2 ** 31 - 1, 0], [-1, 1], [-2 ** 31, 0]], np.int32), np.array([[least, 1], [most, 0], [0, 1], [least, 1]]),
                  np.array([[0, 0], [2 ** 33, 2 ** 31], [2 ** 32, 0], [0, 1], [2 ** 33 - 1, 2 ** 31]]), np.array([[0, 0], [2 ** 32, 2 ** 32], [2 ** 32 - 1, 1]])]
        for rows in tables:
            expected = np.unique(rows, axis=0, return_index=True, return_inverse=True, return_counts=True)
            for got, want in zip(distinct.distinct(rows), expected, strict=True):
                self.assertEqual((got.dtype, got.tobytes()), (want.dtype, want.tobytes()), rows.tolist())

    def test_a_sum_over_the_rooms_runs_in_their_order(self):
        X, Y = points()

        def read():
            f = StoreyField(self.p, 0)
            f.prepared = []
            return f, f.blended(X, Y, "soft"), mesh.blended(f, X, Y)[0]

        f, soft, floor = read()
        sums = np.zeros((4,) + X.shape)
        for r in f.members:
            (cx, cy), (hx, hy) = r.centre, r.half
            out = np.hypot(np.maximum(np.abs(X - cx) - hx * 0.6, 0), np.maximum(np.abs(Y - cy) - hy * 0.6, 0))
            near, wide = 1.0 / (out ** 4 + 1.0), 1.0 / (out * out + 1.0) ** 2
            for i, term in enumerate((near, near * field.FINISHES[r.form].soft, wide, wide * r.floor)):
                sums[i] += term
        self.assertEqual(soft.tobytes(), (sums[1] / sums[0]).tobytes())
        self.assertEqual(floor.tobytes(), (sums[3] / sums[2]).tobytes())
        running = field.running
        with mock.patch.object(field, "running", side_effect=lambda rows: running(rows[::-1])):
            _f, turned, sunk = read()
        self.assertNotEqual(soft.tobytes(), turned.tobytes())
        self.assertNotEqual(floor.tobytes(), sunk.tobytes())

    def test_what_a_field_keeps_never_reaches_its_place(self):
        before = pickle.dumps(self.p, protocol=4)
        X, Y = points(9.7)
        readings(self.p, X, Y)
        f = StoreyField(self.p, 0)
        mesh.build(f)
        self.assertTrue(f._kept)
        self.assertEqual(pickle.dumps(self.p, protocol=4), before)

    def test_nearest_culling_matches_reading_every_shape(self):
        def plain_nearest(read, table, x, y):
            out = np.full(x.shape, field.FAR)
            if len(table[0]):
                out = np.minimum(out, np.minimum.reduce(read(table, x, y), axis=0))
            return out

        draw = np.random.default_rng(7)
        segs = field.segments([(a, b, a + da, b + db) for a, b, da, db in draw.uniform(-200.0, 200.0, (24, 4))]
                              + [(0.0, 0.0, 10.0, 0.0), (0.0, 0.0, 10.0, 0.0)])
        boxes = field.rects([(cx, cy, hx, hy, min(hx, hy) * c) for cx, cy, hx, hy, c in
                             zip(draw.uniform(-200.0, 200.0, 24), draw.uniform(-200.0, 200.0, 24),
                                 draw.uniform(1.0, 12.0, 24), draw.uniform(1.0, 12.0, 24), draw.uniform(0.05, 0.9, 24), strict=True)]
                            + [(5.0, 5.0, 4.0, 4.0, 1.0), (5.0, 5.0, 4.0, 4.0, 1.0)])
        rings = field.columns([(cx, cy, r) for cx, cy, r in
                               zip(draw.uniform(-200.0, 200.0, 24), draw.uniform(-200.0, 200.0, 24), draw.uniform(0.0, 10.0, 24), strict=True)]
                              + [(5.0, 5.0, 3.0), (5.0, 5.0, 3.0)], 3)
        empty = (field.segments([]), field.rects([]), field.columns([], 3))
        cases = [
            (np.array([0.0, 5.0, 10.0, 2.0, 8.0, 5.0, 5.0, 1.0, 9.0, 3.0]), np.array([0.0, 0.0, 0.0, 5.0, 5.0, 2.0, 8.0, 1.0, 9.0, 4.0])),
            (draw.uniform(-10.0, 20.0, 64), draw.uniform(-10.0, 20.0, 64)),
            (draw.uniform(-250.0, 250.0, 128), draw.uniform(-250.0, 250.0, 128)),
            (np.array([5.0]), np.array([5.0])),
            (np.empty(0), np.empty(0)),
            (np.full(16, 2.0 * field.FAR) + np.arange(16), np.full(16, -2.0 * field.FAR)),
        ]
        for read, table, none in ((field.segment_rows, segs, empty[0]), (field.rect_rows, boxes, empty[1]), (field.ring_rows, rings, empty[2])):
            for x, y in cases:
                self.assertEqual(field.nearest(read, table, x, y).tobytes(), plain_nearest(read, table, x, y).tobytes(), (read.__name__, x.size))
                self.assertEqual(field.nearest(read, none, x, y).tobytes(), plain_nearest(read, none, x, y).tobytes(), (read.__name__, "empty", x.size))

    def test_nearest_culling_bound_is_tight_and_keeps_nonfinite_tables(self):
        def plain_nearest(read, table, x, y):
            out = np.full(x.shape, field.FAR)
            if len(table[0]):
                out = np.minimum(out, np.minimum.reduce(read(table, x, y), axis=0))
            return out

        radius = 10.0
        ux, uy = 0.6, 0.8
        ts = np.linspace(-radius, radius, 101)
        x, y = ts * ux, ts * uy
        a = (-1.0 * ux, -1.0 * uy)
        b = ((1.0 + 1.95 * radius) * ux, (1.0 + 1.95 * radius) * uy)
        far = [(5000.0 + 10.0 * i, 5000.0) for i in range(60)]
        tight = [
            (field.segment_rows, field.segments([(*a, *a), (*b, *b)] + [(*p, *p) for p in far])),
            (field.rect_rows, field.rects([(*a, 0.1, 0.1, 0.01), (*b, 0.1, 0.1, 0.01)] + [(*p, 0.1, 0.1, 0.01) for p in far])),
            (field.ring_rows, field.columns([(*a, 0.0), (*b, 0.0)] + [(*p, 0.0) for p in far], 3)),
        ]
        for read, table in tight:
            seen = []

            def counted(sub, px, py, fn=read, log=seen):
                log.append((len(sub[0]), px.size))
                return fn(sub, px, py)

            got = field.nearest(counted, table, x, y)
            want = plain_nearest(read, table, x, y)
            self.assertEqual(got.tobytes(), want.tobytes(), read.__name__)
            self.assertTrue(any(rows < len(table[0]) and pts == x.size for rows, pts in seen), (read.__name__, seen))

        bad_rings = [
            field.columns([(np.nan, 0.0, 0.0)] + [(*p, 0.0) for p in far], 3),
            field.columns([(0.0, 0.0, np.nan)] + [(*p, 0.0) for p in far], 3),
            field.columns([(0.0, 0.0, np.inf)] + [(*p, 0.0) for p in far], 3),
            field.columns([(0.0, 0.0, -np.inf)] + [(*p, 0.0) for p in far], 3),
        ]
        for table in bad_rings:
            self.assertEqual(field.nearest(field.ring_rows, table, x, y).tobytes(), plain_nearest(field.ring_rows, table, x, y).tobytes())

    def test_in_blocks_tiles_2d_grids_in_squares_and_restores_grid_order(self):
        X, Y = np.meshgrid(np.arange(37, dtype=float), np.arange(29, dtype=float))
        W = X * 100.0 + Y
        spans = []

        def probe(x, y, w):
            spans.append((float(x.max() - x.min()), float(y.max() - y.min()), x.size))
            return np.stack([x + 2.0 * y, w])

        got = field.in_blocks(probe, X, Y, W)
        self.assertEqual(got[0].tobytes(), (X + 2.0 * Y).tobytes())
        self.assertEqual(got[1].tobytes(), W.tobytes())
        self.assertGreater(len(spans), 1)
        self.assertTrue(all(dx <= 21.0 and dy <= 21.0 and n <= field.BLOCK for dx, dy, n in spans), spans)


class WithoutShaft(unittest.TestCase):
    def test_the_field_and_its_copy_without_the_shaft_keep_their_own_numbers(self):
        X, Y = np.meshgrid(np.linspace(140.0, 220.0, 40), np.linspace(150.0, 220.0, 40))
        open_first, closed_first = StoreyField(storey(), 0), StoreyField(storey(), 0)
        cut = open_first(X, Y)
        whole = closed_first.without_shaft()(X, Y)
        self.assertGreater(int((cut != whole).sum()), 0)
        self.assertEqual(open_first.without_shaft()(X, Y).tobytes(), whole.tobytes())
        self.assertEqual(closed_first(X, Y).tobytes(), cut.tobytes())


class Recorded(unittest.TestCase):
    def test_every_task_that_reads_a_hollows_size_names_the_files_it_comes_from(self):
        with tempfile.TemporaryDirectory() as folder:
            inputs = cave_shell_table.Table(folder).inputs(cave_shell_table.HOLLOW)
        prep = step.frame_prep(inputs)
        at, spots = next((at, spots) for at, spots in prep["spots"] if prep["secrets"][at])
        cuts = step.brows_task(prep["place"], spots, at)
        plans, aprons = step.joined_plan(prep["place"], spots, at, [step.plan_part(prep["place"], spots, at, cuts, 0, prep["members"][at])])
        tasks = [(step.frame_prep, (inputs,)), (step.brows_task, (prep["place"], spots, at)),
                 (step.plan_part, (prep["place"], spots, at, cuts, 0, 1)), (step.tiles_task, (prep["place"], spots, at, cuts, aprons)),
                 (step.openings_task, (prep["place"], spots, at, cuts, aprons)), (step.rooms_part, (prep["place"], spots, at, cuts, plans, aprons, 0, 1)),
                 (step.secret_task, (prep["place"], spots, at, prep["secrets"][at][0], cuts, aprons))]
        for fn, args in tasks:
            _value, files, code = call_cache.recorded(functools.partial(fn, *args))
            self.assertLessEqual({"bake/cave_shell/rooms.py", "bake/cave_shell/field.py", "bake/inputs/folk.py"}, set(code), fn.__name__)
            self.assertIn("data/folk_sizes.json", {call_cache.in_checkout(path) for path, _sha in files}, fn.__name__)


class DoorTone(unittest.TestCase):
    def test_a_doors_row_holds_the_mean_tone_of_the_wall_points_round_its_arch(self):
        place = storey()
        f = StoreyField(place, 0)
        r, o = place.rooms["9"], place.rooms["4"]
        mx, my = R.crossing_of(r, R.shared_side(r, o))
        place.doors["9:east"] = {"leaf": "plug", "other": "4"}
        near = [(mx, r.floor + 1.0, -(my + 2.5)), (mx + 1.0, r.floor + 3.5, -my), (mx, r.floor, -(my - 3.0))]
        far = [(mx, r.floor + 1.0, -(my + 5.0)), (mx + 2.0, r.floor + 1.0, -my), (mx, r.floor + 6.0, -my)]
        tones = {near[0]: (0.2, 0.4, 0.6), near[1]: (0.4, 0.6, 0.8), near[2]: (1.4, 0.8, 0.4)}

        def part(points):
            return np.asarray(points, float), np.zeros((len(points), 3)), np.zeros((0, 3), int)

        def toned(_f, v):
            return np.asarray([tones.get(tuple(point), (0.0, 0.0, 0.0)) for point in v.tolist()])
        parts = {"walls": part([near[0], near[2], far[0], far[1]]), "walls_high": part([near[1], far[2]]), "dark": part([near[0]])}
        with mock.patch.object(secrets.mesh, "door_clear", return_value=[2.0, 3.0, 0.8]), mock.patch.object(secrets.surface, "at", toned):
            secrets.level_row(place, f, "9", "east", {}, parts)
        self.assertEqual(place.doors["9:east"]["tone"], [0.533, 0.6, 0.6])

if __name__ == "__main__":
    unittest.main()
