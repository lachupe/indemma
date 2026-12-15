"""Place names and sight lines in room readings."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_landmarks as rl  # noqa: E402


class Names(unittest.TestCase):
    def test_named(self):
        self.assertEqual(rl.named('the Misty Mountains'), 'misty mountains')
        self.assertEqual(rl.named('Weathertop'), 'weathertop')
        self.assertEqual(rl.named('a dark forest'), '')
        self.assertEqual(rl.named('A long valley'), '')
        self.assertEqual(rl.named('foothills of the Misty Mountains'), 'foothills of the misty mountains')


class SightLines(unittest.TestCase):
    def test_two_rays_meet(self):
        x, y, spread = rl.nearest_point([(0, 0, 1, 0), (5, -5, 0, 1)])
        self.assertAlmostEqual(x, 5.0)
        self.assertAlmostEqual(y, 0.0)
        self.assertAlmostEqual(spread, 0.0)
        self.assertIsNone(rl.nearest_point([(0, 0, 1, 0)]))
        self.assertIsNone(rl.nearest_point([(0, 0, 1, 0), (0, 3, 1, 0)]))


if __name__ == '__main__':
    unittest.main()
