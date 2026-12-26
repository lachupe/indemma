# reads: world
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from tools.house_lab import plot_houses  # noqa: E402


class Today(unittest.TestCase):
    NOTE = " (who built a room and how wide its doorways are is read from the last bake's data/world)"

    @classmethod
    def setUpClass(cls):
        cls.today = plot_houses.needed()
        cls.stored = plot_houses.stored(plot_houses.OUT)

    def test_every_plot_house_of_the_layout_solved_now_is_built_before_a_bake_asks_for_it(self):
        self.assertTrue(self.today.plots)
        self.assertEqual(sorted(self.today.plots - self.stored), [], "build them: python3 -m tools.house_lab.plot_houses NAME..." + self.NOTE)

    def test_no_stored_plot_house_is_left_without_a_room(self):
        self.assertEqual(sorted(self.stored - self.today.plots), [], "data/house_kit/plots holds houses no room uses: delete them")

    def test_every_house_s_ways_have_a_fitted_design(self):
        unfit = self.today.fitted - plot_houses.stored(plot_houses.OUT.parent / "plain")
        self.assertEqual(sorted(unfit), [], "build them: python3 tools/house_lab/plain_houses.py NAME..." + self.NOTE)


if __name__ == "__main__":
    unittest.main()
