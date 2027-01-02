"""B10b/B10c, FIX.795: a cave shell room's way is cut through the shell's ground and lid (or its ceiling) and seated, at the spot its way record
gives (bake/ways/way_records.py, bake/cave_shell/ways.py): the shell reads the records and places no way. Rules on made-up rooms, not the map's
numbers.

    python3 -m pytest tests/test_cave_shell_ways.py
"""
import json
import math
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.cave_shell import field as fields, mesh, packing, rooms as R, secrets, step, ways  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared import surface_rank, way_shape  # noqa: E402
from bake.tiles import pack  # noqa: E402
from bake.tools import cave_shell_census as census  # noqa: E402
from bake.ways import room_slots, way_columns, way_lean, way_records  # noqa: E402
from tests.cave_whole import WHOLE, broken  # noqa: E402


SIZE = {"hole": [2.0, 2.0], "stairs": [1.8, 5.0], "climb": [2.2, 1.3], "tree": [2.2, 2.2], "ladder": [1.4, 1.3]}


def record(direction, kind, at=(0.0, 3.5), placed_by="shell", **flags):
    """A way record's end as the ways step writes it (its plain fields)."""
    hx, hy = SIZE[kind][0] / 2.0, SIZE[kind][1] / 2.0      # facing 0 or 180: the footprint's box is its size (the game's offsets)
    box = [-hx, -hy, hx, hy]
    shape = {"footprint_off": box, "opening_off": box, "arrow_off": [0.0, hy]}
    return dict({"at": list(at), "facing": 0.0 if direction == "down" else 180.0, "size": SIZE[kind], "way": kind, "placed_by": placed_by,
                 "shell_rule": placed_by == "shell", "ground": False, "arrow": False}, **shape, **flags)


def cave_of(spots):
    """Shell rooms "1", "3" and "4" on storey 0 holding `spots`."""
    rooms = {k: R.Room(k, "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True) for k in ("1", "3", "4")}
    p = R.Place("test", rooms)
    p.way_spots = spots
    return p


def cave(direction="down", kind="hole", hidden=False, dims=(1.0, 1.0), at=(0.0, 3.5), scale=1.0, placed_by="shell"):
    """A shell room "1" (`dims` cells wide and deep, its middle at cell 10, 10) with one way going `direction` to room "2"."""
    r = R.Room("1", "Cavern", "CAVERN", 10.0 - dims[0] / 2.0, 10.0 - dims[1] / 2.0, dims[0], dims[1], 0, 0.0, "", "natural", True,
               scale=scale)
    far = R.Room("2", "Cavern", "CAVERN", 9.5, 10.5 + dims[1] / 2.0, 1.0, 1.0, -1 if direction == "down" else 1, 0.0, "", "natural", True)
    p = R.Place("test", {"1": r, "2": far})
    p.vertical.append(("1", direction, "2", kind))
    R.spot_ways(p, {"schema": 1, "ends": {"1": {direction: record(direction, kind, at=at, placed_by=placed_by)}}}, {("1", direction)} if hidden else set())
    return p


def cut_edges(p, direction):
    """The loops of the edge the cut of `p`'s one way opens (ways.rim_loops()), its way seated and the field built on it as the step does."""
    ways.seat({0: StoreyField(p, 0)}, p)
    f = StoreyField(p, 0)
    whole = mesh.build(f)
    box = (ways.shaft_boxes if direction == "down" else ways.up_boxes)(p, 0)[0][1]
    cut = ways.cut_shafts(whole, [box], ways.CUT_PARTS if direction == "down" else ways.CEILING_PARTS)
    return [points for points, closed in ways.rim_loops(whole, cut, ways.RIMMED[direction], [box])[0] if closed]


def middle(box):
    return ((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0)


def ceiling_over(parts, x, z):
    """The lowest face of the ceiling, its dark sheet or the lid, or of the carved roof, over plan point (x east, z south), None where none covers it."""
    best = None
    for name in (*ways.CEILING_PARTS, "walls_high"):
        if name not in parts:
            continue
        v, _n, tri = parts[name]
        px, pz = v[tri][:, :, 0], v[tri][:, :, 2]
        for t in tri[(px.min(1) <= x) & (px.max(1) >= x) & (pz.min(1) <= z) & (pz.max(1) >= z)]:
            a, b, c = v[t][:, [0, 2]]
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (z - c[1])) / d
            w = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (z - c[1])) / d
            if u >= 0 and w >= 0 and u + w <= 1:
                h = u * v[t][0][1] + w * v[t][1][1] + (1 - u - w) * v[t][2][1]
                best = h if best is None else min(best, h)
    return best


def batches_over(batches, x, z):
    """The packed batches but the floors that cover plan point (x east, z south)."""
    return [batch for batch, (v, _n, tri) in batches.items() if batch not in packing.FLOOR_BATCHES
            and ceiling_over({"ceiling": (v, None, tri)}, x, z) is not None]


def ground_over(parts, x, z):
    """The highest face of the ground, the rock's rim or its top over plan point (x east, z south), None where none covers it."""
    best = None
    for name in ways.CUT_PARTS:
        if name not in parts or name == "bed":
            continue
        v, _n, tri = parts[name]
        for t in tri:
            a, b, c = v[t][:, [0, 2]]
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (z - c[1])) / d
            w = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (z - c[1])) / d
            if u >= 0 and w >= 0 and u + w <= 1:
                h = u * v[t][0][1] + w * v[t][1][1] + (1 - u - w) * v[t][2][1]
                best = h if best is None else max(best, h)
    return best


class Tunnel:
    """A field whose hollow is a straight passage north and south, `half` units either side of `middle`."""

    def __init__(self, middle, half):
        self.middle, self.half = middle, half

    def __call__(self, x, y):
        return np.abs(x - self.middle) - self.half


class Pocket:
    """A field whose hollow is a round chamber of `radius` units about `middle`."""
    def __init__(self, middle, radius):
        self.middle, self.radius = middle, radius

    def __call__(self, x, y):
        return np.hypot(x - self.middle[0], y - self.middle[1]) - self.radius


class Chambers:
    """A field whose hollow is every one of `chambers` (Pocket)."""
    def __init__(self, *chambers):
        self.chambers = chambers

    def __call__(self, x, y):
        return np.minimum.reduce([chamber(x, y) for chamber in self.chambers])


class PeopleKeepTheirPlace(unittest.TestCase):
    def seated(self, shape, hidden=False):
        p = cave("up", "ladder", at=(2.4, 3.0), hidden=hidden)
        frame = p.rooms["1"].way_frame
        hollow = shape(frame.centre)
        ways.seat({0: hollow}, p)
        a = p.way_spots[("1", "up")]
        x, y = frame.in_plan(a["at"])
        free = room_slots.clear_of_people(way_shape.stairwell_rect("up", a, frame=frame), frame)
        return free, float(-hollow(np.array([x]), np.array([y]))[0])

    def test_a_way_moved_out_of_the_rock_is_not_set_where_people_stand(self):
        free, deep = self.seated(lambda middle: Tunnel(middle[0], 2.0))
        self.assertGreaterEqual(deep, ways.SEAT_CLEAR)
        self.assertTrue(free, "the way stands off every place people stand")

    def climb(self, hollow, spot=(0.0, 3.5)):
        p = cave("up", "climb", at=spot)
        anchor = p.way_spots[("1", "up")]
        anchor["support"] = {"kind": "face", "side": "north", "at": [0.0, 5.0], "normal": [0.0, -1.0]}
        anchor["arrow_off"] = [0.0, -0.65]
        frame = p.rooms["1"].way_frame
        ways.seat({0: hollow(frame.centre)}, p)
        free = room_slots.clear_of_people(way_shape.stairwell_rect("up", anchor, frame=frame), frame)
        return free, anchor

    def test_a_climb_searches_along_its_wall_and_keeps_its_face(self):
        free, anchor = self.climb(lambda middle: lambda x, y: np.asarray(y, float) - (middle[1] + 4.0))
        self.assertTrue(free, "the climb stands off every place people stand")
        self.assertTrue(anchor["support"]["kind"] == "face" and anchor["support"]["seated"], "it still leans on its wall")

    def test_a_climb_with_no_free_seat_at_its_face_keeps_today_s_place(self):
        def passage(middle):
            return lambda x, y: np.maximum(np.asarray(y, float) - (middle[1] + 4.0), np.abs(np.asarray(x, float) - middle[0]) - 2.0)
        free, anchor = self.climb(passage)
        self.assertEqual((anchor["support"]["kind"], anchor["support"].get("seated")), ("face", True), "it still leans on its wall")
        self.assertFalse(free, "today's place is kept")

    def test_a_seat_that_ends_free_stays_though_its_point_out_of_the_rock_is_peopled(self):
        free, anchor = self.climb(lambda middle: lambda x, y: np.asarray(y, float) - (middle[1] + 2.38), spot=(0.0, 1.6))
        self.assertTrue(free)
        self.assertGreater(anchor["at"][1], 1.1, "the climb is left leaning on its wall")
        self.assertLess(abs(anchor["at"][0]), 0.2, "and is not moved along it")

    def pockets(self, other):
        return lambda middle: Chambers(Pocket(middle, 2.4), Pocket(np.add(middle, other), 2.6))

    def test_the_free_seat_is_found_off_the_nearest_rock(self):
        free, deep = self.seated(self.pockets((1.6, -1.6)))
        self.assertGreaterEqual(deep, ways.SEAT_CLEAR)
        self.assertTrue(free, "the way stands off every place people stand")

    def test_the_free_search_goes_no_farther_than_three_metres(self):
        free, deep = self.seated(self.pockets((-4.8, -6.0)))
        self.assertGreaterEqual(deep, ways.SEAT_CLEAR)
        self.assertFalse(free, "the only free seat is farther than that: today's place is kept")

    def test_a_sliver_of_free_seat_is_not_stepped_over(self):
        p = cave("up", "ladder", at=(2.4, 3.0))
        frame = p.rooms["1"].way_frame

        def chambers(middle):
            far = np.add(middle, (1.6, -1.6))
            arrow = way_records.arrow_spot(dict(p.way_spots[("1", "up")], at=frame.from_plan(far)), frame)
            return Chambers(Pocket(middle, 2.4), Pocket(far, ways.SEAT_CLEAR + 0.17), Pocket(arrow, ways.mouth_clear() + 0.3))
        free, deep = self.seated(chambers)
        self.assertGreaterEqual(deep, ways.SEAT_CLEAR - 0.01)
        self.assertTrue(free, "the way stands off every place people stand")

    def test_a_way_with_no_free_seat_in_reach_still_leaves_the_rock(self):
        free, deep = self.seated(lambda middle: Pocket(middle, 2.4))
        self.assertFalse(free, "the chamber has room for the way only where people stand")
        self.assertGreaterEqual(deep, ways.SEAT_CLEAR)


