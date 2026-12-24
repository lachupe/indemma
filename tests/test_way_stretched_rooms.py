"""FIX.906: a way in a room of more than one cell stands against its wall as the game draws it.

The game stretches a room, and the walls with it, over its width and depth in cells (RoomFrame.dims), and turns a way's shape back to its
own scale about its spot (RoomFrame.scale): a spot `at` is `dims * at` in plan, the shape's units `scale * offset`. The rules measure the
way's back against the wall in the shape's units; a way up or down placed in a room of 2x1 or 1x2 cells must have its back on the wall's
inner face in plan, and the support it names must stand on that face.

    python3 -m unittest tests.test_way_stretched_rooms
"""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import room_slots as rs  # noqa: E402
from bake.ways import way_columns, way_lean  # noqa: E402
from bake.ways.way_records import RoomFrame  # noqa: E402

DEPTHS = [0.3, 0.45, 0.6, 0.2]
SHUT = [False, False, False, False]
FRAMES = (RoomFrame((0.0, 0.0), (2.0, 1.0), 1.0), RoomFrame((0.0, 0.0), (1.0, 2.0), 1.0), RoomFrame((0.0, 0.0), (2.0, 1.0), 0.7),
          RoomFrame((0.0, 0.0), (3.0, 2.0), 1.0))
KINDS = ("ladder", "stairs", "winding")
TOLERANCE = 0.03


def back_in_plan(direction, spot, frame):
    offset = ws.in_room(direction, dict(spot, at=[0.0, 0.0]), (0.0, 0.0, float(ws.size_of(spot)[1]) / 2.0))
    centre = frame.in_plan(spot["at"])
    return centre[0] + frame.shape(offset[0]), centre[1] - frame.shape(offset[2])


def landing(kind, frame):
    return frame.shape(rs.LANDING) if kind in rs.RUNS else 0.0


def wall_gap(point, side, depth, frame):
    normal = rs.NORMALS[side]
    wall = frame.dims[side % 2] * (ws.GRID_SIZE / 2.0 - depth)
    return wall - float(point[0] * normal[0] + point[1] * normal[1])


class BackOnTheWall(unittest.TestCase):
    def test_a_way_against_a_side_has_its_back_on_the_drawn_wall(self):
        for frame in FRAMES:
            for kind in KINDS:
                for direction in ("up", "down"):
                    for side in range(4):
                        spot = rs.place_against(kind, direction, side, rs.corner_of(direction, side), False, DEPTHS, frame)
                        if not spot:
                            continue
                        gap = wall_gap(back_in_plan(direction, spot, frame), side, DEPTHS[side], frame)
                        self.assertAlmostEqual(gap, landing(kind, frame), delta=TOLERANCE, msg=(frame.dims, frame.scale, kind, direction, side))

    def test_a_way_in_a_corner_has_its_back_on_the_drawn_wall(self):
        for frame in FRAMES:
            for direction in ("up", "down"):
                for back, beside in ((0, 1), (2, 1), (1, 0), (3, 2)):
                    spot = rs.place_in_corner("stairs", direction, back, beside, DEPTHS, frame)
                    gap = wall_gap(back_in_plan(direction, spot, frame), back, DEPTHS[back], frame)
                    self.assertAlmostEqual(gap, landing("stairs", frame), delta=TOLERANCE, msg=(frame.dims, frame.scale, direction, back, beside))

    def test_the_support_a_way_names_stands_on_the_drawn_wall(self):
        for frame in FRAMES:
            for direction in ("up", "down"):
                for side in range(4):
                    spot = dict(rs.place_against("ladder", direction, side, rs.corner_of(direction, side), False, DEPTHS, frame), way="ladder")
                    support = way_lean.side_support(spot, direction, side, "face", DEPTHS[side], frame)
                    plan = frame.in_plan(support["at"])
                    self.assertAlmostEqual(wall_gap(plan, side, DEPTHS[side], frame), 0.0, delta=TOLERANCE, msg=(frame.dims, direction, side))
                    self.assertTrue(way_lean.against(spot, direction, side, DEPTHS[side], frame), (frame.dims, direction, side))

    def test_a_placed_way_fits_inside_the_drawn_room(self):
        for frame in FRAMES:
            for kind in KINDS:
                for slot in rs.STEPS:
                    spot = dict(rs.place_in_slot(kind, "up", slot, DEPTHS, SHUT, frame), way=kind)
                    rect = ws.stairwell_rect("up", spot, frame=frame)
                    self.assertTrue(rs.fits(rect, DEPTHS, frame), (frame.dims, kind, slot))

    def test_a_one_cell_room_is_placed_as_before(self):
        for side in range(4):
            spot = rs.place_against("ladder", "up", side, rs.corner_of("up", side), False, DEPTHS)
            same = rs.place_against("ladder", "up", side, rs.corner_of("up", side), False, DEPTHS, RoomFrame((0.0, 0.0)))
            self.assertEqual(spot, same, side)


class Stack:
    rooms: ClassVar = {"low": 1, "high": 1}
    CELLS: ClassVar = {"low": (0, 0, 0), "high": (0, 0, 1)}
    DIMS: ClassVar = {"low": (1.0, 1.0), "high": (2.0, 2.0)}
    CENTRES: ClassVar = {"low": (0.0, 0.0), "high": (0.5, 0.5)}

    def frame_of(self, rid):
        return "w"

    def cell_of(self, rid):
        return self.CELLS[rid]

    def dims_of(self, rid):
        return self.DIMS[rid]

    def centre_of(self, rid):
        return self.CENTRES[rid]

    def relief_scale(self, rid):
        return 1.0

    def room_floor(self, rid):
        return 0.0


class ColumnUnder(unittest.TestCase):
    def test_a_support_carried_to_a_room_of_another_size_stays_the_same_plan_distance_behind_its_way(self):
        laid = Stack()
        theirs, mine = {"at": [2.0, 1.0]}, {"at": [1.0, 0.5]}
        carried = way_columns.support_under(laid, "high", "low", {"kind": "face", "at": [2.0, 1.65]}, theirs, mine)
        low, high = RoomFrame((0.0, 0.0), (1.0, 1.0)), RoomFrame((0.0, 0.0), (2.0, 2.0))
        behind = low.in_plan((2.0, 1.65))[1] - low.in_plan((2.0, 1.0))[1]
        self.assertAlmostEqual(high.in_plan(carried["at"])[1] - high.in_plan(mine["at"])[1], behind, delta=0.02)


if __name__ == "__main__":
    unittest.main()
