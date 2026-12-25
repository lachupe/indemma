"""No ladder or stair of a cave room lands across the walking line through a doorway, of its own room or of the room right over it.

    python3 -m unittest tests.test_way_doorways
"""
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import grid, way_shape as ws  # noqa: E402
from bake.ways import ground_placed, placed_ways, room_slots as rs, way_lean, well_ways  # noqa: E402
from tests.test_ground_ways import CaveCatalogue, cave_ways, laid_out  # noqa: E402


def shaft(upper_doorway):
    laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}, "3": {"cell": (0, 1, 1)}}, floors={"1": 0.0, "2": 0.0, "3": 0.0})
    w = cave_ways().w
    north = {"north": ["3"]} if upper_doorway else {}
    w.catalogue = CaveCatalogue({"1": {"up": ["2"]}, "2": dict({"down": ["1"]}, **north), "3": {"south": ["2"]} if upper_doorway else {}})
    for rid, room in w.catalogue.rooms.items():
        room["fields"].update(terrain=["CAVERN"], description=["A ladder leads up." if rid == "1" else ""])
    ways = placed_ways.Ways(w, laid.land, laid, ("1", "2", "3"), ground_placed.Ground())
    ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
    return ways


def northern_corners_taken(rid, direction, anchor):
    at = anchor["at"]
    return "9" if at[1] > 2.0 and abs(at[0]) > 2.0 else ""


def crosses_the_north_doorway(anchor):
    rect = ws.stairwell_rect("up", anchor)
    half = grid.CELL_UNITS / 2.0
    return rect[0] < rs.PERSON and rect[0] + rect[2] > -rs.PERSON and rect[1] < -half + well_ways.WELL_LANE


class Doorways(unittest.TestCase):
    def up(self, upper_doorway):
        ways = shaft(upper_doorway)
        with mock.patch.object(way_lean, "lean"), mock.patch.object(ways, "in_passage", northern_corners_taken):
            return ways.placed_own("1")["up"]

    def test_a_way_up_takes_no_spot_across_a_doorway_of_the_room_it_arrives_in(self):
        free, moved = self.up(False), self.up(True)
        self.assertTrue(crosses_the_north_doorway(free), free["at"])
        self.assertFalse(crosses_the_north_doorway(moved), moved["at"])

    def test_the_way_down_stands_where_the_way_up_moved_to(self):
        ways = shaft(True)
        with mock.patch.object(way_lean, "lean"), mock.patch.object(ways, "in_passage", northern_corners_taken):
            up, down = ways.placed_own("1")["up"], ways.placed_own("2")["down"]
        self.assertEqual(down["at"], up["at"])


if __name__ == "__main__":
    unittest.main()
