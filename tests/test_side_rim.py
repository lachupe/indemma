import random
import unittest

from bake.side_pieces import gap_rule
from bake.side_pieces import side_pieces as sp
from tests.test_side_pieces import side_geo

TALL, SHORT = gap_rule.CLOSE_H + 0.2, gap_rule.CLOSE_H - 0.2


class ClosesOverAFloor(unittest.TestCase):
    def rock(self, z, h):
        p = sp.make(side_geo(16.0), random.Random(1), "boulder_field", "core", 8.0, 2.0, 0.0)
        p.z, p.h = z, h
        return p

    def test_with_no_floor_a_piece_is_measured_from_its_own_foot_wherever_it_stands(self):
        for z in (-5.0, 10.0, 14.0):
            self.assertTrue(sp.closes(self.rock(z, TALL)))
            self.assertFalse(sp.closes(self.rock(z, SHORT)))
        self.assertIsNone(side_geo(16.0).floor)

    def test_with_a_floor_its_top_must_stand_eye_height_over_that_floor(self):
        low, high = self.rock(5.0, TALL), self.rock(9.9, TALL)
        self.assertFalse(sp.closes(low, floor=10.0))
        self.assertTrue(sp.closes(high, floor=10.0))
        self.assertEqual(sp.blocking_spans([low, high], floor=10.0), [(high.u - high.ar, high.u + high.ar)])
        self.assertEqual(len(sp.blocking_spans([low, high])), 2)


if __name__ == "__main__":
    unittest.main()
