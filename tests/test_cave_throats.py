import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30))
OWNERS = ("natural", "rough", "finished")
WINDOW = {"at": [0.0, 8.0], "depth": 0.5, "height": 3.4, "near": 0.127, "width": 4.0}
ROCK = ("walls", "walls_high", "ceiling")


def caves(window):
    for owner in OWNERS:
        for x, y in SPOTS:
            a, b = room(1, x, y, owner=owner, ceiling=6.0), room(2, x, y + 1, owner=owner, ceiling=6.0)
            p = place([a, b], [("1", "2")])
            if window is not None:
                p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
            f = StoreyField(p, 0)
            yield "%s at %s" % (owner, (x, y)), mesh.build(f), a.centre[0], a.centre[1] + a.half[1]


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
