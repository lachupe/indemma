#!/usr/bin/env python3
# tier: fast
"""A room with natural rock walls is laid on a rock floor, unless it is water: a water room keeps its water (FIX.2082). A water room
stated dry is laid on the rock like any other. Rules over made rooms."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import rule_views  # noqa: E402
from bake.shared import vocab  # noqa: E402
from tests.test_layout_ground import made, room, view_of  # noqa: E402


def laid(terrain, dry=None, name="made"):
    catalogue, overlay, layout = made({"a": room("a", 0, 0, terrain)})
    catalogue.meta["place_people"] = {"rooms": {}}
    catalogue.props.update({"rock_floors": {"a": True}, "open_skies": {}, "laid_floors": {}, "dry_rooms": {"a": dry} if dry else {}})
    view_of(catalogue, overlay, layout)
    return rule_views.floors_of(catalogue, layout).floor_terrain("a")


class Rule(unittest.TestCase):
    def test_water_between_natural_walls_stays_water(self):
        for terrain in vocab.terrain("water_and_under"):
            with self.subTest(terrain):
                self.assertEqual(laid(terrain), terrain)

    def test_a_land_room_between_natural_walls_has_the_rock_floor(self):
        for terrain in ("INDOORS", "TUNNEL", "CAVERN", "FIELD", "CITY"):
            with self.subTest(terrain):
                self.assertEqual(laid(terrain), "CAVERN")

    def test_a_water_room_stated_dry_has_the_rock_floor(self):
        for terrain in vocab.terrain("water"):
            for ground in ("land", "bed"):
                with self.subTest((terrain, ground)):
                    self.assertEqual(laid(terrain, ground), "CAVERN")


if __name__ == "__main__":
    unittest.main()
