from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import door_view  # noqa: E402


class DoorEaves(unittest.TestCase):
    def settled(self, lacking: float, reach: float = 0.75, grade: float = 1.25, gives: bool = True) -> tuple[float, float]:
        """What the eaves of a house are cut by and its wall plate rises by, when its eave hangs `lacking` too low and comes up by `grade` for every metre cut."""
        made, cut, lift = door_view.cleared(lambda cut, lift: lacking - (cut * grade if gives else 0.0) - lift, lambda left: max(0.0, round(left, 4)), reach)
        self.assertLessEqual(made, 1e-4)
        return cut, lift

    def test_a_house_with_a_clear_doorway_stays_as_it_is(self) -> None:
        self.assertEqual(self.settled(0.0), (0.0, 0.0))

    def test_the_eaves_give_way_first_and_no_further_than_it_needs(self) -> None:
        self.assertEqual(self.settled(0.1), (0.08, 0.0))

    def test_the_wall_rises_only_by_what_a_fifth_of_the_eaves_leaves(self) -> None:
        cut, lift = self.settled(0.5)
        self.assertEqual(cut, 0.15)
        self.assertAlmostEqual(lift, 0.5 - 0.15 * 1.25, delta=0.01)

    def test_a_short_eave_loses_no_more_than_its_fifth(self) -> None:
        self.assertEqual(self.settled(0.5, reach=0.32)[0], 0.06)

    def test_eaves_that_are_not_what_hangs_there_are_not_cut(self) -> None:
        self.assertEqual(self.settled(0.3, gives=False), (0.0, 0.3))


if __name__ == "__main__":
    unittest.main()
