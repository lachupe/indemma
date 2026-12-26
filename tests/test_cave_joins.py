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
SHOWN = ("walls", "walls_high")
FRAMED = {"at": [0.0, 8.0], "depth": 0.5, "height": 3.4, "near": 0.127, "width": 2.75}


def joined(owner, x, y, lift=0.0, window=None):
    cave = room(1, x, y, owner=owner)
    hall = R.Room("2", "Hewn Halls", "INDOORS", x - 0.5, y + 0.5, 1.0, 1.0, 0, lift, "dwarven", "built", False)
    p = place([cave, hall])
    p.stubs.append(("1", R.STEP["north"], "open", "2"))
    if window is not None:
        p.windows = [("1", "north", window, "2")]
    parts = mesh.build(StoreyField(p, 0))
    return parts, cave.centre[0], hall.centre[1] - hall.half[1], hall


def points_of(parts, names):
    found = [parts[name][0][parts[name][2]].reshape(-1, 3) for name in names if name in parts]
    return np.concatenate(found)


def reach_open(parts, middle, side, height, hand):
    for off in np.arange(0.0, 6.0, 0.1):
        x = middle + hand * off
        for name in SHOWN:
            if name in parts:
                v, _n, tri = parts[name]
                if C.segment_hits((x, height, -(side + 0.6)), (x, height, -(side - 0.9)), v, tri).any():
                    return float(off)
    return 6.0


def width_open(parts, middle, side, height):
    return sum(reach_open(parts, middle, side, height, hand) for hand in (-1.0, 1.0))


class Joins(unittest.TestCase):
    def every(self, **more):
        for owner in OWNERS:
            for x, y in SPOTS:
                yield "%s at %s" % (owner, (x, y)), joined(owner, x, y, **more)

    def test_the_rock_beside_an_opening_is_broken_not_a_flat_slab(self):
        for said, (parts, middle, side, _hall) in self.every():
            v = points_of(parts, SHOWN)
            deep = side + v[:, 2]
            face = v[(np.abs(deep) < 0.3) & (np.abs(v[:, 0] - middle) < 7.0) & (np.abs(v[:, 0] - middle) > 3.0) & (v[:, 1] > 0.2) & (v[:, 1] < 4.0)]
            off = side + face[:, 2]
            self.assertGreater(float(off.max() - off.min()), 0.2, said)
            self.assertGreater(float(off.min()), -0.3, "%s: the rock stands too far into the built room" % said)

    def test_the_opening_narrows_to_its_crown(self):
        for said, (parts, middle, side, _hall) in self.every():
            crown = next((h for h in np.arange(2.0, 6.0, 0.1) if width_open(parts, middle, side, h) < 0.05), None)
            self.assertIsNotNone(crown, "%s: the opening has no crown" % said)
            self.assertLess(width_open(parts, middle, side, crown - 0.2), width_open(parts, middle, side, 1.2) - 0.4, said)

    def test_the_way_stays_free_to_walk(self):
        plain = dict(self.every(window=dict(FRAMED, width=6.0)))
        for said, (parts, middle, side, _hall) in self.every():
            for height in (0.4, 1.2, 1.8):
                for hand in (-1.0, 1.0):
                    least = min(1.1, reach_open(plain[said][0], middle, side, height, hand) - 0.15)
                    self.assertGreaterEqual(reach_open(parts, middle, side, height, hand), least, "%s at %.1f up" % (said, height))

    def test_the_ground_reaches_the_side_across_the_opening(self):
        for window in (None, FRAMED):
            for said, (parts, middle, side, _hall) in self.every(window=window):
                v, _n, tri = parts["floor"]
                low, high = -reach_open(parts, middle, side, 0.4, -1.0), reach_open(parts, middle, side, 0.4, 1.0)
                for x in np.linspace(low, high, 9):
                    for deep in (0.03, 0.2, 0.6, 1.2):
                        hit = C.segment_hits((middle + x, 0.5, -(side - deep)), (middle + x, -0.3, -(side - deep)), v, tri)
                        self.assertTrue(hit.any(), "%s: no ground %.2f in, %.1f along" % (said, deep, x))

    def test_a_side_with_a_doorway_of_its_own_keeps_the_plain_cut_behind_it(self):
        for said, (parts, middle, side, _hall) in self.every(window=FRAMED):
            v = points_of(parts, SHOWN)
            self.assertGreaterEqual(float((side + v[:, 2])[np.abs(v[:, 0] - middle) < 7.0].min()), 0.0, "%s: rock before the doorway" % said)
            self.assertGreaterEqual(width_open(parts, middle, side, 1.2), FRAMED["width"], said)

    def test_the_sill_never_climbs_the_rock_beside_the_opening(self):
        from bake.cave_shell import joins

        def ground(x, y):
            return np.where(np.abs(x - 6.0) < 1.0, 0.0, 3.0 * (np.abs(x - 6.0) - 1.0))

        line = joins.Side((0.0, 0.0, 12.0, 0.0), (0.0, 1.0))
        v, _tri = joins.sill(line, (5.0, 7.0), ground, 0.0)
        self.assertLess(float(v[:, 1].max()), joins.SILL_RISE + 1e-6)
        self.assertGreater(float(v[:, 1].min()), -joins.SILL_DROP - joins.SILL_UNDER - 1e-6)

    def test_the_sill_ends_before_a_shaft_in_the_floor(self):
        from bake.cave_shell import joins

        line, gap = joins.Side((0.0, 0.0, 12.0, 0.0), (0.0, 1.0)), (5.0, 7.0)
        for deep, reaches in ((1.1, True), (0.2, True), (3.0, False)):
            shaft = (5.5, deep, 7.1, deep + 1.8)
            v, _tri = joins.sill(line, gap, lambda x, y: np.zeros(np.shape(x)), 0.0, joins.sill_reach(line, gap, [shaft]))
            self.assertLess(float(-v[:, 2].min()), deep)
            self.assertEqual(joins.sill_reach(line, gap, [shaft]) < joins.SILL_IN, reaches)
        self.assertEqual(joins.sill_reach(line, gap, [(9.0, 0.5, 11.0, 2.0)]), joins.SILL_IN)


if __name__ == "__main__":
    unittest.main()