class OnePost(unittest.TestCase):
    ENDS = (("1", "up"), ("2", "down"), ("2", "up"), ("3", "down"))

    def seated(self, walls, at):
        rooms = {k: R.Room(k, "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, storey, 0.0, "", "natural", True) for storey, k in enumerate("123")}
        p = R.Place("test", rooms)
        p.vertical += [("1", "up", "2", "ladder"), ("2", "down", "1", "ladder"), ("2", "up", "3", "ladder"), ("3", "down", "2", "ladder")]
        ends = {k: {} for k in "123"}
        for k, direction in self.ENDS:
            flags = {"shell_linked": True} if direction == "down" else {}
            ends[k][direction] = dict(record(direction, "ladder", at=at, far=str(int(k) + (1 if direction == "up" else -1)), **flags),
                                      arrow_off=[0.0, 0.0])
        R.spot_ways(p, {"schema": 1, "ends": ends}, set())
        middle = rooms["1"].way_frame.centre[1]
        ways.seat({storey: lambda x, y, wall=wall: wall(np.asarray(y, float) - middle) for storey, wall in enumerate(walls)}, p)
        return p, {(k, d): rooms[k].way_frame.in_plan(p.way_spots[(k, d)]["at"]) for k, d in self.ENDS}

    def apart(self, points):
        return max(math.dist(points[self.ENDS[0]], point) for point in points.values())

    def test_a_column_joined_on_one_post_stays_one_column_through_its_storeys(self):
        def open_ground(north):
            return north - 40.0

        def walled(north):
            return north - 4.0
        p, points = self.seated((open_ground, open_ground, walled), (0.0, 3.5))
        self.assertLess(self.apart(points), 0.02)
        self.assertLessEqual(points[("1", "up")][1] - p.rooms["1"].centre[1], 4.0 - ways.SEAT_CLEAR + 0.02, "the top room's wall holds in the bottom room")
        self.assertFalse(any("column_apart" in anchor for anchor in p.way_spots.values()))

    def test_a_column_no_one_seat_suits_keeps_its_ends_and_says_so(self):
        p, points = self.seated((lambda north: north, lambda north: -north, lambda north: -north), (0.0, 0.0))
        self.assertGreater(self.apart(points), 1.0)
        self.assertTrue(all(p.way_spots[key]["column_apart"] for key in self.ENDS))
        doc = {"schema": 1, "ends": {"2": {"up": record("up", "ladder")}}}
        way_records.set_shell(doc, {("2", "up"): ways.seated(p)[("2", "up")]})
        self.assertTrue(doc["ends"]["2"]["up"]["column_apart"])

    def test_a_way_up_is_pinned_where_its_post_goes_on_outside_the_shell(self):
        ends = {"1": {"up": record("up", "ladder", far="2")},
                "2": {"down": record("down", "ladder", far="1", shell_linked=True), "up": record("up", "ladder", far="3")}}
        doc = {"schema": 1, "ends": ends}
        self.assertTrue(way_records.shell_spots(doc, ["1"], set())[("1", "up")]["pinned"])
        self.assertNotIn("pinned", way_records.shell_spots(doc, ["1", "2"], set())[("1", "up")])
        ends["2"]["up"]["at"] = [2.0, 3.5]
        self.assertNotIn("pinned", way_records.shell_spots(doc, ["1"], set())[("1", "up")])


def patches_of(p, main):
    """{key: (its row, its parts {batch: (points, triangles)})} of storey 0's hidden ways."""
    return {key: (row, {b: (v, np.asarray(t, np.int64).reshape(-1, 3)) for b, (v, _n, t, _s) in packing.unpack_tile(raw).items()})
            for key, row, raw in secrets.patches(p, 0, main=main)}


class Found(unittest.TestCase):
    """FIX.1938: a hidden way up or down opens no rock in the tiles; its patch, shown once it is found, is the rock with the way open."""

    def passage(self, direction, at, keep=False, chamber=False, far="9"):
        r = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", chamber)
        beside = [R.Room(k, "Cavern", "CAVERN", west, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True) for k, west in (("2", 10.5), ("3", 8.5))]
        p = R.Place("test", {o.id: o for o in (r, *beside)})
        line = lambda o: [r.centre, ((r.centre[0] + o.centre[0]) / 2, r.centre[1]), o.centre]
        p.links = [("1", o.id, way, line(o)) for o, way in zip(beside, ("east", "west"), strict=True)]
        if direction:
            p.vertical.append(("1", direction, far, "hole"))
            end = record(direction, "hole", at=at, far=far, **({"keep_spot": True} if keep else {}))
            R.spot_ways(p, {"schema": 1, "ends": {"1": {direction: end}}}, {("1", direction)})
        ways.seat({0: StoreyField(p, 0)}, p)
        return p

    CASES = tuple((d, at, keep, chamber) for d in ("up", "down") for at in ((0.0, 0.0), (5.5, 5.5)) for keep in (False, True) for chamber in (False, True))

    def test_the_tiles_hold_no_opened_rock_for_it(self):
        for direction, at, keep, chamber in self.CASES:
            p, bare = self.passage(direction, at, keep, chamber), self.passage("", at, keep, chamber)
            if chamber:      # a chamber with a way is made to hold it, hidden or not: its shape says nothing of where
                bare.vertical = list(p.vertical)
            c = p.rooms["1"].centre
            x, y = (g.ravel() for g in np.meshgrid(np.linspace(c[0] - 9, c[0] + 9, 37), np.linspace(c[1] - 9, c[1] + 9, 37)))
            f = StoreyField(p, 0)
            np.testing.assert_allclose(f(x, y), StoreyField(bare, 0)(x, y), err_msg=str((direction, at, keep, chamber)))
            e, n = middle(ways.hole_box(p.way_spots[("1", direction)], p.rooms["1"]))
            if f(np.array([e]), np.array([n]))[0] < -0.5:
                parts = step.built_parts(f, p, 0)
                self.assertIsNotNone((ceiling_over if direction == "up" else ground_over)(parts, e, -n), (direction, at, keep, chamber))

    def test_its_patch_opens_the_rock_to_it_and_cuts_its_hole(self):
        for direction, at, keep, chamber in self.CASES:
            what = (direction, at, keep, chamber)
            p = self.passage(direction, at, keep, chamber)
            main, r, anchor = StoreyField(p, 0), p.rooms["1"], p.way_spots[("1", direction)]
            row, parts = patches_of(p, main)["1:" + direction]
            f = secrets.field_with(p, (("1", direction),), main)[0]
            x0, y0, x1, y1 = ways.piece_box(direction, anchor, r)
            x, y = (g.ravel() for g in np.meshgrid(np.linspace(x0, x1, 5), np.linspace(y0, y1, 5)))
            self.assertLess(float(f(x, y).max()), 0.0, what)
            walk = np.array([np.add(np.multiply(a, 1 - t), np.multiply(b, t)) for a, b in zip(fields.walk_to(r, anchor), fields.walk_to(r, anchor)[1:], strict=False)
                             for t in np.linspace(0, 1, 20)])
            self.assertLess(float(f(walk[:, 0], walk[:, 1]).max()), 0.0, what)
            e, n = middle(ways.hole_box(anchor, r))
            self.assertTrue(row["rect"][0] < e < row["rect"][2] and row["rect"][1] < -n < row["rect"][3], what)
            open_, whole = (3, 0) if direction == "up" else (0, 3)
            self.assertFalse(self.over(parts, open_, e, -n), what)
            self.assertTrue(self.over(parts, whole, e, -n), what)

    def over(self, parts, batch, x, z):
        from bake.tools import cave_shell_census as C
        v, t = parts[batch]
        a, b, c = (v[t[:, i]][:, [0, 2]] for i in range(3))
        t = t[np.abs((b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0]) > 1e-9]
        inside, _h = C.covered(np.array([x]), np.array([z]), v, t)
        return bool(inside.any())

    def test_its_patch_meets_the_tiles_all_round(self):
        from bake.tools import cave_shell_census as C
        for direction, at, keep, chamber in self.CASES:
            p = self.passage(direction, at, keep, chamber)
            main = StoreyField(p, 0)
            tiles = C.from_parts(step.built_parts(main, p, 0))
            row, parts = patches_of(p, main)["1:" + direction]
            rect = tuple(row["rect"])
            self.assertEqual(C.seam_gaps(rect, parts, C.clip_out(tiles, [rect])), [], (direction, at, keep, chamber))
            x0, z0, x1, z1 = rect
            t = np.linspace(0.0, 1.0, 60)
            rim = np.concatenate([np.stack([x0 + (x1 - x0) * t, np.full(60, z)], 1) for z in (z0, z1)] + [np.stack([np.full(60, x), z0 + (z1 - z0) * t], 1) for x in (x0, x1)])
            f = secrets.field_with(p, (("1", direction),), main)[0]
            np.testing.assert_allclose(f(rim[:, 0], -rim[:, 1]), main(rim[:, 0], -rim[:, 1]), atol=1e-3)

    def test_onto_open_land_its_patch_shows_the_sky(self):
        p = self.passage("up", (0.0, 0.0))
        main = StoreyField(p, 0)
        e, n = middle(ways.hole_box(p.way_spots[("1", "up")], p.rooms["1"]))
        self.assertTrue(self.over(patches_of(p, main)["1:up"][1], 4, e, -n), "towards a room its end is dark")
        p.open_land = frozenset({"9"})
        parts = patches_of(p, main)["1:up"][1]
        self.assertFalse(any(self.over(parts, b, e, -n) for b in parts if b not in (0, 5)), "nothing hangs under the sky")

    def test_ways_whose_patches_overlap_have_a_joint_one(self):
        p = self.passage("up", (4.0, 0.0), chamber=True)
        p.links = []
        p.secrets = [("1", R.STEP["east"], "east", "2"), ("2", R.STEP["west"], "west", "1")]
        main = StoreyField(p, 0)
        got = patches_of(p, main)
        self.assertEqual(set(got), {"1:east", "2:west", "1:up", "1:east+1:up"})
        self.assertEqual(got["1:east+1:up"][0]["ways"], ["1:east", "1:up"])
        e, n = middle(ways.hole_box(p.way_spots[("1", "up")], p.rooms["1"]))
        side = R.side_point(p.rooms["1"], (1, 0))
        level = lambda parts: self.crossed(parts, (side[0] - 2.0, 1.2, -side[1]), (side[0] - 0.1, 1.2, -side[1]))
        self.assertFalse(self.over(got["1:east+1:up"][1], 3, e, -n), "the way up is open")
        self.assertFalse(level(got["1:east+1:up"][1]), "and so is the way east")
        self.assertTrue(level(got["1:up"][1]) or got["1:up"][0]["rect"][2] < side[0], "the way up alone gives the way east not away")
        rows = {key: row for key, (row, _parts) in got.items()}
        for known, want in ((set(), set()), ({"1:up"}, {"1:up"}), ({"1:east", "2:west"}, {"1:east", "2:west"}), ({"1:east", "1:up"}, {"1:east+1:up"}),
                            ({"1:east", "1:up", "2:west"}, {"1:east+1:up", "2:west"})):
            self.assertEqual(set(secrets.drawn(rows, known.__contains__)), want)

    def crossed(self, parts, a, b):
        from bake.tools import cave_shell_census as C
        return any(C.segment_hits(a, b, v, t).any() for batch, (v, t) in parts.items() if batch not in (0, 5))

    def test_a_patch_ends_where_another_rooms_begins(self):
        p = self.passage("up", (4.0, 0.0), chamber=True)
        p.links = []
        p.secrets = [("2", R.STEP["west"], "west", "1")]
        boxes = secrets.boxes_of(p, 0)
        self.assertLess(boxes[("1", "up")][2], boxes[("2", "west")][0])
        self.assertEqual(secrets.wanted(p, 0), [(("2", "west"),), (("1", "up"),)], "no joint patch of two rooms' ways")

    def test_a_way_at_the_side_of_its_room_has_a_joint_patch_with_the_one_across(self):
        p = self.passage("up", (5.5, 0.0), chamber=True)
        p.links = []
        p.secrets = [("2", R.STEP["west"], "west", "1")]
        boxes, r = secrets.boxes_of(p, 0), p.rooms["1"]
        self.assertGreater(boxes[("1", "up")][2], ways.hole_box(p.way_spots[("1", "up")], r)[2] + secrets.CLEAR_IN - 1e-6, "its opening stands clear")
        self.assertIn((("2", "west"), ("1", "up")), secrets.wanted(p, 0))
        got = patches_of(p, StoreyField(p, 0))
        e, n = middle(ways.hole_box(p.way_spots[("1", "up")], r))
        self.assertFalse(self.over(got["2:west+1:up"][1], 3, e, -n), "the way up is open in it")
        rows = {key: row for key, (row, _parts) in got.items()}
        self.assertEqual(set(secrets.drawn(rows, lambda _key: True)), {"2:west+1:up"})

    def test_two_level_ways_of_a_room_have_a_joint_patch_that_holds_neither_shut(self):
        p = self.passage("", (0.0, 0.0))
        p.links = []
        p.secrets = [("1", R.STEP["east"], "east", "2"), ("1", R.STEP["north"], "north", "9")]
        r = p.rooms["1"]
        self.assertIn((("1", "east"), ("1", "north")), secrets.wanted(p, 0))
        got = patches_of(p, StoreyField(p, 0))
        rows = {key: row for key, (row, _parts) in got.items()}
        self.assertEqual(set(secrets.drawn(rows, lambda _key: True)), {"1:east+1:north"})
        eye = np.array([r.centre[0], r.floor + 1.2, -r.centre[1]])
        for word in ("east", "north"):
            x, y = R.side_point(r, R.STEP[word])
            past = np.array([x, r.floor + 1.2, -y])
            self.assertFalse(self.crossed(got["1:east+1:north"][1], eye, past), word)

    def test_a_joint_patch_of_two_rooms_keeps_a_way_not_found_shut(self):
        p = self.passage("up", (5.5, 5.0), keep=True, chamber=True)
        p.links = []
        p.secrets = [("1", R.STEP["east"], "east", "2"), ("2", R.STEP["west"], "west", "1")]
        r = p.rooms["1"]
        p.ribs = [("1", "2", R.shared_side(r, p.rooms["2"])), ("2", "1", R.shared_side(p.rooms["2"], r))]
        main = StoreyField(p, 0)
        side = R.side_point(r, (1, 0))
        self.assertIn((("2", "west"), ("1", "up")), secrets.wanted(p, 0, main))
        n = side[1] + np.linspace(-2.0, 2.0, 25)
        at = lambda f, past: f(np.full(25, side[0] + past), n)
        held = secrets.field_with(p, (("2", "west"), ("1", "up")), main)[0]
        shut = StoreyField(p.found({("1", "up")}), 0)
        both = secrets.field_with(p, (("1", "east"), ("2", "west"), ("1", "up")), main)[0]
        for past in (-0.1, -0.5):
            np.testing.assert_allclose(at(held, past), at(shut, past), atol=1e-6, err_msg=str(past))
        self.assertGreater(float(at(held, -0.1)[12]), 0.0, "the way east is not found")
        self.assertLess(float(at(both, -0.1)[12]), 0.0, "found too, it is open")
        self.assertLess(float(at(held, 0.5)[12]), 0.0, "the way west is open as far as the side")
        rows = {key: row for key, (row, _parts) in patches_of(p, main).items()}
        self.assertGreaterEqual(rows["2:west"]["end"][0], side[0] + secrets.BACK_IN - 1e-3, "its dark back stands before the rock")
        p.doors["2:west"] = {"leaf": "plug", "other": "1"}
        row = next(row for key, row, _raw in secrets.patches(p, 0, main=main, which=[(("2", "west"),)]))
        self.assertAlmostEqual(row["end"][0], side[0], places=3, msg="behind a door's rubble it stays at the side")


class Cut(unittest.TestCase):
    def test_a_rolling_floor_over_the_arrow_is_cut_clear(self):
        p = cave()
        f = StoreyField(p, 0)
        parts = mesh.build(f)
        a = p.way_spots[("1", "down")]
        e, n = middle(ways.hole_box(a, p.rooms["1"]))
        x, z = e, -n
        # lift the floor over the arrow as a rolling shell does, so the test holds whatever the noise gives there
        v, nn, tri = parts["floor"]
        v = v.copy()
        near = np.hypot(v[:, 0] - x, v[:, 2] - z) < 1.5
        v[near, 1] += 0.9
        parts["floor"] = (v, nn, tri)
        self.assertGreater(ground_over(parts, x, z), 0.35)
        cut = ways.cut_shafts(parts, [box for _k, box in ways.shaft_boxes(p, 0)])
        self.assertIsNone(ground_over(cut, x, z))

    def test_the_stage_cuts_the_shaft_whole_run_path(self):
        p = cave()
        f = StoreyField(p, 0)
        a = p.way_spots[("1", "down")]
        e, n = middle(ways.hole_box(a, p.rooms["1"]))
        parts = step.storey_parts(f, p, 0)
        self.assertIsNone(ground_over(parts, e, -n))
        p.way_spots[("1", "down")]["hidden"] = True
        self.assertIsNotNone(ground_over(step.storey_parts(StoreyField(p, 0), p, 0), e, -n))

    def test_a_hidden_ways_patch_keeps_the_shaft_beside_it_open(self):
        p = cave(at=(2.0, 0.0))
        p.secrets = [("1", R.STEP["east"], "east", "9")]
        main = StoreyField(p, 0)
        e, n = middle(ways.hole_box(p.way_spots[("1", "down")], p.rooms["1"]))
        [(_key, row, raw)] = secrets.patches(p, 0, main=main)
        x0, z0, x1, z1 = row["rect"]
        self.assertTrue(x0 < e < x1 and z0 < -n < z1)
        v, nn, tri, _layers = packing.unpack_tile(raw)[packing.BATCHES["floor"]]
        self.assertIsNone(ground_over({"floor": (v, nn, tri.reshape(-1, 3))}, e, -n))

    def test_a_way_on_another_storey_or_a_way_up_cuts_no_shaft_down(self):
        p = cave("up", "ladder")
        self.assertEqual(ways.shaft_boxes(p, 0), [])
        self.assertEqual(ways.shaft_boxes(cave(), 1), [])
        self.assertEqual(ways.up_boxes(cave(), 0), [])       # a way down opens no ceiling
        self.assertEqual(ways.up_boxes(p, 1), [])            # nor does a way up on another storey

    def test_a_way_up_opens_the_rock_over_its_footprint(self):
        """ADR 0185: the ceiling, its dark sheet and the lid are cut over the way up; the ground under it is not."""
        for kind in ("ladder", "stairs"):
            p = cave("up", kind)
            f = StoreyField(p, 0)
            parts = step.storey_parts(f, p, 0)
            e, n = p.rooms["1"].way_frame.in_plan(p.way_spots[("1", "up")]["at"])
            self.assertIsNone(ceiling_over(parts, e, -n), kind)
            self.assertIsNotNone(ground_over(parts, e, -n), kind)       # the floor stays
            whole = mesh.build(StoreyField(cave("up", kind), 0))
            self.assertIsNotNone(ceiling_over(whole, e, -n), kind)       # and without the cut the rock is over it

    def test_a_way_ups_lining_stands_in_no_part_the_map_view_draws(self):
        """The map camera draws floor, walls, rim, cap and bed: nothing of them stands over the cap round a way up's lining (a half cylinder
        hanging in the air); the lining is inside-only (walls_high)."""
        p = cave("up", "ladder")
        f = StoreyField(p, 0)
        parts = step.storey_parts(f, p, 0)
        self.assertIn("walls_high", parts)
        e, n = p.rooms["1"].way_frame.in_plan(p.way_spots[("1", "up")]["at"])
        near = lambda v: (np.hypot(v[:, 0] - (e), v[:, 2] + n) < 3.0)
        cv = parts["cap"][0]
        wide = np.hypot(cv[:, 0] - (e), cv[:, 2] + n) < 8.0
        cap_top = float(cv[wide, 1].max())      # the cap round the opening (it is cut over it)
        for name in ("floor", "walls", "rim", "cap", "bed"):
            if name in parts:
                v = parts[name][0]
                if near(v).any():
                    self.assertLessEqual(float(v[near(v), 1].max()), cap_top + 0.1, name)
        self.assertGreater(float(parts["walls_high"][0][near(parts["walls_high"][0]), 1].max()), cap_top - 3.0)

    def test_the_map_camera_draws_no_way_ups_lining(self):
        """facts.json shell.batches (drawn check): packed as the game reads it (packing.one_block()), every triangle of a way up that stands
        over the cap round it is in a batch the map camera does not draw (packing.INSIDE_ONLY); a way down's lining is in a batch it draws."""
        from bake.cave_shell import packing
        for direction in ("up", "down"):
            p = cave(direction, "ladder")
            parts = step.storey_parts(StoreyField(p, 0), p, 0)
            e, n = p.rooms["1"].way_frame.in_plan(p.way_spots[("1", direction)]["at"])
            cv = parts["cap"][0]
            cap_top = float(cv[np.hypot(cv[:, 0] - (e), cv[:, 2] + n) < 8.0, 1].max())
            drawn = 0
            for batch, (v, _n, tri) in packing.one_block(parts).items():
                middle = v[tri].mean(axis=1)
                near = np.hypot(middle[:, 0] - (e), middle[:, 2] + n) < 3.0
                over = near & (middle[:, 1] > cap_top + 0.1)
                if batch not in packing.INSIDE_ONLY:
                    self.assertFalse(over.any(), "%s: batch %d draws %d triangles over the cap" % (direction, batch, int(over.sum())))
                    drawn += int(near.sum())
            self.assertGreater(drawn, 0, direction + ": the map camera still draws the rock round the way")
        self.assertEqual(packing.BATCHES[packing.LINING_PARTS["down"]] in packing.INSIDE_ONLY, False)
        self.assertIn(packing.BATCHES[packing.LINING_PARTS["up"]], packing.INSIDE_ONLY)

    def test_an_opening_is_round_and_lined_so_no_void_shows(self):
        """FIX.779/780: an opening's corners are rounded and its edge wanders; a lining of rock faces in round it and a lid at its far end
        faces back toward the room, for a way down and a way up."""
        box = (10.0, 20.0, 12.0, 23.0)
        self.assertGreater(float(ways.opening_field(np.array([10.0]), np.array([20.0]), box)[0]), 0.0, "a corner of the box lies outside")
        self.assertLess(float(ways.opening_field(np.array([11.0]), np.array([21.5]), box)[0]), 0.0, "its middle inside")
        edge = np.linspace(10.6, 11.4, 9)
        self.assertGreater(np.ptp(ways.opening_field(edge, np.full(9, 20.0), box)), 0.05, "the edge is no ruler line")
        for direction in ("down", "up"):
            p = cave(direction, "ladder")
            parts = step.storey_parts(StoreyField(p, 0), p, 0)
            self.assertIn("lid", parts, direction)
            v, n, _tri = parts["lid"]
            self.assertGreater(float(n[:, 1].mean()) * (1 if direction == "down" else -1), 0.9, direction + ": the lid faces the room")
            box = (ways.shaft_boxes if direction == "down" else ways.up_boxes)(p, 0)[0][1]
            mx, my = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
            lv, lt = ways.lining(cut_edges(p, direction)[0], box, direction)["walls"]
            ln = mesh.normals(lv, lt)
            toward = np.stack([mx - lv[:, 0], np.zeros(len(lv)), -my - lv[:, 2]], axis=1)
            self.assertTrue(((ln * toward).sum(axis=1) > 0).all(), direction + ": the lining faces in")

    def test_a_way_up_to_open_land_shows_the_sky(self):
        """A way up out of the rock onto land under the open sky has nothing drawn over its opening: the lining ends open. The hollow is closed
        but for that end (mesh.loose_edges()), and a way up into rock or a way down keeps its lid."""
        for kind in ("ladder", "climb", "stairs"):
            p = cave("up", kind)
            p.way_spots[("1", "up")]["far"] = "2"
            dark = packing.one_block(step.storey_parts(StoreyField(p, 0), p, 0))
            p.open_land = frozenset({"2"})
            f = StoreyField(p, 0)
            parts = step.storey_parts(f, p, 0)
            self.assertNotIn("lid", parts, kind)
            self.assertEqual(broken(f, p), WHOLE, kind)
            e, n = p.rooms["1"].way_frame.in_plan(p.way_spots[("1", "up")]["at"])
            open_ = packing.one_block(parts)
            self.assertEqual(batches_over(open_, e, -n), [], kind)
            self.assertEqual(batches_over(dark, e, -n), [packing.BATCHES["lid"]], kind + ": into the rock the lid stays")
            self.assertEqual(sum(len(t) for tiles in packing.tiles_of(parts).values() for _v, _n, t in tiles.values()),
                             sum(len(t) for _v, _n, t in open_.values()), kind)
        p = cave("down", "ladder")
        p.way_spots[("1", "down")]["far"] = "2"
        p.open_land = frozenset({"2"})
        self.assertIn("lid", step.storey_parts(StoreyField(p, 0), p, 0))

    def test_the_open_land_a_place_knows_is_its_vertical_ways_far_rooms_under_the_sky(self):
        """By the sky the game asks (look_sky), not the terrain's: a far room in the rock or under water, one no fact knows and a level way's are none."""
        looks = {"1": "underground", "2": "open", "3": "underground", "4": "open", "5": "open", "6": "open", "7": "underground", "8": "open"}
        names = {k: {"terrain": t} for k, t in {"1": "CAVERN", "2": "FIELD", "3": "CAVERN", "4": "UNDERWATER", "5": "FIELD", "6": "HILLS", "7": "FIELD",
                                                 "8": "INDOORS", "9": "FIELD"}.items()}
        edges = [{"a": "1", "b": k, "passage": "vertical"} for k in ("2", "3", "4", "7", "8", "9", "77")]
        edges += [{"a": "1", "b": "5", "passage": "level"}, {"a": "1", "b": None, "far": "6", "passage": "vertical"}]
        self.assertEqual(R.open_land(edges, names, looks), ["2", "6", "8"])

    def test_the_skies_and_the_bridges_come_from_the_baked_rooms_file_or_the_store(self):
        import gzip
        import json
        import tempfile

        from bake.shared.store import Store
        with tempfile.TemporaryDirectory() as folder:
            edges, pieces = os.path.join(folder, "edges.json.gz"), os.path.join(folder, "pieces.sqlite")
            self.assertEqual(R.look_skies(edges), {})
            self.assertEqual(R.look_skies(edges, (None,)), {})
            self.assertEqual(R.bridges(edges), set())
            with tempfile.TemporaryDirectory(dir=folder) as world:
                with gzip.open(os.path.join(world, "rooms.json.gz"), "wt") as handle:
                    json.dump({"rooms": {"6": {"look_sky": "roofed", "bridge": False, "undrawn": False},
                                         "7": {"look_sky": "roofed", "bridge": True, "undrawn": False}, "8": {"look_sky": "open", "bridge": True, "undrawn": True}}}, handle)
                self.assertEqual(R.look_skies(os.path.join(world, "edges.json.gz")), {"6": "roofed", "7": "roofed"})
                self.assertEqual(R.bridges(os.path.join(world, "edges.json.gz")), {"7"})
            store = Store(pieces)
            with store.tx() as tx:
                tx.put("room_fact", "mume:7", {"id": 7, "look_sky": "open", "bridge": False, "undrawn": False}, "test")
                tx.put("room_fact", "mume:8", {"id": 8, "look_sky": "open", "bridge": True, "undrawn": True}, "test")
                tx.put("room_fact", "mume:9", {"id": 9, "look_sky": "roofed", "bridge": True, "undrawn": False}, "test")
            store.close()
            self.assertEqual(R.look_skies(edges, (pieces,)), {"7": "open", "9": "roofed"})
            self.assertEqual(R.bridges(edges, (pieces,)), {"9"})

    def test_an_opening_that_runs_into_a_void_is_lined_to_its_edge(self):
        """A way down that stays at a room's side where a void's column opens (dunland 60838): its cut edge is no loop but a chain from the
        void's edge back to it; the lining stands on that chain and the hollow is open only on the void's edge (mesh.loose_edges())."""
        for x in (7.4, 7.8, 8.3):
            p = cave("down", "hole", at=(x, 0.0))
            p.rooms["3"] = R.Room("3", "Shaft", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "built", False)
            p.stubs.append(("1", R.STEP["east"], "open", "3"))
            p.voids = [p.rooms["3"]]
            p.way_spots[("1", "down")]["stays"] = True
            ways.seat({0: StoreyField(p, 0)}, p)
            f = StoreyField(p, 0)
            whole = mesh.open_voids(mesh.build(f), f)
            box = ways.shaft_boxes(p, 0)[0][1]
            chains = ways.rim_loops(whole, ways.cut_shafts(whole, [box]), ways.RIMMED["down"], [box])[0]
            self.assertTrue(any(not closed for _points, closed in chains), "at %s the opening reaches the void" % x)
            holes, _folds, *seen = broken(StoreyField(p, 0), p)
            self.assertEqual([holes, *seen], [0, [], []], "at %s" % x)

    def lined_across(self, storeys, voids=()):
        """How many triangles of the lining of a way down close its shaft from end to end on the side where its cut stops, the room's open east
        side; one cell east of the room lie the rooms `storeys` (key: storey), `voids` among them."""
        p = cave("down", "hole", at=(7.8, 0.0))
        for key, storey in storeys.items():
            p.rooms[key] = R.Room(key, "Hall", "INDOORS", 10.5, 9.5, 1.0, 1.0, storey, 0.0, "", "built", False)
        p.voids = [p.rooms[key] for key in voids]
        p.stubs.append(("1", R.STEP["east"], "open", "3"))
        p.way_spots[("1", "down")]["stays"] = True
        ways.seat({0: StoreyField(p, 0)}, p)
        f = StoreyField(p, 0)
        parts = ways.opened(mesh.open_voids(mesh.build(f), f), p, 0)
        v, _n, tri = parts["walls"]
        corners = v[tri]
        return int(((corners[:, :, 1].min(axis=1) < -0.5) & (np.ptp(corners[:, :, 2], axis=1) > 1.0)).sum())

    def test_only_a_void_that_opens_this_storey_leaves_a_shaft_unlined_on_its_side(self):
        built = self.lined_across({"3": 0})
        self.assertGreater(built, 0)
        self.assertEqual(self.lined_across({"3": 0, "fall": 2, "hall": 1}, ("fall",)), built, "a room between catches the fall")
        self.assertEqual(self.lined_across({"3": 0, "fall": 1}, ("fall",)), built, "the room beside the shaft catches it")
        self.assertEqual(self.lined_across({"3": 0, "pit": -1}, ("pit",)), built, "a pit under this storey")
        self.assertEqual(self.lined_across({"fall": 1}, ("fall",)), 0, "the fall comes through")
        self.assertEqual(self.lined_across({"3": 0}, ("3",)), 0, "the void is on this storey")

    def test_a_way_ups_rim_runs_round_whole_beside_a_wall(self):
        for kind in ("ladder", "climb"):
            for at in ((0.0, 5.0), (0.0, 6.0), (0.0, 6.8), (0.0, 7.4), (5.0, 5.0), (5.6, 5.6), (6.8, 0.0)):
                p = cave("up", kind, at=at)
                whole, box = mesh.build(StoreyField(p, 0)), ways.up_boxes(p, 0)[0][1]
                cut = ways.cut_shafts(whole, [box], ways.CEILING_PARTS)
                loops = ways.rim_loops(whole, cut, ways.RIMMED["up"], [box])[0]
                self.assertEqual([closed for _loop, closed in loops], [True], (kind, at))

    def test_a_point_two_parts_share_moves_as_one(self):
        """The cut draws an opening's edge onto its outline: a point the floor shares with another part moves in both, so the cut never
        opens a seam between them (the troll caves' way up: the ceiling's copy drawn, the dark sheet's left)."""
        v = np.array([[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [1.0, 0.0, -1.0], [2.0, 0.0, 0.0], [2.0, 0.0, -1.0]])
        a = (v, np.zeros_like(v), np.array([[0, 1, 2], [1, 3, 2], [1, 4, 3], [4, 5, 3]]))
        b = (v.copy(), np.zeros_like(v), np.array([[1, 4, 3], [4, 5, 3]]))
        box = (-0.6, 0.2, 0.6, 1.4)
        cut = ways.cut_shafts({"floor": a, "walls": b}, [box])
        moved = np.abs(cut["floor"][0] - v).max(axis=1) > 1e-9
        self.assertTrue(moved.any(), "the cut drew a corner")
        self.assertTrue(np.allclose(cut["floor"][0][[1, 3, 4, 5]], cut["walls"][0][[1, 3, 4, 5]]), "every shared point stands where both parts say")

    def test_an_openings_edge_is_its_own_round_line_never_the_grids(self):
        for direction in ("down", "up"):
            for at in ((0.0, 3.5), (0.0, 0.0), (2.0, -1.0), (-2.5, 2.0)):
                p = cave(direction, "ladder", at=at)
                box = (ways.shaft_boxes if direction == "down" else ways.up_boxes)(p, 0)[0][1]
                parts = step.storey_parts(StoreyField(p, 0), p, 0)
                for name in (ways.CUT_PARTS if direction == "down" else ways.CEILING_PARTS):
                    if name not in parts or name == "lid":
                        continue
                    v, _n, tri = parts[name]
                    _at, first, same = np.unique(np.rint(v * pack.QUANTUM), axis=0, return_index=True, return_inverse=True)
                    v, tri = v[first], same.reshape(-1)[tri]
                    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
                    u, count = np.unique(e, axis=0, return_counts=True)
                    b = u[count == 1]
                    px, py = v[:, 0], -v[:, 2]
                    field = ways.opening_field(px, py, box)
                    rim = b[field[b].min(axis=1) < 0.8]
                    what = "%s at %s, the %s" % (direction, at, name)
                    if len(rim):
                        self.assertLess(float(np.abs(field[rim]).max()), 0.05, what + ": an edge round the opening lies off its outline")
                        grid = (np.abs(px[rim[:, 0]] - px[rim[:, 1]]) < 1e-6) | (np.abs(py[rim[:, 0]] - py[rim[:, 1]]) < 1e-6)
                        self.assertFalse(grid.any(), what + ": an edge round the opening runs along the grid")
                ring = cut_edges(p, direction)[0]
                self.assertLess(float(np.abs(ways.opening_field(ring[:, 0], -ring[:, 2], box)).max()), 0.05, direction + ": the cut edge lies on the outline")

    def test_the_rims_stones_stand_outside_the_opening_and_off_the_ways_mouth(self):
        from bake.ways import way_records
        from bake.cave_shell import formations
        for at in ((0.0, 3.5), (0.0, 0.0), (2.0, -1.0)):
            p = cave("down", "hole", at=at)
            r = p.rooms["1"]
            anchor = p.way_spots[("1", "down")]
            box = ways.hole_box(anchor, r)
            stones = formations.rim_stones(StoreyField(p, 0), r)
            self.assertTrue(stones, "a hole has stones on its rim")
            cx, cy = r.centre
            p.floor_models = [(r.id, (cx - 9, cy - 9, cx + 9, cy + 9))]
            self.assertEqual(formations.rim_stones(StoreyField(p, 0), r), [])
            mx, my = middle(box)
            ax, ay = way_records.arrow_spot(anchor, r.way_frame)
            mouth = np.arctan2(ay - my, ax - mx)
            for one in stones:
                x, y = r.centre[0] + one["x"], r.centre[1] - one["z"]
                self.assertGreater(float(ways.opening_field(np.array([x]), np.array([y]), box)[0]), 0.0, "a stone stands in the opening")
                off = abs((np.arctan2(y - my, x - mx) - mouth + np.pi) % (2 * np.pi) - np.pi)
                self.assertGreaterEqual(off, formations.MOUTH_SECTOR, "a stone lies where one steps off the way")
        hidden = cave("down", "hole", hidden=True)
        self.assertEqual(formations.rim_stones(StoreyField(hidden, 0), hidden.rooms["1"]), [], "a hidden way shows no stones")

    def test_a_hidden_way_up_leaves_the_ceiling_whole(self):
        p = cave("up", "ladder", hidden=True)
        e, n = p.rooms["1"].way_frame.in_plan(p.way_spots[("1", "up")]["at"])
        self.assertIsNotNone(ceiling_over(step.storey_parts(StoreyField(p, 0), p, 0), e, -n))

    def test_a_way_down_is_cut_as_before_and_leaves_the_ceiling_whole(self):
        p = cave()
        e, n = middle(ways.hole_box(p.way_spots[("1", "down")], p.rooms["1"]))
        parts = step.storey_parts(StoreyField(p, 0), p, 0)
        self.assertIsNone(ground_over(parts, e, -n))
        self.assertIsNotNone(ceiling_over(parts, e, -n))

    def test_a_way_up_stood_in_off_the_wall_is_written_where_it_was_cut(self):
        p = cave("up", "stairs")
        step.storey_parts(StoreyField(p, 0), p, 0)
        a = p.way_spots[("1", "up")]
        self.assertTrue(a["seated"])
        self.assertEqual(ways.seated(p)[("1", "up")]["at"], a["at"])
        again = tuple(a["at"])
        step.storey_parts(StoreyField(p, 0), p, 0)
        self.assertEqual(tuple(a["at"]), again)       # seated once

    def test_the_shell_places_no_way_and_writes_back_what_it_cut_and_seated(self):
        """FIX.795, FIX.931, MAPEDIT.1400: the shell cuts every way up or down of its rooms that shows, whatever rule placed it, leaves a way
        over the ground and an arrow alone; set_shell() writes the seated spot and `shell_cut` back."""
        from bake.ways import way_records
        doc = {"schema": 1, "ends": {"1": {"up": record("up", "stairs", placed_by="hand"), "down": record("down", "hole")},
                                     "3": {"up": record("up", "ladder", ground=True), "down": record("down", "hole", placed_by="default")},
                                     "4": {"down": record("down", "hole", placed_by="linked")}}}
        spots = way_records.shell_spots(doc, ["1", "3", "4"], set())
        self.assertEqual(set(spots), {("1", "up"), ("1", "down"), ("3", "down"), ("4", "down")})
        self.assertFalse(spots[("3", "down")]["linked"])
        self.assertTrue(spots[("4", "down")]["linked"])
        self.assertEqual([k for k, _box in ways.shaft_boxes(cave_of(spots), 0)], ["1", "3", "4"])
        spots[("1", "up")]["at"] = (1.0, 2.0)
        way_records.set_shell(doc, spots)
        self.assertEqual(doc["ends"]["1"]["up"]["at"], [1.0, 2.0])
        self.assertTrue(all(doc["ends"][k][d].get("shell_cut") for k, d in spots), "every way that shows is the shell's cut")
        self.assertTrue(all(doc["ends"][k][d].get("seated_by") == "shell" for k, d in spots), "every end the shell seats says so")
        spots[("1", "down")]["hidden"] = True
        way_records.set_shell(doc, spots)
        self.assertTrue(doc["ends"]["1"]["down"]["shell_cut"], "a hidden way's opening is its patch's: the game cuts, lines and lids none of its own")

    def test_a_front_stair_is_cut_where_it_stands_and_the_hollow_opens_round_it(self):
        """A front stair (FrontStairs, `keep_spot`) never moves: the shell cuts it where it stands, its seat() leaves its spot, and the
        hollow opens round its footprint even off the wall's line, where seat() would have stood another way in."""
        p = cave("up", "stairs", at=(7.0, 6.5), placed_by="default")
        from bake.ways import way_records
        doc = {"schema": 1, "ends": {"1": {"up": record("up", "stairs", at=(7.0, 6.5), placed_by="default", keep_spot=True)}}}
        p.way_spots = way_records.shell_spots(doc, ["1"], set())
        a = p.way_spots[("1", "up")]
        self.assertTrue(a["stays"])
        f = StoreyField(p, 0)
        step.storey_parts(f, p, 0)
        self.assertEqual(tuple(a["at"]), (7.0, 6.5))
        x0, y0, x1, y1 = ways.piece_box("up", a, p.rooms["1"])
        corners = np.array([x0, x1, x1, x0]), np.array([y0, y0, y1, y1])
        self.assertTrue(np.all(f(*corners) < -ways.SEAT_CLEAR * 0.5))

    def kept_cave(self, direction, **flags):
        """A shell room whose one way `direction` has a kept spot hard in its corner, its arrow past the room's side, as its record gives it."""
        from bake.ways import way_records
        end = record(direction, "stairs", at=(6.5, 6.0), placed_by="default", keep_spot=True, far="2",
                     support={"at": [6.5, 8.0], "normal": [0.0, -1.0], "kind": "wall"}, **flags)
        doc = {"schema": 1, "ends": {"1": {direction: end}}}
        p = cave(direction, "stairs")
        p.way_spots = way_records.shell_spots(doc, ["1"], set())
        return p, doc

    def test_a_kept_spot_stays_the_rules_its_opening_is_cut_there_and_its_arrow_alone_is_the_shells(self):
        """The merged rule of shell_spots(): the record's `keep_spot` (a front stair, a way into a hand's space) makes the anchor `stays`: it pins
        the spot and its support, the opening is cut where the way stands, and the shell seats the arrow alone and says so."""
        import copy
        from bake.ways import way_records
        for direction in ("up", "down"):
            p, doc = self.kept_cave(direction)
            before = copy.deepcopy(doc["ends"]["1"][direction])
            a = p.way_spots[("1", direction)]
            self.assertEqual((a["stays"], a["linked"]), (True, False))
            self.assertNotIn("seated", a, "shell_spots() never says a way is seated: seat() has not passed it")
            r = p.rooms["1"]
            mx, my = way_records.arrow_spot(a, r.way_frame)
            self.assertLess(ways.in_own(r, mx, my), 0.0, "the arrow starts past its room's side")
            f = StoreyField(p, 0)
            parts = step.storey_parts(f, p, 0)
            e, n = middle(ways.hole_box(a, r))
            self.assertIsNone((ceiling_over if direction == "up" else ground_over)(parts, e, -n), "the opening is cut where the way stands")
            mx, my = way_records.arrow_spot(a, r.way_frame)
            self.assertGreaterEqual(ways.in_own(r, mx, my), 0.0, direction)
            self.assertGreaterEqual(float(-f(np.array([mx]), np.array([my]))[0]), ways.ARROW_HALF, direction)
            way_records.set_shell(doc, ways.seated(p))
            after = doc["ends"]["1"][direction]
            self.assertNotEqual(after["arrow_off"], before["arrow_off"], direction)
            self.assertEqual({k: v for k, v in after.items() if k not in ("arrow_off", "shell_cut", "seated_by", "floor_rise")},
                             {k: v for k, v in before.items() if k != "arrow_off"}, "its spot, its support and all else are the record's own")
            self.assertEqual((after["shell_cut"], after["seated_by"]), (True, "shell"))

    def test_the_shell_never_writes_a_kept_spot(self):
        """set_shell() takes a kept end's arrow and cut from the shell and leaves its spot and support alone, whatever the anchor holds;
        a kept way down follows no way up (follows_up()), so a moved way up under it does not carry it."""
        from bake.ways import way_records
        up = record("up", "stairs", at=(0.0, 3.5))
        down = record("down", "hole", at=(1.0, 1.0), placed_by="linked", keep_spot=True, far="1", support={"at": [1.0, 8.0], "normal": [0.0, -1.0]})
        follower = record("down", "hole", at=(0.0, 3.5), placed_by="linked", far="1")
        doc = {"schema": 1, "ends": {"1": {"up": up}, "3": {"down": down}, "4": {"down": follower}}}
        spots = way_records.shell_spots(doc, ["1", "3", "4"], set())
        self.assertEqual((spots[("3", "down")]["linked"], spots[("4", "down")]["linked"]), (False, True))
        spots[("1", "up")]["at"] = (2.0, 2.5)
        spots[("3", "down")]["at"] = (5.0, 5.0)
        spots[("3", "down")]["support"] = {"at": [5.0, 8.0], "normal": [0.0, -1.0]}
        del spots[("4", "down")]
        way_records.set_shell(doc, spots)
        self.assertEqual(doc["ends"]["1"]["up"]["at"], [2.0, 2.5])
        self.assertEqual(doc["ends"]["4"]["down"]["at"], [2.0, 2.5], "a linked way down follows its way up")
        self.assertEqual(doc["ends"]["3"]["down"]["at"], [1.0, 1.0])
        self.assertEqual(doc["ends"]["3"]["down"]["support"], {"at": [1.0, 8.0], "normal": [0.0, -1.0]})

    def test_a_linked_way_down_follows_the_way_up_seated_under_it(self):
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "stairs"), ("2", "up", "1", "stairs")]
        doc = {"schema": 1, "ends": {"1": {"down": record("down", "stairs", at=(6.9, 3.5), shell_linked=True)},
                                     "2": {"up": record("up", "stairs", at=(6.9, 3.5))}}}
        R.spot_ways(p, doc, set())
        ways.seat({-1: StoreyField(p, -1), 0: StoreyField(p, 0)}, p)
        self.assertEqual(p.way_spots[("1", "down")]["at"], p.way_spots[("2", "up")]["at"])

    def test_a_linked_way_down_over_a_way_up_the_shell_does_not_draw_stays_over_it(self):
        """FIX.968 item 6: a shell room's way down linked to the way up of a room under it that is no shell room's (the shell seats only
        its own rooms' ways) keeps its spot over that way up; the shell seats its arrow alone, and the records say one point."""
        from bake.ways import way_records
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Tunnel", "TUNNEL", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "built", False)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "climb"), ("2", "up", "1", "climb")]
        down = record("down", "climb", at=(7.05, 5.65), placed_by="linked", far="2")
        down["arrow_off"] = [0.0, 2.4]
        doc = {"schema": 1, "ends": {"1": {"down": down}, "2": {"up": record("up", "climb", at=(7.05, 5.65), far="1")}}}
        R.spot_ways(p, doc, set())
        self.assertNotIn(("2", "up"), p.way_spots)
        a = p.way_spots[("1", "down")]
        self.assertEqual((a["linked"], a["stays"]), (True, True))
        ways.seat({0: StoreyField(p, 0)}, p)
        self.assertEqual(tuple(a["at"]), (7.05, 5.65))
        way_records.set_shell(doc, ways.seated(p))
        self.assertEqual(doc["ends"]["1"]["down"]["at"][:2], doc["ends"]["2"]["up"]["at"][:2])
        self.assertTrue(doc["ends"]["1"]["down"]["shell_cut"])
        self.assertEqual(doc["ends"]["1"]["down"]["seated_by"], "shell")


class SeatKeepsInRoom(unittest.TestCase):
    """FIX.942: a way stands inside its own room. The seat follows the hollow where it deepens, and the lean its support's normal; neither
    carries the way past its room's line (98609's climb was seated 8.45 north of its middle, half a cell is 8.0)."""

    def test_a_hollow_deepening_past_the_room_does_not_draw_the_way_out(self):
        for dims in ((1.0, 1.0), (2.0, 1.0)):
            p = cave("up", "climb", dims=dims, at=(0.0, 7.0))
            r = p.rooms["1"]
            edge = r.way_frame.in_plan((0.0, 8.0))[1]

            def f(x, y, edge=edge):
                return (edge + 6.0) - y

            ways.seat({0: f}, p)
            at = p.way_spots[("1", "up")]["at"]
            margin = min(SIZE["climb"]) / 2.0
            self.assertLessEqual(abs(at[1]) * dims[1], 8.0 * dims[1] - margin + 1e-6, (dims, at))

    def test_a_way_in_the_hollow_is_seated_as_before(self):
        p = cave("up", "climb", at=(0.0, 0.0))
        ways.seat({0: lambda x, y: x * 0.0 - 5.0}, p)
        self.assertEqual(tuple(p.way_spots[("1", "up")]["at"]), (0.0, 0.0))


class WallEast:
    """A storey's field whose rock stands east of plan x = `wall`, with a framed side's neck band (StoreyField.neck_rock()) 0.8 either
    side of plan x = `neck` where one is given."""

    def __init__(self, wall, neck=None):
        self.wall, self.neck = wall, neck
        self.necks = [] if neck is None else [neck]

    def __call__(self, x, y):
        return np.asarray(x, float) - self.wall

    def neck_rock(self, x, y):
        return 0.8 - np.abs(np.asarray(x, float) - self.neck)


class LeanKeepsTheSeat(unittest.TestCase):
    """bake1218b: lean_back() leant a seated column (a way up under a linked way down) toward its rock until the way down's opening stood
    in a framed side's neck; the neck's rock stood in the hole, its lining was left open and the hollow did not close. The lean keeps
    every end as clear of the necks, as far in its room and as deep in the hollow as the seat found it."""

    def column(self, neck):
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "climb"), ("2", "up", "1", "climb")]
        up = record("up", "climb", at=(1.0, 0.0), support={"kind": "face", "at": [6.0, 0.0], "normal": [-1.0, 0.0]})
        doc = {"schema": 1, "ends": {"1": {"down": record("down", "climb", at=(1.0, 0.0), shell_linked=True)}, "2": {"up": up}}}
        R.spot_ways(p, doc, set())
        cx = lower.centre[0]
        fields = {-1: WallEast(cx + 4.5), 0: WallEast(cx + 50.0, None if neck is None else cx + neck)}
        ways.seat(fields, p)
        return p, fields

    def test_a_column_leans_to_its_rock_where_nothing_stands_in_the_way(self):
        p, _fields = self.column(None)
        up = p.way_spots[("2", "up")]
        self.assertTrue(up["support"]["seated"])
        self.assertGreater(up["at"][0], 1.0)

    def test_a_climb_whose_rock_is_out_of_reach_stands_free_at_both_ends(self):
        """nb2-1226, 18 ways: a narrow tunnel over a wide hall keeps the column off the hall's wall; the record named that wall all the same."""
        from bake.verification import way_rules
        from bake.ways import shell_pieces
        lower = R.Room("2", "Hall", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        upper = R.Room("1", "Tunnel", "TUNNEL", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        for wall, free in ((7.0, True), (3.0, False)):
            with self.subTest(wall=wall):
                p = R.Place("test", {"1": upper, "2": lower})
                p.vertical += [("1", "down", "2", "climb"), ("2", "up", "1", "climb")]
                face = {"kind": "face", "at": [6.0, 0.0], "normal": [-1.0, 0.0]}
                doc = {"schema": 1, "ends": {"1": {"down": record("down", "climb", at=(1.0, 0.0), shell_linked=True, far="2", support=dict(face, column=True))},
                                             "2": {"up": record("up", "climb", at=(1.0, 0.0), far="1", branch="shell", support=face)}}}
                R.spot_ways(p, doc, set())
                cx = lower.centre[0]
                ways.seat({-1: WallEast(cx + wall), 0: lambda x, y, cx=cx: np.abs(np.asarray(x, float) - cx) - 4.5}, p)
                shell_pieces.lay_seats(doc, ways.seated(p))
                up, down = doc["ends"]["2"]["up"], doc["ends"]["1"]["down"]
                if free:
                    self.assertEqual((up["support"], up["branch"]), ({"kind": "none"}, "free"))
                    self.assertEqual(down["support"], {"kind": "none", "column": True})
                else:
                    self.assertEqual((up["support"]["kind"], up["support"]["seated"], up["branch"]), ("face", True, "shell"))
                self.assertEqual(up["at"][:2], down["at"][:2])
                self.assertEqual(way_rules.lean_faults(doc["ends"]), [])

    def test_a_long_way_is_seated_with_its_whole_footprint_in_its_room(self):
        """nb2-1226, 115782: stairs lying along x were held in by their narrow side alone and ran past their room's line."""
        p = cave("up", "stairs", at=(3.0, 0.0))
        anchor = p.way_spots[("1", "up")]
        anchor["footprint_off"] = [-2.5, -0.9, 2.5, 0.9]
        cx = p.rooms["1"].centre[0]
        ways.seat({0: lambda x, y: (cx + 5.0) - np.asarray(x, float)}, p)
        x0, _y0, x1, _y1 = ways.piece_box("up", anchor, p.rooms["1"])
        self.assertLessEqual(max(x1 - cx, cx - x0), 8.0 + 1e-6)

    def test_a_column_never_leans_its_way_down_into_a_neck(self):
        p, fields = self.column(3.0)
        down = p.way_spots[("1", "down")]
        self.assertEqual(down["at"], p.way_spots[("2", "up")]["at"])
        self.assertGreaterEqual(ways.off_necks(fields[0], p.rooms["1"], down), 0.0, down["at"])


class WaysSeatedOnOpenFloor(unittest.TestCase):
    """FIX.954 B: every way, up or down, hidden or not, placed by any rule, is seated so that its spot and its mouth (where its arrow lies)
    stand on the hollow's open floor inside its own room; the rock never answers to a way."""

    def depth(self, p, x, y):
        return float(-StoreyField(p, 0)(np.array([x]), np.array([y]))[0])

    def test_a_way_whose_mouth_starts_against_the_side_is_seated_with_it_on_open_floor(self):
        from bake.ways import way_records
        for direction, kind, placed_by, hidden in (("up", "climb", "shell", False), ("down", "hole", "shell", False),
                                                   ("down", "hole", "linked", False), ("up", "hole", "default", True)):
            for at, off in (((0.0, 7.0), (0.0, 0.65)), ((6.5, 6.5), (1.2, 1.2)), ((-6.0, -6.5), (-1.0, -1.0))):
                p = cave(direction, kind, hidden=hidden, at=at, placed_by=placed_by)
                anchor = p.way_spots[("1", direction)]
                anchor["arrow_off"] = list(off)
                ways.seat({0: StoreyField(p, 0)}, p)
                r = p.rooms["1"]
                what = (direction, kind, placed_by, hidden, at)
                x, y = r.way_frame.in_plan(anchor["at"])
                mx, my = way_records.arrow_spot(anchor, r.way_frame)
                self.assertGreaterEqual(self.depth(p, mx, my), ways.mouth_clear() - 0.05, what)
                self.assertGreaterEqual(self.depth(p, x, y), ways.SEAT_CLEAR - 0.05, what)
                (cx, cy), (hx, hy) = r.centre, r.half
                self.assertTrue(abs(mx - cx) <= hx and abs(my - cy) <= hy, what)

    def test_a_linked_pair_in_rooms_apart_is_seated_with_both_mouths_on_open_floor(self):
        from bake.ways import way_records
        lower = R.Room("2", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        upper = R.Room("1", "Cavern", "CAVERN", 9.25, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "stairs"), ("2", "up", "1", "stairs")]
        down = record("down", "stairs", at=(-5.5, 3.5), shell_linked=True)
        down["arrow_off"] = [0.0, -2.4]
        doc = {"schema": 1, "ends": {"1": {"down": down}, "2": {"up": record("up", "stairs", at=(-5.5, 3.5))}}}
        R.spot_ways(p, doc, set())
        fields = {-1: StoreyField(p, -1), 0: StoreyField(p, 0)}
        ways.seat(fields, p)
        above, below = (p.rooms[k].way_frame.in_plan(p.way_spots[(k, d)]["at"]) for k, d in (("1", "down"), ("2", "up")))
        self.assertLess(math.dist(above, below), 0.02)
        for k, d, storey in (("2", "up", -1), ("1", "down", 0)):
            a, r = p.way_spots[(k, d)], p.rooms[k]
            mx, my = way_records.arrow_spot(a, r.way_frame)
            self.assertGreaterEqual(float(-fields[storey](np.array([mx]), np.array([my]))[0]), ways.mouth_clear() - 0.05, (k, d))

    def test_a_way_down_in_a_wider_room_stands_over_its_ladder_and_leans_on_the_same_rock(self):
        """The mine's ladder 118325 > 118326: a room two cells wide and deep over one of a cell, the spot written back into the records."""
        from bake.ways import shell_pieces
        lower = R.Room("2", "Tunnel", "TUNNEL", 10.0, 9.0, 1.0, 1.0, -1, 0.0, "", "natural", True)
        upper = R.Room("1", "Workings", "CAVERN", 9.0, 9.0, 2.0, 2.0, 0, 0.0, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "ladder"), ("2", "up", "1", "ladder")]
        up = record("up", "ladder", at=(0.0, 4.45))
        up["arrow_off"] = [0.0, -0.65]
        up["support"] = {"kind": "face", "side": "north", "at": [0.0, 5.1], "normal": [0.0, -1.0]}
        down = record("down", "ladder", at=(4.0, -1.78), shell_linked=True)
        down["far"], down["support"] = "2", dict(up["support"], at=[4.0, -1.46], column=True)
        down["arrow_off"] = [0.0, -0.65]
        doc = {"schema": 1, "ends": {"1": {"down": down}, "2": {"up": up}}}
        R.spot_ways(p, doc, set())
        rock = lower.centre[1] + 5.0
        ways.seat({storey: lambda x, y: np.asarray(y, float) - rock for storey in (-1, 0)}, p)
        shell_pieces.lay_seats(doc, ways.seated(p))
        self.assertTrue(doc["ends"]["2"]["up"]["support"]["seated"])
        for of in (lambda end: end["at"], lambda end: end["support"]["at"]):
            above, below = upper.way_frame.in_plan(of(doc["ends"]["1"]["down"])), lower.way_frame.in_plan(of(doc["ends"]["2"]["up"]))
            self.assertLess(math.dist(above, below), 0.03)
        self.assertEqual(doc["ends"]["1"]["down"]["support"]["normal"], doc["ends"]["2"]["up"]["support"]["normal"])

    def test_a_kept_way_keeps_its_spot_and_its_arrow_is_set_on_open_floor(self):
        """A way whose spot is kept: the hollow opens round where it stands, past its room's side too, and its arrow, whether it starts
        past that side or in the rock, is set inside its own room on open floor; the spot stays."""
        from bake.ways import way_records
        for direction, kind in (("up", "hole"), ("down", "hole")):
            for off in ([0.0, 1.6], [0.0, 3.5]):
                p = cave(direction, kind, at=(0.0, 7.0), placed_by="default")
                anchor = p.way_spots[("1", direction)]
                anchor["arrow_off"] = list(off)
                anchor["stays"] = True
                r = p.rooms["1"]
                mx, my = way_records.arrow_spot(anchor, r.way_frame)
                self.assertLess(min(self.depth(p, mx, my), ways.in_own(r, mx, my)), 0.0, "the arrow starts in rock or past its room's side")
                at = tuple(anchor["at"])
                ways.seat({0: StoreyField(p, 0)}, p)
                self.assertEqual(tuple(anchor["at"]), at, direction)
                mx, my = way_records.arrow_spot(anchor, r.way_frame)
                self.assertGreaterEqual(self.depth(p, mx, my), ways.ARROW_HALF, direction)
                self.assertGreaterEqual(ways.in_own(r, mx, my), 0.0, direction)
                self.assertEqual(ways.seated(p)[("1", direction)]["arrow_off"], anchor["arrow_off"])

    def test_no_wall_nor_rim_stands_over_an_arrow(self):
        from bake.ways import way_records
        from bake.cave_shell import mesh
        p = cave("up", "hole", at=(0.0, 7.0), hidden=True)
        anchor = p.way_spots[("1", "up")]
        anchor["seated"] = True
        f = StoreyField(p, 0)
        for y in np.arange(1.0, -6.0, -0.1):
            anchor["arrow_off"] = [0.0, round(float(y), 2)]
            mx, my = way_records.arrow_spot(anchor, p.rooms["1"].way_frame)
            if 0.5 < self.depth(p, mx, my) < 1.2:
                break
        self.assertTrue(0.5 < self.depth(p, mx, my) < 1.2, "an arrow on the floor beside the wall, under its lean")
        parts = mesh.build(f)
        floor = p.rooms["1"].floor
        for name in ("walls", "walls_high", "rim"):
            v = parts[name][0]
            low = v[:, 1] < floor + 6.0
            d = np.hypot(v[low, 0] - mx, -v[low, 2] - my)
            self.assertGreaterEqual(float(d.min()), ways.ARROW_HALF - 0.01, name)

    def test_the_rock_does_not_answer_to_a_way(self):
        p = cave("down", "hole", at=(0.0, 7.0))
        xs, ys = np.meshgrid(np.linspace(150.0, 170.0, 21), np.linspace(150.0, 170.0, 21))
        with_way = StoreyField(p, 0)(xs, ys)
        p.way_spots = {}
        self.assertTrue(np.array_equal(with_way, StoreyField(p, 0)(xs, ys)))


class RoomFrame(unittest.TestCase):
    """FIX.905: a record's `at` is in its room's own frame, which the game draws stretched over the room's rectangle (RectIndex.size_basis()),
    the way's shape turned back about its spot to the room's scale (LocalSpaceRoot.unstretch_by()). The shell reads and writes it through
    bake/ways/way_records.py RoomFrame only (104839, two cells wide: its opening was cut 4.1 off the rope the game drew)."""

    def test_a_spot_is_stretched_with_the_room_both_ways_and_back(self):
        from bake.ways.way_records import RoomFrame
        for dims, at, plan in (((2.0, 1.0), (4.1, -3.0), (108.2, 47.0)), ((1.0, 2.0), (4.1, -3.0), (104.1, 44.0))):
            frame = RoomFrame((100.0, 50.0), dims)
            self.assertEqual(tuple(round(v, 6) for v in frame.in_plan(at)), plan, dims)
            self.assertEqual(tuple(round(v, 6) for v in frame.from_plan(plan)), at, dims)
            self.assertEqual(tuple(round(v, 6) for v in frame.from_plan(frame.in_plan((-2.5, 7.25)))), (-2.5, 7.25), dims)

    def test_a_shape_keeps_its_own_size_at_the_rooms_scale(self):
        """The footprint and opening are offsets of the way's own shape: never stretched with the room, drawn at its scale."""
        from bake.ways.way_records import RoomFrame, hole_box
        a = {"at": (1.0, -1.0), "opening_off": [-1.0, -2.0, 3.0, 1.0]}
        self.assertEqual(hole_box(a, RoomFrame((0.0, 0.0), (2.0, 1.0))), (1.0, -3.0, 5.0, 0.0))
        self.assertEqual(hole_box(a, RoomFrame((0.0, 0.0), (1.0, 2.0))), (0.0, -4.0, 4.0, -1.0))
        self.assertEqual(hole_box(a, RoomFrame((0.0, 0.0), (0.5, 0.5), 0.5)), (0.0, -1.5, 2.0, 0.0))

    def test_the_shell_cuts_a_way_where_the_game_draws_it_in_a_room_wider_or_deeper_than_a_cell(self):
        for dims in ((2.0, 1.0), (1.0, 2.0)):
            for direction, kind, boxes in (("up", "ladder", ways.up_boxes), ("down", "hole", ways.shaft_boxes)):
                p = cave(direction, kind, dims=dims, at=(4.1, -3.0))
                r = p.rooms["1"]
                [(_k, box)] = boxes(p, 0)
                hx, hy = SIZE[kind][0] / 2.0, SIZE[kind][1] / 2.0
                want = (r.centre[0] + 4.1 * dims[0], r.centre[1] - 3.0 * dims[1])
                self.assertAlmostEqual(middle(box)[0], want[0], 6, (dims, direction))
                self.assertAlmostEqual(middle(box)[1], want[1], 6, (dims, direction))
                self.assertAlmostEqual(box[2] - box[0], 2.0 * hx, 6, (dims, direction, "its own width"))
                self.assertAlmostEqual(box[3] - box[1], 2.0 * hy, 6, (dims, direction, "its own depth"))

    def test_a_seated_way_is_written_back_in_the_rooms_frame_where_it_was_cut(self):
        """seat() moves a way up in plan; the spot written back, read the game's way, stands at the middle of the opening it cut."""
        for dims in ((2.0, 1.0), (1.0, 2.0)):
            p = cave("up", "stairs", dims=dims, at=(6.0, 6.5))     # in the corner: the seat stands it in off the wall
            parts = step.storey_parts(StoreyField(p, 0), p, 0)
            self.assertTrue(parts)
            a = p.way_spots[("1", "up")]
            [(_k, box)] = ways.up_boxes(p, 0)
            spot = p.rooms["1"].way_frame.in_plan(ways.seated(p)[("1", "up")]["at"])
            self.assertAlmostEqual(spot[0], middle(box)[0], 1, dims)
            self.assertAlmostEqual(spot[1], middle(box)[1], 1, dims)
            self.assertTrue(a["seated"])


class ClimbStandsUnderTheRoomAbove(unittest.TestCase):
    """FIX.1707: the room above covers only the east half of the room under it, which has a way down of its own."""

    def climb(self, width, centre):
        dims = {"low": (1.0, 1.0), "high": (width, 1.0)}
        cells = {"low": (0, 0, 0), "high": (0, 0, 1)}
        middles = {"low": (0.0, 0.0), "high": (centre, 0.0)}
        laid = SimpleNamespace(rooms=cells, cell_of=cells.get, dims_of=dims.get, centre_of=middles.get, relief_scale=lambda rid: 1.0,
                               room_floor=lambda rid: 0.0, frame_of=lambda rid: "", storey_of=lambda rid: cells[rid][2],
                               rect_of=lambda rid: (middles[rid][0] - dims[rid][0] / 2.0, -dims[rid][1] / 2.0, *dims[rid]))
        ctx = SimpleNamespace(laid=laid, far=lambda rid, direction: "high", frame=lambda rid: way_lean.rs.UNIT, depths=lambda rid: [0.5] * 4,
                              modelled=lambda rid, direction: False, hand_stairwell=lambda rid, direction: False,
                              w=SimpleNamespace(catalogue=SimpleNamespace(rooms={})), in_passage=lambda rid, direction, placed: "",
                              on_doorway=lambda rid, direction, anchor: "")
        result = {"up": {"way": "climb", "at": [5.9, 4.0], "size": [2.2, 1.3], "facing": 270.0, "placed_by": "shell", "shell_rule": True},
                  "down": {"way": "slope", "at": [2.4, 3.9], "size": [2.4, 3.4], "facing": 270.0, "placed_by": "shell", "shell_rule": True}}
        with mock.patch.object(way_lean, "face_sides", return_value=[True, False, False, False]), \
                mock.patch.object(way_lean.presentation, "stands_aloft", return_value=False):
            way_lean.lean(ctx, "low", result, {}, [False] * 4)
        return result["up"], way_columns.column_under(laid, "high", "low", way_lean.rs.linked(result["up"], "climb"))

    def test_under_a_narrower_room_the_climb_and_its_hole_are_one_spot_inside_both(self):
        up, hole = self.climb(0.5, 0.25)
        half = up["size"][1] / 2.0
        self.assertGreaterEqual(up["at"][0] - half, 0.0)
        self.assertLessEqual(abs(hole["at"][0]) + half, 8.0)
        self.assertAlmostEqual(4.0 + 0.5 * hole["at"][0], up["at"][0], places=2)
        self.assertEqual((up["at"], up["facing"], up["support"]), ([5.9, 4.0], 270.0, {"kind": "none"}))
        self.assertEqual((hole["at"], hole["facing"]), ([3.8, 4.0], 90.0))

    def test_under_a_room_as_wide_the_climb_still_leans_on_its_face(self):
        up, _hole = self.climb(1.0, 0.0)
        self.assertEqual((up["at"], up["support"]["kind"], up["support"]["side"]), ([-4.45, 0.0], "face", "west"))


class RimsDrawnTogether(unittest.TestCase):
    """Two points of an opening's edge drawn onto one spot (ways.cut_shafts()): the cut part closes the seam between them, the lining leaves it."""

    @staticmethod
    def plate(count, radius, joined):
        """(whole, cut, box): a flat ring of triangles round a disc, the disc cut out, and the rim points on both sides of each of `joined` on one spot."""
        turn = np.arange(count) * 2.0 * np.pi / count
        rings = [np.stack([np.cos(turn) * r, np.zeros(count), np.sin(turn) * r], axis=1) for r in (radius, radius * 2.0)]
        v = np.concatenate([*rings, np.zeros((1, 3))])
        i, j = np.arange(count), (np.arange(count) + 1) % count
        ring = np.concatenate([np.stack([i, i + count, j], axis=1), np.stack([j, i + count, j + count], axis=1)])
        disc = np.stack([np.full(count, 2 * count), i, j], axis=1)
        drawn = v.copy()
        for k in joined:
            drawn[(k + 1) % count] = drawn[(k - 1) % count]
        up = np.zeros_like(v)
        return {"floor": (v, up, np.concatenate([ring, disc]))}, {"floor": (drawn, up, ring)}, (-radius, -radius, radius, radius)

    def test_the_lined_opening_is_closed_and_has_no_fold(self):
        for count in (8, 13, 24):
            for radius in (0.6, 1.3, 4.0):
                for joined in ((), (3,), (0,), (count - 1,), (1,), (2, 6)):
                    with self.subTest(count=count, radius=radius, joined=joined):
                        whole, cut, box = self.plate(count, radius, joined)
                        ((points, closed),) = ways.rim_loops(whole, cut, ("floor",), [box])[0]
                        self.assertTrue(closed)
                        self.assertEqual(len(points), count - 2 * len(joined))
                        parts = [cut["floor"][::2], *ways.lining(points, box, "down").values()]
                        starts = np.cumsum([0, *(len(v) for v, _tri in parts)])
                        spots = np.unique(np.rint(np.concatenate([v for v, _tri in parts]) * 64).astype(int), axis=0, return_inverse=True)[1].reshape(-1)
                        tri = spots[np.concatenate([tri + at for (_v, tri), at in zip(parts, starts, strict=False)])]
                        edges = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
                        used = np.unique(edges[edges[:, 0] != edges[:, 1]], axis=0, return_counts=True)[1]
                        self.assertEqual(int((used == 1).sum()), count)
                        self.assertEqual(int((used > 2).sum()), 0)


if __name__ == "__main__":
    unittest.main()


class WaysStandLevel(unittest.TestCase):
    def test_the_ground_lies_level_under_every_way_hidden_or_shown(self):
        """FIX.725: a way stands on the room's floor and reaches its storey from it; the cave's ground rose to meet the wall where a way
        stood against it, and the way stood 0.4 to 0.7 over its storey. Level over its footprint, up or down, hidden or shown."""
        for direction, kind, hidden in (("up", "climb", False), ("up", "tree", True), ("down", "hole", False)):
            p = cave(direction, kind, hidden)
            r = p.rooms["1"]
            f = StoreyField(p, 0)
            a = p.way_spots[("1", direction)]
            x0, y0, x1, y1 = ways.hole_box(a, r) if direction == "down" else ways.piece_box("up", a, r)
            grow = 1.0      # a stair's foot lands just past its footprint (109529): level a unit round it too
            X, Y = np.meshgrid(np.linspace(x0 - grow, x1 + grow, 9), np.linspace(y0 - grow, y1 + grow, 9))
            past = np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0.0), np.maximum(np.maximum(y0 - Y, Y - y1), 0.0))
            inside = (f(X, Y) < 0.0) & (past <= grow)
            ground = (mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - r.floor)[inside]
            self.assertLess(float(np.ptp(ground)), 0.02, (direction, kind, hidden))
            self.assertLess(float(ground.max()), mesh.FLOOR_OVER + 0.02, (direction, kind, hidden))

    def test_a_way_at_a_side_stands_at_its_own_rooms_floor(self):
        """FIX.931: the storey's floors blend between rooms (heights()), inside a room too: a way at the side of a sloping cave's room stood on
        the blend, 1.03 over its floor at 60833, its arrow under the ground. Over its footprint the ground is its own room's floor; a way up
        placed by another rule too: 56 arrows stood 0.1 to 0.9 under its rolled ground."""
        for direction, kind, placed_by in (("down", "hole", "shell"), ("up", "climb", "shell"), ("up", "ladder", "default")):
            p = cave(direction, kind, at=(6.5, 0.0), placed_by=placed_by)
            high = R.Room("3", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 1.5, "", "natural", True)    # east of 1, a storey's slope higher
            p.rooms["3"] = high
            r = p.rooms["1"]
            f = StoreyField(p, 0)
            a = p.way_spots[("1", direction)]
            x0, y0, x1, y1 = ways.hole_box(a, r) if direction == "down" else ways.piece_box("up", a, r)
            X, Y = np.meshgrid(np.linspace(x0, x1, 7), np.linspace(y0, y1, 7))
            inside = f(X, Y) < 0.0
            self.assertTrue(inside.any(), direction)
            ground = (mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - r.floor)[inside]
            self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER).max()), 0.02, (direction, kind, float(ground.max())))

    def test_a_way_ups_floor_is_the_records_and_the_cave_ground_under_it(self):
        """hunt ways (FIX.795 step 2): the game stood a way up on the cave's ground by reading its own floor field after the record
        (CaveShellWays, deleted). The shell writes the ground over the room's floor at the way's spot into the record (floor_rise) for every
        way up it seats, hidden too; a way down carries none."""
        from bake.ways import way_records
        for direction, kind, hidden in (("up", "climb", False), ("up", "tree", True), ("down", "hole", False)):
            p = cave(direction, kind, hidden)
            ways.seat({0: StoreyField(p, 0)}, p)
            ways.floor_rises(p)
            r, a = p.rooms["1"], p.way_spots[("1", direction)]
            doc = {"schema": 1, "ends": {"1": {direction: record(direction, kind)}}}
            way_records.set_shell(doc, ways.seated(p))
            end = doc["ends"]["1"][direction]
            if direction == "down":
                self.assertNotIn(way_records.FLOOR_RISE, end)
                continue
            f = StoreyField(p, 0)
            x, y = r.way_frame.in_plan(a["at"])
            X, Y = np.array([[x]]), np.array([[y]])
            ground = float(mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED)[0][0]) - r.floor
            self.assertAlmostEqual(end[way_records.FLOOR_RISE], round(max(ground, 0.0), 2), places=2)
            self.assertGreaterEqual(end[way_records.FLOOR_RISE], 0.0)

    def test_the_ground_lies_level_at_every_door_threshold_hidden_too(self):
        """FIX.764 (ceilings_smoke): a door's leaf stands at its threshold; at a hidden door, no walking line, the ground rose to the
        wall's foot (1.4 to 2.3 at 34286, 34302, 750). Level from the side in to where the hollow opens and a step past it."""
        a = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        b = R.Room("2", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        p = R.Place("test", {"1": a, "2": b})
        p.secrets.append(("1", R.STEP["east"], "east", "2"))
        f = StoreyField(p, 0)
        (cx, cy), (hx, _hy) = a.centre, a.half
        box = mesh.thresholds(f)
        self.assertTrue(box, "a hidden door has a threshold")
        x0, y0, x1, y1 = box[0]
        X, Y = np.meshgrid(np.linspace(x0, x1, 9), np.linspace(y0, y1, 5))
        ground = mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - a.floor
        self.assertLess(float(np.ptp(ground)), 0.02)
        self.assertLess(float(ground.max()), mesh.FLOOR_OVER + 0.02)
        self.assertLess(x0, cx + hx - 2.5, "the threshold reaches in past the side to where the hollow opens")


class SidePassage(unittest.TestCase):
    """FIX.795 step 3: two shell rooms side by side on two storeys, their way the branch "side passage" (the ways step): the
    shell opens the rock of both storeys along the passage the records give, a ramp from the lower room's floor at its foot to the upper's
    at its head. Rules on made-up rooms, not the map's numbers."""

    RISE = 4.6

    def pair(self, form="natural", hidden=False):
        lower = R.Room("2", "Tunnel", "TUNNEL", 9.5, 9.5, 1.0, 1.0, -1, -self.RISE, "", form, False)
        upper = R.Room("1", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", form, True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "slope"), ("2", "up", "1", "slope")]
        # the passage as the rules lay it: foot in the lower room, head in the upper, both by their shared side (x = 168)
        foot, head = (163.0, 160.0), (171.0, 160.0)
        rec = lambda k, h0, h1: {"at": [0.0, 0.0], "facing": 90.0, "size": [1.6, 2.0], "way": "slope", "placed_by": "ground",
                                 "ground": True, "arrow": False, "branch": "side passage",
                                 "passage": [foot[0] - p.rooms[k].centre[0], foot[1] - p.rooms[k].centre[1], h0,
                                             head[0] - p.rooms[k].centre[0], head[1] - p.rooms[k].centre[1], h1]}
        doc = {"schema": 1, "ends": {"2": {"up": rec("2", 0.0, self.RISE)}, "1": {"down": rec("1", -self.RISE, 0.0)}}}
        self.doc = doc
        R.spot_ways(p, doc, {("1", "down"), ("2", "up")} if hidden else set())
        return p, foot, head

    def line(self, foot, head, n=17):
        t = np.linspace(0.0, 1.0, n)
        return foot[0] + (head[0] - foot[0]) * t, foot[1] + (head[1] - foot[1]) * t, t

    def test_the_piece_lies_in_no_rock_on_either_storey(self):
        for form in ("natural", "rough"):
            p, foot, head = self.pair(form)
            x, y, _t = self.line(foot, head)
            for storey in (-1, 0):
                d = StoreyField(p, storey)(x, y)
                self.assertLess(float(d.max()), -0.8, (form, storey, "a piece's half width of hollow all along the passage"))
            whole = R.Place("test", dict(p.rooms))      # without the record the rock stands between the storeys
            self.assertGreater(float(StoreyField(whole, 0)(x, y).max()), 0.0, form)

    def test_the_ground_ramps_from_floor_to_floor_and_the_roof_keeps_over_it(self):
        p, foot, head = self.pair()
        x, y, t = self.line(foot, head)
        for storey in (-1, 0):
            f = StoreyField(p, storey)
            ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
            ramp = -self.RISE + self.RISE * t
            self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER - ramp).max()), 0.05, storey)     # the far room is reached: its storey climbed
            _fl, ce = mesh.heights(f, x, y)
            self.assertGreater(float((ce - ground).min()), 2.5, storey)

    def test_the_rooms_keep_their_own_floors_away_from_the_passage(self):
        p, _foot, _head = self.pair()
        for storey, k in ((-1, "2"), (0, "1")):
            f = StoreyField(p, storey)
            cx, cy = p.rooms[k].centre
            fl, _ce = mesh.heights(f, np.array([cx, cx]), np.array([cy + 6.0, cy - 6.0]))
            self.assertLess(float(np.abs(fl - p.rooms[k].floor).max()), 0.01, storey)

    def test_out_of_a_pool_the_ramp_rises_over_the_bed(self):
        """A lower room of water: its bed lies under its face, but the ramp, once out of the water, is the passage's ground."""
        p, foot, head = self.pair()
        p.rooms["2"].terrain = "WATER" if "WATER" in R.WET_TERRAINS else sorted(R.WET_TERRAINS)[0]
        self.assertTrue(p.rooms["2"].wet)
        x, y, t = self.line(foot, head)
        f = StoreyField(p, -1)
        ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
        dry = t > 0.1
        self.assertLess(float(np.abs(ground[dry] - mesh.FLOOR_OVER - (-self.RISE + self.RISE * t[dry])).max()), 0.05)

    def test_a_hidden_side_passage_leaves_the_rock(self):
        p, foot, head = self.pair(hidden=True)
        self.assertEqual(p.passages, [])
        x, y, t = self.line(foot, head)
        for storey, way in ((-1, ("2", "up")), (0, ("1", "down"))):     # and its patch opens it, ramp and all (FIX.1938)
            main = StoreyField(p, storey)
            self.assertGreater(float(main(x, y).max()), 0.0, storey)
            self.assertEqual(secrets.wanted(p, storey), [(way,)])
            f, box, _far, _sharp = secrets.field_with(p, (way,), main)
            self.assertLess(float(f(x, y).max()), -0.8, storey)
            ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
            self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER - (-self.RISE + self.RISE * t)).max()), 0.05, storey)
            [(key, row, _raw)] = secrets.patches(p, storey, main=main)
            self.assertEqual((key, row["other"]), ("%s:%s" % way, p.hidden_passages[way][1]))

    def test_the_shell_reads_the_branch_from_the_records_only(self):
        """A way over the ground with no branch opens nothing: the shell has no rule of its own for side by side rooms."""
        p, _foot, _head = self.pair()
        end = {"at": [0.0, 0.0], "facing": 90.0, "size": [1.6, 2.0], "way": "slope", "placed_by": "ground", "ground": True,
               "arrow": False, "branch": "ground", "passage": [-5.0, 0.0, 0.0, 3.0, 0.0, 4.6]}
        doc = {"schema": 1, "ends": {"2": {"up": end}}}
        R.spot_ways(p, doc, set())
        self.assertEqual(p.passages, [])


