"""A model has an inside only if it has places to stand and fewer than half of them lie inside the solid: the first surface
above such a place is seen from behind (tools/model_doors.py measures it, bake/room_rules/model_doors.py reads it).

    python3 -m unittest tests.test_model_inside
"""
import os
import sys
import unittest
from unittest import mock

import numpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.layout_py import map_buildings  # noqa: E402
from bake.room_rules import model_doors  # noqa: E402
from tools import model_doors as measure  # noqa: E402

SIDE = 8.35


def quad(a, b, c, d):
    return [(a, b, c), (a, c, d)]


def slab(y, up):
    a, b, c, d = (0, y, 0), (0, y, SIDE), (SIDE, y, SIDE), (SIDE, y, 0)
    return quad(a, b, c, d) if up else quad(d, c, b, a)


def walls():
    corners = [(0, 0), (0, SIDE), (SIDE, SIDE), (SIDE, 0)]
    return [t for (x, z), (u, w) in zip(corners, corners[1:] + corners[:1], strict=True) for t in quad((x, 0, z), (u, 0, w), (u, SIDE, w), (x, SIDE, z))]


def inside(tris):
    return measure.inside_of(numpy.array(tris, float), "made-up.glb")


def read(row):
    with mock.patch.object(model_doors, "table", return_value={"made-up/house": row}):
        return model_doors.has_inside("res://assets/made-up/house.glb")


class Measured(unittest.TestCase):
    def test_the_places_in_a_solid_block_lie_inside_it(self):
        said = inside(walls() + slab(SIDE, True))
        self.assertGreater(said["places"], 0)
        self.assertEqual(said["solid"], said["places"])
        self.assertFalse(read({"inside": said}))

    def test_the_places_under_a_ceiling_are_in_the_open(self):
        said = inside(walls() + slab(3.0, False) + slab(SIDE, True))
        self.assertGreater(said["places"], 0)
        self.assertEqual(said["solid"], 0)
        self.assertTrue(read({"inside": said}))


class Read(unittest.TestCase):
    def test_the_limit_is_half_and_stands_on_a_wide_gap_of_16_against_89_of_a_hundred(self):
        self.assertTrue(read({"inside": {"places": 100, "solid": 16}}))
        self.assertTrue(read({"inside": {"places": 100, "solid": 49}}))
        self.assertFalse(read({"inside": {"places": 100, "solid": 50}}))
        self.assertFalse(read({"inside": {"places": 100, "solid": 89}}))

    def test_a_model_with_no_place_to_stand_has_no_inside(self):
        self.assertFalse(read({"inside": {"places": 0, "solid": 0}}))

    def test_a_plan_without_a_row_or_a_measure_keeps_its_inside(self):
        self.assertTrue(read({"size": [1, 1, 1]}))
        with mock.patch.object(model_doors, "table", return_value={}):
            self.assertTrue(model_doors.has_inside("res://assets/made-up/house.glb"))
            self.assertTrue(model_doors.has_inside("res://data/house_kit/plain/made-up.json"))

    def test_the_stored_table_says_what_the_two_houses_of_the_ticket_are(self):
        self.assertFalse(model_doors.has_inside("res://assets/props/meshy-houses/Ruined_Stone_Cottage.glb"))
        self.assertTrue(model_doors.has_inside("res://assets/props/meshy-houses/House_Ruined.glb"))

    def test_a_named_ruin_keeps_the_inside_of_a_hollow_model_alone(self):
        for solid, kept in ((0, True), (100, False)):
            with mock.patch.object(model_doors, "table", return_value={"made-up/house": {"inside": {"places": 100, "solid": solid}}}), \
                    mock.patch.object(map_buildings, "house_inside", return_value=False), \
                    mock.patch.object(map_buildings.kit_house, "named_ruin", return_value=True):
                self.assertEqual(map_buildings.keeps_inside(None, ["1"], {"model": "res://assets/made-up/house.glb"}), kept)


if __name__ == "__main__":
    unittest.main()
