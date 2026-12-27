"""A cave wall's head stands over its foot, the ground under its roof, and a small hole's edge runs once round it, on made-up rooms (FEAT.776).

    python3 -m pytest -q tests/test_cave_heads.py
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, step, ways  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402
from tests.test_cave_shell_ways import cave  # noqa: E402

SPOTS = ((10, 10), (23, 7), (41, 30), (57, 18), (12, 44))
CLIMBS = ((-5.0, -7.5), (5.0, -7.5), (7.5, 5.0), (-7.5, 5.0))


def climbing(x, y, climb, owner="natural"):
    r = room(1, x, y, owner=owner, chamber=False, tight=True)
    (cx, cy), (dx, dy) = r.centre, climb
    p = place([r])
    p.passages = [("1", "9", (cx + dx * 0.25, cy + dy * 0.25, 0.0), (cx + dx * 1.3, cy + dy * 1.3, 5.4))]
    return p


def least_wall(f):
    """How far the lowest head of the storey's walls stands over its foot."""
    held = []
    real = mesh.hollow

    def seen(f, pts, tri, mouths, feet, heads, over, seed):
        held.extend(float((head[:, 1] - foot[:, 1]).min()) for foot, head in zip(feet, heads, strict=True))
        return real(f, pts, tri, mouths, feet, heads, over, seed)

    with mock.patch.object(mesh, "hollow", seen):
        parts = mesh.build(f)
    return min(held), parts


class Heads(unittest.TestCase):
    def test_a_wall_beside_a_steep_side_passage_ends_over_the_ground_it_stands_on(self):
        for x, y in SPOTS:
            for climb in CLIMBS:
                f = StoreyField(climbing(x, y, climb), 0)
                least, parts = least_wall(f)
                self.assertGreater(least, 0.1, (x, y, climb))
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0], (x, y, climb))

    def test_a_level_caves_heads_stand_where_the_roof_is(self):
        for x, y in SPOTS:
            f = StoreyField(place([room(1, x, y)]), 0)
            loop = mesh.plan_of(f)[7][0]
            px, py, nx, ny = mesh.faced(f, loop, np.ones(len(loop), bool), np.arange(len(loop)))[:4]
            line = mesh.unparted_line(f, px, py, nx, ny)
            np.testing.assert_allclose(mesh.standing(f, line, mesh.SEED)[1], 0.0, atol=1e-9)

    def test_the_ground_heaps_no_higher_than_the_roof_lets_it(self):
        lowest = np.inf
        for x in range(10, 60, 3):
            f = StoreyField(place([room(1, x, 11, chamber=False, tight=True)]), 0)
            gx, gy = (axis.ravel() for axis in np.meshgrid(np.arange(-3.0, 3.1, 0.5), np.arange(-3.0, 3.1, 0.5)))
            (cx, cy), (hx, hy) = f.members[0].centre, f.members[0].half
            for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                px, py = cx + sx * (hx + 3.0) + gx, cy + sy * (hy + 3.0) + gy
                ground = mesh.floor_field(f, px, py, np.zeros(px.shape), mesh.SEED)
                lowest = min(lowest, float((mesh.heights(f, px, py)[1] - ground).min()))
        self.assertGreater(lowest, 0.1)

    def test_the_room_to_lean_grows_no_faster_than_the_wall_runs(self):
        turn = np.linspace(0.0, 2.0 * np.pi, 40, endpoint=False)
        px, py = 8.0 * np.cos(turn), 8.0 * np.sin(turn)
        room_ = np.full(40, np.inf)
        room_[0], room_[17] = 0.4, 3.0
        even = mesh.evened(px, py, room_)
        step_ = np.hypot(np.roll(px, -1) - px, np.roll(py, -1) - py)
        self.assertTrue((np.abs(np.roll(even, -1) - even) <= step_ + 1e-9).all())
        self.assertTrue((even <= room_).all())
        self.assertAlmostEqual(float(even[0]), 0.4)
        self.assertAlmostEqual(float(even[17]), 3.0)
        np.testing.assert_array_equal(mesh.evened(px, py, np.full(40, np.inf)), np.inf)


class SmallHoles(unittest.TestCase):
    BOXES = tuple((x, y, x + 0.6, y + 0.6) for x in np.arange(80.0, 96.0, 1.7) for y in np.arange(150.0, 166.0, 1.9))

    def test_a_small_holes_outline_is_seen_whole_from_its_middle(self):
        for box in self.BOXES:
            mx, my = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
            for turn in np.linspace(0.0, 2.0 * np.pi, 24, endpoint=False):
                out = np.arange(0.0, 1.2, 0.02)
                deep = ways.opening_field(mx + np.cos(turn) * out, my + np.sin(turn) * out, box)
                self.assertLess(deep[0], 0.0, box)
                self.assertEqual(int((np.diff((deep >= 0.0).astype(int)) != 0).sum()), 1, (box, turn))

    def test_a_wide_openings_edge_wanders_as_far_as_ever(self):
        box, seen = (80.0, 150.0, 83.0, 153.0), []
        for x in np.arange(0.0, 60.0, 0.37):
            at = (box[0] + x, box[1] + x, box[2] + x, box[3] + x)
            seen.append(float(ways.opening_field(np.array([at[2]]), np.array([(at[1] + at[3]) / 2.0]), at)[0]))
        self.assertGreater(max(seen), 0.7 * ways.OPENING_WOBBLE)
        self.assertLess(min(seen), -0.7 * ways.OPENING_WOBBLE)

    def test_a_cave_with_a_small_hole_is_closed_round_it(self):
        for at, half in (((0.0, 3.5), 0.3), ((2.5, 2.0), 0.3), ((-3.0, -1.5), 0.3), ((5.0, 4.0), 0.3), ((-0.86, 1.87), 0.25)):
            p = cave("down", "hole", at=at)
            spot = p.way_spots[("1", "down")]
            spot.update(size=[2.0 * half] * 2, footprint_off=[-half] * 2 + [half] * 2, opening_off=[-half] * 2 + [half] * 2)
            f = StoreyField(p, 0)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, p, 0))], [0, 0], at)

    def test_two_triangles_back_to_back_bound_nothing_and_go(self):
        v = np.array([(0.0, 3.0, 0.0), (2.0, 3.0, 0.0), (0.0, 3.0, 2.0), (2.001, 3.001, 0.0), (5.0, 3.0, 5.0)])
        flap, twice, other = [(0, 1, 2), (0, 2, 3)], [(0, 1, 2), (0, 3, 2)], (1, 4, 2)
        for tri, left in ((flap + [other], [other]), (twice, twice), ([(0, 1, 2), other], [(0, 1, 2), other]), ([(2, 0, 1), (3, 0, 2)], []),
                          ([(1, 3, 0), (3, 1, 0)], [(1, 3, 0), (3, 1, 0)])):
            kept = ways.without_flaps({"ceiling": (v, v, np.array(tri))})["ceiling"][-1]
            self.assertEqual([tuple(row) for row in kept.tolist()], left, tri)


if __name__ == "__main__":
    unittest.main()
