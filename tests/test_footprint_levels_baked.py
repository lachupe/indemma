# tier: fast
"""The rule of the verify's check `footprint_levels` (step 10): every world footprint has its level (bake/planes/footprint_levels.py)."""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.verification import world_rules  # noqa: E402


class EveryWorldFootprintHasItsLevel(unittest.TestCase):
    REPORT: ClassVar = {"by": {"space:a": "room", "space:b": "cells 1"}, "unlevelled": {}}
    SPACES: ClassVar = {"space:a": {"level": 1.0, "meets": []}, "space:b": {"level": 2.0, "meets": ["1"]}}

    def test_a_levelled_world(self):
        self.assertEqual(world_rules.footprint_faults(self.REPORT, self.SPACES), [])

    def test_a_footprint_with_no_level(self):
        self.assertEqual(world_rules.footprint_faults(dict(self.REPORT, unlevelled={"space:c": "no room"}), self.SPACES), ["space:c: no level"])
        self.assertEqual(world_rules.footprint_faults(self.REPORT, {"space:a": self.SPACES["space:a"]}), ["space:b: in one of the two files"])
        self.assertEqual(world_rules.footprint_faults(self.REPORT, dict(self.SPACES, **{"space:b": {"level": 2.0}})), ["space:b: no list of what it meets"])

    def test_a_world_with_no_levels_at_all(self):
        self.assertTrue(world_rules.footprint_faults(None, self.SPACES))
        self.assertTrue(world_rules.footprint_faults(self.REPORT, {}))


if __name__ == "__main__":
    unittest.main()
