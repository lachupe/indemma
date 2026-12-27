import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules.side_records import boundary  # noqa: E402
from tests.test_edges_doors import table, world  # noqa: E402


def closures(said, span, under_land=False):
    hand = {"1": {"look_sky": said}} if said else {}
    step = world({"1": {}}, terrain="INDOORS", hand=hand)
    if under_land:
        step.layout.rooms["1"]["raised_face"] = [True, True, True, True]
        step.layout.has_elevation = True
        step.land = boundary.NO_LAND
    with mock.patch.object(boundary, "town_open", return_value=span):
        _, made = table(step)
    return {key: (edge["closure_a"]["kind"], edge["closure_a"].get("open_by", "")) for key, edge in made.items()}


class OpenBridgeInABuilding(unittest.TestCase):
    def test_a_span_whose_row_says_open_sky_stands_no_wall_and_is_open_by_bridge(self):
        self.assertEqual(set(closures("open", "bridge").values()), {("none", "bridge")})

    def test_the_lands_face_beside_a_span_stands_no_wall_on_it(self):
        self.assertEqual(set(closures("open", "bridge", under_land=True).values()), {("none", "bridge")})

    def test_the_row_is_what_opens_it_a_span_with_no_sky_said_keeps_its_walls(self):
        self.assertEqual({kind for kind, _ in closures("", "bridge").values()}, {"stone"})

    def test_a_roofed_span_keeps_its_walls(self):
        self.assertEqual({kind for kind, _ in closures("roofed", "bridge").values()}, {"stone"})

    def test_open_sky_without_a_span_keeps_its_walls(self):
        self.assertEqual({kind for kind, _ in closures("open", "").values()}, {"stone"})


if __name__ == "__main__":
    unittest.main()
