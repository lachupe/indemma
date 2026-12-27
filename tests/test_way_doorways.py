"""No ladder or stair of a cave room lands across the walking line through a doorway, of its own room or of the room right over it.

    python3 -m unittest tests.test_way_doorways
"""
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import grid  # noqa: E402
from bake.shared import way_shape as ws
from bake.ways import ground_placed, inside_stand, land_ways, placed_ways, room_finish, shell_ways, way_encode, way_lean, well_ways  # noqa: E402
from bake.ways import room_slots as rs
from tests.test_ground_ways import CaveCatalogue, cave_ways, laid_out  # noqa: E402


def shaft(upper_doorway):
    laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}, "3": {"cell": (0, 1, 1)}}, floors={"1": 0.0, "2": 0.0, "3": 0.0})
    w = cave_ways().w
    north = {"north": ["3"]} if upper_doorway else {}
    w.catalogue = CaveCatalogue({"1": {"up": ["2"]}, "2": dict({"down": ["1"]}, **north), "3": {"south": ["2"]} if upper_doorway else {}})
    for rid, room in w.catalogue.rooms.items():
        room["fields"].update(terrain=["CAVERN"], description=["A ladder leads up." if rid == "1" else ""])
    ways = placed_ways.Ways(w, laid.land, laid, dict.fromkeys(("1", "2", "3"), 2.6), ground_placed.Ground())
    ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
    return ways


def northern_corners_taken(rid, direction, anchor):
    at = anchor["at"]
    return "9" if at[1] > 2.0 and abs(at[0]) > 2.0 else ""


def crosses_the_north_doorway(anchor):
    rect = ws.stairwell_rect("up", anchor)
    half = grid.CELL_UNITS / 2.0
    return rect[0] < rs.PERSON and rect[0] + rect[2] > -rs.PERSON and rect[1] < -half + well_ways.WELL_LANE


def near(anchor, at):
    return abs(anchor["at"][0] - at[0]) < 0.01 and abs(anchor["at"][1] - at[1]) < 0.01


def doorway_at(*spots):
    return lambda rid, direction, anchor: "9" if any(near(anchor, at) for at in spots) else ""


