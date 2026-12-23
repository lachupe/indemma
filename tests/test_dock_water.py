"""bake/water/dock_water.py: a dock's water is its own rect and the half of each room of water beside it toward it."""
import unittest

from bake.water import dock_water


class DockWater(unittest.TestCase):
    def test_the_half_of_the_water_toward_the_dock_on_each_side(self):
        dock = (0.0, 0.0, 1.0, 1.0)
        self.assertEqual(dock_water.toward(dock, (1.0, 0.0, 1.0, 1.0)), (1.0, 0.0, 0.5, 1.0))      # east
        self.assertEqual(dock_water.toward(dock, (-1.0, 0.0, 1.0, 1.0)), (-0.5, 0.0, 0.5, 1.0))    # west
        self.assertEqual(dock_water.toward(dock, (0.0, 1.0, 1.0, 1.0)), (0.0, 1.0, 1.0, 0.5))      # north
        self.assertEqual(dock_water.toward(dock, (0.0, -1.0, 1.0, 1.0)), (0.0, -0.5, 1.0, 0.5))    # south

    def test_water_sharing_no_side_flush_gives_nothing(self):
        self.assertIsNone(dock_water.toward((0.0, 0.0, 1.0, 1.0), (0.0, 0.5, 1.0, 1.0)))

    def test_a_docks_water_reaches_the_middle_of_its_room_of_water_across_a_gap(self):
        # 17243 A Landing: its plate 1/8 cell west of the Brandywine's rect; the land between stayed a ridge (FIX.596)
        dock = (186.375, -64.375, 1.0, 1.0)
        self.assertEqual(dock_water.water_reach(dock, (187.5, -64.5, 1.0, 1.0)), (187.375, -64.375, 0.625, 0.875))
        self.assertEqual(dock_water.water_reach((0.0, 0.0, 1.0, 1.0), (-1.0, 0.0, 1.0, 1.0)), (-0.5, 0.0, 0.5, 1.0))   # west, flush
        self.assertEqual(dock_water.water_reach((0.0, 0.0, 1.0, 1.0), (0.0, 1.25, 1.0, 1.0)), (0.0, 1.0, 1.0, 0.75))   # north, a gap
        self.assertEqual(dock_water.water_reach((0.0, 0.0, 1.0, 1.0), (0.0, -1.0, 1.0, 1.0)), (0.0, -0.5, 1.0, 0.5))   # south
        self.assertIsNone(dock_water.water_reach((0.0, 0.0, 1.0, 1.0), (2.0, 0.0, 1.0, 1.0)))     # a cell apart: no join
        self.assertIsNone(dock_water.water_reach((0.0, 0.0, 1.0, 1.0), (1.0, 1.0, 1.0, 1.0)))     # only a corner

    def test_a_dock_beside_water_gets_its_deck_and_water_under_it(self):
        dock = (160.5, -76.0, 1.0, 0.5)
        reach, record, rects = dock_water.dock_of(dock, {"2": ((160.5, -75.5, 1.0, 1.0), 7, 0.25)}, 1.5, 0.5)
        self.assertEqual(reach, 7)
        self.assertEqual(record, {"reach": 7, "rect": dock, "floor": 0.75, "level": 0.25, "water_room": "2"})
        self.assertEqual(rects, [dock, (160.5, -75.5, 1.0, 0.5)])
        self.assertIsNone(dock_water.dock_of(dock, {"2": ((160.5, -75.5, 1.0, 1.0), 7, 2.0)}, 1.5, 0.5))

    def test_a_miniatures_built_footprint_is_no_dock_and_takes_only_the_waters_half(self):
        dock = (440.5, -160.5, 1.0, 1.0)
        got = dock_water.dock_of(dock, {"2": ((440.5, -161.5, 1.0, 1.0), 7, 5.875)}, 7.0, 0.5, built=True)
        self.assertEqual(got, (7, None, [(440.5, -161.0, 1.0, 0.5)]))

    def test_a_docks_water_is_the_highest_under_its_stand_never_over_its_ground(self):
        # 709 On a Dock: the river above a fall at 24.47 beside it, its pond at 23.28 and the river below at 22.77; its stand at 23.39
        self.assertEqual(dock_water.water_of({"270": 24.47, "708": 23.28, "272": 22.77}, 23.39), "708")
        self.assertEqual(dock_water.water_of({"3": 5.0, "2": 5.0}, 6.0), "2")
        self.assertIsNone(dock_water.water_of({"270": 24.47}, 23.39))

    def test_a_dock_whose_stand_is_under_its_water_is_a_fault(self):
        heights = {"rooms": {"709": {"floor": 23.39}, "9739": {"floor": 8.3}}}
        doc = {"docks": [{"room": "709", "level": 24.47}, {"room": "9739", "level": 7.23}]}
        self.assertEqual(dock_water.under(heights, doc), {"709": 1.08})


if __name__ == "__main__":
    unittest.main()
