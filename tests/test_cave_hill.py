"""The rock over a cave beside an open room, on made-up rooms: seen from outside it closes over the hollow's roof and leaves the mouth open (FIX.1924).

    python3 -m pytest -q tests/test_cave_hill.py
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import joins, mesh, mouths  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room, segment_hits  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))
SIDES = ((0, -1), (0, 1), (1, 0), (-1, 0))
MAP_PARTS = ("floor", "walls", "rim", "cap", "bed")
HIGH = 7.0
EYE = 1.55
BROKEN = 0.25
WIDER = 2.0
REACH_STEP = 0.1
SEAM = 0.15


def beside_the_open(x, y, side=(0, -1), owner="natural", sky="open", way=True):
    cave = room(1, x, y, owner=owner, ceiling=HIGH)
    lake = R.Room("2", "Lake", "SHALLOW", x + side[0] - 0.5, y + side[1] - 0.5, 1.0, 1.0, 0, 0.0, "", "built", False, sky=sky)
    p = place([cave, lake])
    if way:
        p.stubs.append(("1", side, "open", "2"))
    return StoreyField(p, 0)


def hits(part, start, end):
    v, tri = part[0], np.asarray(part[-1]).reshape(-1, 3)
    return len(tri) > 0 and bool(np.any(segment_hits(start, end, v, tri)))


def word_of(side):
    return next(word for word, step in R.STEP.items() if step == side)


def mouth(x, y, side=(0, -1), owner="natural", to="open", window=None, land=None, **more):
    f = beside_the_open(x, y, side, owner, to)
    place_, cave = f.place, f.place.rooms["1"]
    for name, value in more.items():
        if name == "drawn":
            place_.drawn.add(("1", side))
        elif name == "hidden":
            place_.stubs.clear()
            place_.secrets.append(("1", side, word_of(side), "2"))
        elif name == "way_to":
            place_.stubs[0] = ("1", side, "open", value)
        else:
            setattr(cave, name, value)
    if window is not None:
        place_.windows = [("1", word_of(side), window, "2")]
    if land is not None:
        place_.rooms["2"].terrain = land
    return StoreyField(place_, 0)


def frame_of(f, side):
    """(the way's point on the side, out into the open room, along the side), as the mesh's points (x, height, -y)."""
    at = R.side_point(f.place.rooms["1"], side)
    return np.array([at[0], 0.0, -at[1]]), np.array([side[0], 0.0, -side[1]], float), np.array([side[1], 0.0, side[0]], float)


def met(parts, start, end):
    """(how far along start -> end, the front's side of it) of every triangle the segment passes through."""
    found = []
    for name, (v, _n, tri) in parts.items():
        for p, q, r in v[tri[segment_hits(start, end, v, tri)]]:
            front = -np.cross(q - p, r - p)
            run = float(np.dot(end - start, front))
            found.append((float(np.dot(p - start, front) / run), run < 0.0, name))
    return sorted(found)


def clear_width(parts, f, side, height):
    middle, out, along = frame_of(f, side)
    walls = {name: part for name, part in parts.items() if name != "floor"}
    total = 0.0
    for hand in (-1.0, 1.0):
        reach = 0.0
        while reach < 8.0 and not met(walls, middle + along * hand * reach + out * 1.8 + [0.0, height, 0.0],
                                      middle + along * hand * reach - out * 0.9 + [0.0, height, 0.0]):
            reach += REACH_STEP
        total += reach
    return total


def hollow_width(parts, f, side, height, deep):
    """How wide the cave's hollow is `deep` units inside the side, from the way to its first wall either hand."""
    middle, out, along = frame_of(f, side)
    walls = {name: part for name, part in parts.items() if name != "floor"}
    at = middle - out * deep + [0.0, height, 0.0]
    return sum(8.0 * next((row[0] for row in met(walls, at, at + along * hand * 8.0)), 1.0) for hand in (-1.0, 1.0))


def reach_out(v, tri, middle, out):
    """How far out of the side the triangles stand over the ground."""
    ends = np.concatenate([v[tri[:, pair]] for pair in ([0, 1], [1, 2], [2, 0])])
    ends = ends[(ends[:, :, 1] > 0.0).any(axis=1)]
    low, high = ends[:, :, 1].min(axis=1), ends[:, :, 1].max(axis=1)
    first = ends[np.arange(len(ends)), ends[:, :, 1].argmin(axis=1)]
    last = ends[np.arange(len(ends)), ends[:, :, 1].argmax(axis=1)]
    ground = first + (last - first) * (np.maximum(-low, 0.0) / np.maximum(high - low, 1e-9))[:, None]
    return float(max(((ground - middle) @ out).max(), ((last - middle) @ out).max()))


def clear_height(parts, f, side):
    middle, out, _along = frame_of(f, side)
    rock = {name: part for name, part in parts.items() if name != "floor"}
    return next(h for h in np.arange(0.4, 12.0, 0.05) if met(rock, middle + out * 1.8 + [0.0, h, 0.0], middle - out * 2.5 + [0.0, h, 0.0]))


def same(one, other):
    return sorted(one) == sorted(other) and all(one[name][i].shape == other[name][i].shape and np.array_equal(one[name][i], other[name][i])
                                                for name in one for i in (0, 2))


def plain(f):
    with mock.patch.object(R, "natural_mouth", return_value=False):
        return mesh.build(f)


def roof_seen(parts, eye, names):
    """The ceiling's points no front of the parts `names` stands before, seen from `eye`."""
    corners = np.concatenate([parts[name][0][parts[name][-1]] for name in names])
    out = -np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    corners = corners[np.einsum("ij,ij->i", out, eye - corners[:, 0]) > 0.0]
    v, tri = corners.reshape(-1, 3), np.arange(3 * len(corners)).reshape(-1, 3)
    points = parts["ceiling"][0][np.unique(parts["ceiling"][-1])][::5]
    return [at for at in points if not np.any(segment_hits(eye, eye + (at - eye) * 0.995, v, tri))]


class Hill(unittest.TestCase):
    def cases(self):
        for x, y in SPOTS:
            for side in SIDES:
                for owner in ("natural", "rough"):
                    f = beside_the_open(x, y, side, owner)
                    yield (x, y, side, owner), f, mesh.build(f), side

    def test_the_rock_closes_over_the_roof_beside_an_open_room(self):
        for said, _f, parts, _side in self.cases():
            v, _n, tri = parts["ceiling"]
            middles = v[tri].mean(axis=1)[::7]
            for at in middles:
                self.assertTrue(hits(parts["hill"], at + [0.0, 0.01, 0.0], at + [0.0, 60.0, 0.0]), (said, at))

    def test_the_mouth_stays_open(self):
        for said, f, parts, _side in self.cases():
            cave, lake = f.place.rooms["1"], f.place.rooms["2"]
            start = np.array([lake.centre[0], EYE, -lake.centre[1]])
            end = np.array([cave.centre[0], EYE, -cave.centre[1]])
            self.assertFalse(hits(parts["hill"], start, end), said)

    def test_no_roof_is_seen_from_an_open_room_the_cave_has_no_way_into(self):
        bare = 0
        for x, y in SPOTS:
            for side in SIDES:
                f = beside_the_open(x, y, side, way=False)
                parts, lake = mesh.build(f), f.place.rooms["2"]
                eye = np.array([lake.centre[0], EYE, -lake.centre[1]])
                bare += len(roof_seen(parts, eye, ("walls", "walls_high", "ceiling", "rim", "cap")))
                self.assertEqual(len(roof_seen(parts, eye, ("walls", "walls_high", "ceiling", "rim", "cap", "hill"))), 0, (x, y, side))
        self.assertGreater(bare, 100)

    def test_no_hill_stands_where_nobody_looks_from_outside(self):
        self.assertNotIn("hill", mesh.build(StoreyField(place([room(1, 10, 10, ceiling=HIGH)]), 0)))
        self.assertNotIn("hill", mesh.build(beside_the_open(10, 10, sky="roofed")))

    def test_the_map_view_keeps_its_parts(self):
        for x, y in SPOTS:
            parts = plain(beside_the_open(x, y))
            with mock.patch.object(mesh, "open_rooms", return_value=[]):
                bare = plain(beside_the_open(x, y))
            for name in MAP_PARTS:
                np.testing.assert_array_equal(parts[name][0], bare[name][0], name)
                np.testing.assert_array_equal(parts[name][-1], bare[name][-1], name)


KIT = {"at": [0.0, 8.0], "depth": 0.5, "height": 3.65, "near": 0.127, "width": 2.0}
WIDE = {**KIT, "height": 4.4, "width": 5.2}
LEFT = (("drawn", {"drawn": True}), ("tree", {"tree": ("wood", "wood")}), ("under the open sky", {"sky": "open"}), ("hidden", {"hidden": True}))


class NaturalMouth(unittest.TestCase):
    def cases(self, **more):
        for x, y in SPOTS:
            for side in SIDES:
                for owner in ("natural", "rough"):
                    f = mouth(x, y, side, owner, **more)
                    yield (x, y, side, owner), f, mesh.build(f), side

    def test_the_rule_takes_land_under_the_open_sky_and_nothing_else(self):
        f = mouth(10, 10)
        self.assertTrue(R.natural_mouth(f.place, "1", "2", (0, -1)))
        for said, more in (("drawn", {"drawn": True}), ("tree", {"tree": ("wood", "wood")}), ("under the open sky", {"sky": "open"}),
                           ("trunk", {"trunk": (True, (1.0, 0.0)), "ground": ("earth", "earth")}), ("covered neighbour", {"to": "roofed"}), ("way past no land", {"way_to": "9"})):
            f = mouth(10, 10, **more)
            self.assertFalse(R.natural_mouth(f.place, "1", more.get("way_to", "2"), (0, -1)), said)

    def test_a_way_the_rule_leaves_keeps_its_mesh(self):
        for said, more in LEFT:
            f = mouth(10, 10, **more)
            self.assertTrue(same(mesh.build(f), plain(mouth(10, 10, **more))), said)
        self.assertFalse(same(mesh.build(mouth(10, 10)), plain(mouth(10, 10))))

    def test_the_face_is_broken_rock_not_a_panel_on_the_side(self):
        for said, f, parts, side in self.cases():
            middle, out, _along = frame_of(f, side)
            v, _n, tri = parts["hill"]
            proud = (v[tri] - middle) @ out
            line = next(m.line for m in mouths.mouths_of(f))
            along = mouths.place_of(line, v)[0]
            standing = ((along[tri] > 1e-6) & (along[tri] < line.length - 1e-6)).all(axis=1) & (v[tri][:, :, 1] > 0.0).any(axis=1)
            self.assertEqual(int((np.abs(proud) < 1e-4).all(axis=1).sum()), 0, said)
            near = proud[np.abs(proud).max(axis=1) < 1.5]
            self.assertGreater(float(near.max() - near.min()), 0.2, said)
            ends = np.minimum(along[tri], line.length - along[tri]).min(axis=1) < mouths.END_FADE
            self.assertLess(float(proud[standing & ~ends].max()), joins.RELIEF + joins.PROUD + 1e-6, said)
            old, _n, used = plain(f)["hill"]
            self.assertLess(reach_out(v, tri[standing], middle, out), reach_out(old, used, middle, out) + joins.PROUD + 1e-6, said)

    def test_the_face_stands_out_unevenly_along_the_side(self):
        for said, f, parts, _side in self.cases():
            line = mouths.mouths_of(f)[0].line
            stands = []
            for at in np.arange(mouths.END_FADE, line.length - mouths.END_FADE + 0.01, 0.2):
                found = met({"hill": parts["hill"]}, *mouths.standing(line, np.array([at, at]), np.array([1.0, 1.0]), np.array([-3.0, mouths.CUT])))
                stands += [row[0] * (3.0 + mouths.CUT) for row in found[:1]]
            self.assertGreater(len(stands), 10, said)
            self.assertGreater(max(stands) - min(stands), BROKEN, said)

    def test_the_face_and_the_ground_through_the_mouth_reach_the_open_rooms_bed(self):
        for land, wet in (("SHALLOW", True), ("FIELD", False)):
            for said, f, parts, _side in self.cases(land=land):
                m = mouths.mouths_of(f)[0]
                self.assertEqual(m.over.wet, wet)
                bed = m.over.floor - (mesh.WATER_DEPTH if wet else 0.0)
                past = {}
                for name in ("hill", "floor"):
                    v = parts[name][0][np.unique(parts[name][-1])]
                    along, deep = mouths.place_of(m.line, v)
                    past[name] = v[(deep < -joins.RELIEF - joins.PROUD + 1e-6) & (deep > -mouths.DEEP) & (along > mouths.END_FADE) & (along < m.line.length - mouths.END_FADE), 1]
                    self.assertGreater(len(past[name]), 3, (said, land, name))
                self.assertLess(float(past["hill"].max()), bed, (said, land))
                self.assertLess(float(np.abs(past["floor"] - bed).max()), 0.05, (said, land))

    def test_no_sight_line_from_outside_finds_the_back_of_the_rock(self):
        for said, f, parts, side in self.cases():
            middle, out, along = frame_of(f, side)
            eye = middle + out * 7.0 + [0.0, EYE, 0.0]
            for off in np.arange(-4.0, 4.1, 0.5):
                for height in np.arange(0.3, 6.0, 0.4):
                    found = met(parts, eye, eye + (middle + along * off - out * 1.5 + [0.0, height, 0.0] - eye) * 1.3)
                    self.assertTrue(not found or found[0][1], (said, round(float(off), 1), round(float(height), 1), found[:1]))

    def test_the_way_stays_free_to_walk_and_narrows_to_its_crown(self):
        for x, y in SPOTS:
            for window in (None, KIT, WIDE):
                f = mouth(x, y, window=window)
                if window:
                    self.assertEqual([(2.0 * w.half, w.height) for w in mouths.mouths_of(f)[0].windows], [(window["width"], window["height"])])
                parts, today = mesh.build(f), plain(mouth(x, y, window=window))
                for height in np.arange(0.4, 4.0, 0.4):
                    free = clear_width(today, f, (0, -1), height)
                    least = min(free, window["width"] if window else free) - 2.0 * REACH_STEP - 1e-6
                    self.assertGreaterEqual(clear_width(parts, f, (0, -1), height), least, (x, y, window and window["width"], height))
                self.assertGreaterEqual(clear_height(parts, f, (0, -1)), min(clear_height(today, f, (0, -1)), window["height"] if window else 99.0) - 0.05 - 1e-6,
                                        (x, y, window and window["width"]))
            f = mouth(x, y)
            parts = mesh.build(f)
            crown = next((h for h in np.arange(2.0, 9.0, 0.2) if clear_width(parts, f, (0, -1), h) < 0.05), None)
            self.assertIsNotNone(crown, (x, y))
            self.assertLess(clear_width(parts, f, (0, -1), crown - 0.2), clear_width(parts, f, (0, -1), 1.2) - 0.4, (x, y))

    def test_a_mouth_is_as_wide_as_a_hollow_wider_than_its_way(self):
        side = (0, 1)
        f = mouth(610, -82, side, reach={"n": 8.0}, height=0.6, south=-82.1)
        parts, wide = mesh.build(f), 2.0 * f.place.rooms["1"].way + WIDER
        for height in np.arange(1.2, 3.7, 0.4):
            hollow, free = hollow_width(parts, f, side, height, mouths.CUT + 0.05), clear_width(parts, f, side, height)
            self.assertGreater(hollow, wide, height)
            self.assertGreater(free, max(wide, 0.8 * hollow), height)

    def test_a_mouth_no_edge_of_the_hollow_crosses_is_an_error(self):
        with mock.patch.object(mouths, "shortened", lambda parts, *_given: (parts, [])):
            with self.assertRaisesRegex(ValueError, "room 1, side south, onto room 2"):
                mesh.build(mouth(10, 10))
            f = StoreyField(mouth(10, 10).place, 0, window=(150.0, 150.0, 170.0, 170.0))
            self.assertIn("hill", mesh.build(f))

    def test_the_cut_leaves_an_edge_on_the_side_past_the_sides_end(self):
        line = joins.Side((0.0, 0.0, 4.0, 0.0), (0, -1))
        v = np.array([[-1.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [0.0, 0.0, 1.0]])
        deep = mouths.place_of(line, v)[1]
        self.assertLess(deep[2] * deep[3], 0.0)
        (points, _kept), cuts = mouths.cut_box((v, np.array([[0, 1, 2], [1, 0, 3]])), mouths.before(line, 0.0))
        on_side = [mouths.place_of(line, points[[a, b]])[0] for plane, a, b in cuts if plane == 0]
        self.assertEqual([sorted(np.round(at, 6).tolist()) for at in on_side], [[0.0, 1.0]])

    def test_the_front_runs_on_into_the_hill_beside_it(self):
        for said, f, parts, _side in self.cases():
            line = next(m.line for m in mouths.mouths_of(f))
            v, _n, tri = parts["hill"]
            along, deep = mouths.place_of(line, v)
            plan = np.stack([along, v[:, 1], -deep], axis=1)
            for axis, at, over in ((0, 0.0, np.arange(0.1 - mouths.PAST, mouths.DEEP, 0.1)), (0, line.length, np.arange(0.1 - mouths.PAST, mouths.DEEP, 0.1)),
                                   (1, mouths.DEEP, np.arange(0.1, line.length, 0.1))):
                near, far = (np.maximum(mouths.crossing_heights(plan, tri, axis, at + by, over), 0.0) for by in (-0.004, 0.004))
                self.assertLess(float(np.abs(near - far).max()), SEAM, (said, axis, at))

    def test_the_hollow_stays_closed_where_the_mouths_cut_lines_run_on_through_the_cave(self):
        for x, y in SPOTS:
            for side in SIDES:
                back = [room(k + 2, x - side[0] * k + 0.5 * abs(side[1]), y - side[1] * k + 0.5 * abs(side[0]), ceiling=HIGH) for k in (1, 2)]
                lake = R.Room("2", "Lake", "SHALLOW", x + side[0] - 0.5, y + side[1] - 0.5, 1.0, 1.0, 0, 0.0, "", "built", False, sky="open")
                p = place([room(1, x, y, ceiling=HIGH), *back, lake], [("1", "3"), ("3", "4")])
                p.stubs.append(("1", side, "open", "2"))
                f = StoreyField(p, 0)
                self.assertTrue(mouths.mouths_of(f), (x, y, side))
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, mesh.build(f))], [0, 0], (x, y, side))

    def test_two_openings_on_one_side_keep_the_rock_between_them(self):
        f = mouth(10, 10)
        line = mouths.mouths_of(f)[0].line
        turn = np.linspace(np.pi, 0.0, 15)
        middles = (5.0, 11.0)
        chains = [mouths.standing(line, at + 1.3 * np.cos(turn), 3.0 * np.sin(turn), np.full(len(turn), mouths.CUT)) for at in middles]
        mouths_of = mouths.mouths_of
        with mock.patch.object(mouths, "mouths_of", lambda f: [m._replace(ways=middles, windows=(mouths.Window(1.3, None),) * 2) for m in mouths_of(f)]), \
                mock.patch.object(mouths, "shortened", lambda parts, *_given: (dict(parts), chains)):
            parts = mesh.build(f)

        def rock(at, height):
            ends = mouths.standing(line, np.array([at, at]), np.array([height, height]), np.array([-3.0, mouths.CUT - 0.01]))
            return bool(met({"hill": parts["hill"]}, *ends))

        for height in (0.4, 1.2, 1.8):
            self.assertEqual([rock(at, height) for at in (5.0, 8.0, 11.0)], [False, True, False], height)


if __name__ == "__main__":
    unittest.main()
