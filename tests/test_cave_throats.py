import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import field, mesh, outline, untangle  # noqa: E402
from bake.cave_shell import rooms as R, ways  # noqa: E402
from bake.cave_shell.field import RIB_HALF, StoreyField, nearest, rect_rows  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402
from tests.test_cave_shell_ways import cave as one_way  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))
OWNERS = ("natural", "rough", "finished")
WINDOW = {"at": [0.0, 8.0], "depth": 0.5, "height": 3.4, "near": 0.127, "width": 4.0}
ROCK = ("walls", "walls_high", "ceiling")


def pair(owner, x, y, window):
    a, b = room(1, x, y, owner=owner, ceiling=6.0), room(2, x, y + 1, owner=owner, ceiling=6.0)
    p = place([a, b], [("1", "2")])
    if window is not None:
        p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
    return StoreyField(p, 0), a.centre[0], a.centre[1] + a.half[1]


def caves(window):
    for owner in OWNERS:
        for x, y in SPOTS:
            f, cx, line = pair(owner, x, y, window)
            yield "%s at %s" % (owner, (x, y)), mesh.build(f), cx, line


def overhead(parts, x, y):
    v, _n, tri = parts["ceiling"]
    for h in np.arange(1.0, 9.0, 0.05):
        if C.segment_hits((x, 0.5, -y), (x, h, -y), v, tri).any():
            return float(h)
    return 9.0


def half_open(parts, x, y, height, hand):
    for off in np.arange(0.0, 6.0, 0.1):
        start, end = (x + hand * off, height, -(y - 1.0)), (x + hand * off, height, -(y + 1.0))
        for name in ROCK:
            v, _n, tri = parts[name]
            if len(tri) and C.segment_hits(start, end, v, tri).any():
                return float(off)
    return 6.0


def wide(parts, x, y, height):
    return sum(half_open(parts, x, y, height, hand) for hand in (-1.0, 1.0))