class HiddenSidePassageOnOneStorey(unittest.TestCase):
    RISE = 2.0
    SIDE = 168.0
    UPPER, LOWER = ("1", "down"), ("2", "up")

    def pair(self, drawn="2", more=None):
        upper = R.Room("1", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, -self.RISE, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "slope"), ("2", "up", "1", "slope")]
        foot, head = (162.0, 160.0), (174.0, 160.0)
        doc = {"schema": 1, "ends": {}}
        for k, d, far in (("1", "down", "2"), ("2", "up", "1")):
            room = p.rooms[k]
            end = {"at": [0.0, 0.0], "facing": 90.0, "size": [1.6, 2.0], "way": "slope", "placed_by": "ground", "far": far,
                   "ground": True, "arrow": False, "branch": "side passage"}
            if k == drawn:
                end["passage"] = [foot[0] - room.centre[0], foot[1] - room.centre[1], -self.RISE - room.floor,
                                  head[0] - room.centre[0], head[1] - room.centre[1], -room.floor]
            doc["ends"].setdefault(k, {})[d] = end
        hidden = {self.UPPER, self.LOWER}
        if more:
            p.vertical.append(("2", "down", "9", "hole"))
            doc["ends"]["2"]["down"] = record("down", "hole", at=more, far="9")
            hidden.add(("2", "down"))
        R.spot_ways(p, doc, hidden)
        return p

    def line(self, west, east):
        x = np.linspace(west, east, 49)
        return x, np.full(x.shape, 160.0)

    def test_unfound_the_rock_is_closed(self):
        for drawn in ("1", "2"):
            p = self.pair(drawn)
            self.assertEqual((p.passages, p.way_spots), ([], {}))
            self.assertGreater(float(StoreyField(p, 0)(*self.line(162.0, 174.0)).max()), 0.0)

    def test_each_end_has_a_patch_that_opens_its_own_rooms_part_only(self):
        for drawn in ("1", "2"):
            p = self.pair(drawn)
            main = StoreyField(p, 0)
            got = patches_of(p, main)
            self.assertLessEqual({"1:down", "2:up"}, set(got), drawn)
            for way, other, edge, own in ((self.UPPER, self.LOWER, 0, (168.5, 173.5)), (self.LOWER, self.UPPER, 2, (162.5, 167.5))):
                row = got["%s:%s" % way][0]
                self.assertAlmostEqual(row["rect"][edge], self.SIDE, places=2, msg=(drawn, way))
                self.assertEqual((row["other"], row["back"]), other, (drawn, way))
                self.assertLessEqual(abs(row["end"][0] - self.SIDE), secrets.BACK_IN, (drawn, way))
                self.assertEqual(row["end"][0], row["end"][2])
                self.assertLess(min(row["end"][1], row["end"][3]), -162.0)
                self.assertGreater(max(row["end"][1], row["end"][3]), -158.0)
                f = secrets.field_with(p, (way,), main)[0]
                x, y = self.line(*own)
                self.assertLess(float(f(x, y).max()), -0.8, (drawn, way))
                ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
                ramp = -self.RISE + self.RISE * (x - 162.0) / 12.0
                self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER - ramp).max()), 0.1, (drawn, way))
                self.assertLess(row["end"][4], -self.RISE / 2)
                self.assertGreater(row["end"][5], -self.RISE / 2 + 2.0)

    def test_both_ends_known_open_the_whole_passage(self):
        p = self.pair()
        main = StoreyField(p, 0)
        rows = {key: row for key, (row, _parts) in patches_of(p, main).items()}
        for key in secrets.drawn(rows, lambda _key: True):
            self.assertNotIn("end", rows[key])
        self.assertEqual(secrets.drawn(rows, lambda _key: True), ["1:down+2:up"])
        f = secrets.field_with(p, (self.UPPER, self.LOWER), main)[0]
        self.assertLess(float(f(*self.line(162.5, 173.5)).max()), -0.8)

    def test_another_way_of_the_far_room_gives_the_passage_not_away(self):
        p = self.pair(more=(5.5, 0.0))
        main = StoreyField(p, 0)
        some = (self.UPPER, ("2", "down"))
        self.assertIn(tuple(sorted(some)), [tuple(sorted(one)) for one in secrets.wanted(p, 0)])
        f = secrets.field_with(p, some, main)[0]
        alone = secrets.field_with(p, (("2", "down"),), main)[0]
        x, y = self.line(163.0, 167.9)
        d, was = f(x, y), alone(x, y)
        self.assertGreater(float((d - was).min()), -0.05, "nothing opens past the side")
        floors = [mesh.heights(g, x, y)[0] for g in (f, alone)]
        self.assertLess(float(np.abs(floors[0] - floors[1]).max()), 0.05, "no ramp shows in the lower room")


