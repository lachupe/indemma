import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules.side_records import boundary  # noqa: E402
from tests.test_edges_doors import piece, table, world  # noqa: E402


def closures(said, span, under_land=False, below=""):
    hand = {"1": {"look_sky": said}} if said else {}
    step = world({"1": {}, "2": {}}, terrain={"1": "INDOORS", "2": below}, hand=hand) if below else world({"1": {}}, terrain="INDOORS", hand=hand)
    if below:
        piece(step, "1")["under"] = ["2"]
    if under_land:
        step.layout.has_elevation = True
    with mock.patch.object(boundary, "town_open", return_value=span), mock.patch.object(step.land, "face", return_value=under_land):
        _, made = table(step)
    return {key: (edge["closure_a"]["kind"], edge["closure_a"].get("open_by", "")) for key, edge in made.items() if key.startswith("1:")}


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

    def test_a_span_underground_over_open_water_stands_no_wall(self):
        for water in ("RAPIDS", "WATER"):
            self.assertEqual(set(closures("underground", "bridge", below=water).values()), {("none", "bridge")}, water)

    def test_a_span_underground_over_a_flooded_or_a_dry_room_keeps_its_walls(self):
        for below in ("UNDERWATER", "CAVERN"):
            self.assertEqual({kind for kind, _ in closures("underground", "bridge", below=below).values()}, {"stone"}, below)

    def test_a_roofed_span_over_water_keeps_its_walls(self):
        self.assertEqual({kind for kind, _ in closures("roofed", "bridge", below="RAPIDS").values()}, {"stone"})

    def test_a_room_over_open_water_that_is_no_span_keeps_its_walls(self):
        self.assertEqual({kind for kind, _ in closures("underground", "", below="RAPIDS").values()}, {"stone"})


if __name__ == "__main__":
    unittest.main()