class Throats(unittest.TestCase):
    def test_an_opening_between_two_caves_ends_at_its_own_height_under_rock(self):
        for said, parts, x, y in caves(WINDOW):
            self.assertLess(wide(parts, x, y, WINDOW["height"] + 0.8), 0.05, "%s: open over its crown" % said)

    def test_an_opening_between_two_caves_narrows_to_its_crown(self):
        for said, parts, x, y in caves(WINDOW):
            self.assertLess(wide(parts, x, y, WINDOW["height"] - 0.2), wide(parts, x, y, 1.0) - 0.8, said)

    def test_the_rock_over_an_opening_stands_in_line_with_the_wall_beside_it(self):
        crown = WINDOW["height"]
        for said, parts, x, line in caves(WINDOW):
            for hand in (-1.0, 1.0):
                reach = np.arange(0.0, 2.0, 0.05)
                heights = [overhead(parts, x + 0.1, line + hand * d) for d in reach]
                self.assertLess(heights[0], crown + 0.3, said)
                leaves = next(d for d, h in zip(reach, heights) if h > crown + 0.5)
                over = next(d for d, h in zip(reach, heights) if h > crown + 2.0)
                self.assertLessEqual(over - leaves, 0.7, "%s: a slanting edge beside the opening" % said)
                self.assertLessEqual(over, RIB_HALF + 0.2 + 1e-9, "%s: the roof rises past the wall's face" % said)

    def test_untangling_never_raises_the_roof_of_an_openings_neck(self):
        for x, y in SPOTS:
            f, _cx, _line = pair("finished", x, y, WINDOW)
            untangled = mesh.build(f)["ceiling"][0]
            with mock.patch.object(untangle, "untangled", lambda plan, triangles, movable, px, py: (px, py)):
                moved = mesh.build(f)["ceiling"][0]
            neck = mesh.in_neck(f, untangled[:, 0], -untangled[:, 2])
            self.assertGreater(float(np.abs(untangled - moved)[neck].max()), 0.3, (x, y))
            self.assertLessEqual(float((untangled[neck, 1] - moved[neck, 1]).max()), 1e-9, (x, y))

    def test_a_necks_faces_have_their_rooms_own_relief_past_their_openings_frame(self):
        for owner in ("natural", "rough"):
            f, cx, line = pair(owner, 23, 7, WINDOW)
            edge = cx + WINDOW["width"] / 2.0
            x, y = edge + np.array([0.0, 0.4, 2.0, 3.0]), np.full(4, line - RIB_HALF)
            own = pair(owner, 23, 7, None)[0].blended(x, y, "soft")
            soft = f.blended(x, y, "soft")
            np.testing.assert_allclose(soft[:2], field.FINISHES["finished"].soft, err_msg="%s: cut by the frame" % owner)
            np.testing.assert_allclose(soft[2:], own[2:], err_msg="%s: its own past it" % owner)
            np.testing.assert_allclose(mesh.at_necks(f, x, y), [1.0, 1.0, 0.0, 0.0], atol=1e-9, err_msg=owner)

    def test_a_necks_face_never_stands_back_into_its_band(self):
        def faces():
            for said, parts, x, line in caves(WINDOW):
                v = parts["walls"][0]
                off = np.abs(v[:, 0] - x)
                for hand in (-1.0, 1.0):
                    out = hand * (-v[:, 2] - line)
                    near = (out > 0.0) & (out < 1.8) & (v[:, 1] > 0.3) & (v[:, 1] < 3.0)
                    for lo in np.arange(2.6, 6.0, 0.5):
                        yield said, out[near & (off >= lo) & (off < lo + 0.5)]

        with mock.patch.object(mesh, "at_necks", mesh.on_neck):
            flat = list(faces())
        for (said, rough), (_said, straight) in zip(faces(), flat, strict=True):
            if len(rough) and len(straight):
                self.assertGreaterEqual(float(rough.min()), float(straight.min()) - 0.05, said)

    def test_wall_art_dresses_only_the_face_it_hangs_on(self):
        def made(sides):
            a, b = room(1, 23, 7, owner="natural", ceiling=6.0), room(2, 23, 8, owner="natural", ceiling=6.0)
            a.art_sides = sides
            b.art_sides = sides and ("east",)
            return StoreyField(place([a, b], [("1", "2")]), 0), a.centre[0], a.centre[1] + a.half[1]

        (f, x, line), (bare, _x, _line) = made(("north",)), made(())
        xs, ys = np.full(3, x), line + np.array([-RIB_HALF, 0.0, RIB_HALF])
        dressed, plain = f.blended(xs, ys, "soft"), bare.blended(xs, ys, "soft")
        finished = field.FINISHES["finished"].soft
        share = (dressed - plain) / (finished - plain)
        self.assertGreater(float(share[0]), 0.8, "the face the art hangs on")
        self.assertAlmostEqual(float(share[2]), 0.0, places=3, msg="the other face of the band")

    def test_a_neck_away_from_its_opening_is_as_uneven_as_its_rooms_are(self):
        for x, y in SPOTS:
            swell = {}
            for owner in OWNERS:
                f, cx, line = pair(owner, x, y, WINDOW)
                along = cx + np.linspace(-7.0, 7.0, 57)
                swell[owner] = f.neck_swell(along, np.full(len(along), line))
                self.assertEqual(float(np.max(swell[owner][np.abs(along - cx) <= WINDOW["width"] / 2.0])), 0.0, owner)
            self.assertGreater(float(np.ptp(swell["natural"])), 0.4, (x, y))
            self.assertLess(float(np.ptp(swell["finished"])), 0.15, (x, y))

    def test_a_necks_swell_never_closes_a_seated_ways_opening(self):
        p = one_way("down", "hole", at=(6.0, 3.0))
        p.rooms["5"] = room(5, 11, 10)
        p.links.append(("1", "5", "open", R.walking_path(p.rooms["1"], p.rooms["5"])))
        p.windows = [("1", "east", WINDOW, "5"), ("5", "west", dict(WINDOW, at=[-8.0, 0.0]), "1")]
        ways.seat({0: StoreyField(p, 0)}, p)
        f = StoreyField(p, 0)
        cx, cy = p.rooms["1"].centre
        x, y = (side.ravel() for side in np.meshgrid(np.linspace(cx - 12.0, cx + 12.0, 241), np.linspace(cy - 12.0, cy + 12.0, 241)))
        opening = nearest(rect_rows, f.shapes.collars, x, y) <= 0.0
        self.assertTrue(opening.any())
        self.assertEqual(float(np.max(f.neck_swell(x[opening], y[opening]))), 0.0)

    def test_a_figure_walks_through_every_opening(self):
        for window in (WINDOW, dict(WINDOW, width=2.8), None):
            for said, parts, x, y in caves(window):
                for height in (0.6, 1.2, 1.7):
                    for hand in (-1.0, 1.0):
                        self.assertGreaterEqual(half_open(parts, x, y, height, hand), 1.1, "%s at %.1f" % (said, height))

    def test_the_hollow_stays_closed_round_an_opening(self):
        for window in (WINDOW, None):
            for owner in OWNERS:
                a, b = room(1, 10, 10, owner=owner), room(2, 10, 11, owner=owner)
                p = place([a, b], [("1", "2")])
                if window is not None:
                    p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
                f = StoreyField(p, 0)
                self.assertEqual(sum(len(e) for e in mesh.loose_edges(f, mesh.build(f))), 0, owner)