class HiddenFlight(unittest.TestCase):
    RISE = 3.0
    FOOT = 0.55

    def pair(self, hidden=True, storey=0, piece="steps"):
        upper = R.Room("1", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cellar", "INDOORS", 9.5, 9.5, 1.0, 1.0, storey, -self.RISE, "", "built", False)
        p = R.Place("test", {"1": upper, "2": lower})
        side = R.shared_side(upper, lower)
        foot, head = (side[0], 160.0), (side[0] + 6.0, 160.0)
        way = {"a": [foot[0], -self.RISE, -foot[1]], "b": [head[0], 0.0, -head[1]], "piece": piece}
        end = {"far": "2", "ground": True, "branch": "ground", "place": {"ground_way": way}}
        doc = {"schema": 1, "ends": {"1": {"down": end}}}
        R.spot_ways(p, doc, {("1", "down")} if hidden else set())
        return p, foot, head

    def test_unfound_the_upper_rooms_shell_is_the_same_to_the_byte(self):
        with_way, _foot, _head = self.pair()
        without, _foot, _head = self.pair(hidden=False)
        self.assertEqual(list(with_way.hidden_passages), [("1", "down")])
        self.assertEqual(without.hidden_passages, {})
        self.assertEqual((with_way.passages, without.passages), ([], []))
        self.assertEqual(self.tiles(with_way), self.tiles(without))

    def tiles(self, place):
        built = mesh.build(StoreyField(place, 0))
        return {name: [np.asarray(part).tobytes() for part in parts] for name, parts in built.items()}

    def ground_of(self, piece="steps"):
        p, foot, head = self.pair(piece=piece)
        f, _box, _far, _sharp = secrets.field_with(p, (("1", "down"),), StoreyField(p, 0))
        return lambda along, across: mesh.floor_field(f, foot[0] + along, foot[1] + across, f(foot[0] + along, foot[1] + across), mesh.SEED)

    def test_the_depth_is_the_laid_stairs_own(self):
        with open(os.path.join(ROOT, "src/runtime/rooms/ground_way_builder.gd"), encoding="utf-8") as handle:
            source = handle.read()
        self.assertIn("const MODEL_BED: float = %s\n" % mesh.MODEL_BED, source)
        self.assertIn("const STEP_RISE: float = %s\n" % mesh.TREAD_RISE, source)

    def test_found_the_ground_lies_under_the_treads_of_the_stair_the_game_lays(self):
        with open(os.path.join(ROOT, "tests/fixtures/hidden_flight.json"), encoding="utf-8") as handle:
            kept = json.load(handle)
        self.assertEqual(kept["rise"], self.RISE)
        ground = self.ground_of()
        for across, row in zip(kept["across"], kept["treads"], strict=True):
            along = (np.arange(len(row)) + 0.5) / len(row) * kept["run"]
            over = np.array(row) - self.RISE - ground(along, np.full(along.shape, -across))
            clear = over[along > self.FOOT]
            self.assertGreater(float(clear.min()), -0.05, across)
            self.assertGreater(float((clear > 0.0).mean()), 0.95, across)

    def test_found_the_ground_lies_under_the_treads_of_plain_steps(self):
        ground = self.ground_of()
        count = math.ceil(self.RISE / mesh.TREAD_RISE)
        share = np.linspace(0.0, 1.0, 40 * count + 1)
        tread = (np.minimum(np.floor(share * count), count - 1) + 0.5) / count
        tops = (tread - 1.0) * self.RISE + surface_rank.offset("track")
        for across in (-1.0, 0.0, 1.0):
            self.assertGreater(float((tops - ground(share * 6.0, np.full(share.shape, across))).min()), 0.0, across)

    def test_found_the_ground_meets_both_rooms_floors(self):
        ground = self.ground_of()
        for along, floor in ((-0.5, -self.RISE), (6.0 + mesh.STEP_OFF, 0.0)):
            self.assertAlmostEqual(float(ground(np.array([along]), np.zeros(1))[0]), floor + mesh.FLOOR_OVER, delta=0.05)

    def test_found_its_patch_ramps_from_the_foot_to_the_head(self):
        p, foot, head = self.pair(piece="path")
        way = ("1", "down")
        self.assertEqual(secrets.wanted(p, 0), [(way,)])
        main = StoreyField(p, 0)
        f, _box, _far, _sharp = secrets.field_with(p, (way,), main)
        t = np.linspace(0.1, 1.0, 13)
        x, y = foot[0] + (head[0] - foot[0]) * t, np.full(13, foot[1])
        ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
        self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER + self.RISE * (1.0 - t)).max()), 0.05)
        [(key, row, _raw)] = secrets.patches(p, 0, main=main)
        self.assertEqual((key, row["other"], row["storey"]), ("1:down", "2", 0))

    def test_the_built_rooms_side_opens_in_the_found_place_only(self):
        p, _foot, _head = self.pair()
        main = StoreyField(p, 0)
        self.assertEqual((fields.passage_openings(p), main.openings), ([], []))
        f, _box, _far, _sharp = secrets.field_with(p, (("1", "down"),), main)
        self.assertEqual(len(f.openings), 1)

    def test_a_ladder_or_a_flight_to_another_storey_has_no_ramp(self):
        for other in ({"piece": "ladder"}, {"storey": -1}):
            p, _foot, _head = self.pair(**other)
            self.assertEqual(p.hidden_passages, {}, other)


