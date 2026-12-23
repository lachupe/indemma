# reads: world
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from tools.house_lab import plot_houses  # noqa: E402


class Today(unittest.TestCase):
    def test_every_house_of_the_layout_solved_now_is_built_before_a_bake_asks_for_it(self):
        today, note = plot_houses.needed(), " (who built a room and how wide its doorways are is read from the last bake's data/world)"
        self.assertTrue(today.plots)
        stored = plot_houses.stored(plot_houses.OUT)
        self.assertEqual(sorted(today.plots - stored), [], "build them: python3 -m tools.house_lab.plot_houses NAME..." + note)
        self.assertEqual(sorted(stored - today.plots), [], "data/house_kit/plots holds houses no room uses: delete them")
        self.assertEqual(sorted(today.fitted - plot_houses.stored(plot_houses.OUT.parent / "plain")), [], "build them: python3 tools/house_lab/plain_houses.py NAME..." + note)


if __name__ == "__main__":
    unittest.main()