class OffTheDoorway(unittest.TestCase):
    """The same for a way no cave rule places: its words, the far room or the default corner say where it stands."""

    def placed(self, taken=(), depths=0.3, held=None):
        ways = shaft(False)
        ways.depths = lambda rid: [depths] * 4
        ways.laid.land_holds = lambda rid: held is not None
        with mock.patch.object(shell_ways, "shell_placed", return_value={}), mock.patch.object(way_lean, "lean"), \
                mock.patch.object(ways, "on_doorway", doorway_at(*taken)), \
                mock.patch.object(inside_stand, "inside_stand", lambda ctx, rid, direction, placed, side: dict(placed, at=held)):
            return ways.placed_own("1")["up"]

    def test_the_first_corner_gives_way_to_a_free_one(self):
        first = self.placed()["at"]
        self.assertFalse(near(self.placed([first]), first))

    def test_a_room_too_tight_for_any_corner_still_keeps_off_the_doorway(self):
        first = self.placed(depths=9.0)["at"]
        self.assertFalse(near(self.placed([first], depths=9.0), first))

    def test_a_held_room_does_not_draw_the_way_in_onto_a_doorway(self):
        first, held = self.placed()["at"], [1.0, 1.0]
        self.assertTrue(near(self.placed(held=held), held))
        self.assertTrue(near(self.placed([held], held=held), first))

    def fitted_off_the_floor(self, taken=()):
        ways = shaft(False)
        ways.laid.land_holds = lambda rid: False
        start = {"way": "ladder", "at": [7.8, 0.0], "size": list(ws.size("ladder")), "facing": 90.0}
        with mock.patch.object(ways, "on_doorway", taken if callable(taken) else doorway_at(*taken)), \
                mock.patch.object(room_finish, "finish_of_room", return_value=ws.FINISHED):
            return ways.plate_fitted("1", start)

    def test_a_way_fitted_onto_the_floor_is_not_put_on_a_doorway(self):
        nearest = self.fitted_off_the_floor()
        other = self.fitted_off_the_floor([nearest["at"]])
        self.assertEqual((nearest["plate_fit"], other["plate_fit"]), ("moved", "moved"))
        self.assertFalse(near(other, nearest["at"]))

    def test_a_floor_that_is_all_doorway_keeps_its_nearest_fit(self):
        nearest = self.fitted_off_the_floor()
        self.assertEqual(self.fitted_off_the_floor(lambda rid, direction, anchor: "9"), nearest)

    def test_two_ways_of_one_room_are_joined_only_off_a_doorway(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}, "3": {"cell": (0, 0, 2)}},
                        floors={"1": 0.0, "2": 0.0, "3": 0.0})
        w = cave_ways().w
        w.catalogue = CaveCatalogue({"1": {"up": ["2"]}, "2": {"down": ["1"], "up": ["3"]}, "3": {"down": ["2"]}})
        ways = placed_ways.Ways(w, laid.land, laid, dict.fromkeys(("1", "2", "3"), 2.6), ground_placed.Ground())
        ways.depths = lambda rid: [0.3] * 4
        allowed = []
        with mock.patch.object(shell_ways, "shell_placed", return_value={}), mock.patch.object(way_lean, "lean"), \
                mock.patch.object(ways, "on_doorway", doorway_at((1.0, 1.0))), \
                mock.patch.object(well_ways, "arrange", lambda result, depths, doorways, free, *more: allowed.append(free)):
            ways.placed_own("2")
            spot = dict(ws.exit_place("up"), way="ladder", size=[1.4, 1.4])
            self.assertTrue(allowed[0]("up", dict(spot, at=[3.0, 3.0])))
            self.assertFalse(allowed[0]("up", dict(spot, at=[1.0, 1.0])))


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

    def test_a_way_left_on_a_doorway_is_told_by_name(self):
        said, ways = [], shaft(True)
        rows = {"1": {"up": way_encode.encode("up", self.up(False))}}
        land_ways.doorways_told(ways, rows, said.append)
        self.assertEqual(len(said), 1)
        self.assertRegex(said[0], "room 1, its way up .* a doorway of room 2$")
        del said[:]
        land_ways.doorways_told(ways, {"1": {"up": way_encode.encode("up", self.up(True))}}, said.append)
        self.assertEqual(said, [])

    def leant(self, upper_doorway):
        ways, shut = shaft(upper_doorway), [False] * 4
        spot = rs.place_in_slot("climb", "up", "ne", shell_ways.shell_depths(shut), shut)
        result = {"up": dict(spot, way="climb", placed_by="shell", shell_rule=True)}
        with mock.patch.object(way_lean, "face_sides", return_value=[False, True, False, False]):
            way_lean.lean(ways, "1", result, {}, shut)
        return spot, result["up"]

    def test_a_climb_is_not_moved_to_a_wall_below_a_doorway(self):
        _spot, leant = self.leant(False)
        self.assertTrue(crosses_the_north_doorway(leant), leant["at"])
        spot, kept = self.leant(True)
        self.assertEqual(kept["at"], spot["at"])

    def test_a_climb_is_not_leant_where_the_way_joined_to_it_would_cross_a_doorway(self):
        _spot, leant = self.leant(False)
        ways, shut = shaft(False), [False] * 4
        spot = rs.place_in_slot("climb", "up", "ne", shell_ways.shell_depths(shut), shut)
        result = {"up": dict(spot, way="climb", placed_by="shell", shell_rule=True),
                  "down": dict(spot, way="climb", placed_by="well", joined="post")}
        taken = doorway_at(leant["at"])
        with mock.patch.object(way_lean, "face_sides", return_value=[False, True, False, False]), \
                mock.patch.object(ways, "on_doorway", lambda rid, d, a: taken(rid, d, a) if d == "down" else ""):
            way_lean.lean(ways, "1", result, {}, shut)
        self.assertEqual(result["up"]["at"], spot["at"])


if __name__ == "__main__":
    unittest.main()