class OneWayIntoACave(unittest.TestCase):
    """A way only one of two caves side by side has, out of the first into the second."""

    def place(self, back=(), side="east"):
        facing = {"north": "south", "south": "north", "east": "west", "west": "east"}[side]
        row = lambda west, south: [west, south, 1.0, 1.0, 0, 0.0, 1.0, "", "", "CAVERN"]
        edge = {"key": "1:%s|" % side, "a": "1", "b": None, "far": "2", "dir_a": side, "exit_a": True, "passage": "level", "kind": "open", "way_kind": "open"}
        both = lambda value: {"1": value, "2": value}
        cave = {"name": "Cavern", "desc": ""}
        exits = [[facing, [far] if far else [], []] for far in back]
        return R.load_from({"frame": "space:test", "rows": {"1": row(0.0, 0.0), "2": row(*map(float, R.STEP[side]))}, "mine": [edge], "pilot": {}, "doors": {},
                            "names": {"1": dict(cave, exits=[[side, ["2"], []]]), "2": dict(cave, exits=exits)}, "art": {}, "forms": both("natural"),
                            "chambers": both(True), "trunks": {}, "tight": {}, "spans": {}, "shown": False, "ceilings": {}, "envelopes": {}, "halls": {},
                            "floor_rows": [], "open_land": [], "bridges": [], "records": None, "index": None})

    def line(self, p, side):
        (x, y), (dx, dy), past = R.side_point(p.rooms["1"], R.STEP[side]), R.STEP[side], np.linspace(-6.0, 6.0, 97)
        return past, StoreyField(p, 0)(x + dx * past, y + dy * past)

    def test_it_opens_into_the_cave_it_leads_to(self):
        for side in R.STEP:
            for back in ((), ("1",)):
                with self.subTest(side=side, back=back):
                    p = self.place(back, side)
                    _past, rock = self.line(p, side)
                    self.assertLess(float(rock.max()), 0.0, "the two caves are one hollow")
                    self.assertEqual((p.ribs, StoreyField(p, 0).way_ends), ([], []))

    def test_it_stays_shut_where_that_cave_has_a_way_elsewhere_on_the_same_side(self):
        for side in R.STEP:
            for back in (("9",), (None,)):
                with self.subTest(side=side, back=back):
                    p = self.place(back, side)
                    past, rock = self.line(p, side)
                    self.assertEqual([other for _k, _step, _way, other in p.stubs], ["2"], "its true target is known")
                    self.assertGreater(float(rock[np.abs(past) < 0.4].min()), 0.0, "rock stands between the two caves")
                    self.assertLess(float(rock[past < -2.0].max()), 0.0, "the way is there")
                    f = StoreyField(p, 0)
                    self.assertEqual((len(f.blind_ends), census.way_ends(p, 0) != []), (1, True))

    def test_a_hidden_way_into_a_strange_cave_has_its_patch_to_its_own_end(self):
        p = self.place(("9",))
        p.stubs, p.shut = [], set()
        p.secrets.append(("1", (1, 0), "east", "98"))
        edge = R.side_point(p.rooms["1"], (1, 0))[0]
        box, _far, meets = secrets.level_box(p, p.secrets[0])
        self.assertFalse(meets)
        self.assertLess(box[2], edge)
        self.assertGreater(box[2], edge - fields.STUB_PAST)


