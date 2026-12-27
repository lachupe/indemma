# tier: unit
from __future__ import annotations

import unittest

import numpy as np

from bake.planes import channel_meander as cm

ROOMS = {"a": 0.0, "b": 0.0, "c": 0.0, "d": 0.0}
CHANNEL = (4.0, 1.6, 0.6)


def seg(p, q, tag, drop=0.0, channel=CHANNEL):
    return (p, q, 0.0, -drop, 1.0, 1.0, channel, tag)


def worst_turn(path):
    steps = np.diff(path, axis=0)
    steps = steps[np.hypot(steps[:, 0], steps[:, 1]) > 1e-9]
    unit = steps / np.hypot(steps[:, 0], steps[:, 1])[:, None]
    dots = np.clip((unit[:-1] * unit[1:]).sum(axis=1), -1.0, 1.0)
    return float(np.degrees(np.arccos(dots)).max()) if len(dots) else 0.0


def bend():
    return [seg((0.0, 8.0), (8.0, 8.0), ("a", "b")), seg((8.0, 8.0), (8.0, 16.0), ("b", "c"))]


class ChannelCornersTest(unittest.TestCase):
    def test_a_right_angle_between_two_channels_becomes_a_curve(self):
        paths = cm.channel_paths(bend(), ROOMS)
        for path in paths:
            self.assertLessEqual(worst_turn(path), 30.0)
        joined = np.vstack([paths[0], paths[1][1:]])
        self.assertLessEqual(worst_turn(joined), 30.0)

    def test_the_ends_and_the_run_between_rooms_stay(self):
        segs = bend()
        paths = cm.channel_paths(segs, ROOMS)
        self.assertEqual(tuple(paths[0][0]), segs[0][0])
        self.assertEqual(tuple(paths[1][-1]), segs[1][1])
        self.assertTrue(np.allclose(paths[0][-1], paths[1][0]))
        near = cm.path_distance(np.array([[8.0]]), np.array([[8.0]]), paths[0])
        self.assertLess(float(near[0, 0]), CHANNEL[0] / 2.0)

    def test_the_curve_keeps_water_connected_between_the_rooms(self):
        paths = cm.channel_paths(bend(), ROOMS)
        Y, X = np.mgrid[0:24, 0:16].astype(float)
        tube = np.zeros(X.shape, bool)
        for path in paths:
            tube |= cm.path_distance(X, Y, path) * 2.0 <= CHANNEL[0]
        seen = np.zeros_like(tube)
        stack = [(8, 0)]
        while stack:
            j, i = stack.pop()
            if not (0 <= j < tube.shape[0] and 0 <= i < tube.shape[1]) or seen[j, i] or not tube[j, i]:
                continue
            seen[j, i] = True
            stack += [(j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)]
        self.assertTrue(seen[8, 0] and seen[16, 8])

    def test_the_outer_corner_loses_its_square(self):
        straight = [np.array([sg[0], sg[1]]) for sg in bend()]
        rounded = cm.channel_paths(bend(), ROOMS)
        x, y = np.array([[9.0]]), np.array([[7.0]])

        def covers(paths):
            return any(float(cm.path_distance(x, y, p)[0, 0]) * 2.0 <= CHANNEL[0] for p in paths)
        self.assertTrue(covers(straight))
        self.assertFalse(covers(rounded))

    def test_what_is_held_stays_straight(self):
        deck = bend() + [seg((8.0, 8.0), (12.0, 4.0), ("b", "b"))]
        canyon = [seg((0.0, 8.0), (8.0, 8.0), ("a", "b"), channel=(2.4, 1.6, 3.0)), bend()[1]]
        lip = [seg((0.0, 8.0), (8.0, 8.0), ("a", "b"), drop=cm.STILL_DROP), bend()[1]]
        hand = bend()
        for segs, straight in ((deck, ()), (canyon, ()), (lip, ()), (hand, {("b", "c")})):
            for sg, path in zip(segs, cm.channel_paths(segs, ROOMS, straight), strict=True):
                self.assertEqual(len(path), 2)

    def test_a_straight_run_and_a_junction_stay(self):
        line = [seg((0.0, 8.0), (8.0, 8.0), ("a", "b")), seg((8.0, 8.0), (16.0, 8.0), ("b", "c"))]
        cross = bend() + [seg((8.0, 8.0), (16.0, 8.0), ("b", "d"))]
        for segs in (line, cross):
            for path in cm.channel_paths(segs, ROOMS):
                self.assertEqual(len(path), 2)


if __name__ == "__main__":
    unittest.main()
