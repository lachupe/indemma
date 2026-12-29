import unittest

from tools.house_census import wall_meshes


class BuildingEnvelope(unittest.TestCase):
    def test_platform_rails_leave_the_outlook_open_but_a_wall_still_counts(self):
        rail = "kit:house_parts/woodsman/rail"
        wall = "kit:house_parts/woodsman/wall"
        self.assertEqual(wall_meshes([rail, rail + ":m", wall, wall + ":m"]).tolist(), [False, False, True, True])