class FloorStep(unittest.TestCase):
    """FIX.1355: two shell rooms side by side on one storey with a step between their floors, their records as the ways step writes them."""

    STEP = 2.0

    def place(self, terrain="CAVERN", hidden=False, bridges=(), **scene):
        from tests.test_ground_ways import cave_ways
        ways = cave_ways(step=self.STEP, **scene)
        with mock.patch.object(way_lean, "lean"):
            ends = {rid: ways.records(rid) for rid in ("1", "2")}
        row = lambda west, floor, kind: [west, 0.0, 1.0, 1.0, 0, floor, 1.0, "", "", kind]
        edge = {"key": "1|down", "a": "1", "b": "2", "dir_a": "down", "dir_b": "up", "exit_a": True, "exit_b": True, "passage": "vertical",
                "kind": "vertical", "way_kind": "slope", "discovery": {"secret": hidden}}
        both = lambda value: {"1": value, "2": value}
        return R.load_from({"frame": "space:test", "rows": {"1": row(0.0, 0.0, "CAVERN"), "2": row(1.0, -self.STEP, terrain)}, "mine": [edge],
                            "pilot": {}, "doors": {}, "names": both({"name": "Cavern", "desc": ""}), "art": {}, "forms": both("natural"),
                            "chambers": both(True), "trunks": {}, "tight": {}, "spans": {}, "shown": False, "ceilings": {}, "envelopes": {}, "halls": {}, "floor_rows": [], "open_land": [], "bridges": list(bridges),
                            "records": {"schema": 1, "ends": ends, "sides": {"rows": {}}}, "index": {}})

    def line(self, p):
        (_k, _far, foot, head), = p.passages
        t = np.linspace(0.0, 1.0, 33)
        return foot[0] + (head[0] - foot[0]) * t, foot[1] + (head[1] - foot[1]) * t, foot[2] + (head[2] - foot[2]) * t

    def test_the_bridges_of_the_inputs_are_the_bridges_of_the_place(self):
        self.assertEqual({k: r.bridge for k, r in self.place(bridges=["2"]).rooms.items()}, {"1": False, "2": True})
        self.assertFalse(any(r.bridge for r in self.place().rooms.values()))

    def test_no_rib_stands_and_the_hollow_is_open_all_along_one_ramp(self):
        for terrain in ("CAVERN", sorted(R.WET_TERRAINS)[0]):
            p = self.place(terrain)
            self.assertEqual(p.ribs, [])
            x, y, ramp = self.line(p)
            self.assertEqual((round(float(ramp[0]), 2), round(float(ramp[-1]), 2)), (-self.STEP, 0.0))
            f = StoreyField(p, 0)
            self.assertLess(float(f(x, y).max()), -0.8, terrain)
            ground = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
            out = ramp > -self.STEP + 0.5
            self.assertLess(float(np.abs(ground - mesh.FLOOR_OVER - ramp)[out].max()), 0.05, terrain)
            _fl, ce = mesh.heights(f, x, y)
            self.assertGreater(float((ce - ground).min()), 2.5, terrain)

    def test_a_closed_pair_keeps_its_rib(self):
        for scene in ({"flags": ["DOOR"]}, {"flags": ["CLIMB"]}, {"back": False}, {"hidden": True}):
            p = self.place(**scene)
            self.assertEqual((p.passages, len(p.ribs)), ([], 1), scene)
