"""FIX.906: the well's slide, its lane, and the verify's stand and lean rules read a way in a room of more than one cell through the room's frame.

A shape's length (a slide south, a lane's width) is turned into the room's units by the frame before it moves a spot `at`; a way's floor and
its support are held to the room as drawn (its cells wide and deep, at its scale), not to one cell.

    python3 -m unittest tests.test_way_stretched_checks
"""
import copy
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws  # noqa: E402
from bake.verification import way_rules  # noqa: E402
from bake.ways import room_slots as rs  # noqa: E402
from bake.ways import well_ways  # noqa: E402
from bake.ways.way_records import RoomFrame  # noqa: E402

DEPTHS = [0.3, 0.3, 0.3, 0.3]
SHUT = [False, False, False, False]
DEEP_ROOMS = (RoomFrame((0.0, 0.0), (1.0, 1.5), 1.0), RoomFrame((0.0, 0.0), (1.0, 2.0), 1.0))


class SlidSouth(unittest.TestCase):
    def test_a_slide_clears_the_other_well_by_its_length_in_the_drawn_room(self):
        for frame in DEEP_ROOMS:
            slid = 0
            for corner in ("nw", "ne"):
                moving = {"way": "winding", "at": [0.0, 0.0], "size": [1.4, 3.2], "facing": 0.0}
                spot = well_ways.merged(moving, rs.place_in_slot("winding", "up", corner, DEPTHS, SHUT, frame))
                rect = ws.stairwell_rect("up", spot, frame=frame)
                other = (rect[0], rect[1] - 1.0, rect[2], 1.3)
                result = well_ways.slid_south("up", moving, corner, other, DEPTHS, SHUT, frame)
                if not result:
                    continue
                slid += 1
                after = ws.stairwell_rect("up", result, frame=frame)
                gap = float(after[1]) - float(other[1] + other[3])
                self.assertFalse(ws.rect_intersects(after, other), (frame.dims, corner))
                self.assertLess(gap, 0.05, (frame.dims, corner, "slid further than the other well's length"))
            self.assertGreater(slid, 0, frame.dims)


class WellClear(unittest.TestCase):
    def test_a_door_lane_is_as_wide_in_plan_as_the_wall_is_deep(self):
        side = 2
        doorways = [False, False, True, False]
        for frame in DEEP_ROOMS + (RoomFrame((0.0, 0.0), (2.0, 1.0), 1.0),):
            inner = frame.along(0, ws.GRID_SIZE / 2.0 - DEPTHS[side] - well_ways.WELL_LANE)
            base = {"way": "ladder", "at": [0.0, 0.0], "size": [1.4, 1.3], "facing": 0.0}
            edge = ws.stairwell_rect("up", base, frame=frame)
            other = {"way": "ladder", "at": [-0.45, -0.45], "size": [0.1, 0.1], "facing": 0.0}
            north = frame.from_shape((0.0, 1.5))[1]
            verdicts = []
            for target in (inner - 0.05, inner + 0.05):
                at = frame.from_shape((target - float(edge[0] + edge[2]), 0.0))[0]
                verdicts.append(well_ways.well_clear("up", dict(base, at=[at, north]), "up", other, DEPTHS, doorways, frame))
            self.assertEqual(verdicts, [True, False], frame.dims)


class StandAndLean(unittest.TestCase):
    END: ClassVar = {"at": [0.0, 5.0], "size": [1.4, 1.3], "facing": 0.0, "way": "ladder", "branch": "default", "footprint_off": [-0.7, -0.65, 0.7, 0.65],
           "foot_by": "plane", "floor_rise": 0.0, "reach": 4.6, "reach_by": "storey", "support": {"kind": "face", "at": [0.0, 6.0], "normal": [0.0, -1.0]}}
    HALF = way_rules.HALF

    def stand(self, rect, at):
        return way_rules.stand_faults({"1": {"up": dict(copy.deepcopy(self.END), at=at)}}, {"1": rect})

    def lean(self, rect, **change):
        return way_rules.lean_faults({"1": {"up": dict(copy.deepcopy(self.END), **change)}}, {"1": rect})

    def test_a_leaned_way_stands_on_the_floor_of_a_room_of_two_cells_deep(self):
        tall = [0.0, 0.0, 1.0, 2.0, 1.0]
        near = [0.0, self.HALF - 0.5]
        self.assertEqual(self.stand(tall, near), [])
        self.assertEqual(self.stand([0.0, 0.0, 1.0, 1.0, 1.0], near), ["1 up: its floor runs past its room's line"])

    def test_a_way_whose_floor_leaves_the_drawn_room_fails(self):
        tall = [0.0, 0.0, 1.0, 2.0, 1.0]
        self.assertEqual(self.stand(tall, [0.0, self.HALF - 0.05]), ["1 up: its floor runs past its room's line"])
        self.assertEqual(self.stand(tall, [0.0, self.HALF + 1.0]), ["1 up: stands at [0.0, %s], past its room's line" % round(self.HALF + 1.0, 2)])

    def test_a_moved_room_that_is_not_a_cell_keeps_its_scale_for_the_floor_of_its_ways(self):
        rects = way_rules.rects_of({"world": {"1": [0.0, 0.0, 1.0, 2.0, 0.0, 0.1]}}, {"1": (0.5, 1.0)})
        self.assertEqual(rects["1"], [0.0, 0.0, 1.0, 2.0, 0.1])
        self.assertEqual(way_rules.frame_of(rects["1"]).dims, (1.0, 2.0))
        self.assertEqual(way_rules.stand_faults({"1": {"up": dict(copy.deepcopy(self.END), at=[0.0, self.HALF - 0.05])}}, rects), [])

    def test_a_room_of_a_frame_keeps_the_scale_of_its_row(self):
        row = [43.8333, -83.5, 0.3334, 0.5, 0, 0.0, 0.33333334, "--kk", "open", "CITY", "", ""]
        rects = way_rules.rects_of({"frames": {"f": {"rooms": {"1": row}}}}, {"1": (43.0, -83.0)})
        self.assertAlmostEqual(rects["1"][4], 0.33333334)
        self.assertEqual(way_rules.frame_of(rects["1"]).dims, (0.3334, 0.5))

    def test_a_cell_moved_by_its_scale_is_drawn_that_small(self):
        rects = way_rules.rects_of({"world": {"1": [0.0, 0.0, 1.0, 1.0, 0.0, 0.4375]}}, {"1": (0.5, 0.5)})
        self.assertEqual(way_rules.frame_of(rects["1"]).dims, (0.4375, 0.4375))

    def test_a_support_behind_a_way_in_a_scaled_whole_cell_is_read_at_the_cell(self):
        cell = [0.0, 0.0, 1.0, 1.0, 0.4375]
        self.assertEqual(self.lean(cell), [])
        far = self.lean(cell, support={"kind": "face", "at": [0.0, 7.5], "normal": [0.0, -1.0]})
        self.assertEqual(len(far), 1)
        self.assertIn("behind it", far[0])


if __name__ == "__main__":
    unittest.main()