class Split(unittest.TestCase):
    def test_a_split_mesh_stays_whole_and_its_loops_in_order(self):
        xs, ys = np.meshgrid(np.arange(5.0), np.arange(4.0))
        pts = np.stack([xs.ravel(), ys.ravel()], axis=1)
        tri = []
        for j in range(3):
            for i in range(4):
                a = j * 5 + i
                tri += [(a, a + 1, a + 6), (a, a + 6, a + 5)]
        tri = np.array(tri)
        loop = np.array([0, 1, 2, 3, 4, 9, 14, 19, 18, 17, 16, 15, 10, 5])
        cell = np.zeros((len(tri), 1), np.int64)
        for reach in (0.0, 1.0, 2.5, 9.0):
            made, faces, _cell, loops, parents = outline.split(pts, tri, cell, [loop], lambda x, y, length: x + y < reach)
            np.testing.assert_allclose(made[len(pts):], (made[parents[:, 0]] + made[parents[:, 1]]) / 2.0)
            x, y = made[faces, 0], made[faces, 1]
            twice = untangle.areas(x, y)
            self.assertGreater(float(twice.min()), 0.0, reach)
            self.assertAlmostEqual(float(twice.sum()) / 2.0, 12.0, msg=reach)
            sides = [(int(t[i]), int(t[(i + 1) % 3])) for t in faces for i in range(3)]
            edge = {(a, b) for a, b in sides if (b, a) not in sides}
            ring = loops[0].tolist()
            self.assertEqual(edge, set(zip(ring, ring[1:] + ring[:1])), reach)
            self.assertEqual([k for k in ring if k < len(pts)], loop.tolist(), reach)


class PartedFloors(unittest.TestCase):
    def test_the_ground_never_climbs_to_a_neighbour_behind_rock(self):
        for owner in OWNERS:
            a, b, c = room(1, 10, 10, owner=owner), room(2, 11, 10, owner=owner), room(3, 11, 11, owner=owner)
            b.floor = c.floor = 9.2
            p = place([a, b, c], [("2", "3")])
            p.ribs = [("1", "2", R.shared_side(a, b))]
            f = StoreyField(p, 0)
            y = np.full(5, a.centre[1])
            line = a.centre[0] + a.half[0]
            beside = line - np.linspace(0.9, 3.0, 5)
            self.assertLess(float(np.abs(mesh.heights(f, beside, y)[0]).max()), 0.3, owner)
            beyond = line + np.linspace(0.9, 3.0, 5)
            self.assertGreater(float(mesh.heights(f, beyond, y)[0].min()), 8.9, owner)
            self.assertEqual(sum(len(e) for e in mesh.loose_edges(f, mesh.build(f))), 0, owner)

    def test_a_way_between_floors_a_storey_apart_is_a_slope(self):
        for owner in OWNERS:
            a, b = room(1, 10, 10, owner=owner), room(2, 10, 11, owner=owner)
            b.floor = 4.6
            f = StoreyField(place([a, b], [("1", "2")]), 0)
            y = np.arange(a.centre[1], b.centre[1] + 0.01, 0.5)
            ground = mesh.heights(f, np.full(len(y), a.centre[0]), y)[0]
            self.assertLessEqual(float(np.abs(np.diff(ground)).max()) / 0.5, mesh.WALK_GRADE + 0.05, owner)


class IntoBuilt(unittest.TestCase):
    def test_a_way_into_a_built_room_is_not_narrowed_by_the_smoothing(self):
        for x, y in SPOTS:
            for owner in OWNERS:
                cave, hall = room(1, x, y, owner=owner), room(2, x, y + 1, name="Hewn Halls", owner="built")
                p = place([cave, hall])
                p.stubs.append(("1", R.STEP["north"], "open", "2"))
                parts = mesh.build(StoreyField(p, 0))
                self.assertGreaterEqual(wide(parts, cave.centre[0], cave.centre[1] + cave.half[1], 1.2), 2.4, "%s at %s" % (owner, (x, y)))


if __name__ == "__main__":
    unittest.main()
