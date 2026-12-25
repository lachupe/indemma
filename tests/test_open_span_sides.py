import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules.side_records import boundary  # noqa: E402
from tests.test_edges_doors import table, world  # noqa: E402


def kinds_of(sky, span):
    with mock.patch.object(boundary, "look_sky", return_value=sky), mock.patch.object(boundary, "town_open", return_value=span):
        _, made = table(world({"1": {}}, terrain="INDOORS"))
    return {key: edge["closure_a"]["kind"] for key, edge in made.items()}


class OpenBridgeInABuilding(unittest.TestCase):
    def test_a_span_under_open_sky_stands_no_wall_though_its_terrain_is_indoors(self):
        self.assertEqual(set(kinds_of("open", "bridge").values()), {"none"})

    def test_a_roofed_span_keeps_its_walls(self):
        self.assertEqual(set(kinds_of("roofed", "bridge").values()), {"stone"})

    def test_open_sky_without_a_span_keeps_its_walls(self):
        self.assertEqual(set(kinds_of("open", "").values()), {"stone"})


if __name__ == "__main__":
    unittest.main()
