"""FEAT.287: a hand summit under a gem's laid bed is read at the bed's level (bake/tools/verify.py under_bed()), since the bed owns its ground."""
import unittest

from bake.tools import verify


class SummitUnderBed(unittest.TestCase):
    def test_a_point_on_the_footprint_is_under_the_bed(self):
        bed = {"id": "g", "level": 16.0, "centre": [256.0, -75.0], "half": [7.6, 7.5], "turn": 0.0, "laid": True}
        self.assertTrue(verify.under_bed(bed, 256.0, -75.0))
        self.assertFalse(verify.under_bed(bed, 257.0, -75.0))

    def test_the_turn_turns_the_footprint(self):
        bed = {"id": "g", "level": 0.0, "centre": [0.0, 0.0], "half": [16.0, 4.0], "turn": 90.0, "laid": True}
        self.assertTrue(verify.under_bed(bed, 0.0, 0.9))       # long along north once turned a quarter
        self.assertFalse(verify.under_bed(bed, 0.9, 0.0))


if __name__ == "__main__":
    unittest.main()
