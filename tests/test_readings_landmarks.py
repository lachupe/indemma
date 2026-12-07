"""tools/readings_landmarks.py (TODO Y.14): the readings' named views as landmark candidates.

Pins which views name a place, the least-squares point of sight lines, the match against data/landmarks.json (a part
of a landmark is it, a road named after one is not), and that the shipped list holds the Misty Mountains and Weathertop.
"""
# reads: world
import json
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
        # One room at (0, 0) looking east, one at (5, -5) looking north: they meet at (5, 0).
        x, y, spread = rl.nearest_point([(0, 0, 1, 0), (5, -5, 0, 1)])
        self.assertAlmostEqual(x, 5.0)
        self.assertAlmostEqual(y, 0.0)
        self.assertAlmostEqual(spread, 0.0)
        self.assertIsNone(rl.nearest_point([(0, 0, 1, 0)]))
        self.assertIsNone(rl.nearest_point([(0, 0, 1, 0), (0, 3, 1, 0)]))


class Shipped(unittest.TestCase):
    def test_list(self):
        found = {c['name']: c for c in json.load(open(os.path.join(ROOT, 'tests', 'fixtures',
                                                                  'landmark-candidates.json'), encoding='utf-8'))}
        self.assertGreater(found['misty mountains']['rooms'], 100)
        self.assertIn('weathertop', found)
        self.assertEqual(found['blue mountains']['known'], 'ered_luin')
        self.assertEqual(found['road to fornost']['known'], '')


if __name__ == '__main__':
    unittest.main()
