import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.room_rules.side_records import kit_house  # noqa: E402
from tools.house_lab import plot_houses  # noqa: E402


class EveryDesignTheLayoutAsksFor(unittest.TestCase):
    """The plots come from data/overlays/layout_hand.json: a changed layout can ask for a house nobody stored, and the bake stops on it."""

    @classmethod
    def setUpClass(cls):
        cls.needed = plot_houses.needed()

    def test_every_fitted_house_is_built_and_has_its_doors_measured(self):
        self.assertTrue(self.needed.fitted)
        self.assertEqual(sorted(name for name in self.needed.fitted if not kit_house.model_doors.standing_house(kit_house.FOLDER + name + ".json")), [])

    def test_every_plot_house_is_built(self):
        self.assertEqual(sorted(self.needed.plots - plot_houses.stored(plot_houses.OUT)), [])


if __name__ == "__main__":
    unittest.main()
