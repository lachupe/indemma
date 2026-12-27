"""The rock over a cave beside an open room, on made-up rooms: seen from outside it closes over the hollow's roof and leaves the mouth open (FIX.1924).

    python3 -m pytest -q tests/test_cave_hill.py
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room, segment_hits  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))
SIDES = ((0, -1), (0, 1), (1, 0), (-1, 0))
MAP_PARTS = ("floor", "walls", "rim", "cap", "bed")
HIGH = 7.0
EYE = 1.55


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
            parts = mesh.build(beside_the_open(x, y))
            with mock.patch.object(mesh, "open_rooms", return_value=[]):
                bare = mesh.build(beside_the_open(x, y))
            for name in MAP_PARTS:
                np.testing.assert_array_equal(parts[name][0], bare[name][0], name)
                np.testing.assert_array_equal(parts[name][-1], bare[name][-1], name)


if __name__ == "__main__":
    unittest.main()
